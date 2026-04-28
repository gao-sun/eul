//
//  SmcControl.swift
//  eul
//
//  Created by Gao Sun on 2020/6/27.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Foundation
import SharedLibrary
import SwiftyJSON

class SmcControl: Refreshable {
    static var shared = SmcControl()

    var sensors: [TemperatureData] = []
    var fans: [FanData] = []
    var tempUnit: TemperatureUnit = .celius
    var cpuDieTemperature: Double? {
        sensors.first(where: { $0.sensor.name == "CPU_0_DIE" })?.temp
    }

    var cpuProximityTemperature: Double? {
        sensors.first(where: { $0.sensor.name == "CPU_0_PROXIMITY" })?.temp
    }

    var gpuProximityTemperature: Double? {
        sensors.first(where: { $0.sensor.name == "GPU_0_PROXIMITY" })?.temp
    }

    var memoryProximityTemperature: Double? {
        sensors.first(where: { $0.sensor.name == "MEM_SLOTS_PROXIMITY" })?.temp
    }

    var isFanValid: Bool {
        fans.count > 0
    }

    func formatTemp(_ value: Double) -> String {
        String(format: "%.0f°\(tempUnit == .celius ? "C" : "F")", value)
    }

    #if arch(arm64)
        private func getAppleSiliconTemp() -> Double {
            let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_GLOBAL)
            guard let handle = handle,
                  let symCreate = dlsym(handle, "IOHIDEventSystemClientCreate"),
                  let symCopyServices = dlsym(handle, "IOHIDEventSystemClientCopyServices"),
                  let symCopyProperty = dlsym(handle, "IOHIDServiceClientCopyProperty"),
                  let symCopyEvent = dlsym(handle, "IOHIDServiceClientCopyEvent"),
                  let symGetFloat = dlsym(handle, "IOHIDEventGetFloatValue") else { return 0 }

            let create = unsafeBitCast(symCreate, to: (@convention(c) (CFAllocator?) -> OpaquePointer?).self)
            let copyServices = unsafeBitCast(symCopyServices, to: (@convention(c) (OpaquePointer) -> CFTypeRef?).self)
            let copyProperty = unsafeBitCast(symCopyProperty, to: (@convention(c) (OpaquePointer, CFString) -> CFTypeRef?).self)
            let copyEvent = unsafeBitCast(symCopyEvent, to: (@convention(c) (OpaquePointer, Int, OpaquePointer?, Int) -> OpaquePointer?).self)
            let getFloat = unsafeBitCast(symGetFloat, to: (@convention(c) (OpaquePointer, Int) -> Double).self)

            guard let client = create(nil), let servicesCF = copyServices(client), let services = servicesCF as? [AnyObject] else { return 0 }

            var maxTemp: Double = 0
            for serviceObj in services {
                let service = OpaquePointer(Unmanaged.passUnretained(serviceObj).toOpaque())
                if let name = copyProperty(service, "Product" as CFString) as? String, name.contains("PMU tdie") || name.contains("eACC MTR") || name.contains("SOC MTR") {
                    if let event = copyEvent(service, 15, nil, 0) { // kIOHIDEventTypeTemperature = 15
                        let temp = getFloat(event, 15 << 16) // kIOHIDEventFieldTemperatureLevel
                        if temp > maxTemp { maxTemp = temp }
                    }
                }
            }
            return maxTemp
        }
    #endif

    init() {
        #if arch(x86_64)
            do {
                try SMCKit.open()
                sensors = try SMCKit.allKnownTemperatureSensors().map { .init(sensor: $0) }
                fans = try (0..<SMCKit.fanCount()).map { FanData(
                    id: $0,
                    minSpeed: try? SMCKit.fanMinSpeed($0),
                    maxSpeed: try? SMCKit.fanMaxSpeed($0)
                ) }
            } catch {
                print("SMC init error", error)
            }
        #elseif arch(arm64)
            // Apple Silicon (M1/M2/M3) architecture support
            // In ARM64, we must use IOHID API (e.g., IOHIDEventSystemClient) instead of AppleSMC.
            print("Apple Silicon (ARM64) detected. SMCKit hardware monitoring is skipped.")
        #endif
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func subscribe() {
        initObserver(for: .SMCShouldRefresh)
    }

    func close() {
        #if arch(x86_64)
            SMCKit.close()
        #endif
    }

    @objc func refresh() {
        #if arch(x86_64)
            for sensor in sensors {
                do {
                    sensor.temp = try SMCKit.temperature(sensor.sensor.code, unit: tempUnit)
                } catch {
                    sensor.temp = 0
                    print("error while getting temperature", error)
                }
            }
            fans = fans.map {
                FanData(
                    id: $0.id,
                    currentSpeed: try? SMCKit.fanCurrentSpeed($0.id),
                    minSpeed: $0.minSpeed,
                    maxSpeed: $0.maxSpeed
                )
            }
        #elseif arch(arm64)
            let temp = getAppleSiliconTemp()
            if temp > 0 {
                sensors = [TemperatureData(sensor: TemperatureSensors.CPU_0_DIE, temp: temp)]
            }
        #endif
        NotificationCenter.default.post(name: .StoreShouldRefresh, object: nil)
    }
}

extension TemperatureUnit {
    var description: String {
        switch self {
        case .celius:
            return "temp.celsius".localized()
        case .fahrenheit:
            return "temp.fahrenheit".localized()
        case .kelvin:
            return "temp.kelvin".localized()
        }
    }
}

extension Fan: JSONCodabble {
    init?(json: JSON) {
        guard
            let id = json["id"].int,
            let name = json["name"].string,
            let minSpeed = json["id"].int,
            let maxSpeed = json["id"].int
        else {
            return nil
        }
        self.id = id
        self.name = name
        self.minSpeed = minSpeed
        self.maxSpeed = maxSpeed
    }

    var json: JSON {
        JSON([
            "id": id,
            "name": name,
            "minSpeed": minSpeed,
            "maxSpeed": maxSpeed,
        ])
    }
}

extension Double {
    var temperatureString: String {
        SmcControl.shared.formatTemp(self)
    }
}

//
//  Info.swift
//  eul
//
//  Created by Gao Sun on 2020/6/27.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Combine
import Foundation
import IOKit.ps
import SharedLibrary
import SystemConfiguration
import SystemKit

extension BatteryEntry.BatteryCondition {
    var description: String {
        "battery.condition.\(rawValue)".localized()
    }
}

extension BatteryEntry.PowerSourceState {
    var description: String {
        "battery.power_source.\(rawValue)".localized()
    }
}

enum Info {
    static var isBigSur: Bool {
        if #available(OSX 11, *) {
            return true
        }
        return false
    }

    struct Battery {
        var currentCapacity = 0
        var maxCapacity = 0
        var currentCharge: Double {
            maxCapacity > 0 ? Double(currentCapacity) / Double(maxCapacity) : 0
        }

        var condition: BatteryEntry.BatteryCondition = .good
        var powerSource: BatteryEntry.PowerSourceState = .unknown
        var timeToFullCharge = 0
        var timeToEmpty = 0
        var isCharged = false
        var isCharging = false

        init() {
            guard
                let blob = IOPSCopyPowerSourcesInfo(),
                let list = IOPSCopyPowerSourcesList(blob.takeRetainedValue()),
                let array = list.takeRetainedValue() as? [Any],
                array.count > 0,
                let dict = array[0] as? NSDictionary
            else {
                return
            }

            currentCapacity = dict[kIOPSCurrentCapacityKey] as? Int ?? 0
            maxCapacity = dict[kIOPSMaxCapacityKey] as? Int ?? 0
            timeToFullCharge = dict[kIOPSTimeToFullChargeKey] as? Int ?? 0
            timeToEmpty = dict[kIOPSTimeToEmptyKey] as? Int ?? 0
            isCharged = dict[kIOPSIsChargedKey] as? Bool ?? false
            isCharging = dict[kIOPSIsChargingKey] as? Bool ?? false

            if let value = dict[kIOPSBatteryHealthConditionKey] as? String {
                switch value {
                case kIOPSPoorValue:
                    condition = .poor
                case kIOPSFairValue:
                    condition = .fair
                default:
                    condition = .good
                }
            }

            if let value = dict[kIOPSPowerSourceStateKey] as? String {
                switch value {
                case kIOPSACPowerValue:
                    powerSource = .acPower
                case kIOPSBatteryPowerValue:
                    powerSource = .battery
                default:
                    powerSource = .unknown
                }
            }
        }
    }

    struct NetworkUsage {
        var inBytes: UInt64
        var outBytes: UInt64
    }

    struct NetworkPort: Identifiable {
        var port: String?
        var device: String

        var id: String {
            device
        }

        var description: String {
            guard let port = port else {
                return device
            }
            return "\(port) (\(device))"
        }
    }

    struct InterfaceStatus {
        var name: String
        var status: String?
    }

    private static func getNetworkServices() -> [NetworkPort] {
        guard let prefs = SCPreferencesCreate(nil, "eul" as CFString, nil),
              let networkSet = SCNetworkSetCopyCurrent(prefs),
              let services = SCNetworkSetCopyServices(networkSet) as? [SCNetworkService]
        else {
            return []
        }

        return services.compactMap { service -> NetworkPort? in
            guard let interface = SCNetworkServiceGetInterface(service),
                  let device = SCNetworkInterfaceGetBSDName(interface) as String?
            else {
                return nil
            }

            let portName = SCNetworkServiceGetName(service) as String?
            return NetworkPort(port: portName, device: device)
        }
    }

    private static func getPrimaryInterfaceDevice() -> String? {
        let store = SCDynamicStoreCreate(nil, "eul" as CFString, nil, nil)
        guard let global = SCDynamicStoreCopyValue(store, "State:/Network/Global/IPv4" as CFString) as? [String: Any] else {
            return nil
        }
        return global["PrimaryInterface"] as? String
    }

    private static func getInterfaceBytes(forDevice device: String) -> (inBytes: UInt64, outBytes: UInt64)? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else {
            return nil
        }
        defer { freeifaddrs(ifaddr) }

        var cursor = ifaddr
        while let ifa = cursor?.pointee {
            let name = String(cString: ifa.ifa_name)
            if name == device, ifa.ifa_addr.pointee.sa_family == AF_LINK {
                let data = unsafeBitCast(ifa.ifa_data, to: UnsafeMutablePointer<if_data>.self)
                return (UInt64(data.pointee.ifi_ibytes), UInt64(data.pointee.ifi_obytes))
            }
            cursor = ifa.ifa_next
        }

        return nil
    }

    static func getNetworkUsage(forDevice: String?, _ onData: @escaping (NetworkUsage, [NetworkPort], NetworkPort?) -> Void) {
        // TO-DO: use Combine
        DispatchQueue.global(qos: .utility).async {
            let services = self.getNetworkServices()
            let activeDevice = self.getPrimaryInterfaceDevice()
            let currentActivePort = services.first(where: { $0.device == activeDevice })

            Print("network services order", services)
            Print("network active device", activeDevice ?? "N/A")
            Print("network current active port", currentActivePort ?? "N/A")

            let deviceToQuery = forDevice ?? currentActivePort?.device ?? "en0"
            let bytes = self.getInterfaceBytes(forDevice: deviceToQuery)

            DispatchQueue.main.async {
                onData(NetworkUsage(inBytes: bytes?.inBytes ?? 0, outBytes: bytes?.outBytes ?? 0), services, currentActivePort)
            }
        }
    }

    static func networkUsagePublisher(forDevice device: String?) -> AnyPublisher<(NetworkUsage, [NetworkPort], NetworkPort?), Never> {
        Future { promise in
            getNetworkUsage(forDevice: device) { usage, ports, activePort in
                promise(.success((usage, ports, activePort)))
            }
        }.eraseToAnyPublisher()
    }

    static var system = System()

    static func getProcessCommand(pid: Int) -> String? {
        shell("ps -p \(pid) -o comm=")?.trimmingCharacters(in: .newlines)
    }
}

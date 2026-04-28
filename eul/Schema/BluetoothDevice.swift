//
//  BluetoothDevice.swift
//  eul
//
//  Created by Gao Sun on 2021/1/22.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import CoreBluetooth
import Foundation
import IOBluetooth

struct BluetoothDevice: Identifiable {
    // https://developer.apple.com/forums/thread/77866
    static let batteryServiceUUID = CBUUID(string: "0x180F")
    static let batteryCharacteristicsUUID = CBUUID(string: "0x2A19")

    let ioDevice: IOBluetoothDevice
    var uuid: UUID?
    var peripheral: CBPeripheral?
    var batteryLevel: UInt8?

    var id: String {
        address
    }

    var address: String {
        ioDevice.addressString
    }

    var displayName: String {
        ioDevice.nameOrAddress
    }

    var hasPlistBattery: Bool {
        false
    }

    func copying(
        ioDevice: IOBluetoothDevice? = nil,
        uuid: UUID? = nil,
        peripheral: CBPeripheral? = nil,
        batteryLevel: UInt8? = nil
    ) -> BluetoothDevice {
        BluetoothDevice(
            ioDevice: ioDevice ?? self.ioDevice,
            uuid: uuid ?? self.uuid,
            peripheral: peripheral ?? self.peripheral,
            batteryLevel: batteryLevel ?? self.batteryLevel
        )
    }
}

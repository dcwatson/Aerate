//
//  Aerate.swift
//  Aerate
//
//  Created by Daniel Watson on 8/25/25.
//

import CoreBluetooth

@inlinable func scale(_ value: any BinaryInteger, _ scale: Float = 1.0) -> Float {
    return Float(value) / scale
}

struct WaveData {
    var humidity: Float = 0  // pct
    var illuminance: Float = 0  // pct
    var radon1DayAverage: Float = 0  // bq/m3
    var radonLongTermAverage: Float = 0  // bq/m3
    var temperature: Float = 0  // celcius
    var pressure: Float = 0  // mbar
    var co2: Float = 0  // ppb
    var voc: Float = 0  // ppb

    var radon1DayAverageInPCiL: Float { radon1DayAverage * 0.027 }
    var radonLongTermAverageInPCiL: Float { radonLongTermAverage * 0.027 }
    var temperatureInF: Float { (temperature * 9.0 / 5.0) + 32.0 }
    var pressureInHg: Float { pressure / 33.8639 }

    init() {
        /*
        humidity = Float.random(in: 0...1)
        illuminance = Float.random(in: 0...1)
        radon1DayAverage = Float.random(in: 0...150)
        radonLongTermAverage = Float.random(in: 0...150)
        temperature = Float.random(in: 0...30)
        pressure = Float.random(in: 880...1080)
        co2 = Float.random(in: 0...10000)
        voc = Float.random(in: 0...2000)
         */
    }

    /// Initialize using data from the Wave Plus.
    /// - Parameter data: 20-byte data packet from the Wave Plus containing the following bytes:
    ///   ```
    ///   0 = ?
    ///   1 = Humidity (doubled)
    ///   2 = Illuminance
    ///   3 = ?
    ///   4:5 = Radon (1 day average)
    ///   6:7 = Radon (long term average)
    ///   8:9 = Temperature (times 100)
    ///   10:11 = Pressure (times 50)
    ///   12:13 = CO2
    ///   14:15 = VOC
    ///   16:17 = ?
    ///   18:19 = ?
    ///   ```
    init(from data: Data) {
        data.withUnsafeBytes { ptr in
            humidity = scale(
                UInt8(littleEndian: ptr.load(fromByteOffset: 1, as: UInt8.self)),
                2.0
            )
            illuminance = scale(
                UInt8(littleEndian: ptr.load(fromByteOffset: 2, as: UInt8.self)),
                255.0
            )
            radon1DayAverage = scale(
                UInt16(littleEndian: ptr.load(fromByteOffset: 4, as: UInt16.self))
            )
            radonLongTermAverage = scale(
                UInt16(littleEndian: ptr.load(fromByteOffset: 6, as: UInt16.self))
            )
            temperature = scale(
                UInt16(littleEndian: ptr.load(fromByteOffset: 8, as: UInt16.self)),
                100.0
            )
            pressure = scale(
                UInt16(littleEndian: ptr.load(fromByteOffset: 10, as: UInt16.self)),
                50.0
            )
            co2 = scale(UInt16(littleEndian: ptr.load(fromByteOffset: 12, as: UInt16.self)))
            voc = scale(UInt16(littleEndian: ptr.load(fromByteOffset: 14, as: UInt16.self)))
        }
    }
}

class Aerate: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    enum ScanState {
        case notReady
        case ready
        case pendingScan
        case scanning
    }

    static let shared = Aerate()

    // The service ID that Airthings advertises
    static let serviceUUID = CBUUID(string: "b42e1c08-ade7-11e4-89d3-123b93f75cba")

    // Characteristic IDs for the Wave Plus
    static let wavePlusData = CBUUID(string: "b42e2a68-ade7-11e4-89d3-123b93f75cba")
    static let wavePlusCommand = CBUUID(string: "b42e2d06-ade7-11e4-89d3-123b93f75cba")
    static let wavePlusSensorRecord = CBUUID(string: "b42e2fc2-ade7-11e4-89d3-123b93f75cba")

    var manager: CBCentralManager!

    // Need to keep a strong reference to the CBPeripheral while using the API
    var peripheral: CBPeripheral? = nil

    var callback: ((String?, WaveData) -> Void)? = nil
    var state: ScanState = .notReady

    override private init() {
        super.init()
        self.manager = CBCentralManager(delegate: self, queue: .main)
    }

    func startScanning(_ callback: ((String?, WaveData) -> Void)? = nil) {
        self.callback = callback
        guard state == .ready else {
            if state == .notReady {
                state = .pendingScan
            }
            return
        }
        state = .scanning
        manager.scanForPeripherals(withServices: [Aerate.serviceUUID])
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if state == .pendingScan {
                state = .ready
                startScanning(self.callback)
            } else {
                state = .ready
            }
        case .poweredOff:
            state = .notReady
        case .resetting:
            state = .notReady
        case .unauthorized:
            state = .notReady
        case .unsupported:
            state = .notReady
        default:
            state = .notReady
            break
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        manager.stopScan()
        self.peripheral = peripheral
        manager.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        self.peripheral?.delegate = self
        self.peripheral?.discoverServices([Aerate.serviceUUID])
    }

    func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        self.peripheral = nil
        self.state = .ready
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverServices error: (any Error)?
    ) {
        for svc in peripheral.services ?? [] {
            peripheral.discoverCharacteristics([Aerate.wavePlusData], for: svc)
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: (any Error)?
    ) {
        for c in service.characteristics ?? [] {
            peripheral.readValue(for: c)
        }
    }

    func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: (any Error)?
    ) {
        if let value = characteristic.value {
            let data = WaveData(from: value)
            self.callback?(peripheral.name, data)
            manager.cancelPeripheralConnection(peripheral)
            self.callback = nil
        }
    }
}

import Foundation
import CoreBluetooth

/// iOS native background BLE manager for Zzz 408.
/// Runs with UIBackgroundModes: bluetooth-central.
final class P408BluetoothManager: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let shared = P408BluetoothManager()
    private var central: CBCentralManager!
    private var targetMAC = ""
    private var peripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var notifyChar: CBCharacteristic?
    private var autoReconnect = true
    private var threshold = -75
    private var lastNear = false
    private(set) var state = "idle"

    private override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: "com.p408.remote.ble"])
    }

    func configure(mac: String, token: String, threshold: Int, autoReconnect: Bool) {
        self.targetMAC = mac.uppercased()
        self.threshold = threshold
        self.autoReconnect = autoReconnect
    }

    func start() {
        guard central.state == .poweredOn else { return }
        state = "scanning"
        central.scanForPeripherals(withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func stop() {
        autoReconnect = false
        central.stopScan()
        if let p = peripheral { central.cancelPeripheralConnection(p) }
        peripheral = nil
        writeChar = nil
        notifyChar = nil
        state = "stopped"
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn && autoReconnect { start() }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? ""
        guard name.uppercased().contains("P408") || name.uppercased().contains("AIR5101") else { return }
        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        state = "connecting"
        central.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        state = "discovering"
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        state = "disconnected"
        self.peripheral = nil
        writeChar = nil
        notifyChar = nil
        if autoReconnect { start() }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let services = peripheral.services else { return }
        for s in services { peripheral.discoverCharacteristics(nil, for: s) }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for c in chars {
            if c.properties.contains(.write) || c.properties.contains(.writeWithoutResponse) { writeChar = c }
            if c.properties.contains(.notify) || c.properties.contains(.indicate) { notifyChar = c }
        }
        if let n = notifyChar { peripheral.setNotifyValue(true, for: n) }
        if writeChar != nil && notifyChar != nil { state = "ready" }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        // STATUS / auth response parsing is ported from app-android/index.uts next.
        _ = data
    }
}

import Foundation
import CoreBluetooth

final class P408BluetoothManager: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let shared = P408BluetoothManager()
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var notifyChar: CBCharacteristic?
    private var targetMAC = "", token = "", pairKey = ""
    private var threshold = -75
    private var autoReconnect = true, connectTrigger = false, autoRetry = true
    private var carLock = true, carRunning = false
    private var passiveUnlocked = false, passiveWasNear = false, pendingOffLock = false
    private var pendingAcked = false, pendingAttempt = 0
    private var filteredRssi: Int? = nil, lastRssi = -127
    private var nearCount = 0, weakCount = 0, nearConfirmCount = 0, authRetries = 0
    private var rxBuf = "", cmdQueue: [String] = []
    private var writeBusy = false, active = false, paired = false, connected = false
    private var lastActionTs: TimeInterval = 0, lastRssiTs: TimeInterval = 0, unlockCooldownUntil: TimeInterval = 0, leaveHoldUntil: TimeInterval = 0
    private var authTimer: DispatchWorkItem?, rssiTimer: DispatchWorkItem?, leaveTimer: DispatchWorkItem?, connectTimer: DispatchWorkItem?, pendingTimer: DispatchWorkItem?
    private(set) var state = "idle"

    private override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: "com.p408.remote.ble"])
    }

    func configure(mac: String, token: String, pairKey: String, threshold: Int, connectTrigger: Bool, autoRetry: Bool, carLock: Bool, carRunning: Bool, unlocked: Bool, wasNear: Bool, pendingOffLock: Bool) {
        self.targetMAC = mac.uppercased(); self.token = token; self.pairKey = pairKey
        self.threshold = threshold; self.connectTrigger = connectTrigger; self.autoRetry = autoRetry
        self.carLock = carLock; self.carRunning = carRunning; self.passiveUnlocked = unlocked
        self.passiveWasNear = wasNear; self.pendingOffLock = pendingOffLock
    }

    func start() {
        active = true; autoReconnect = true
        guard central.state == .poweredOn else { state = "waiting_bt"; return }
        state = "scanning"
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func stop(cancelPending: Bool = false) {
        active = false; autoReconnect = false
        cancelTimers(); central.stopScan()
        if let p = peripheral { central.cancelPeripheralConnection(p) }
        peripheral = nil; writeChar = nil; notifyChar = nil; connected = false; paired = false; state = "stopped"
        if cancelPending { pendingOffLock = false; pendingAcked = false }
        cmdQueue.removeAll()
    }

    private func later(_ sec: Double, _ work: @escaping () -> Void) -> DispatchWorkItem {
        let w = DispatchWorkItem(block: work)
        DispatchQueue.main.asyncAfter(deadline: .now() + sec, execute: w)
        return w
    }
    private func cancelTimers() {
        authTimer?.cancel(); rssiTimer?.cancel(); leaveTimer?.cancel(); connectTimer?.cancel(); pendingTimer?.cancel()
        authTimer = nil; rssiTimer = nil; leaveTimer = nil; connectTimer = nil; pendingTimer = nil
    }
    private func now() -> TimeInterval { Date().timeIntervalSince1970 }
    private func isNearNow() -> Bool { let f = filteredRssi ?? lastRssi; return f >= threshold || lastRssi >= threshold }

    func sendPublic(_ cmd: String) -> Bool { sendCmd(cmd) }
    func setTokenPublic(_ t: String) { token = t }
    func getTokenPublic() -> String { token }
    func isActivePublic() -> Bool { active }
    func unlockPublic() -> Bool { triggerUnlock(); return connected && paired }
    func getState() -> String {
        let near = isNearNow() ? 1 : 0
        return "\(connected ? 1 : 0),\(paired ? 1 : 0),\(carLock ? 1 : 0),\(passiveUnlocked ? 1 : 0),\(near),\(lastRssi),\(Int(lastActionTs)),\(carRunning ? 1 : 0),\(pendingOffLock ? 1 : 0)"
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn && active && autoReconnect { start() }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let nm = ((advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? "").uppercased()
        let adv = (advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data)?.map { String(format: "%02X", $0) }.joined() ?? ""
        guard nm.contains("P408") || nm.contains("AIR5101") || adv.contains(targetMAC.replacingOccurrences(of: ":", with: "")) else { return }
        central.stopScan(); self.peripheral = peripheral; peripheral.delegate = self; state = "connecting"
        central.connect(peripheral, options: nil)
        connectTimer?.cancel()
        connectTimer = later(9.0) { [weak self] in guard let s = self, s.connected && !s.paired else { return }; s.reconnect("auth_timeout") }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connected = true; state = "discovering"; peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        let wasNear = passiveWasNear && !carLock
        let hold = now() < leaveHoldUntil
        connected = false; paired = false; self.peripheral = nil; writeChar = nil; notifyChar = nil
        filteredRssi = nil; nearCount = 0; weakCount = 0; rxBuf = ""; writeBusy = false; cmdQueue.removeAll()
        state = "disconnected"
        if wasNear {
            passiveWasNear = true
            let delay = hold ? max(4.0, leaveHoldUntil - now() + 4.0) : 4.0
            scheduleLeaveLock(delay: delay)
        }
        if autoReconnect && active { scheduleReconnect() }
    }

    private func scheduleLeaveLock(delay: Double) {
        leaveTimer?.cancel()
        leaveTimer = later(delay) { [weak self] in
            guard let s = self, s.active, !s.connected, !s.carLock, !s.pendingOffLock else { return }
            s.armPendingOffLock()
        }
    }

    private func armPendingOffLock() {
        pendingOffLock = true; pendingAttempt = 0; pendingAcked = false
        sendPendingOffLock()
        // cloud fallback retry window: keep issuing lock_after_stop until acked/locked
        pendingTimer?.cancel()
        pendingTimer = later(8.0) { [weak self] in self?.retryPendingOffLock() }
    }
    private func sendPendingOffLock() { _ = sendCmd("lock_after_stop"); pendingAttempt += 1; lastActionTs = now() }
    private func retryPendingOffLock() {
        guard active, pendingOffLock, !carLock, !pendingAcked else { return }
        if connected && paired { sendPendingOffLock() }
        if pendingAttempt < 12 { pendingTimer = later(8.0) { [weak self] in self?.retryPendingOffLock() } }
    }
    private func cancelPendingOffLock() {
        pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel(); pendingTimer = nil
        _ = sendCmd("cancel_lock_after_stop")
    }

    private func scheduleReconnect() {
        guard autoReconnect, active else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let s = self, s.active, !s.connected, s.central.state == .poweredOn else { return }
            s.state = "scanning"
            s.central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        }
    }
    private func reconnect(_ reason: String) {
        if let p = peripheral { central.cancelPeripheralConnection(p) }
        connected = false; paired = false; scheduleReconnect()
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let ss = peripheral.services else { reconnect("svc"); return }
        for s in ss { peripheral.discoverCharacteristics(nil, for: s) }
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let cs = service.characteristics else { return }
        for c in cs {
            if c.properties.contains(.write) || c.properties.contains(.writeWithoutResponse) { writeChar = c }
            if c.properties.contains(.notify) || c.properties.contains(.indicate) { notifyChar = c }
        }
        if let n = notifyChar { peripheral.setNotifyValue(true, for: n) }
        if writeChar != nil && notifyChar != nil { state = "ready"; sendAuth() }
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let d = characteristic.value, let text = String(data: d, encoding: .utf8) else { return }
        handleBleText(text)
    }
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        writeBusy = false; drainQueue()
    }

    private func sendAuth() {
        guard connected, !paired else { return }
        let key = token.isEmpty ? pairKey : token
        guard !key.isEmpty else { return }
        _ = sendCmd("auth \(key)")
        authTimer?.cancel()
        authTimer = later(1.6) { [weak self] in
            guard let s = self, s.connected, !s.paired else { return }
            if s.authRetries < 5 { s.authRetries += 1; s.sendAuth() } else { s.reconnect("auth_no_reply") }
        }
    }
    private func onAuthed() {
        paired = true; authRetries = 0; authTimer?.cancel(); connectTimer?.cancel()
        if carLock { passiveWasNear = false }
        filteredRssi = nil; nearCount = 0; nearConfirmCount = 0; weakCount = 0
        state = "authed"; startHeartbeat(); startRssi()
        if pendingOffLock && !carLock {
            pendingTimer?.cancel()
            pendingTimer = later(1.5) { [weak self] in guard let s = self, s.pendingOffLock, !s.carLock, s.active else { return }; s.sendPendingOffLock() }
        }
        if connectTrigger && !passiveUnlocked && carLock { triggerUnlock() }
    }

    private func sendCmd(_ cmd: String) -> Bool {
        guard connected, writeChar != nil else { return false }
        if cmd == "ping" && (writeBusy || !cmdQueue.isEmpty) { return true }
        if cmdQueue.count >= 12 { return false }
        cmdQueue.append(cmd); drainQueue(); return true
    }
    private func drainQueue() {
        guard !writeBusy, connected, let p = peripheral, let ch = writeChar, !cmdQueue.isEmpty else { return }
        let cmd = cmdQueue.removeFirst()
        let data = Data((cmd + "\n").utf8)
        let type: CBCharacteristicWriteType = ch.properties.contains(.write) ? .withResponse : .withoutResponse
        if type == .withResponse { writeBusy = true }
        p.writeValue(data, for: ch, type: type)
        if type == .withoutResponse { writeBusy = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.drainQueue() } }
        if cmd == "unlock" || cmd == "lock_after_stop" { lastActionTs = now() }
    }

    private func handleBleText(_ chunk: String) {
        rxBuf += chunk
        while let idx = rxBuf.firstIndex(of: "\n") {
            let line = String(rxBuf[..<idx]).trimmingCharacters(in: .whitespacesAndNewlines)
            rxBuf = String(rxBuf[rxBuf.index(after: idx)...])
            if line.isEmpty { continue }
            if line.hasPrefix("STATUS ") { applyStatus(line) }
            else if line.hasPrefix("OK:PAIRED ") { let t = String(line.dropFirst(10)).trimmingCharacters(in: .whitespaces); if !t.isEmpty { token = t }; onAuthed() }
            else if line.contains("OK:AUTH") { onAuthed() }
            else if line == "ERR:AUTH" { if !token.isEmpty { token = "" }; authRetries += 1; if authRetries <= 5 { sendAuth() } }
            else if line == "ERR:NOT_PAIRED" { paired = false; sendAuth() }
            else if line == "ERR:AUTH_LOCK" { authTimer?.cancel(); authTimer = later(61.0) { [weak self] in guard let s = self, s.connected, !s.paired else { return }; s.sendAuth() } }
        }
    }

    private func parseFlag(_ line: String, _ key: String) -> Bool? {
        guard let r = line.range(of: key + "=") else { return nil }
        let rest = line[r.upperBound...]
        return rest.first == "1"
    }

    private func applyStatus(_ line: String) {
        let wasRun = carRunning
        var newLock = carLock, newRun = carRunning
        if let v = parseFlag(line, "lock") { newLock = v; if newLock && now() < unlockCooldownUntil { newLock = carLock } }
        if let v = parseFlag(line, "run") { newRun = v }
        if let pend = parseFlag(line, "pend"), pend, pendingOffLock { pendingAcked = true; pendingTimer?.cancel(); pendingTimer = nil }
        if let pend = parseFlag(line, "pend"), !pend, !newLock, pendingOffLock, pendingAcked { pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel() }
        if newLock != carLock {
            carLock = newLock
            if newLock { pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel(); passiveUnlocked = false; passiveWasNear = false }
            else { passiveUnlocked = true; passiveWasNear = isNearNow(); leaveHoldUntil = now() + 25.0 }
        }
        carRunning = newRun
        if wasRun && !newRun && pendingOffLock && !pendingAcked && !carLock && active {
            pendingTimer?.cancel()
            pendingTimer = later(0.6) { [weak self] in guard let s = self, s.pendingOffLock, !s.pendingAcked, !s.carLock else { return }; s.sendPendingOffLock() }
        }
    }

    private func startHeartbeat() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 8.0) { [weak self] in
            guard let s = self, s.connected, s.paired, s.active else { return }
            _ = s.sendCmd("ping"); s.startHeartbeat()
        }
    }
    private func startRssi() {
        rssiTimer?.cancel()
        rssiTimer = later(1.0) { [weak self] in self?.pollRssi() }
    }
    private func pollRssi() {
        guard let p = peripheral, connected, paired, active else { return }
        p.readRSSI()
        rssiTimer = later(1.0) { [weak self] in self?.pollRssi() }
    }
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard error == nil, connected, paired else { return }
        handleRssi(RSSI.intValue)
    }

    private func handleRssi(_ raw: Int) {
        if raw >= 0 { return }
        lastRssi = raw; lastRssiTs = now()
        var f = raw
        if let old = filteredRssi {
            f = Int((Double(old) * 0.6 + Double(raw) * 0.4).rounded())
            let diff = raw - old
            if diff >= 4 || abs(diff) >= 8 { f = raw }
        }
        filteredRssi = f
        let nearNow = f >= threshold || raw >= threshold
        if nearNow {
            passiveWasNear = true; nearConfirmCount += 1
            if nearConfirmCount >= 3 && pendingOffLock {
                cancelPendingOffLock()
                if !carLock { passiveUnlocked = true; passiveWasNear = true; nearCount = 0 }
            }
        } else { nearConfirmCount = 0 }
        if !passiveUnlocked {
            if connectTrigger {
                if autoRetry && nearNow && isUnlockFailedCooldown() { triggerUnlock() }
            } else if nearNow { triggerUnlock() }
        }
        if passiveWasNear, now() >= leaveHoldUntil {
            let lockRssi = threshold - 8
            if f <= lockRssi {
                weakCount += 1
                if weakCount >= 4 {
                    if !carLock { armPendingOffLock() }
                    passiveUnlocked = false; passiveWasNear = false; nearCount = 0; weakCount = 0
                }
            } else { weakCount = 0 }
        } else if now() < leaveHoldUntil { weakCount = 0 }
    }
    private func isUnlockFailedCooldown() -> Bool { now() >= unlockCooldownUntil }

    private func triggerUnlock() {
        guard connected, paired, !passiveUnlocked else { return }
        if !carLock {
            if pendingOffLock && nearConfirmCount < 3 { return }
            if pendingOffLock { cancelPendingOffLock() }
            passiveUnlocked = true; passiveWasNear = isNearNow(); nearCount = 0; return
        }
        if now() < unlockCooldownUntil { return }
        if pendingOffLock { pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel() }
        let ok = sendCmd("unlock"); nearCount = 0
        if ok {
            passiveUnlocked = true; passiveWasNear = isNearNow(); carLock = false; weakCount = 0
            leaveHoldUntil = now() + 25.0; unlockCooldownUntil = now() + 1.5; lastActionTs = now()
        }
    }
}

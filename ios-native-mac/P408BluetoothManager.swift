import Foundation
import CoreBluetooth
import UIKit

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
    private var connectWork: DispatchWorkItem?, reconnectWork: DispatchWorkItem?
    private var startDelayMs = 0
    private var knownServiceUUIDs: [CBUUID] = []
    private let knownServiceKey = "p408.ble.knownServiceUUIDs"
    private(set) var state = "idle"
    private var lastNearLogged: Bool? = nil
    private func log(_ msg: String) { P408BgLog.add(msg) }
    private func stateName(_ st: CBManagerState) -> String { switch st { case .poweredOn: return "poweredOn"; case .poweredOff: return "poweredOff"; case .unauthorized: return "unauthorized"; case .unsupported: return "unsupported"; case .resetting: return "resetting"; case .unknown: return "unknown"; @unknown default: return "other" } }

    private override init() {
        super.init()
        if let arr = UserDefaults.standard.array(forKey: knownServiceKey) as? [String] {
            knownServiceUUIDs = arr.compactMap { CBUUID(string: $0) }
        }
        // bluetooth-central 后台模式 + restore identifier：系统可保留连接/扫描并按需唤醒进程
        central = CBCentralManager(delegate: self, queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: "com.p408.remote.ble"])
    }

    func configure(mac: String, token: String, pairKey: String, threshold: Int, connectTrigger: Bool, autoRetry: Bool, carLock: Bool, carRunning: Bool, unlocked: Bool, wasNear: Bool, pendingOffLock: Bool, connectDelayMs: Int = 0) {
        self.targetMAC = mac.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.token = token; self.pairKey = pairKey
        self.threshold = threshold; self.connectTrigger = connectTrigger; self.autoRetry = autoRetry
        self.carLock = carLock; self.carRunning = carRunning; self.passiveUnlocked = unlocked
        self.passiveWasNear = wasNear; self.pendingOffLock = pendingOffLock
        self.startDelayMs = max(0, connectDelayMs)
        log("configure mac=\(self.targetMAC.isEmpty ? "-" : self.targetMAC) threshold=\(threshold) trigger=\(connectTrigger ? 1 : 0) autoRetry=\(autoRetry ? 1 : 0) lock=\(carLock ? 1 : 0) run=\(carRunning ? 1 : 0) unlock=\(unlocked ? 1 : 0) near=\(wasNear ? 1 : 0) pending=\(pendingOffLock ? 1 : 0) delay=\(startDelayMs)ms")
    }

    func start() {
        active = true; autoReconnect = true
        log("start active=1 central=\(stateName(central.state))")
        P408WidgetStore.setBgState(ready: false)
        guard central.state == .poweredOn else { state = "waiting_bt"; log("start waiting_bt"); return }
        connectWork?.cancel(); connectWork = nil
        let delay = Double(max(0, startDelayMs)) / 1000.0
        if delay > 0 {
            state = "waiting"
            connectWork = later(delay) { [weak self] in self?.beginConnect() }
        } else {
            beginConnect()
        }
    }

    func stop(cancelPending: Bool = false) {
        log("stop cancelPending=\(cancelPending ? 1 : 0)")
        active = false; autoReconnect = false
        connectWork?.cancel(); connectWork = nil
        reconnectWork?.cancel(); reconnectWork = nil
        cancelTimers(); central.stopScan()
        if let p = peripheral { central.cancelPeripheralConnection(p) }
        peripheral = nil; writeChar = nil; notifyChar = nil; connected = false; paired = false; state = "stopped"
        if cancelPending { pendingOffLock = false; pendingAcked = false }
        cmdQueue.removeAll(); rxBuf = ""; writeBusy = false
        P408WidgetStore.setBgState(ready: false, lockPending: false)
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
    func getPeripheralIdPublic() -> String {
        if let p = peripheral { return p.identifier.uuidString }
        return UUID(uuidString: targetMAC) != nil ? targetMAC : ""
    }
    func isActivePublic() -> Bool { active }
    func unlockPublic() -> Bool { triggerUnlock(); return connected && paired }
    func getState() -> String {
        let near = isNearNow() ? 1 : 0
        return "\(connected ? 1 : 0),\(paired ? 1 : 0),\(carLock ? 1 : 0),\(passiveUnlocked ? 1 : 0),\(near),\(lastRssi),\(Int(lastActionTs)),\(carRunning ? 1 : 0),\(pendingOffLock ? 1 : 0)"
    }

    func clearPendingPublic() {
        log("clearPending")
        pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel(); pendingTimer = nil
        P408WidgetStore.setBgState(ready: connected && paired, updateLock: true, carLock: carLock, carRunning: carRunning, lockPending: false)
        if connected && paired { _ = sendCmd("cancel_lock_after_stop") }
    }

    // MARK: - Connection lifecycle (background-reliable)

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        log("central state=\(stateName(central.state)) active=\(active ? 1 : 0)")
        if central.state == .poweredOn {
            if active && autoReconnect { beginConnect() }
        } else {
            connected = false; paired = false; writeChar = nil; notifyChar = nil
            if active { state = "waiting_bt" }
        }
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        let restored = (dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral])?.count ?? 0
        log("willRestoreState peripherals=\(restored)")
        if let list = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] {
            for p in list { p.delegate = self }
            if peripheral == nil, let p = list.first { peripheral = p }
        }
        if active && autoReconnect && central.state == .poweredOn { beginConnect() }
    }

    private func beginConnect() {
        guard active, autoReconnect, central.state == .poweredOn, !connected else { return }
        // 1) 已持有外设对象（断开重连/状态恢复）：直接发起连接请求，系统会在设备回到范围时自动连上（后台同样有效）
        if let p = peripheral {
            log("beginConnect path=existing uuid=\(p.identifier.uuidString.prefix(8))")
            connect(to: p)
            return
        }
        // 2) iOS 的 uni deviceId 是 CBPeripheral UUID，可直接向系统取回外设对象，无需后台扫描
        if let known = retrieveKnownPeripheral() {
            log("beginConnect path=retrieveKnown uuid=\(known.identifier.uuidString.prefix(8))")
            peripheral = known
            connect(to: known)
            return
        }
        // 3) 首次/无缓存 UUID 才扫描（前台用开放扫描；后台若有已知服务 UUID 则带过滤扫描）
        log("beginConnect path=scan")
        startScan()
    }

    private func retrieveKnownPeripheral() -> CBPeripheral? {
        guard let u = UUID(uuidString: targetMAC) else { return nil }
        return central.retrievePeripherals(withIdentifiers: [u]).first
    }

    private func startScan() {
        guard active, central.state == .poweredOn, !central.isScanning else { return }
        state = "scanning"
        let inBackground = UIApplication.shared.applicationState != .active
        log("scan start bg=\(inBackground ? 1 : 0) services=\(knownServiceUUIDs.count)")
        if inBackground && !knownServiceUUIDs.isEmpty {
            central.scanForPeripherals(withServices: knownServiceUUIDs, options: nil)
        } else {
            central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        }
    }

    private func connect(to p: CBPeripheral) {
        log("connect uuid=\(p.identifier.uuidString.prefix(8)) state=\(p.state.rawValue)")
        peripheral = p; p.delegate = self
        if p.state == .connected {
            if !connected { connected = true; handleConnected(p) }
            return
        }
        if p.state == .connecting { state = "connecting"; return }
        state = "connecting"
        central.connect(p, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let nm = ((advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? "").uppercased()
        let adv = (advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data)?.map { String(format: "%02X", $0) }.joined() ?? ""
        let targetHex = targetMAC.replacingOccurrences(of: ":", with: "")
        guard nm.contains("P408") || nm.contains("AIR5101") || (targetHex.count >= 8 && adv.contains(targetHex)) else { return }
        log("discovered name=\(nm.isEmpty ? "-" : nm) rssi=\(RSSI.intValue)")
        central.stopScan()
        self.peripheral = peripheral
        connect(to: peripheral)
    }

    private func handleConnected(_ p: CBPeripheral) {
        connected = true; paired = false; state = "discovering"
        log("connected uuid=\(p.identifier.uuidString.prefix(8)) discovering services")
        writeChar = nil; notifyChar = nil; rxBuf = ""; writeBusy = false; cmdQueue.removeAll()
        P408WidgetStore.setBgState(ready: false)
        p.delegate = self
        connectTimer?.cancel()
        connectTimer = later(9.0) { [weak self] in
            guard let s = self, s.connected, !s.paired else { return }
            s.reconnect("auth_timeout")
        }
        p.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        log("didConnect uuid=\(peripheral.identifier.uuidString.prefix(8))")
        self.peripheral = peripheral
        handleConnected(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        log("didFailToConnect err=\(error?.localizedDescription ?? "-")")
        connected = false; paired = false; state = "disconnected"
        scheduleReconnect()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        let wasNear = passiveWasNear && !carLock
        let hold = now() < leaveHoldUntil
        log("didDisconnect wasNear=\(wasNear ? 1 : 0) hold=\(hold ? 1 : 0) autoReconnect=\(autoReconnect ? 1 : 0) err=\(error?.localizedDescription ?? "-")")
        connectTimer?.cancel(); connectTimer = nil
        connected = false; paired = false
        // 保留 peripheral 引用，供后台直接重新 connect（不依赖会失效的开放扫描）
        self.peripheral = p; p.delegate = self
        writeChar = nil; notifyChar = nil
        P408WidgetStore.setBgState(ready: false)
        filteredRssi = nil; nearCount = 0; weakCount = 0; rxBuf = ""; writeBusy = false; cmdQueue.removeAll()
        state = "disconnected"
        if wasNear {
            passiveWasNear = true
            let delay = hold ? max(4.0, leaveHoldUntil - now() + 4.0) : 4.0
            scheduleLeaveLock(delay: delay)
        }
        if autoReconnect && active { scheduleReconnect() }
    }

    private func scheduleReconnect() {
        guard autoReconnect, active else { return }
        reconnectWork?.cancel()
        reconnectWork = later(1.5) { [weak self] in
            guard let s = self, s.active, s.autoReconnect, !s.connected else { return }
            if s.central.state == .poweredOn { s.beginConnect() }
        }
    }

    private func reconnect(_ reason: String) {
        log("reconnect reason=\(reason)")
        let p = peripheral
        connected = false; paired = false; writeChar = nil; notifyChar = nil
        cmdQueue.removeAll(); rxBuf = ""; writeBusy = false
        state = "reconnecting"
        if let p = p { central.cancelPeripheralConnection(p) }
        scheduleReconnect()
    }

    private func scheduleLeaveLock(delay: Double) {
        leaveTimer?.cancel()
        leaveTimer = later(delay) { [weak self] in
            guard let s = self, s.active, !s.connected, !s.carLock, !s.pendingOffLock else { return }
            s.armPendingOffLock()
        }
    }

    private func armPendingOffLock() {
        log("armPendingOffLock")
        pendingOffLock = true; pendingAttempt = 0; pendingAcked = false
        P408WidgetStore.setBgState(ready: connected && paired, updateLock: true, carLock: carLock, carRunning: carRunning, lockPending: true)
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
        log("cancelPendingOffLock")
        pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel(); pendingTimer = nil
        P408WidgetStore.setBgState(ready: connected && paired, updateLock: true, carLock: carLock, carRunning: carRunning, lockPending: false)
        _ = sendCmd("cancel_lock_after_stop")
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        log("didDiscoverServices count=\(peripheral.services?.count ?? 0) err=\(error?.localizedDescription ?? "-")")
        guard error == nil, let ss = peripheral.services, !ss.isEmpty else { reconnect("svc"); return }
        let ids = ss.map { $0.uuid.uuidString }
        knownServiceUUIDs = ss.map { $0.uuid }
        UserDefaults.standard.set(ids, forKey: knownServiceKey)
        for s in ss { peripheral.discoverCharacteristics(nil, for: s) }
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let cs = service.characteristics else { return }
        for c in cs {
            if c.properties.contains(.write) || c.properties.contains(.writeWithoutResponse) { writeChar = c }
            if c.properties.contains(.notify) || c.properties.contains(.indicate) { notifyChar = c }
        }
        if let n = notifyChar { peripheral.setNotifyValue(true, for: n) }
        if writeChar != nil && notifyChar != nil && !paired {
            log("chars ready write=\(writeChar?.uuid.uuidString.prefix(8) ?? "-") notify=\(notifyChar?.uuid.uuidString.prefix(8) ?? "-")")
            state = "ready"; sendAuth()
        }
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
        guard !key.isEmpty else { state = "no_key"; log("auth no_key"); return }
        log("auth send kind=\(token.isEmpty ? "pairKey" : "token") len=\(key.count) retry=\(authRetries)")
        _ = sendCmd("auth \(key)")
        authTimer?.cancel()
        authTimer = later(1.6) { [weak self] in
            guard let s = self, s.connected, !s.paired else { return }
            if s.authRetries < 5 { s.authRetries += 1; s.sendAuth() } else { s.reconnect("auth_no_reply") }
        }
    }
    private func onAuthed() {
        log("authed")
        paired = true; authRetries = 0; authTimer?.cancel(); connectTimer?.cancel(); reconnectWork?.cancel()
        P408WidgetStore.setBgState(ready: true, updateLock: true, carLock: carLock, carRunning: carRunning, lockPending: pendingOffLock)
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
        let cmdForLog = cmd.hasPrefix("auth ") ? "auth ****" : cmd
        log("send \(cmdForLog)")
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
            log("recv \(String(line.prefix(140)))")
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
            log("lockChange \(carLock ? 1 : 0)->\(newLock ? 1 : 0)")
            carLock = newLock
            if newLock { pendingOffLock = false; pendingAcked = false; pendingAttempt = 0; pendingTimer?.cancel(); passiveUnlocked = false; passiveWasNear = false }
            else { passiveUnlocked = true; passiveWasNear = isNearNow(); leaveHoldUntil = now() + 25.0 }
        }
        carRunning = newRun
        P408WidgetStore.setBgState(ready: connected && paired, updateLock: true, carLock: carLock, carRunning: carRunning, lockPending: pendingOffLock)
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
        if lastNearLogged != nearNow {
            log("rssi near=\(nearNow ? 1 : 0) raw=\(raw) f=\(f) threshold=\(threshold)")
            lastNearLogged = nearNow
        }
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
        log("triggerUnlock lock=\(carLock ? 1 : 0) pending=\(pendingOffLock ? 1 : 0)")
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
            P408WidgetStore.setBgState(ready: connected && paired, updateLock: true, carLock: false, carRunning: carRunning, lockPending: false)
        }
    }
}

import Foundation

@objc(P408Bridge)
public final class P408Bridge: NSObject {
    @objc public static func startWithConfig(_ json: String) -> String {
        let d = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
        let m = P408BluetoothManager.shared
        m.configure(mac: d["mac"] as? String ?? "", token: d["token"] as? String ?? "", pairKey: d["pairKey"] as? String ?? "", threshold: d["threshold"] as? Int ?? -75, connectTrigger: d["connectTrigger"] as? Bool ?? false, autoRetry: d["autoRetry"] as? Bool ?? true, carLock: d["carLock"] as? Bool ?? true, carRunning: d["carRunning"] as? Bool ?? false, unlocked: d["unlocked"] as? Bool ?? false, wasNear: d["wasNear"] as? Bool ?? false, pendingOffLock: d["pendingOffLock"] as? Bool ?? false)
        m.start()
        return m.getState()
    }
    @objc public static func stopNative() { P408BluetoothManager.shared.stop() }
    @objc public static func stopWithCancel(_ cancel: Bool) { P408BluetoothManager.shared.stop(cancelPending: cancel) }
    @objc public static func state() -> String { P408BluetoothManager.shared.getState() }
    @objc public static func isActive() -> String { P408BluetoothManager.shared.isActivePublic() ? "1" : "0" }
    @objc public static func getToken() -> String { P408BluetoothManager.shared.getTokenPublic() }
    @objc public static func setToken(_ t: String) { P408BluetoothManager.shared.setTokenPublic(t) }
    @objc public static func send(_ cmd: String) -> Bool { P408BluetoothManager.shared.sendPublic(cmd) }
    @objc public static func unlock() -> Bool { P408BluetoothManager.shared.unlockPublic() }
    @objc public static func lock() -> Bool { P408BluetoothManager.shared.sendPublic("lock") }
    @objc public static func lockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("lock_after_stop") }
    @objc public static func cancelLockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("cancel_lock_after_stop") }
}

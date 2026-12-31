import Foundation

@objc(P408Bridge)
public final class P408Bridge: NSObject {
    @objc public static func start(_ mac: String, _ token: String, _ pairKey: String, _ threshold: Int, _ connectTrigger: Bool, _ autoRetry: Bool, _ locked: Bool, _ running: Bool, _ unlocked: Bool, _ wasNear: Bool, _ pending: Bool) -> String {
        P408BluetoothManager.shared.configure(mac: mac, token: token, pairKey: pairKey, threshold: threshold, connectTrigger: connectTrigger, autoRetry: autoRetry, carLock: locked, carRunning: running, unlocked: unlocked, wasNear: wasNear, pendingOffLock: pending)
        P408BluetoothManager.shared.start()
        return P408BluetoothManager.shared.getState()
    }
    @objc public static func stop() { P408BluetoothManager.shared.stop() }
    @objc public static func stopAndCancelPending() { P408BluetoothManager.shared.stop(cancelPending: true) }
    @objc public static func configure(_ mac: String, _ token: String, _ pairKey: String, _ threshold: Int, _ connectTrigger: Bool, _ autoRetry: Bool, _ locked: Bool, _ running: Bool, _ unlocked: Bool, _ wasNear: Bool, _ pending: Bool) -> String {
        P408BluetoothManager.shared.configure(mac: mac, token: token, pairKey: pairKey, threshold: threshold, connectTrigger: connectTrigger, autoRetry: autoRetry, carLock: locked, carRunning: running, unlocked: unlocked, wasNear: wasNear, pendingOffLock: pending)
        return P408BluetoothManager.shared.getState()
    }
    @objc public static func startNative() -> String { P408BluetoothManager.shared.start(); return P408BluetoothManager.shared.getState() }
    @objc public static func state() -> String { P408BluetoothManager.shared.getState() }
    @objc public static func send(_ cmd: String) -> Bool { P408BluetoothManager.shared.sendPublic(cmd) }
    @objc public static func unlock() -> Bool { P408BluetoothManager.shared.unlockPublic() }
    @objc public static func lock() -> Bool { P408BluetoothManager.shared.sendPublic("lock") }
    @objc public static func lockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("lock_after_stop") }
    @objc public static func cancelLockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("cancel_lock_after_stop") }
}

import Foundation
import UIKit

enum P408BgLog {
    private static let legacyKey = "p408.bg.log"
    private static let queue = DispatchQueue(label: "com.p408.bglog")
    private static let maxBytes = 240_000
    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MM-dd HH:mm:ss.SSS"
        return f
    }()
    private static var fileURL: URL {
        return URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Documents/p408_bg.log")
    }

    static func add(_ message: String) {
        let msg = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !msg.isEmpty else { return }
        queue.sync {
            let line = "[\(fmt.string(from: Date()))] \(msg)\n"
            let url = fileURL
            var cur = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            cur += line
            if cur.utf8.count > maxBytes {
                let data = Data(cur.utf8)
                let tail = data.suffix(maxBytes)
                if let text = String(data: tail, encoding: .utf8) {
                    if let nl = text.firstIndex(of: "\n") {
                        cur = String(text[text.index(after: nl)...])
                    } else {
                        cur = text
                    }
                } else {
                    cur = String(decoding: tail, as: UTF8.self)
                }
            }
            do {
                try cur.data(using: .utf8)?.write(to: url, options: .atomic)
                NSLog("[P408BG] wrote %d bytes to %@", msg.count, url.path)
            } catch {
                NSLog("[P408BG] write error %@ for %@", "\(error)", url.path)
            }
        }
    }

    static func get() -> String {
        queue.sync {
            let fromFile = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
            if !fromFile.isEmpty { return fromFile }
            return UserDefaults.standard.string(forKey: legacyKey) ?? ""
        }
    }

    static func clear() {
        queue.sync {
            try? FileManager.default.removeItem(at: fileURL)
            UserDefaults.standard.removeObject(forKey: legacyKey)
            UserDefaults.standard.synchronize()
        }
    }
}

@objc(P408Bridge)
public final class P408Bridge: NSObject {
    @objc public static func startWithConfig(_ json: String) -> String {
        let marker = NSHomeDirectory() + "/Documents/p408_start.txt"
        try? "called \(Date())\n".data(using: .utf8)?.write(to: URL(fileURLWithPath: marker), options: .atomic)
        let d = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
        let m = P408BluetoothManager.shared
        m.configure(mac: d["mac"] as? String ?? "", token: d["token"] as? String ?? "", pairKey: d["pairKey"] as? String ?? "", threshold: d["threshold"] as? Int ?? -75, connectTrigger: d["connectTrigger"] as? Bool ?? false, autoRetry: d["autoRetry"] as? Bool ?? true, carLock: d["carLock"] as? Bool ?? true, carRunning: d["carRunning"] as? Bool ?? false, unlocked: d["unlocked"] as? Bool ?? false, wasNear: d["wasNear"] as? Bool ?? false, pendingOffLock: d["pendingOffLock"] as? Bool ?? false, connectDelayMs: d["connectDelayMs"] as? Int ?? 0)
        let host = d["cloudHost"] as? String ?? ""
        let dev = d["cloudDev"] as? String ?? ""
        let user = d["cloudUser"] as? String ?? ""
        let pass = d["cloudPass"] as? String ?? ""
        if !host.isEmpty && !dev.isEmpty && !user.isEmpty && !pass.isEmpty {
            P408WidgetStore.saveMqttConfig(host: host, port: d["cloudPort"] as? Int ?? 8084, dev: dev, user: user, pass: pass, owner: d["cloudOwner"] as? String ?? "", isShare: d["cloudShare"] as? Bool ?? false)
        }
        m.start()
        return m.getState()
    }
    @objc public static func stopNative() { P408BluetoothManager.shared.stop() }
    @objc public static func stopWithCancel(_ cancel: Bool) { P408BluetoothManager.shared.stop(cancelPending: cancel) }
    @objc public static func state() -> String { P408BluetoothManager.shared.getState() }
    @objc public static func isActive() -> String { P408BluetoothManager.shared.isActivePublic() ? "1" : "0" }
    @objc public static func getToken() -> String { P408BluetoothManager.shared.getTokenPublic() }
    @objc public static func getPeripheralId() -> String { P408BluetoothManager.shared.getPeripheralIdPublic() }
    @objc public static func clearPendingOffLock() { P408BluetoothManager.shared.clearPendingPublic() }
    @objc public static func setToken(_ t: String) { P408BluetoothManager.shared.setTokenPublic(t) }
    @objc public static func send(_ cmd: String) -> Bool { P408BluetoothManager.shared.sendPublic(cmd) }
    @objc public static func unlock() -> Bool { P408BluetoothManager.shared.unlockPublic() }
    @objc public static func lock() -> Bool { P408BluetoothManager.shared.sendPublic("lock") }
    @objc public static func lockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("lock_after_stop") }
    @objc public static func cancelLockAfterStop() -> Bool { P408BluetoothManager.shared.sendPublic("cancel_lock_after_stop") }

    // MARK: - Background passive log (JS <-> native)
    @objc public static func appendBgLog(_ message: String) {
        P408BgLog.add(message)
    }
    @objc public static func getBgLog() -> String {
        P408BgLog.get()
    }
    @objc public static func clearBgLog() {
        P408BgLog.clear()
    }

    // MARK: - Widget bridge (JS -> native shared App Group state)
    @objc public static func updateWidgetState(_ json: String) {
        guard let arr = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [Any], arr.count >= 11 else { return }
        let brand = (arr[0] as? String) ?? "标致 408"
        let bound = (arr[1] as? NSNumber)?.boolValue ?? false
        let claim = (arr[2] as? NSNumber)?.boolValue ?? false
        let channel = (arr[3] as? NSNumber)?.intValue ?? 0
        let carLock = (arr[4] as? NSNumber)?.intValue ?? -1
        let doorOpen = (arr[5] as? NSNumber)?.intValue ?? -1
        let running = (arr[6] as? NSNumber)?.boolValue ?? false
        let starting = (arr[7] as? NSNumber)?.boolValue ?? false
        let voltageText = (arr[8] as? String) ?? "--"
        let voltagePct = (arr[9] as? NSNumber)?.intValue ?? 0
        let signalBars = (arr[10] as? NSNumber)?.intValue ?? 0
        P408WidgetStore.saveState(brand: brand, bound: bound, claimPending: claim, channel: channel, carLock: carLock, doorOpen: doorOpen, carRunning: running, engineStarting: starting, voltageText: voltageText, voltagePct: voltagePct, signalBars: signalBars)
    }

    @objc public static func requestWidgetReload() {
        P408WidgetStore.reloadWidgets()
    }

    @objc public static func updateWidgetCarImage(_ path: String) {
        var p = path.trimmingCharacters(in: .whitespacesAndNewlines)
        if p.hasPrefix("file://") {
            if let u = URL(string: p) { p = u.path } else { p = String(p.dropFirst(7)) }
        }
        if p.hasPrefix("_doc/") {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            p = docs.appendingPathComponent(String(p.dropFirst(5))).path
        } else if p.hasPrefix("_www/") {
            if let r = Bundle.main.resourceURL {
                p = r.appendingPathComponent(String(p.dropFirst(5))).path
            }
        }
        P408WidgetStore.saveCarImage(path: p)
    }

    @objc public static func updateWidgetMqttConfig(_ json: String) {
        guard let arr = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [Any], arr.count >= 7 else { return }
        let host = (arr[0] as? String) ?? ""
        let port = (arr[1] as? NSNumber)?.intValue ?? 8084
        let dev = (arr[2] as? String) ?? ""
        let user = (arr[3] as? String) ?? ""
        let pass = (arr[4] as? String) ?? ""
        let owner = (arr[5] as? String) ?? ""
        let share = (arr[6] as? NSNumber)?.boolValue ?? false
        P408WidgetStore.saveMqttConfig(host: host, port: port, dev: dev, user: user, pass: pass, owner: owner, isShare: share)
    }

    private static func sendBleFromAnyThread(_ cmd: String) -> Bool {
        if Thread.isMainThread {
            return P408BluetoothManager.shared.sendPublic(cmd)
        }
        var ok = false
        DispatchQueue.main.sync { ok = P408BluetoothManager.shared.sendPublic(cmd) }
        return ok
    }

    // Handles zzz408://widget?cmd=... for iOS < 17 (and taps on the widget body).
    @objc public static func handleWidgetUrl(_ raw: String) {
        guard let url = URL(string: raw), let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        let cmd = comps.queryItems?.first(where: { $0.name == "cmd" })?.value ?? ""
        if cmd.isEmpty { return }
        Task { @MainActor in
            let ok = await P408WidgetCommandRunner.run(cmd: cmd, bleSender: { c in
                P408Bridge.sendBleFromAnyThread(c)
            })
            _ = ok
        }
    }
}

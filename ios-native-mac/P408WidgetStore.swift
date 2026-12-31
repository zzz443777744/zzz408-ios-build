import Foundation
import WidgetKit

// Sideloading tools (e.g. Impactor) register a Team-ID-suffixed App Group for free accounts,
// so resolve the actually granted group from the embedded provisioning profile at runtime.
let P408WidgetGroupID: String = {
    let base = "group.com.p408.remote"
    let fm = FileManager.default
    if fm.containerURL(forSecurityApplicationGroupIdentifier: base) != nil { return base }
    if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String],
       let g = groups.first(where: { $0.hasPrefix(base) }) { return g }
    if let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
       let data = try? Data(contentsOf: url) {
        let text = String(decoding: data, as: UTF8.self)
        if let k = text.range(of: "TeamIdentifier</key>") {
            let tail = text[k.upperBound...]
            if let s = tail.range(of: "<string>"), let e = tail[s.upperBound...].range(of: "</string>") {
                let team = String(tail[s.upperBound..<e.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if team.count == 10 {
                    let candidate = base + "." + team
                    if fm.containerURL(forSecurityApplicationGroupIdentifier: candidate) != nil { return candidate }
                }
            }
        }
    }
    return base
}()

enum P408WidgetStore {
    static var defaults: UserDefaults? { UserDefaults(suiteName: P408WidgetGroupID) }

    static func groupContainerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: P408WidgetGroupID)
    }

    static func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func saveState(brand: String, bound: Bool, claimPending: Bool, channel: Int, carLock: Int, doorOpen: Int, carRunning: Bool, engineStarting: Bool, voltageText: String, voltagePct: Int, signalBars: Int) {
        guard let d = defaults else { return }
        d.set(brand, forKey: "brand")
        d.set(bound, forKey: "bound")
        d.set(claimPending, forKey: "claim")
        d.set(max(0, min(2, channel)), forKey: "channel")
        d.set(max(-1, min(1, carLock)), forKey: "carLock")
        d.set(max(-1, min(1, doorOpen)), forKey: "doorOpen")
        d.set(carRunning, forKey: "carRunning")
        d.set(engineStarting, forKey: "engineStarting")
        d.set(voltageText, forKey: "voltageText")
        d.set(max(0, min(100, voltagePct)), forKey: "voltagePct")
        d.set(max(0, min(5, signalBars)), forKey: "signalBars")
        reloadWidgets()
    }

    static func saveMqttConfig(host: String, port: Int, dev: String, user: String, pass: String, owner: String, isShare: Bool) {
        guard let d = defaults else { return }
        d.set(host, forKey: "wHost")
        d.set(port, forKey: "wPort")
        d.set(dev, forKey: "wDev")
        d.set(user, forKey: "wUser")
        d.set(pass, forKey: "wPass")
        d.set(owner, forKey: "wOwner")
        d.set(isShare, forKey: "wShare")
        d.synchronize()
    }

    static func saveCarImage(path: String) {
        guard let d = defaults else { return }
        if path.isEmpty {
            d.set("", forKey: "carImage")
            reloadWidgets()
            return
        }
        guard let container = groupContainerURL() else {
            d.set("", forKey: "carImage")
            reloadWidgets()
            return
        }
        let dest = container.appendingPathComponent("widget_car.png")
        do {
            let data = try Data(contentsOf: URL(fileURLWithPath: path))
            try data.write(to: dest, options: .atomic)
            d.set("group:widget_car.png", forKey: "carImage")
        } catch {
            // keep previous image if decoding/copying fails
        }
        reloadWidgets()
    }

    static func carImageURL() -> URL? {
        let raw = defaults?.string(forKey: "carImage") ?? ""
        if raw == "group:widget_car.png" {
            return groupContainerURL()?.appendingPathComponent("widget_car.png")
        }
        if raw.hasPrefix("file://"), let u = URL(string: raw) { return u }
        if !raw.isEmpty { return URL(fileURLWithPath: raw) }
        return nil
    }

    static func setBgState(ready: Bool, updateLock: Bool = false, carLock: Bool? = nil, carRunning: Bool? = nil, lockPending: Bool? = nil) {
        guard let d = defaults else { return }
        var changed = false
        if d.bool(forKey: "bgBleReady") != ready { d.set(ready, forKey: "bgBleReady"); changed = true }
        if updateLock, let lock = carLock {
            let lv = lock ? 1 : 0
            if d.integer(forKey: "carLock") != lv { d.set(lv, forKey: "carLock"); changed = true }
        }
        if updateLock, let run = carRunning {
            if d.bool(forKey: "carRunning") != run { d.set(run, forKey: "carRunning"); changed = true }
            if run && d.bool(forKey: "engineStarting") { d.set(false, forKey: "engineStarting"); changed = true }
        }
        if let p = lockPending {
            if d.bool(forKey: "lockPending") != p { d.set(p, forKey: "lockPending"); changed = true }
        }
        if changed { reloadWidgets() }
    }

    static func markBusy(cmd: String) {
        guard let d = defaults else { return }
        let now = Int(Date().timeIntervalSince1970 * 1000)
        d.set(cmd, forKey: "busyCmd")
        d.set(String(now + 12000), forKey: "busyUntil")
        d.set(cmd, forKey: "clickedCmd")
        d.set(String(now + 3000), forKey: "clickedUntil")
        if cmd == "engine_start" {
            d.set(true, forKey: "engineStarting")
        } else if cmd == "engine_stop" {
            d.set(false, forKey: "engineStarting")
        }
        d.set(false, forKey: "lockPending")
        reloadWidgets()
    }

    static func clearBusy(cmd: String) {
        guard let d = defaults else { return }
        if d.string(forKey: "busyCmd") == cmd {
            d.set("", forKey: "busyCmd")
            d.set("0", forKey: "busyUntil")
            reloadWidgets()
        }
    }

    static func clearClick(cmd: String) {
        guard let d = defaults else { return }
        if d.string(forKey: "clickedCmd") == cmd {
            d.set("", forKey: "clickedCmd")
            d.set("0", forKey: "clickedUntil")
            reloadWidgets()
        }
    }

    static func applyCloudStatus(_ json: String, online: Bool? = nil) {
        guard let d = defaults else { return }
        var changed = false
        if let online = online {
            let ch = online ? 1 : 0
            if d.integer(forKey: "channel") != ch { d.set(ch, forKey: "channel"); changed = true }
        }
        if let obj = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] {
            if let v = obj["car_running"] as? Bool, d.bool(forKey: "carRunning") != v {
                d.set(v, forKey: "carRunning"); changed = true
                if v && d.bool(forKey: "engineStarting") { d.set(false, forKey: "engineStarting"); changed = true }
            }
            if let v = obj["car_lock"] as? Bool {
                let n = v ? 1 : 0
                if d.integer(forKey: "carLock") != n { d.set(n, forKey: "carLock"); changed = true }
            }
            if let v = obj["door_open"] as? Bool {
                let n = v ? 1 : 0
                if d.integer(forKey: "doorOpen") != n { d.set(n, forKey: "doorOpen"); changed = true }
            }
        }
        if changed { reloadWidgets() }
    }

    static func targetReached(cmd: String) -> Bool {
        guard let d = defaults else { return true }
        switch cmd {
        case "engine_start": return d.bool(forKey: "carRunning")
        case "engine_stop": return !d.bool(forKey: "carRunning")
        case "lock": return d.integer(forKey: "carLock") == 1
        case "unlock": return d.integer(forKey: "carLock") == 0
        default: return true
        }
    }
}

enum P408WidgetCommandRunner {
    static func label(for cmd: String) -> String {
        switch cmd {
        case "lock": return "锁车"
        case "unlock": return "解锁"
        case "trunk": return "后备箱"
        case "engine_start": return "启动"
        case "engine_stop": return "熄火"
        default: return ""
        }
    }

    static func run(cmd: String, bleSender: ((String) -> Bool)? = nil) async -> Bool {
        if label(for: cmd).isEmpty { return false }
        let bleCmd: String
        if cmd == "engine_start" { bleCmd = "start" }
        else if cmd == "engine_stop" { bleCmd = "stop" }
        else { bleCmd = cmd }
        if let bleSender = bleSender, bleSender(bleCmd) {
            P408WidgetStore.markBusy(cmd: cmd)
            try? await Task.sleep(nanoseconds: 200_000_000)
            P408WidgetStore.clearBusy(cmd: cmd)
            P408WidgetStore.clearClick(cmd: cmd)
            return true
        }
        P408WidgetStore.markBusy(cmd: cmd)
        do {
            try await P408WidgetMqtt.publish(cmd: cmd)
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            let isEngine = cmd == "engine_start" || cmd == "engine_stop"
            let attempts = isEngine ? 3 : 2
            for i in 0..<attempts {
                _ = try? await P408WidgetMqtt.fetchStatus()
                if P408WidgetStore.targetReached(cmd: cmd) { break }
                if i + 1 < attempts {
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                }
            }
            P408WidgetStore.clearBusy(cmd: cmd)
            // Keep the green click highlight for at least 3 seconds like Android.
            try? await Task.sleep(nanoseconds: 300_000_000)
            P408WidgetStore.clearClick(cmd: cmd)
            return true
        } catch {
            P408WidgetStore.clearBusy(cmd: cmd)
            P408WidgetStore.clearClick(cmd: cmd)
            return false
        }
    }
}

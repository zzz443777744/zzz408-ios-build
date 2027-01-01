import Foundation

enum P408WidgetMqttError: Error {
    case config, timeout, connect(String), auth(UInt8), closed
}

struct P408WidgetMqttConfig {
    let host: String
    let port: Int
    let dev: String
    let user: String
    let pass: String
    let owner: String
    let isShare: Bool

    static func load() -> P408WidgetMqttConfig? {
        guard let d = P408WidgetStore.defaults else { return nil }
        let host = d.string(forKey: "wHost") ?? ""
        let dev = d.string(forKey: "wDev") ?? ""
        let user = d.string(forKey: "wUser") ?? ""
        let pass = d.string(forKey: "wPass") ?? ""
        if host.isEmpty || dev.isEmpty || user.isEmpty || pass.isEmpty { return nil }
        let port = d.integer(forKey: "wPort")
        return P408WidgetMqttConfig(host: host, port: port > 0 ? port : 8084, dev: dev, user: user, pass: pass, owner: d.string(forKey: "wOwner") ?? "", isShare: d.bool(forKey: "wShare"))
    }
}

enum P408WidgetMqtt {
    static func publish(cmd: String) async throws {
        guard let cfg = P408WidgetMqttConfig.load() else { throw P408WidgetMqttError.config }
        let conn = try P408MqttConnection(cfg: cfg)
        defer { conn.close() }
        try await conn.connect()
        try await conn.publishCommand(cmd)
    }

    @discardableResult
    static func fetchStatus() async throws -> Bool {
        guard let cfg = P408WidgetMqttConfig.load() else { throw P408WidgetMqttError.config }
        let conn = try P408MqttConnection(cfg: cfg)
        defer { conn.close() }
        try await conn.connect()
        return try await conn.subscribeAndReadStatus()
    }
}

private func p408MqttVarint(_ value: Int) -> Data {
    var v = max(0, value)
    var out = Data()
    repeat {
        var b = UInt8(v % 128)
        v /= 128
        if v > 0 { b |= 0x80 }
        out.append(b)
    } while v > 0
    return out
}

private func p408MqttString(_ s: String) -> Data {
    let b = Data(s.utf8)
    let n = min(b.count, 65535)
    var out = Data([UInt8((n >> 8) & 255), UInt8(n & 255)])
    out.append(b.prefix(n))
    return out
}

private func p408MqttPacket(_ first: UInt8, _ body: Data) -> Data {
    var out = Data([first])
    out.append(p408MqttVarint(body.count))
    out.append(body)
    return out
}

private func p408WithTimeout<T>(_ seconds: Double, _ operation: @escaping () async throws -> T) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(max(0.05, seconds) * 1_000_000_000))
            throw P408WidgetMqttError.timeout
        }
        defer { group.cancelAll() }
        guard let first = try await group.next() else { throw P408WidgetMqttError.timeout }
        return first
    }
}

final class P408MqttConnection {
    private let cfg: P408WidgetMqttConfig
    private let session: URLSession
    private let task: URLSessionWebSocketTask
    private var rx: [UInt8] = []
    private var packetId: UInt16 = 1

    init(cfg: P408WidgetMqttConfig) throws {
        guard let url = URL(string: "wss://\(cfg.host):\(cfg.port)/mqtt") else {
            throw P408WidgetMqttError.config
        }
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 10
        c.timeoutIntervalForResource = 22
        c.waitsForConnectivity = false
        let session = URLSession(configuration: c)
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        req.setValue("mqtt", forHTTPHeaderField: "Sec-WebSocket-Protocol")
        let task = session.webSocketTask(with: req)
        self.cfg = cfg
        self.session = session
        self.task = task
    }

    func close() {
        task.cancel(with: .normalClosure, reason: nil)
        session.invalidateAndCancel()
    }

    private func nextPacketId() -> UInt16 {
        packetId = packetId == 65535 ? 1 : packetId + 1
        return packetId
    }

    private func sendRaw(_ data: Data) async throws {
        try await p408WithTimeout(8.0) { [task] in
            try await task.send(.data(data))
        }
    }

    private func readMessage() async throws -> URLSessionWebSocketTask.Message {
        try await p408WithTimeout(8.0) { [task] in
            try await task.receive()
        }
    }

    private func popPacket() -> (UInt8, UInt8, Data)? {
        guard rx.count >= 2 else { return nil }
        var idx = 1
        var rem = 0
        var mult = 1
        var complete = false
        while idx < rx.count && idx <= 4 {
            let b = rx[idx]
            idx += 1
            rem += Int(b & 127) * mult
            if (b & 128) == 0 { complete = true; break }
            mult *= 128
        }
        if !complete { return nil }
        // Protect against malformed/oversized remaining length before waiting for more bytes.
        if rem > 1_048_576 { rx.removeAll(keepingCapacity: true); return nil }
        let total = idx + rem
        if rx.count < total { return nil }
        let first = rx[0]
        let body = Data(rx[idx..<total])
        rx.removeFirst(total)
        return (first >> 4, first & 15, body)
    }

    private func readPacket(timeout: Double) async throws -> (UInt8, UInt8, Data) {
        let deadline = Date().addingTimeInterval(timeout)
        while true {
            if let pkt = popPacket() { return pkt }
            let remain = deadline.timeIntervalSinceNow
            if remain <= 0 { throw P408WidgetMqttError.timeout }
            let msg = try await p408WithTimeout(remain) { [self] in try await self.readMessage() }
            switch msg {
            case .data(let d): rx.append(contentsOf: d)
            case .string(let s): rx.append(contentsOf: Array(s.utf8))
            @unknown default: break
            }
        }
    }

    func connect() async throws {
        task.resume()
        let cid = "app_\(cfg.dev)_\(cfg.isShare ? "s" : "m")_w\(Int.random(in: 100000..<999999))"
        var body = Data([0x00, 0x04, 0x4d, 0x51, 0x54, 0x54, 0x04, 0xc2, 0x00, 0x3c])
        body.append(p408MqttString(cid))
        body.append(p408MqttString(cfg.user))
        body.append(p408MqttString(cfg.pass))
        try await sendRaw(p408MqttPacket(0x10, body))
        let deadline = Date().addingTimeInterval(9.0)
        while true {
            let remain = deadline.timeIntervalSinceNow
            if remain <= 0 { throw P408WidgetMqttError.timeout }
            let (type, _, pkt) = try await readPacket(timeout: remain)
            if type == 2 {
                let rc: UInt8 = pkt.count > 1 ? pkt[1] : 255
                if rc == 0 { return }
                throw P408WidgetMqttError.auth(rc)
            }
        }
    }

    func publishCommand(_ cmd: String) async throws {
        let pid = nextPacketId()
        let topic = "car/\(cfg.dev)/cmd"
        var obj: [String: Any] = [
            "role": cfg.isShare ? "share" : "main",
            "owner": cfg.owner,
            "id": "w_\(Int(Date().timeIntervalSince1970 * 1000))_\(pid)"
        ]
        switch cmd {
        case "lock": obj["relay2"] = true
        case "unlock": obj["relay3"] = true
        case "trunk": obj["trunk_btn"] = true
        case "engine_start": obj["engine_start_btn"] = true
        case "engine_stop": obj["engine_stop_btn"] = true
        case "lock_after_stop": obj["lock_after_stop"] = true
        case "cancel_lock_after_stop": obj["lock_after_stop"] = false
        default: break
        }
        let payload = try JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])
        var body = p408MqttString(topic)
        body.append(UInt8((pid >> 8) & 255))
        body.append(UInt8(pid & 255))
        body.append(payload)
        try await sendRaw(p408MqttPacket(0x32, body))
        let deadline = Date().addingTimeInterval(8.0)
        while true {
            let remain = deadline.timeIntervalSinceNow
            if remain <= 0 { throw P408WidgetMqttError.timeout }
            let (type, _, _) = try await readPacket(timeout: remain)
            if type == 4 { return }
            if type == 2 { throw P408WidgetMqttError.connect("unexpected CONNACK") }
        }
    }

    func subscribeAndReadStatus() async throws -> Bool {
        let pid = nextPacketId()
        var body = Data([UInt8((pid >> 8) & 255), UInt8(pid & 255)])
        body.append(p408MqttString("car/\(cfg.dev)/status"))
        body.append(0x00)
        body.append(p408MqttString("car/\(cfg.dev)/online"))
        body.append(0x00)
        try await sendRaw(p408MqttPacket(0x82, body))
        var statusGot = false
        var onlineGot = false
        let deadline = Date().addingTimeInterval(6.0)
        while Date() < deadline {
            let remain = deadline.timeIntervalSinceNow
            let wait = statusGot && !onlineGot ? min(0.6, remain) : remain
            if wait <= 0 { break }
            do {
                let (type, flags, pkt) = try await readPacket(timeout: wait)
                if type == 3 {
                    // PUBLISH: topic length + topic + [packet id if QoS>0] + payload
                    guard pkt.count >= 2 else { continue }
                    let tlen = (Int(pkt[0]) << 8) | Int(pkt[1])
                    let tstart = 2
                    let tend = tstart + tlen
                    guard tend <= pkt.count else { continue }
                    let topic = String(data: pkt[tstart..<tend], encoding: .utf8) ?? ""
                    let qos = (flags >> 1) & 3
                    let pstart = tend + (qos > 0 ? 2 : 0)
                    guard pstart <= pkt.count else { continue }
                    let payload = String(data: pkt[pstart..<pkt.count], encoding: .utf8) ?? ""
                    if topic.hasSuffix("/status") {
                        P408WidgetStore.applyCloudStatus(payload)
                        statusGot = true
                    } else if topic.hasSuffix("/online") {
                        P408WidgetStore.applyCloudStatus("", online: payload.trimmingCharacters(in: .whitespacesAndNewlines) == "1")
                        onlineGot = true
                    }
                    if statusGot && onlineGot { break }
                }
            } catch P408WidgetMqttError.timeout {
                if statusGot { break }
                throw P408WidgetMqttError.timeout
            }
        }
        if !statusGot && !onlineGot { throw P408WidgetMqttError.timeout }
        return statusGot
    }
}

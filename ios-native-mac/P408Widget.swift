import WidgetKit
import SwiftUI
import UIKit

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 255) / 255.0,
                  green: Double((hex >> 8) & 255) / 255.0,
                  blue: Double(hex & 255) / 255.0,
                  opacity: 1.0)
    }
}

struct P408WidgetSnapshot {
    var brand = "标致 408"
    var bound = false
    var claim = false
    var channel = 0
    var bgBleReady = false
    var busyCmd = ""
    var busyUntil: Int64 = 0
    var clickedCmd = ""
    var clickedUntil: Int64 = 0
    var carLock = -1
    var doorOpen = -1
    var carRunning = false
    var engineStarting = false
    var lockPending = false
    var voltageText = "--"
    var voltagePct = 0
    var signalBars = 0

    static let placeholder = P408WidgetSnapshot(brand: "标致 408", bound: true, claim: false, channel: 1, bgBleReady: false, busyCmd: "", busyUntil: 0, clickedCmd: "", clickedUntil: 0, carLock: 1, doorOpen: 0, carRunning: false, engineStarting: false, lockPending: false, voltageText: "12.6V", voltagePct: 78, signalBars: 4)

    static func load() -> P408WidgetSnapshot {
        var s = P408WidgetSnapshot()
        guard let d = P408WidgetStore.defaults else { return s }
        let b = d.string(forKey: "brand") ?? ""
        s.brand = b.isEmpty ? "标致 408" : b
        s.bound = d.bool(forKey: "bound")
        s.claim = d.bool(forKey: "claim")
        s.channel = d.integer(forKey: "channel")
        s.bgBleReady = d.bool(forKey: "bgBleReady")
        s.busyCmd = d.string(forKey: "busyCmd") ?? ""
        s.busyUntil = Int64(d.string(forKey: "busyUntil") ?? "0") ?? 0
        s.clickedCmd = d.string(forKey: "clickedCmd") ?? ""
        s.clickedUntil = Int64(d.string(forKey: "clickedUntil") ?? "0") ?? 0
        if d.object(forKey: "carLock") != nil { s.carLock = d.integer(forKey: "carLock") }
        if d.object(forKey: "doorOpen") != nil { s.doorOpen = d.integer(forKey: "doorOpen") }
        s.carRunning = d.bool(forKey: "carRunning")
        s.engineStarting = d.bool(forKey: "engineStarting")
        s.lockPending = d.bool(forKey: "lockPending")
        let v = d.string(forKey: "voltageText") ?? ""
        s.voltageText = v.isEmpty ? "--" : v
        s.voltagePct = max(0, min(100, d.integer(forKey: "voltagePct")))
        s.signalBars = max(0, min(5, d.integer(forKey: "signalBars")))
        if !s.bound { s.signalBars = 0 }
        return s
    }
}

struct P408WidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: P408WidgetSnapshot
}

struct P408WidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> P408WidgetEntry {
        P408WidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (P408WidgetEntry) -> Void) {
        completion(P408WidgetEntry(date: Date(), snapshot: context.isPreview ? .placeholder : .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<P408WidgetEntry>) -> Void) {
        let now = Date()
        let entry = P408WidgetEntry(date: now, snapshot: .load())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(120))))
    }
}

struct P408WidgetEntryView: View {
    let entry: P408WidgetEntry
    @Environment(\.widgetFamily) private var family

    private var s: P408WidgetSnapshot { entry.snapshot }
    private var compact: Bool { family == .systemMedium }
    private var nowMs: Int64 { Int64(Date().timeIntervalSince1970 * 1000) }
    private var busyActive: Bool { !s.busyCmd.isEmpty && s.busyUntil > nowMs }
    private var clickActive: Bool { !s.clickedCmd.isEmpty && s.clickedUntil > nowMs }
    private var highlightCmd: String {
        if busyActive { return s.busyCmd }
        if clickActive { return s.clickedCmd }
        return ""
    }

    private var statusInfo: (String, Color) {
        if !s.bound { return ("未绑定", Color(hex: 0x8A97A8)) }
        if s.claim { return ("校验中", Color(hex: 0x8A97A8)) }
        if busyActive { return ("发送中…", Color(hex: 0x1E88E5)) }
        if s.channel == 1 { return ("4G 在线", Color(hex: 0x12A150)) }
        if s.channel == 2 || s.bgBleReady { return ("蓝牙备用", Color(hex: 0x1E88E5)) }
        return ("离线", Color(hex: 0x8A97A8))
    }

    private var mainState: (String, String, Color) {
        if !s.bound { return ("未绑定", "打开 APP 扫码绑定", Color(hex: 0x64748B)) }
        var main = "--"
        if s.lockPending && s.carLock != 1 {
            main = s.carRunning ? "待熄火锁车" : "锁车中…"
        } else if s.carLock == 1 {
            main = "已锁车"
        } else if s.carLock == 0 {
            main = "已解锁"
        } else if s.carRunning {
            main = "车辆启动"
        }
        var sub = s.carRunning ? "车辆已启动" : (s.engineStarting ? "启动中…" : "车辆已熄火")
        var subColor = Color(hex: 0x64748B)
        if s.doorOpen == 1 {
            sub += " · 车门未关"
            subColor = Color(hex: 0xDC2626)
        } else if s.doorOpen == 0 {
            sub += " · 车门已关"
        }
        return (main, sub, subColor)
    }

    var body: some View {
        let st = statusInfo
        let ms = mainState
        VStack(spacing: compact ? 4 : 8) {
            HStack(alignment: .center, spacing: 6) {
                Link(destination: URL(string: "zzz408://widget")!) {
                    Text(s.brand)
                        .font(.system(size: compact ? 14 : 17, weight: .bold))
                        .foregroundColor(Color(hex: 0x0F2A3F))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 4)
                Text(st.0)
                    .font(.system(size: compact ? 10 : 12))
                    .foregroundColor(st.1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            HStack(alignment: .center, spacing: compact ? 8 : 12) {
                Link(destination: URL(string: "zzz408://widget")!) {
                    carImage
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(alignment: .leading, spacing: compact ? 2 : 3) {
                    Text(ms.0)
                        .font(.system(size: compact ? 16 : 23, weight: .bold))
                        .foregroundColor(Color(hex: 0x0F172A))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text(ms.1)
                        .font(.system(size: compact ? 9 : 11))
                        .foregroundColor(ms.2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if compact {
                        HStack(spacing: 10) {
                            compactMetric(title: "电瓶", value: s.bound ? s.voltageText : "--", pct: s.bound ? Double(s.voltagePct) / 100.0 : 0, color: Color(hex: 0x22C55E))
                            compactMetric(title: "信号", value: s.bound ? "\(s.signalBars)/5" : "--", pct: Double(s.signalBars) / 5.0, color: Color(hex: 0x1E9BD7))
                        }
                        .padding(.top, compact ? 2 : 4)
                    } else {
                        metricRow(title: "电瓶", value: s.bound ? s.voltageText : "--", pct: s.bound ? Double(s.voltagePct) / 100.0 : 0, color: Color(hex: 0x22C55E))
                            .padding(.top, 4)
                        metricRow(title: "信号", value: s.bound ? "\(s.signalBars)/5" : "--", pct: Double(s.signalBars) / 5.0, color: Color(hex: 0x1E9BD7))
                            .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 0) {
                actionButton("lock", "锁车", "lock.fill", highlightCmd == "lock")
                actionButton("unlock", "解锁", "lock.open.fill", highlightCmd == "unlock")
                let engineCmd = s.carRunning ? "engine_stop" : "engine_start"
                actionButton(engineCmd, s.carRunning ? "熄火" : "启动", "power", highlightCmd == "engine_start" || highlightCmd == "engine_stop")
                actionButton("trunk", "后备箱", "car.rear", highlightCmd == "trunk")
            }
        }
        .padding(.horizontal, compact ? 14 : 18)
        .padding(.vertical, compact ? 12 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .modifier(P408WidgetBackground())
    }

    @ViewBuilder
    private var carImage: some View {
        if let url = P408WidgetStore.carImageURL(), let ui = UIImage(contentsOfFile: url.path) {
            Image(uiImage: ui).resizable().scaledToFit()
        } else if let url = Bundle.main.url(forResource: "p408_widget_car", withExtension: "png"), let ui = UIImage(contentsOfFile: url.path) {
            Image(uiImage: ui).resizable().scaledToFit()
        } else {
            Image(systemName: "car.side.fill")
                .resizable()
                .scaledToFit()
                .foregroundColor(Color(hex: 0x1E9BD7))
                .padding(8)
        }
    }

    private func compactMetric(title: String, value: String, pct: Double, color: Color) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 3) {
                Text(title)
                    .font(.system(size: 8.5))
                    .foregroundColor(Color(hex: 0x7B8794))
                Spacer(minLength: 2)
                Text(value)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(Color(hex: 0x334155))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xE6ECF2))
                    Capsule().fill(color)
                        .frame(width: max(0, min(1, pct)) * geo.size.width)
                }
            }
            .frame(height: 3)
        }
        .frame(maxWidth: .infinity)
    }

    private func metricRow(title: String, value: String, pct: Double, color: Color) -> some View {
        VStack(spacing: compact ? 1 : 2) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: compact ? 9 : 10))
                    .foregroundColor(Color(hex: 0x7B8794))
                Spacer(minLength: 2)
                Text(value)
                    .font(.system(size: compact ? 10 : 11, weight: .semibold))
                    .foregroundColor(Color(hex: 0x334155))
                    .lineLimit(1)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xE6ECF2))
                    Capsule().fill(color)
                        .frame(width: max(0, min(1, pct)) * geo.size.width)
                }
            }
            .frame(height: compact ? 4 : 5)
        }
    }

    @ViewBuilder
    private func actionButton(_ cmd: String, _ title: String, _ icon: String, _ active: Bool) -> some View {
        if #available(iOS 17.0, *) {
            Button(intent: P408WidgetIntent(cmd: cmd)) {
                buttonLabel(title, icon, active)
            }
            .buttonStyle(.plain)
        } else {
            Link(destination: URL(string: "zzz408://widget?cmd=\(cmd)")!) {
                buttonLabel(title, icon, active)
            }
            .buttonStyle(.plain)
        }
    }

    private func buttonLabel(_ title: String, _ icon: String, _ active: Bool) -> some View {
        let d: CGFloat = compact ? 30 : 42
        return VStack(spacing: compact ? 1 : 2) {
            ZStack {
                Circle()
                    .fill(active ? Color(hex: 0x22C55E) : Color(hex: 0x1E9BD7))
                if active {
                    Circle().stroke(Color.white, lineWidth: 1.5)
                }
                Image(systemName: icon)
                    .font(.system(size: compact ? 15 : 20, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: d, height: d)
            Text(title)
                .font(.system(size: compact ? 9 : 10))
                .foregroundColor(Color(hex: 0x475569))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

struct P408WidgetBackground: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { Color.white }
        } else {
            content.background(Color.white)
        }
    }
}

@main
struct P408WidgetBundle: WidgetBundle {
    var body: some Widget {
        P408Widget()
    }
}

struct P408Widget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "P408Widget", provider: P408WidgetProvider()) { entry in
            P408WidgetEntryView(entry: entry)
        }
        .configurationDisplayName("标致408车控")
        .description("查看标致408车辆状态并远程控制")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

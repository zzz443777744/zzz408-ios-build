import WidgetKit
import SwiftUI

struct HEntry: TimelineEntry { let date: Date }
struct HProvider: TimelineProvider {
    func placeholder(in context: Context) -> HEntry { HEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (HEntry) -> Void) { completion(HEntry(date: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HEntry>) -> Void) {
        completion(Timeline(entries: [HEntry(date: Date())], policy: .never))
    }
}
struct HView: View {
    var entry: HEntry
    var body: some View { Text("Hello Widget").font(.title).foregroundColor(.blue) }
}
@main
struct HelloBundle: WidgetBundle { var body: some Widget { HelloWidget() } }
struct HelloWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HelloWidget", provider: HProvider()) { entry in HView(entry: entry) }
            .configurationDisplayName("Hello")
            .description("test")
            .supportedFamilies([.systemMedium])
    }
}

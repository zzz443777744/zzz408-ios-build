import SwiftUI
import WidgetKit

@main
struct SimHostApp: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 16) {
                Image(systemName: "car.side.fill").font(.system(size: 64)).foregroundColor(.blue)
                Text("P408 SimHost").font(.largeTitle.bold())
                Text("WidgetKit 模拟器验证宿主").font(.headline)
            }
            .padding()
        }
    }
}

import Foundation
import AppIntents
import WidgetKit

@available(iOS 17.0, *)
struct P408WidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "标致408控制"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "指令")
    var cmd: String

    init() {}

    init(cmd: String) {
        self.cmd = cmd
    }

    func perform() async throws -> some IntentResult {
        _ = await P408WidgetCommandRunner.run(cmd: cmd)
        return .result()
    }
}

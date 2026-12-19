import AppIntents
import Foundation

public struct StartBuildControlIntent: AppIntent {
    public static var title: LocalizedStringResource = "開始 Chrono Isle 25m 開工建造"
    public static var description = IntentDescription("快速開啟 Chrono Isle 並啟動 25 分鐘建造專注計時與防線鎖定。")
    public static var openAppWhenRun: Bool = true

    public init() {}

    public func perform() async throws -> some IntentResult {
        PendingControlCommand.write(PendingControlCommand(action: "startBuild", durationMinutes: 25))
        return .result()
    }
}

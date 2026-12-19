import AppIntents
import Foundation

public struct QuickLockIntent: AppIntent {
    public static let title: LocalizedStringResource = "立即啟動 Chrono Isle 專注鎖定"
    public static let description = IntentDescription(
        "在指定分鐘數內立即封鎖所有受控 App，適合讀書、開會或睡前臨時戒嚴。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "鎖定分鐘數", default: 60)
    public var durationMinutes: Int

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let clamped = max(5, min(720, durationMinutes))
        store.activateQuickLock(durationMinutes: clamped, appliesToAllApps: true)
        return .result(value: "已啟動 \(clamped) 分鐘即時鎖定")
    }
}

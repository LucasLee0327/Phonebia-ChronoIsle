import AppIntents
import Foundation

/// Returns the active emergency pass expiration timestamp (`Date?`) for a monitored app,
/// allowing an iOS Shortcuts automation to arm a Focus Mode `"until [Expiry Date]"`
/// and physically pull the user back out when the Focus Mode turns off.
public struct GetActivePassExpiryIntent: AppIntent {
    public static let title: LocalizedStringResource = "取得 Chrono Isle 通行證到期時間"
    public static let description = IntentDescription(
        "查詢指定受控 App 目前有效通行證的到期時間（若無有效通行證則回傳空白），可搭配 iOS「設定專注模式直到到期時間」做到時間一到強制跳出畫面。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "目前開啟的 App 名稱（選填）")
    public var appNameOverride: String?

    @Parameter(title: "指定受控 App（選填）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<Date?> {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let now = Date()
        store.pruneExpiredSessions(now: now, saveIfChanged: true)

        let resolvedApp: MonitoredApp?
        if let name = appNameOverride,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedApp = store.findApp(named: name)
        } else if let targetApp {
            resolvedApp = store.findApp(id: targetApp.id)
        } else if let last = store.state.lastDetectedAppName {
            resolvedApp = store.findApp(named: last)
        } else {
            resolvedApp = nil
        }

        guard let app = resolvedApp,
              let pass = store.state.activePasses.first(where: { $0.appID == app.id && $0.isActive(at: now) }) else {
            return .result(value: nil)
        }

        return .result(value: pass.expiresAt)
    }
}

import AppIntents
import Foundation

/// Pulls Chrono Isle into the foreground (`openAppWhenRun = true`) and immediately triggers the full-screen
/// high-pressure breach screen + acoustic alarm + haptics.
public struct TriggerAlarmIntent: AppIntent {
    public static let title: LocalizedStringResource = "啟動 Chrono Isle 警報攔截畫面"
    public static let description = IntentDescription(
        "將 Chrono Isle 拉至前景並立即啟動全螢幕警告與高優先級警報音響，直到使用者點擊確認關閉。"
    )
    public static let openAppWhenRun: Bool = true

    @Parameter(title: "觸發來源 App 名稱（選填，留空將自動抓最近偵測的 App）")
    public var appNameOverride: String?

    @Parameter(title: "觸發來源 App（選填）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        if store.state.allowAccessDuringCalls {
            let isCallActive = await CallStateMonitor.shared.isCallActiveAsync()
            if isCallActive {
                return .result()
            }
        }

        let app: MonitoredApp
        if let name = appNameOverride,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let found = store.findApp(named: name) {
            app = found
        } else if let targetApp, let found = store.findApp(id: targetApp.id) {
            app = found
        } else if let lastDetected = store.state.lastDetectedAppName,
                  let found = store.findApp(named: lastDetected) {
            app = found
        } else if let first = store.state.monitoredApps.first {
            app = first
        } else {
            app = MonitoredAppPreset.catalog[0].toMonitoredApp()
        }

        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: Date())
        let ruleTitle: String
        switch decision {
        case .blocked(let reason, _):
            ruleTitle = reason.title
        case .allowed:
            // Even if shortcut was triggered manually or at boundary, fire breach warning
            ruleTitle = "捷徑即時攔截"
        }

        AlarmCoordinator.shared.triggerBreach(app: app, ruleTitle: ruleTitle)
        return .result()
    }
}

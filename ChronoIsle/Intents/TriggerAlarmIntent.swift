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

        let now = Date()
        let requested: MonitoredApp?
        if let name = appNameOverride,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            requested = store.findApp(named: name)
        } else if let targetApp {
            requested = store.findApp(id: targetApp.id)
        } else if let heartbeat = store.state.lastShortcutHeartbeatAt,
                  now.timeIntervalSince(heartbeat) < 60,
                  let lastDetected = store.state.lastDetectedAppName {
            // 只沿用剛剛檢查過的那個 App，太舊的紀錄會張冠李戴
            requested = store.findApp(named: lastDetected)
        } else {
            requested = nil
        }

        let resolution = PurposeGate.resolve(app: requested, in: store.state, at: now)
        if case .blocked(let reason, let app) = resolution.decision {
            AlarmCoordinator.shared.triggerBreach(app: app, ruleTitle: reason.title)
        } else if resolution.needsPurpose, let app = resolution.app {
            AppRouter.shared.askPurpose(for: app)
        } else {
            // 有通行證或開放時段：不該罵人，說明一下就好
            store.statusBannerMessage = "現在是開放時段，沒有攔截。想看警報長什麼樣，可到「防線」試拉。"
        }
        return .result()
    }
}

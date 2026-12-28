import AppIntents
import Foundation

/// Grants an immediate zero-wait, ultra-short silent pass (1–3 min) in the background
/// so a Home Screen / Action Button shortcut can open an urgent app in ~1 second.
public struct InstantShortPassIntent: AppIntent {
    public static let title: LocalizedStringResource = "啟動 Chrono Isle 極速短時通行"
    public static let description = IntentDescription(
        "免等待立即核發 1～3 分鐘超短無聲通行證，時間一到自動恢復封鎖。適合急收驗證碼或結帳時秒開使用。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "目標 App")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        guard store.state.emergencyConfig.instantPassEnabled else {
            return .result(value: "極速短時通行目前已停用")
        }

        guard let app = store.findApp(id: targetApp?.id) else {
            return .result(value: "找不到受控 App")
        }

        switch PurposeGate.quickPassStatus(for: app, in: store.state) {
        case .available: break
        case .usedUp: return .result(value: "今天的快速通行次數用完了，請到 Chrono Isle 申請一般通行")
        case .justBreached: return .result(value: "剛剛才被攔下，請到 Chrono Isle 申請一般通行")
        case .disabled: return .result(value: "極速短時通行目前已停用")
        }

        let pass = store.issueInstantShortPass(for: app)
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: false)
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        return .result(value: "已為 \(app.name) 核發 \(minutes) 分鐘極速短時通行證")
    }
}

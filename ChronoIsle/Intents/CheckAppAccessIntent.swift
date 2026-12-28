import AppIntents
import Foundation

/// Runs silently in the background (`openAppWhenRun = false`) inside an iOS Shortcuts Automation.
/// Supports both:
/// 1) Universal 1-Automation Mode: pass "Get Current App" -> `appNameOverride`
/// 2) Legacy per-app Mode: pick `targetApp`
/// Returns `true` when the app IS currently restricted and the Shortcut should trigger `TriggerAlarmIntent`.
/// Returns `false` when outside restricted hours or covered by an active silent Emergency Pass (zero flicker).
public struct CheckAppAccessIntent: AppIntent {
    public static let title: LocalizedStringResource = "檢查 Chrono Isle 是否應攔截 App"
    public static let description = IntentDescription(
        "於背景靜默判斷目標 App 目前是否處於禁止時段。可搭配 iOS「取得目前的 App」傳入 App 名稱達成全機僅需一條通用自動化；若回傳「是」，代表需要立即啟動警報。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "目前開啟的 App 名稱（通用模式建議填「目前的 App」）")
    public var appNameOverride: String?

    @Parameter(title: "指定受控 App（選填，單一 App 模式用）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let now = Date()
        store.pruneExpiredSessions(now: now, saveIfChanged: true)

        let isCallActive: Bool
        if store.state.allowAccessDuringCalls {
            isCallActive = await CallStateMonitor.shared.isCallActiveAsync()
        } else {
            isCallActive = false
        }

        let resolvedApp: MonitoredApp?
        let decision: AccessDecision
        if let name = appNameOverride, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let recordedApp = store.recordShortcutHeartbeat(appName: name, autoRegisterIfMissing: true, at: now) {
                resolvedApp = recordedApp
                decision = RuleEngine.evaluate(appID: recordedApp.id, in: store.state, at: now, isCallActive: isCallActive)
            } else {
                resolvedApp = store.findApp(named: name)
                decision = RuleEngine.evaluate(appName: name, in: store.state, at: now, isCallActive: isCallActive)
            }
        } else if let targetApp {
            resolvedApp = store.findApp(id: targetApp.id)
            if let resolvedApp {
                // 單一 App 模式也要留下心跳，否則首頁會一直顯示捷徑未偵測
                store.recordShortcutHeartbeat(appName: resolvedApp.name, autoRegisterIfMissing: false, at: now)
            }
            decision = RuleEngine.evaluate(appID: targetApp.id, in: store.state, at: now, isCallActive: isCallActive)
        } else if let first = store.state.monitoredApps.first {
            resolvedApp = first
            decision = RuleEngine.evaluate(appID: first.id, in: store.state, at: now, isCallActive: isCallActive)
        } else {
            resolvedApp = nil
            decision = .allowed(.notMonitored)
        }

        switch decision {
        case .allowed(.emergencyPass(let pass)):
            let app = resolvedApp ?? store.findApp(id: pass.appID) ?? MonitoredApp(id: pass.appID, name: pass.appName)
            let grantedMinutes = max(1, Int(ceil(pass.expiresAt.timeIntervalSince(now) / 60.0)))
            store.startTrackedSession(
                app: app,
                intentPurpose: pass.reason,
                grantedMinutes: grantedMinutes,
                isEmergencyPass: true,
                at: now
            )
            PassEnforcementService.shared.markAppOpened(appID: pass.appID, at: now)
            if store.state.emergencyConfig.strictPassExpiryAlarm && store.hasVerifiedAppCloseAutomation {
                NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: true)
                PassEnforcementService.shared.armEnforcement(for: pass, openedAt: now)
            }
        case .allowed(.outsideRestrictedHours):
            if let app = resolvedApp {
                store.startTrackedSession(
                    app: app,
                    intentPurpose: "開放時段使用",
                    grantedMinutes: nil,
                    isEmergencyPass: false,
                    at: now
                )
            }
        default:
            break
        }

        return .result(value: decision.isBlocked)
    }
}

import AppIntents
import Foundation

/// Runs silently in the background (`openAppWhenRun = false`) when an iOS "App Closed" automation fires.
/// Tells Chrono Isle the user left the controlled app so the background expiry alarm guard disarms cleanly
/// (and optionally revokes the remaining pass time if `autoRevokePassOnAppClose` is enabled).
public struct NotifyAppClosedIntent: AppIntent {
    public static let title: LocalizedStringResource = "通知 Chrono Isle 已離開受控 App"
    public static let description = IntentDescription(
        "搭配 iOS 捷徑「關閉 App」自動化使用。通知 Chrono Isle 你已離開受控 App，立即解除背景到期警報守衛（可於緊急通道設定勾選同時收回剩餘通行時間）。"
    )
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "關閉的 App 名稱（選填）")
    public var appNameOverride: String?

    @Parameter(title: "指定受控 App（選填）")
    public var targetApp: MonitoredAppEntity?

    public init() {}

    @MainActor
    public static func handleAppClosed(
        store: PhonebiaStore,
        targetAppID: UUID?,
        appNameOverride: String?,
        at now: Date = Date()
    ) -> UUID? {
        // Priority 1: settle the active tracked session directly instead of trusting
        // iOS "Get Current App" which reports the newly foregrounded app after close.
        if let settled = store.settleActiveTrackedSession(at: now) {
            return settled.appID
        }

        // Priority 2: fallback when no active tracked session exists
        if let targetAppID, let found = store.findApp(id: targetAppID) {
            return found.id
        }
        if let activePass = store.state.activePasses.first(where: { $0.isActive(at: now) }) {
            return activePass.appID
        }
        if let name = appNameOverride,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let found = store.findApp(named: name) {
            return found.id
        }
        if let last = store.state.lastDetectedAppName,
           let found = store.findApp(named: last) {
            return found.id
        }
        return nil
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        let now = Date()
        store.recordAppClosedAutomationSignal(at: now)
        guard let appID = Self.handleAppClosed(
            store: store,
            targetAppID: targetApp?.id,
            appNameOverride: appNameOverride,
            at: now
        ) else {
            return .result()
        }

        PassEnforcementService.shared.markAppClosed(appID: appID, at: now)

        if store.state.emergencyConfig.autoRevokePassOnAppClose {
            let matchingPasses = store.state.activePasses.filter { $0.appID == appID }
            for pass in matchingPasses {
                store.revokeEmergencyPass(id: pass.id)
            }
        }

        return .result()
    }
}

import Foundation
import Observation

public enum RootTab: Int, CaseIterable, Hashable, Identifiable {
    case island = 0
    case defense = 1
    case catalog = 2
    case profile = 3

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .island: return "島嶼"
        case .defense: return "防線"
        case .catalog: return "圖鑑"
        case .profile: return "個人"
        }
    }

    public var symbolName: String {
        switch self {
        case .island: return "globe.asia.australia.fill"
        case .defense: return "shield.fill"
        case .catalog: return "building.2.fill"
        case .profile: return "person.crop.circle"
        }
    }
}

@MainActor
@Observable
public final class AppRouter {
    public static let shared = AppRouter()

    public var selectedTab: RootTab = .island
    public var emergencyPreselectedAppID: UUID?
    public var emergencyFromActiveBreach: Bool = false
    public var presentEmergencySheet: Bool = false
    public var presentOnboardingWizard: Bool = false
    public var presentQuickLockSheet: Bool = false
    public var presentYearInReview: Bool = false
    public var presentPostcardShare: Bool = false
    public var presentExpansion: Bool = false
    public var layoutEditor: IsleLayoutEditorView.Request?
    /// 圖鑑正在翻開的系列。
    public var catalogSeries: IsleSeries?
    /// 圖鑑裡正在看的建築檔案。
    public var catalogDetail: IsleBuildingDefinition?
    /// 首頁正在看的島；nil 表示跟著最近落成的建築走。
    public var islandFocus: IsleFocus?
    /// 首頁下方的面板（計時器、社群入口、今日數字）是否拉開。
    public var isHomePanelOpen: Bool = false
    /// 開放時段打開容易分心的 App 時，先問要做什麼。
    public var purposeGateApp: MonitoredApp?

    private init() {}

    /// 警報或目的畫面要蓋上來時，先收掉已打開的頁面；iOS 不會在一張頁面後面再疊新的。
    public func closeSheets() {
        presentEmergencySheet = false
        presentOnboardingWizard = false
        presentQuickLockSheet = false
        presentYearInReview = false
        presentPostcardShare = false
        presentExpansion = false
        layoutEditor = nil
    }

    /// 設定精靈正在測試捷徑時不打斷，讓使用者切回來就看到測試結果。
    public func askPurpose(for app: MonitoredApp) {
        guard !presentOnboardingWizard else { return }
        closeSheets()
        purposeGateApp = app
    }

    public func routeToSilentEmergencyPass(forAppID appID: UUID?) {
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .escalatedToEmergency)
        AlarmAudioEngine.shared.stop(restoreVolume: true)
        emergencyPreselectedAppID = appID
        emergencyFromActiveBreach = false
        presentEmergencySheet = true
    }

    private func registerWebsiteTargetIfNeeded(from app: MonitoredApp?) {
        guard let domain = app?.websiteDomain else { return }
        _ = PhonebiaStore.shared.websiteTarget(forDomain: domain, register: true)
    }

    public func routeToEmergencyPassFromBreach(forAppID appID: UUID?, app: MonitoredApp? = nil) {
        let breachedApp = app ?? AlarmCoordinator.shared.activeBreach?.app
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .escalatedToEmergency)
        AlarmAudioEngine.shared.stop(restoreVolume: true)
        registerWebsiteTargetIfNeeded(from: breachedApp)
        emergencyPreselectedAppID = appID
        emergencyFromActiveBreach = true
        presentEmergencySheet = true
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "phonebiaisle" else { return }
        let host = url.host?.lowercased() ?? ""
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let appParam = components?.queryItems?.first(where: { $0.name == "app" })?.value
        let siteParam = components?.queryItems?.first(where: { $0.name == "site" })?.value

        let store = PhonebiaStore.shared
        store.reloadFromDisk()

        switch host {
        case "alarm":
            if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
                return
            }
            let targetApp: MonitoredApp
            if let siteParam, !siteParam.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                targetApp = store.websiteTarget(forDomain: siteParam, register: false)
            } else if let appParam, let matched = store.findApp(named: appParam) {
                targetApp = matched
            } else if let first = store.state.monitoredApps.first {
                targetApp = first
            } else {
                targetApp = MonitoredAppPreset.catalog[0].toMonitoredApp()
            }

            let ruleTitle: String
            if let siteParam, !siteParam.isEmpty {
                let activeSchedule = store.state.schedules.first { $0.isEnabled && $0.isActive(at: Date()) }
                ruleTitle = activeSchedule?.title ?? "Safari 網站封鎖"
            } else {
                let decision = RuleEngine.evaluate(appID: targetApp.id, in: store.state)
                if case .blocked(let reason, _) = decision {
                    ruleTitle = reason.title
                } else {
                    ruleTitle = "手動觸發警戒"
                }
            }
            AlarmCoordinator.shared.triggerBreach(app: targetApp, ruleTitle: ruleTitle)

        case "emergency":
            if let siteParam, !siteParam.isEmpty {
                let target = store.websiteTarget(forDomain: siteParam, register: true)
                routeToSilentEmergencyPass(forAppID: target.id)
            } else {
                let matchedID = appParam.flatMap { store.findApp(named: $0)?.id }
                routeToSilentEmergencyPass(forAppID: matchedID)
            }

        case "synced":
            store.markSafariSyncedNow()

        case "wizard":
            presentOnboardingWizard = true

        case "island", "studio":
            selectedTab = .island

        case "action", "build":
            selectedTab = .island
            let minutesParam = components?.queryItems?.first(where: { $0.name == "minutes" })?.value
            let requested = minutesParam.flatMap(Int.init) ?? store.state.mayorProfile.defaultBuildMinutes
            let clamped = max(5, min(180, requested))
            if let existing = store.state.activeFocusSession, !existing.isExpired() {
                break
            }
            _ = store.startBuildSession(title: "", durationMinutes: clamped)

        default:
            break
        }
    }
}

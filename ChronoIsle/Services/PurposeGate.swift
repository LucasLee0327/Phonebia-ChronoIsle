import Foundation

public enum QuickPassStatus: Equatable, Sendable {
    case available(remaining: Int)
    case usedUp
    /// 剛被攔下就想走快速通道：這正是衝動的時候，改走一般申請。
    case justBreached
    case disabled
}

/// 捷徑傳來的「哪個 App、該不該攔」統一在這裡判斷，檢查與警報兩個動作才不會各說各話。
public struct GateResolution: Sendable {
    public var app: MonitoredApp?
    public var decision: AccessDecision
    public var needsPurpose: Bool

    public var shouldIntercept: Bool { decision.isBlocked || needsPurpose }
}

public enum PurposeGate {
    public static let recentBreachWindow: TimeInterval = 5 * 60

    // MARK: - 開放時段

    public static func needsPurpose(
        app: MonitoredApp,
        decision: AccessDecision,
        in state: PhonebiaState
    ) -> Bool {
        guard state.openHours.asksPurpose, app.isEnabled, app.role == .distracting,
              case .allowed(.outsideRestrictedHours) = decision else { return false }
        return true
    }

    public static func todayGrants(
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> [PurposeGrant] {
        state.purposeGrants.filter { calendar.isDate($0.grantedAt, inSameDayAs: now) }
    }

    public static func remainingLeisureMinutes(
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        let used = todayGrants(in: state, at: now, calendar: calendar)
            .filter { $0.purpose == .leisure }
            .reduce(0) { $0 + $1.minutes }
        return max(0, state.openHours.dailyLeisureMinutes - used)
    }

    /// 這個目的可以拿到幾分鐘；放鬆額度用完時回傳 nil。
    public static func minutes(
        for purpose: AccessPurpose,
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int? {
        guard purpose == .leisure else { return purpose.baseMinutes }
        let left = remainingLeisureMinutes(in: state, at: now, calendar: calendar)
        return left > 0 ? min(purpose.baseMinutes, left) : nil
    }

    /// 一小時內越常打開，等越久。真的在回訊息不痛不癢，無意識反覆點開才會有感。
    public static func waitSeconds(
        for purpose: AccessPurpose,
        in state: PhonebiaState,
        at now: Date = Date()
    ) -> Int {
        let recent = state.purposeGrants.filter {
            let age = now.timeIntervalSince($0.grantedAt)
            return $0.minutes > 0 && age >= 0 && age < 3600
        }.count
        return min(30, purpose.baseWaitSeconds + recent * 5)
    }

    // MARK: - 封鎖時段的快速通行

    public static func quickPassStatus(
        for app: MonitoredApp,
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> QuickPassStatus {
        guard state.emergencyConfig.instantPassEnabled else { return .disabled }
        let used = state.emergencyLogs.filter {
            $0.isInstantShortPass && calendar.isDate($0.timestamp, inSameDayAs: now)
        }.count
        let remaining = state.emergencyConfig.dailyInstantPassLimit - used
        guard remaining > 0 else { return .usedUp }
        // 必要工具被攔下時本來就可能是真的要回訊息，只受每日次數限制
        if app.role == .distracting, state.breachHistory.contains(where: {
            let age = now.timeIntervalSince($0.triggeredAt)
            return $0.appID == app.id && $0.outcome != .bypassedForCall && age >= 0 && age < recentBreachWindow
        }) {
            return .justBreached
        }
        return .available(remaining: remaining)
    }

    // MARK: - 規則保護

    /// 不看通行證，單看規則此刻有沒有在封鎖這個 App。
    public static func isUnderRestriction(
        appID: UUID,
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        var bare = state
        bare.activePasses = []
        return RuleEngine.evaluate(appID: appID, in: bare, at: now, calendar: calendar).isBlocked
    }

    public static func isAnyAppUnderRestriction(
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        state.monitoredApps.contains { isUnderRestriction(appID: $0.id, in: state, at: now, calendar: calendar) }
    }

    // MARK: - 捷徑入口

    public static func resolve(
        app: MonitoredApp?,
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current,
        isCallActive: Bool = false
    ) -> GateResolution {
        if let app {
            let decision = RuleEngine.evaluate(appID: app.id, in: state, at: now, calendar: calendar, isCallActive: isCallActive)
            return GateResolution(app: app, decision: decision, needsPurpose: needsPurpose(app: app, decision: decision, in: state))
        }
        // 捷徑沒有傳 App 名稱：有通行證就放行，否則只要有任何受控 App 正被封鎖就攔下。
        // 不知道是哪個 App 就無法帶使用者過去，所以開放時段不問目的。
        if let pass = state.activePasses.first(where: { $0.isActive(at: now) }) {
            return GateResolution(
                app: state.monitoredApps.first { $0.id == pass.appID },
                decision: .allowed(.emergencyPass(pass)),
                needsPurpose: false
            )
        }
        for candidate in state.monitoredApps {
            let decision = RuleEngine.evaluate(appID: candidate.id, in: state, at: now, calendar: calendar, isCallActive: isCallActive)
            if decision.isBlocked {
                return GateResolution(app: candidate, decision: decision, needsPurpose: false)
            }
        }
        return GateResolution(app: nil, decision: .allowed(isCallActive ? .activeCall : .outsideRestrictedHours), needsPurpose: false)
    }
}

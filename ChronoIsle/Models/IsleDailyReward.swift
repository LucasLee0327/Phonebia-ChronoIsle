import Foundation

/// 某一天的表現，決定當天能換到幾箱建築。1 分鐘專注 = 1 分，其他表現折算成分鐘。
public struct IsleDayReport: Equatable, Sendable {
    public static let maxBoxes = 3
    /// 第 1、2、3 箱需要的分數。
    public static let thresholds = [15, 60, 120]
    /// 至少要專注這麼久才有第一箱，光是不開 App 不會拿到建築。
    public static let minimumFocusMinutes = 15
    public static let pointsPerRepel = 5
    /// 擊退只計前幾次，加起來比「完全沒打開」少，才不會有人故意去開。
    public static let countedRepels = 3
    public static let cleanBonus = 20

    /// 做滿時間的專注分鐘；提早停工的不算。
    public let focusMinutes: Int
    public let repelledCount: Int
    /// 整天沒有打開受限制的 App。沒設定自動攔截時無從得知，一律是 false。
    public let isClean: Bool

    public init(focusMinutes: Int, repelledCount: Int = 0, isClean: Bool = false) {
        self.focusMinutes = max(0, focusMinutes)
        self.repelledCount = max(0, repelledCount)
        self.isClean = isClean
    }

    /// 以開工時間歸日：23:50 開工、00:15 完成的一場，算在開工那天。
    public init(in state: PhonebiaState, on date: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        func isThatDay(_ moment: Date) -> Bool { moment >= start && moment < end }

        let rewardStart = state.isleWorld.rewardStart ?? .distantFuture
        let minutes = state.completedFocusReels
            .filter { $0.completedNormally && isThatDay($0.startedAt) && $0.startedAt >= rewardStart }
            .reduce(0) { $0 + $1.durationMinutes }
        let breaches = state.breachHistory.filter { isThatDay($0.triggeredAt) && $0.outcome != .bypassedForCall }
        let purposes = state.purposeGrants.filter { isThatDay($0.grantedAt) }
        let usedPass = state.emergencyLogs.contains { isThatDay($0.timestamp) }
        self.init(
            focusMinutes: minutes,
            repelledCount: breaches.filter(\.outcome.countsAsBlocked).count + purposes.filter { $0.purpose == .nevermind }.count,
            isClean: state.hasAnyShortcutSetup && breaches.isEmpty && purposes.isEmpty && !usedPass
        )
    }

    public var repelPoints: Int { min(Self.countedRepels, repelledCount) * Self.pointsPerRepel }

    public var score: Int { focusMinutes + repelPoints + (isClean ? Self.cleanBonus : 0) }

    public var boxes: Int {
        guard focusMinutes >= Self.minimumFocusMinutes else { return 0 }
        return Self.thresholds.filter { score >= $0 }.count
    }

    /// 再專注幾分鐘就多一箱；已經滿了是 nil。
    public var minutesToNextBox: Int? {
        guard boxes < Self.maxBoxes else { return nil }
        guard boxes > 0 else { return Self.minimumFocusMinutes - focusMinutes }
        return Self.thresholds[boxes] - score
    }
}

public extension PhonebiaState {
    var hasAnyShortcutSetup: Bool {
        universalShortcutConfigured || monitoredApps.contains { $0.shortcutConfigured || $0.lastInterceptedAt != nil }
    }
}

// MARK: - 結算與加蓋

public extension IsleDropEngine {
    /// 同時最多排幾棟加蓋。
    static let maxOrders = 3

    /// 補足某一天應得的箱數。已經領過的會扣掉，所以重複呼叫不會多給，領完再專注也能補差額。
    @discardableResult
    static func deliverDailyBoxes(
        into world: inout IsleWorldState,
        report: IsleDayReport,
        day: Date,
        streakDays: Int,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> [IsleBuildingInstance] {
        let key = dayKey(for: day, calendar: calendar)
        let granted = world.dailyGrants[key] ?? 0
        guard report.boxes > granted else { return [] }
        world.dailyGrants[key] = report.boxes

        let parts = calendar.dateComponents([.month, .day], from: day)
        let reason = "\(parts.month ?? 1) 月 \(parts.day ?? 1) 日 · 專注 \(report.focusMinutes) 分鐘"
        var delivered: [IsleBuildingInstance] = []
        // 彩蛋一天最多佔一箱，其他留給心願系列與一般抽選；沒輪到的排到隔天，不會消失
        var eggAllowed = granted == 0
        for _ in granted..<report.boxes {
            if let order = nextOrder(in: &world) {
                delivered.append(drop(order, into: &world, reason: "加蓋 · \(reason)", isOrdered: true, at: date))
                continue
            }
            if eggAllowed, let egg = nextEgg(in: &world) {
                eggAllowed = false
                delivered.append(drop(egg, into: &world, reason: "達成特別條件 · \(reason)", at: date))
                continue
            }
            let def = randomDefinition(world: world, focusMinutes: report.score, streakDays: streakDays)
            delivered.append(drop(def, into: &world, reason: reason, at: date))
        }
        return delivered
    }

    private static func nextOrder(in world: inout IsleWorldState) -> IsleBuildingDefinition? {
        while !world.orders.isEmpty {
            if let def = IsleBuildingCatalog.byKey[world.orders.removeFirst()] { return def }
        }
        return nil
    }

    private static func nextEgg(in world: inout IsleWorldState) -> IsleBuildingDefinition? {
        let known = knownKeys(in: world)
        while !world.pendingEggs.isEmpty {
            let key = world.pendingEggs.removeFirst()
            if !known.contains(key), let def = IsleBuildingCatalog.byKey[key] { return def }
        }
        return nil
    }

    /// 排一棟和已收集的一模一樣的建築，下次結算時優先送達。
    @discardableResult
    static func order(_ key: String, in world: inout IsleWorldState) -> Bool {
        guard world.orders.count < maxOrders, world.discoveredKeys.contains(key), IsleBuildingCatalog.byKey[key] != nil else { return false }
        world.orders.append(key)
        return true
    }

    @discardableResult
    static func cancelOrder(_ key: String, in world: inout IsleWorldState) -> Bool {
        guard let index = world.orders.lastIndex(of: key) else { return false }
        world.orders.remove(at: index)
        return true
    }
}

import Foundation

public enum AllowedReason: Hashable, Sendable {
    case notMonitored
    case activeCall
    case emergencyPass(EmergencyPass)
    case outsideRestrictedHours
}

public enum BlockReason: Hashable, Sendable {
    case quickLock(QuickLockSession)
    case schedule(ScheduleRule)

    public var title: String {
        switch self {
        case .quickLock:
            return "即時專注鎖定中"
        case .schedule(let rule):
            return rule.title
        }
    }
}

public enum AccessDecision: Hashable, Sendable {
    case allowed(AllowedReason)
    case blocked(BlockReason, MonitoredApp)

    public var isBlocked: Bool {
        if case .blocked = self { return true }
        return false
    }
}

public struct DailyDefenseStat: Identifiable, Hashable, Sendable {
    public let id: Date
    public let date: Date
    public let label: String
    public let blockedCount: Int
    public let emergencyCount: Int
}

public enum RuleEngine {
    public static func evaluate(
        appID: UUID,
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current,
        isCallActive: Bool = false
    ) -> AccessDecision {
        guard let app = state.monitoredApps.first(where: { $0.id == appID && $0.isEnabled }) else {
            return .allowed(.notMonitored)
        }

        if state.allowAccessDuringCalls && isCallActive {
            return .allowed(.activeCall)
        }

        if let activePass = state.activePasses.first(where: { $0.appID == app.id && $0.isActive(at: date) }) {
            return .allowed(.emergencyPass(activePass))
        }

        if let quickLock = state.quickLock, quickLock.isActive(for: app.id, at: date) {
            return .blocked(.quickLock(quickLock), app)
        }

        if let activeRule = state.schedules.first(where: { $0.applies(to: app.id) && $0.isActive(at: date, calendar: calendar) }) {
            return .blocked(.schedule(activeRule), app)
        }

        return .allowed(.outsideRestrictedHours)
    }

    public static func evaluate(
        appName: String,
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current,
        isCallActive: Bool = false
    ) -> AccessDecision {
        let trimmed = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .allowed(.notMonitored) }
        let normalized = trimmed.lowercased()
        let matched = state.monitoredApps.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalized
        }) ?? state.monitoredApps.first(where: {
            MonitoredAppPreset.fuzzyMatchName(trimmed, against: $0)
        })
        guard let matched else {
            return .allowed(.notMonitored)
        }
        return evaluate(appID: matched.id, in: state, at: date, calendar: calendar, isCallActive: isCallActive)
    }

    public static func todayBreachCount(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.breachHistory.filter { calendar.isDate($0.triggeredAt, inSameDayAs: date) }.count
    }

    public static func todayBlockedCount(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.breachHistory.filter {
            calendar.isDate($0.triggeredAt, inSameDayAs: date) && $0.outcome.countsAsBlocked
        }.count
    }

    public static func todayEmergencyCount(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.emergencyLogs.filter { calendar.isDate($0.timestamp, inSameDayAs: date) }.count
    }

    /// 占用一般申請額度的次數。快速通行另有自己的每日上限，不重複計算。
    public static func todayQuotaUsage(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.emergencyLogs.filter {
            !$0.isInstantShortPass && calendar.isDate($0.timestamp, inSameDayAs: date)
        }.count
    }

    public static func isOverDailyQuota(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        guard state.emergencyConfig.dailyQuotaEnabled else { return false }
        return todayQuotaUsage(in: state, at: date, calendar: calendar) >= state.emergencyConfig.dailyFreeQuota
    }

    public static func effectiveCooldownSeconds(
        for app: MonitoredApp?,
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current,
        fromActiveBreach: Bool = false
    ) -> Int {
        var base = max(5, state.emergencyConfig.cooldownSeconds)
        if let app, app.strictness == .strict {
            base = Int(ceil(Double(base) * 1.5))
        }
        let computed: Int
        if state.emergencyConfig.dailyQuotaEnabled,
           state.emergencyConfig.escalateCooldownWhenOverQuota {
            let usedToday = todayQuotaUsage(in: state, at: date, calendar: calendar)
            let overage = max(0, usedToday - state.emergencyConfig.dailyFreeQuota)
            if overage > 0 || usedToday >= state.emergencyConfig.dailyFreeQuota {
                // When quota is exhausted (usedToday == dailyFreeQuota), next request incurs penalty;
                // each additional request doubles up to 4x.
                let tier = max(1, min(3, overage + 1))
                let multiplier = 1 << tier // 2x, 4x, 8x capped below
                computed = min(300, base * min(4, multiplier))
            } else {
                computed = base
            }
        } else {
            computed = base
        }

        if fromActiveBreach {
            return max(30, computed)
        }
        return computed
    }

    public static func effectivePassDurationOptions(
        for app: MonitoredApp?,
        config: EmergencyConfig
    ) -> [Int] {
        let baseOptions = config.availablePassDurationsMinutes.sorted()
        guard let app, app.strictness == .strict else {
            return baseOptions
        }
        let strictFiltered = baseOptions.filter { $0 <= 5 }
        return strictFiltered.isEmpty ? [min(5, baseOptions.first ?? 3)] : strictFiltered
    }

    public static func todayTrackedUsageSeconds(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.usageRecords
            .filter { calendar.isDate($0.openedAt, inSameDayAs: date) }
            .reduce(0) { $0 + $1.durationSeconds }
    }

    public static func totalTrackedUsageSeconds(in state: PhonebiaState) -> Int {
        state.usageRecords.reduce(0) { $0 + $1.durationSeconds }
    }

    public static func averageTrackedSessionMinutes(in state: PhonebiaState) -> Double? {
        guard state.usageRecords.count >= 3 else { return nil }
        let total = totalTrackedUsageSeconds(in: state)
        return (Double(total) / Double(state.usageRecords.count)) / 60.0
    }

    public static func todayFocusMinutes(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.completedFocusReels
            .filter { calendar.isDate($0.startedAt, inSameDayAs: date) }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    public static func todayFocusSessionCount(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        state.completedFocusReels
            .filter { calendar.isDate($0.startedAt, inSameDayAs: date) }
            .count
    }

    /// 條件彩蛋用的進度：只計入做滿時間的開工，提早收工不算「完成 1 場」。
    public static func completedFocusProgress(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> (totalSessions: Int, todaySessions: Int, totalMinutes: Int) {
        let completed = state.completedFocusReels.filter(\.completedNormally)
        return (
            completed.count,
            // 以結束時間歸日：23:50 開工、00:15 完成的一場算在新的一天
            completed.filter { calendar.isDate($0.endedAt, inSameDayAs: date) }.count,
            completed.reduce(0) { $0 + $1.durationMinutes }
        )
    }

    public static func todaySoberRatio(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Double {
        let focusSec = todayFocusMinutes(in: state, at: date, calendar: calendar) * 60
        let distractionSec = todayTrackedUsageSeconds(in: state, at: date, calendar: calendar)
        let startOfDay = calendar.startOfDay(for: date)
        let elapsedDaySec = max(3600, Int(date.timeIntervalSince(startOfDay)))
        let denominator = max(elapsedDaySec, focusSec + distractionSec)
        return max(0.0, min(1.0, 1.0 - Double(distractionSec) / Double(denominator)))
    }

    public static func hourlyBreachHistogram(
        in state: PhonebiaState,
        calendar: Calendar = .current
    ) -> [Int] {
        var buckets = Array(repeating: 0, count: 24)
        for event in state.breachHistory {
            let hour = calendar.component(.hour, from: event.triggeredAt)
            if (0..<24).contains(hour) {
                buckets[hour] += 1
            }
        }
        return buckets
    }

    public static func dailyDefenseTrend(
        days: Int = 7,
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> [DailyDefenseStat] {
        let startOfToday = calendar.startOfDay(for: date)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_TW")
        formatter.dateFormat = "E"

        return (0..<days).reversed().compactMap { offset -> DailyDefenseStat? in
            guard let dayDate = calendar.date(byAdding: .day, value: -offset, to: startOfToday) else {
                return nil
            }
            let blocked = state.breachHistory.filter {
                calendar.isDate($0.triggeredAt, inSameDayAs: dayDate) && $0.outcome.countsAsBlocked
            }.count
            let emergency = state.emergencyLogs.filter {
                calendar.isDate($0.timestamp, inSameDayAs: dayDate)
            }.count
            return DailyDefenseStat(
                id: dayDate,
                date: dayDate,
                label: formatter.string(from: dayDate),
                blockedCount: blocked,
                emergencyCount: emergency
            )
        }
    }

    /// Calculates consecutive days ending today (or yesterday) without over-quota emergency breaches.
    public static func currentStreakDays(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        guard !state.monitoredApps.isEmpty else { return 0 }
        let earliestDate = state.monitoredApps.map(\.createdAt).min() ?? date
        let startDay = calendar.startOfDay(for: earliestDate)
        let today = calendar.startOfDay(for: date)

        var streak = 0
        var cursor = today
        while cursor >= startDay && streak < 365 {
            let overQuotaCount = state.emergencyLogs.filter {
                calendar.isDate($0.timestamp, inSameDayAs: cursor) && $0.wasOverQuota
            }.count
            if overQuotaCount > 0 {
                break
            }
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return max(1, streak)
    }

    public static func nextRestrictionTransition(
        in state: PhonebiaState,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> (isCurrentlyRestricted: Bool, nextChangeDate: Date?, activeTitle: String?) {
        let enabledApps = state.monitoredApps.filter(\.isEnabled)
        guard !enabledApps.isEmpty else {
            return (false, nil, nil)
        }

        if let quickLock = state.quickLock, quickLock.endsAt > date {
            return (true, quickLock.endsAt, "即時專注鎖定")
        }

        let activeRules = state.schedules.filter { $0.isActive(at: date, calendar: calendar) }
        if let firstActive = activeRules.first {
            let endDate = nextOccurrence(ofMinute: firstActive.endMinute, after: date, calendar: calendar)
            return (true, endDate, firstActive.title)
        }

        // Find earliest upcoming enabled rule start within the next 7 days
        var earliestStart: (date: Date, title: String)?
        let enabledRules = state.schedules.filter { $0.isEnabled && !$0.weekdays.isEmpty }
        for dayOffset in 0..<7 {
            guard let candidateDay = calendar.date(byAdding: .day, value: dayOffset, to: date) else { continue }
            let weekday = calendar.component(.weekday, from: candidateDay)
            for rule in enabledRules where rule.weekdays.contains(weekday) {
                var comps = calendar.dateComponents([.year, .month, .day], from: candidateDay)
                comps.hour = rule.startMinute / 60
                comps.minute = rule.startMinute % 60
                comps.second = 0
                if let startDate = calendar.date(from: comps), startDate > date {
                    if earliestStart == nil || startDate < earliestStart!.date {
                        earliestStart = (startDate, rule.title)
                    }
                }
            }
        }

        return (false, earliestStart?.date, earliestStart?.title)
    }

    private static func nextOccurrence(ofMinute minute: Int, after date: Date, calendar: Calendar) -> Date? {
        var comps = calendar.dateComponents([.year, .month, .day], from: date)
        comps.hour = minute / 60
        comps.minute = minute % 60
        comps.second = 0
        guard let todayCandidate = calendar.date(from: comps) else { return nil }
        if todayCandidate > date {
            return todayCandidate
        }
        return calendar.date(byAdding: .day, value: 1, to: todayCandidate)
    }
}

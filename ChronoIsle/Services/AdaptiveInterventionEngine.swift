import Foundation

public struct CategoryEffectivenessStat: Identifiable, Hashable, Sendable {
    public let category: WarningCopyCategory
    public let trials: Int
    public let cleanStops: Int
    public let rebounds: Int
    public let averageExposureSeconds: Double
    public let effectivenessScore: Double
    public let statusLabel: String

    public var id: String { category.rawValue }
}

public struct HourRiskProfile: Identifiable, Hashable, Sendable {
    public let hour: Int
    public let breachCount: Int
    public let reboundCount: Int
    public let reboundRate: Double
    public let isAdaptiveHighRisk: Bool

    public var id: Int { hour }
}

public enum AdaptiveInterventionEngine {
    public static let reboundWindowSeconds: TimeInterval = 30 * 60

    public static func categoryStats(from history: [BreachEvent]) -> [CategoryEffectivenessStat] {
        let labeled = history.filter { $0.outcome != .bypassedForCall }

        return WarningCopyCategory.allCases.map { category in
            let matching = labeled.filter { $0.quoteCategoryRaw == category.rawValue }
            let trials = matching.count

            var cleanStops = 0
            var rebounds = 0
            var totalExposure = 0
            var fastCleanStops = 0

            for event in matching {
                totalExposure += event.exposureSeconds
                let didRebound = event.reboundedWithin30m ?? (event.outcome == .escalatedToEmergency)
                if didRebound {
                    rebounds += 1
                } else if event.outcome.countsAsBlocked {
                    cleanStops += 1
                    if event.exposureSeconds <= 15 {
                        fastCleanStops += 1
                    }
                }
            }

            let baseScore = Double(cleanStops + 1) / Double(trials + 2)
            let fastBonus = trials > 0 ? (Double(fastCleanStops) / Double(trials)) * 0.08 : 0.0
            let score = max(0.05, min(0.99, baseScore + fastBonus))
            let avgExposure = trials > 0 ? Double(totalExposure) / Double(trials) : 0.0

            let statusLabel: String
            if trials < 2 {
                statusLabel = "探索樣本中"
            } else if score >= 0.72 {
                statusLabel = "高清醒效力"
            } else if score >= 0.50 {
                statusLabel = "表現穩定"
            } else {
                statusLabel = "漸趨麻木・已降權"
            }

            return CategoryEffectivenessStat(
                category: category,
                trials: trials,
                cleanStops: cleanStops,
                rebounds: rebounds,
                averageExposureSeconds: avgExposure,
                effectivenessScore: score,
                statusLabel: statusLabel
            )
        }
        .sorted { lhs, rhs in
            if abs(lhs.effectivenessScore - rhs.effectivenessScore) > 0.001 {
                return lhs.effectivenessScore > rhs.effectivenessScore
            }
            return lhs.trials > rhs.trials
        }
    }

    public static func highRiskHours(
        from history: [BreachEvent],
        calendar: Calendar = .current
    ) -> [HourRiskProfile] {
        var counts = Array(repeating: 0, count: 24)
        var rebounds = Array(repeating: 0, count: 24)

        for event in history where event.outcome != .bypassedForCall {
            let hour = calendar.component(.hour, from: event.triggeredAt)
            guard (0..<24).contains(hour) else { continue }
            counts[hour] += 1
            let didRebound = event.reboundedWithin30m ?? (event.outcome == .escalatedToEmergency)
            if didRebound {
                rebounds[hour] += 1
            }
        }

        return (0..<24).map { hour in
            let count = counts[hour]
            let rebound = rebounds[hour]
            let rate = count > 0 ? Double(rebound) / Double(count) : 0.0
            let highRisk = (count >= 3 && rate >= 0.50) || count >= 5
            return HourRiskProfile(
                hour: hour,
                breachCount: count,
                reboundCount: rebound,
                reboundRate: rate,
                isAdaptiveHighRisk: highRisk
            )
        }
    }

    public static func adaptiveHourBonus(
        for date: Date,
        history: [BreachEvent],
        enabled: Bool,
        calendar: Calendar = .current
    ) -> Int {
        guard enabled else { return 0 }
        let hour = calendar.component(.hour, from: date)
        let profiles = highRiskHours(from: history, calendar: calendar)
        return profiles.first(where: { $0.hour == hour })?.isAdaptiveHighRisk == true ? 1 : 0
    }

    public static func pickAdaptiveWarningCopy(
        settings: AlarmSettings,
        history: [BreachEvent],
        avoiding previous: String? = nil,
        randomUnit: Double? = nil
    ) -> (headline: String, badge: String, category: WarningCopyCategory?) {
        let enabledCategories = WarningCopyCategory.allCases.filter {
            settings.enabledQuoteCategories.contains($0)
        }

        let customPool = settings.customQuotes
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if enabledCategories.isEmpty {
            if !customPool.isEmpty {
                let filtered = customPool.filter { $0 != previous }
                let picked = (filtered.isEmpty ? customPool : filtered).randomElement() ?? customPool[0]
                return (picked, "CUSTOM", nil)
            }
            let fallback = settings.pickWarningCopy(avoiding: previous)
            return (fallback.headline, fallback.badge, nil)
        }

        let stats = categoryStats(from: history)
        let enabledStats = stats.filter { settings.enabledQuoteCategories.contains($0.category) }
        let totalTrials = enabledStats.reduce(0) { $0 + $1.trials }

        let u = randomUnit.map { max(0.0, min(0.999999, $0)) } ?? Double.random(in: 0.0..<1.0)

        // Include custom quotes ~25% of the time if user added them
        if !customPool.isEmpty && u < 0.25 {
            let filtered = customPool.filter { $0 != previous }
            let picked = (filtered.isEmpty ? customPool : filtered).randomElement() ?? customPool[0]
            return (picked, "CUSTOM", nil)
        }

        let chosenCategory: WarningCopyCategory
        if settings.adaptiveLearningEnabled && totalTrials >= 3 && !enabledStats.isEmpty {
            // 20% exploration vs 80% weighted exploitation (with floor 0.15 so nothing is starved)
            let exploreRoll = randomUnit ?? Double.random(in: 0.0..<1.0)
            if exploreRoll < 0.20 {
                let idx = min(enabledCategories.count - 1, Int(exploreRoll / 0.20 * Double(enabledCategories.count)))
                chosenCategory = enabledCategories[idx]
            } else {
                let weighted = enabledStats.map { ($0.category, max(0.15, pow($0.effectivenessScore, 2.0))) }
                let totalWeight = weighted.reduce(0.0) { $0 + $1.1 }
                var cursor = u * totalWeight
                var picked = weighted[0].0
                for (cat, weight) in weighted {
                    cursor -= weight
                    if cursor <= 0 {
                        picked = cat
                        break
                    }
                }
                chosenCategory = picked
            }
        } else {
            let idx = min(enabledCategories.count - 1, Int(u * Double(enabledCategories.count)))
            chosenCategory = enabledCategories[idx]
        }

        let quotes = chosenCategory.quotes
        let filtered = quotes.filter { $0 != previous }
        let chosenQuote = (filtered.isEmpty ? quotes : filtered).randomElement()
            ?? quotes.first
            ?? settings.customHeadline

        return (chosenQuote, chosenCategory.badgeCode, chosenCategory)
    }
}

import Foundation

public struct TriggerHotspot: Identifiable, Hashable, Sendable {
    public let startHour: Int
    public let endHour: Int
    public let topAppName: String
    public let breachCount: Int
    public let suggestedRuleTitle: String
    public let hasCoveringSchedule: Bool

    public var id: String { "\(startHour)-\(endHour)-\(topAppName)" }

    public var formattedWindow: String {
        String(format: "%02d:00–%02d:00", startHour, endHour % 24)
    }
}

public struct ImpulseFunnelMetrics: Hashable, Sendable {
    public let totalTriggers: Int
    public let graceAborts: Int
    public let studyRedirects: Int
    public let calmDismissals: Int
    public let emergencyPasses: Int
    public let selfBrakeRate: Double
    public let weekOverWeekDeltaPercent: Int?
}

public struct HonestyDriftMetrics: Hashable, Sendable {
    public let trackedSessionCount: Int
    public let declaredMinutes: Int
    public let actualMinutes: Int
    public let overstayMinutes: Int
    public let reclaimedFocusHours: Double
}

public struct FocusChronotypeMetrics: Hashable, Sendable {
    public let totalSessions: Int
    public let completionRate: Double
    public let bestTimeBandLabel: String
    public let bestDurationBracketLabel: String
}

public struct LearningDividendMetrics: Hashable, Sendable {
    public let studyRedirectCount: Int
    public let doubleBonusCredits: Int
    public let estimatedStudyMinutes: Int
    public let flashcardsMasteredCount: Int
    public let totalFlashcardReviews: Int
}

public struct IsleYearInReviewSummary: Hashable, Sendable {
    public let year: Int
    public let mayorTitle: String
    public let totalFocusMinutes: Int
    public let totalFocusSessions: Int
    public let totalBlockedImpulses: Int
    public let selfBrakePercent: Int
    public let topNemesisAppName: String
    public let topNemesisBreaches: Int
    public let studyRedirectCount: Int
    public let flashcardReviews: Int
    public let bestStreakDays: Int
    public let discoveredBuildingCount: Int
    public let totalCatalogCount: Int
    public let totalGiftsUnboxed: Int
    public let totalRuinsRepaired: Int
    public let highestRarity: BuildingRarity
    public let signatureBuilding: IsleBuildingInstance?
}

public enum BehaviorAnalyticsEngine {
    public static func computeTriggerHotspots(
        in state: PhonebiaState,
        calendar: Calendar = .current
    ) -> [TriggerHotspot] {
        let validEvents = state.breachHistory.filter { $0.outcome != .bypassedForCall }
        guard !validEvents.isEmpty else { return [] }

        var bandCounts: [Int: Int] = [:]
        var bandApps: [Int: [String: Int]] = [:]

        for event in validEvents {
            let hour = calendar.component(.hour, from: event.triggeredAt)
            let bandStart = (hour / 2) * 2
            bandCounts[bandStart, default: 0] += 1
            bandApps[bandStart, default: [:]][event.appName, default: 0] += 1
        }

        let sortedBands = bandCounts.sorted { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value > rhs.value }
            return lhs.key < rhs.key
        }

        return sortedBands.prefix(2).compactMap { bandStart, count in
            guard count >= 2 else { return nil }
            let endHour = (bandStart + 2) % 24
            let topApp = bandApps[bandStart]?.max { $0.value < $1.value }?.key ?? "受控 App"
            let midMin = bandStart * 60 + 60

            let hasCoveringSchedule = state.schedules.contains { rule in
                guard rule.isEnabled else { return false }
                let s = rule.startMinute
                let e = rule.endMinute
                if e > s {
                    return midMin >= s && midMin < e
                } else {
                    return midMin >= s || midMin < e
                }
            }

            let formattedStart = String(format: "%02d", bandStart)
            let formattedEnd = String(format: "%02d", endHour)
            return TriggerHotspot(
                startHour: bandStart,
                endHour: bandStart + 2,
                topAppName: topApp,
                breachCount: count,
                suggestedRuleTitle: "高危時段防護（\(formattedStart):00–\(formattedEnd):00）",
                hasCoveringSchedule: hasCoveringSchedule
            )
        }
    }

    public static func computeImpulseFunnel(
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> ImpulseFunnelMetrics {
        let relevant = state.breachHistory.filter { $0.outcome != .bypassedForCall }
        let total = relevant.count

        let graceAborts = relevant.filter { $0.outcome == .abortedInGraceWindow }.count
        let studyRedirects = relevant.filter { $0.outcome == .redirectedToStudy }.count
        let calmDismissals = relevant.filter { $0.outcome == .dismissed }.count
        let emergencyPasses = relevant.filter { $0.outcome == .escalatedToEmergency }.count

        let blocked = graceAborts + studyRedirects + calmDismissals
        let selfBrakeRate = total > 0 ? Double(blocked) / Double(total) : 1.0

        let startToday = calendar.startOfDay(for: now)
        let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: startToday) ?? now.addingTimeInterval(-7 * 86400)
        let fourteenDaysAgo = calendar.date(byAdding: .day, value: -14, to: startToday) ?? now.addingTimeInterval(-14 * 86400)

        let thisWeek = relevant.filter { $0.triggeredAt >= sevenDaysAgo }
        let prevWeek = relevant.filter { $0.triggeredAt >= fourteenDaysAgo && $0.triggeredAt < sevenDaysAgo }

        let delta: Int?
        if thisWeek.count >= 2 && prevWeek.count >= 2 {
            let thisRate = Double(thisWeek.filter { $0.outcome.countsAsBlocked }.count) / Double(thisWeek.count)
            let prevRate = Double(prevWeek.filter { $0.outcome.countsAsBlocked }.count) / Double(prevWeek.count)
            delta = Int(round((thisRate - prevRate) * 100.0))
        } else {
            delta = nil
        }

        return ImpulseFunnelMetrics(
            totalTriggers: total,
            graceAborts: graceAborts,
            studyRedirects: studyRedirects,
            calmDismissals: calmDismissals,
            emergencyPasses: emergencyPasses,
            selfBrakeRate: selfBrakeRate,
            weekOverWeekDeltaPercent: delta
        )
    }

    public static func computeHonestyDrift(in state: PhonebiaState) -> HonestyDriftMetrics {
        let records = state.usageRecords
        let actualMinutes = records.reduce(0) { $0 + $1.durationSeconds } / 60
        let declaredMinutes = state.emergencyLogs.reduce(0) { $0 + $1.durationMinutes }
        let overstay = max(0, actualMinutes - declaredMinutes)
        let focusMinutes = state.completedFocusReels.reduce(0) { $0 + $1.durationMinutes }
        return HonestyDriftMetrics(
            trackedSessionCount: records.count,
            declaredMinutes: declaredMinutes,
            actualMinutes: actualMinutes,
            overstayMinutes: overstay,
            reclaimedFocusHours: Double(focusMinutes) / 60.0
        )
    }

    public static func computeFocusChronotype(
        in state: PhonebiaState,
        calendar: Calendar = .current
    ) -> FocusChronotypeMetrics {
        let sessions = state.completedFocusReels
        guard !sessions.isEmpty else {
            return FocusChronotypeMetrics(
                totalSessions: 0,
                completionRate: 0.0,
                bestTimeBandLabel: "樣本累積中",
                bestDurationBracketLabel: "建議 25 分鐘開工"
            )
        }

        let completed = sessions.filter(\.completedNormally).count
        let completionRate = Double(completed) / Double(sessions.count)

        let bands: [(label: String, hours: ClosedRange<Int>)] = [
            ("清晨（05–09）", 5...8),
            ("上午（09–12）", 9...11),
            ("午後（12–18）", 12...17),
            ("晚間（18–23）", 18...22),
            ("深夜（23–05）", 23...23)
        ]

        var bestBand = "全時段"
        var bestBandMinutes = -1
        for band in bands {
            let mins = sessions.filter { s in
                let h = calendar.component(.hour, from: s.startedAt)
                if band.label.hasPrefix("深夜") { return h >= 23 || h < 5 }
                return band.hours.contains(h)
            }.reduce(0) { $0 + $1.durationMinutes }
            if mins > bestBandMinutes {
                bestBandMinutes = mins
                bestBand = band.label
            }
        }

        let brackets: [(label: String, range: ClosedRange<Int>)] = [
            ("15–25 分鐘快閃工期", 1...29),
            ("30–45 分鐘黃金工期", 30...49),
            ("50+ 分鐘大型建築", 50...300)
        ]
        var bestBracket = "25 分鐘標準工期"
        var bestBracketCount = -1
        for bracket in brackets {
            let count = sessions.filter { $0.completedNormally && bracket.range.contains($0.durationMinutes) }.count
            if count > bestBracketCount {
                bestBracketCount = count
                bestBracket = bracket.label
            }
        }

        return FocusChronotypeMetrics(
            totalSessions: sessions.count,
            completionRate: completionRate,
            bestTimeBandLabel: bestBandMinutes > 0 ? bestBand : "樣本累積中",
            bestDurationBracketLabel: bestBracketCount > 0 ? bestBracket : "建議 25 分鐘開工"
        )
    }

    public static func computeLearningDividend(in state: PhonebiaState) -> LearningDividendMetrics {
        let redirects = state.breachHistory.filter { $0.outcome == .redirectedToStudy }.count
        let doubleCredits = state.totalDoubleBonusCredits
        let estimatedStudyMinutes = doubleCredits * 3 + max(0, redirects - doubleCredits) * 2
        let allCards = state.flashcardDecks.flatMap(\.cards)
        let mastered = allCards.filter { $0.repetitions >= 2 && $0.intervalDays >= 3 }.count
        let totalReviews = allCards.reduce(0) { $0 + $1.repetitions }
        return LearningDividendMetrics(
            studyRedirectCount: redirects,
            doubleBonusCredits: doubleCredits,
            estimatedStudyMinutes: estimatedStudyMinutes,
            flashcardsMasteredCount: mastered,
            totalFlashcardReviews: totalReviews
        )
    }

    public static func buildYearInReview(
        in state: PhonebiaState,
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> IsleYearInReviewSummary {
        let year = calendar.component(.year, from: now)
        let yearSessions = state.completedFocusReels.filter { calendar.component(.year, from: $0.startedAt) == year }
        let yearBreaches = state.breachHistory.filter {
            calendar.component(.year, from: $0.triggeredAt) == year && $0.outcome != .bypassedForCall
        }

        let focusMinutes = yearSessions.reduce(0) { $0 + $1.durationMinutes }
        let blockedCount = yearBreaches.filter { $0.outcome.countsAsBlocked }.count
        let selfBrakePct = yearBreaches.isEmpty
            ? 100
            : Int(round(Double(blockedCount) / Double(yearBreaches.count) * 100.0))

        var appCounts: [String: Int] = [:]
        for event in yearBreaches { appCounts[event.appName, default: 0] += 1 }
        let topNemesis = appCounts.max { $0.value < $1.value }

        let dividend = computeLearningDividend(in: state)
        let streak = RuleEngine.currentStreakDays(in: state, at: now, calendar: calendar)
        let intact = state.isleWorld.intactBuildings
        let highestRarity = intact.max { $0.definition.rarity.tierRank < $1.definition.rarity.tierRank }?.definition.rarity ?? .ed1Common
        let signature = intact.max {
            if $0.definition.rarity.tierRank != $1.definition.rarity.tierRank {
                return $0.definition.rarity.tierRank < $1.definition.rarity.tierRank
            }
            return $0.unlockedAt > $1.unlockedAt
        }

        let title: String
        if focusMinutes >= 1200 || highestRarity == .ed4Wonder {
            title = "奇蹟金頂・傳奇島嶼市長"
        } else if dividend.studyRedirectCount >= 5 {
            title = "衝動煉金術師・學霸領航員"
        } else if state.isleWorld.totalRuinsRepaired >= 3 || blockedCount >= 20 {
            title = "災後重建王・怪獸終結者"
        } else if focusMinutes >= 120 {
            title = "浮空新銳建築師"
        } else {
            title = "微縮奇蹟島・開拓見習生"
        }

        return IsleYearInReviewSummary(
            year: year,
            mayorTitle: title,
            totalFocusMinutes: focusMinutes,
            totalFocusSessions: yearSessions.count,
            totalBlockedImpulses: blockedCount,
            selfBrakePercent: selfBrakePct,
            topNemesisAppName: topNemesis?.key ?? "尚無宿敵 App",
            topNemesisBreaches: topNemesis?.value ?? 0,
            studyRedirectCount: dividend.studyRedirectCount,
            flashcardReviews: dividend.totalFlashcardReviews,
            bestStreakDays: streak,
            discoveredBuildingCount: state.isleWorld.discoveredKeys.count,
            totalCatalogCount: IsleBuildingCatalog.allEntries.count,
            totalGiftsUnboxed: state.isleWorld.totalGiftsUnboxed,
            totalRuinsRepaired: state.isleWorld.totalRuinsRepaired,
            highestRarity: highestRarity,
            signatureBuilding: signature
        )
    }
}

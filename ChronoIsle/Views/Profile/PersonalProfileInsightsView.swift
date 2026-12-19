import Charts
import SwiftUI

public struct PersonalProfileInsightsView: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showSettingsSheet = false
    @State private var now = Date()
    @State private var addedHotspotIDs: Set<String> = []

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    mayorProfileCard
                    honestSummaryKPIs
                    triggerFingerprintSection
                    impulseFunnelSection
                    adaptiveLearningSection
                    focusChronotypeAndAssetsSection
                    sevenDayChartSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .isleScrollEdgeSafe()
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("市長與洞察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    .accessibilityLabel("設定")
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                IsleSettingsSheet()
            }
            .onAppear { now = Date() }
        }
    }

    private var mayorProfileCard: some View {
        let yearSummary = BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now)
        let streak = RuleEngine.currentStreakDays(in: store.state, at: now)
        return IsleCard {
            VStack(alignment: .leading, spacing: 12) {
                IsleSectionHeader("MAYOR PROFILE", title: yearSummary.mayorTitle, trailing: "\(streak) 天連勝")

                if let birthYear = store.state.mayorProfile.userBirthYear {
                    let lived = LifeWeeksCalculator.livedWeeks(birthYear: birthYear, now: now)
                    let total = LifeWeeksCalculator.totalLifeWeeks
                    let pct = min(1.0, max(0.0, Double(lived) / Double(total)))
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("人生 4000 週進度")
                                .font(IsleTheme.body(12))
                                .foregroundStyle(IsleTheme.mistSecondary)
                            Spacer()
                            Text("\(lived) / \(total) 週（剩餘 \(max(0, total - lived)) 週）")
                                .font(IsleTheme.numeric(12, weight: .semibold))
                                .foregroundStyle(IsleTheme.dawnAmber)
                        }
                        ProgressView(value: pct).tint(IsleTheme.dawnAmber)
                    }
                } else {
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Label("設定出生年份，開啟 4000 週島嶼年鑑 →", systemImage: "calendar")
                            .font(IsleTheme.body(13, weight: .medium))
                            .foregroundStyle(IsleTheme.skyCyan)
                    }
                }

                HStack(spacing: 12) {
                    Text("已解鎖 \(yearSummary.discoveredBuildingCount) / \(yearSummary.totalCatalogCount) 棟")
                        .font(IsleTheme.numeric(12))
                        .foregroundStyle(IsleTheme.islandMint)
                    Text("·").foregroundStyle(IsleTheme.mistSecondary)
                    Text("已修復 \(yearSummary.totalRuinsRepaired) 棟廢墟")
                        .font(IsleTheme.numeric(12))
                        .foregroundStyle(IsleTheme.dawnAmber)
                }
            }
        }
    }

    private var honestSummaryKPIs: some View {
        let drift = BehaviorAnalyticsEngine.computeHonestyDrift(in: store.state)
        let sober = Int(round(RuleEngine.todaySoberRatio(in: store.state, at: now) * 100))
        return IsleCard {
            VStack(alignment: .leading, spacing: 12) {
                IsleSectionHeader("HONESTY LEDGER", title: "真實誠實對帳")
                HStack(spacing: 10) {
                    kpi("\(sober)%", "今日清醒", IsleTheme.islandMint)
                    kpi(String(format: "%.1fh", drift.reclaimedFocusHours), "奪回專注", IsleTheme.dawnAmber)
                    kpi("\(drift.overstayMinutes)m", "超時漂移", drift.overstayMinutes > 0 ? IsleTheme.breakingRed : IsleTheme.skyCyan)
                }
            }
        }
    }

    private var triggerFingerprintSection: some View {
        let hotspots = BehaviorAnalyticsEngine.computeTriggerHotspots(in: store.state)
        return IsleCard {
            VStack(alignment: .leading, spacing: 10) {
                IsleSectionHeader("HOTSPOTS", title: "高風險觸發時段")
                if hotspots.isEmpty {
                    Text("樣本累積中：系統會自動偵測你最常破戒的 2 小時區間，並建議一鍵建立防護排程。")
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.mistSecondary)
                } else {
                    ForEach(hotspots) { spot in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(spot.formattedWindow) · \(spot.topAppName)")
                                    .font(IsleTheme.display(14, weight: .bold))
                                    .foregroundStyle(IsleTheme.foamIvory)
                                Text("觸發 \(spot.breachCount) 次")
                                    .font(IsleTheme.body(11))
                                    .foregroundStyle(IsleTheme.mistSecondary)
                            }
                            Spacer()
                            if spot.hasCoveringSchedule || addedHotspotIDs.contains(spot.id) {
                                Text("已防護")
                                    .font(IsleTheme.eyebrow(10, weight: .bold))
                                    .foregroundStyle(IsleTheme.islandMint)
                            } else {
                                Button("一鍵加排程") {
                                    let rule = ScheduleRule(
                                        title: spot.suggestedRuleTitle,
                                        startMinute: spot.startHour * 60,
                                        endMinute: (spot.endHour % 24) * 60,
                                        weekdays: Weekday.allDays,
                                        appliesToAllApps: true,
                                        isEnabled: true
                                    )
                                    store.addSchedule(rule)
                                    addedHotspotIDs.insert(spot.id)
                                    HapticAlarmEngine.shared.playSuccessPulse()
                                }
                                .font(IsleTheme.display(12, weight: .bold))
                                .foregroundStyle(IsleTheme.deepOceanSlate)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(IsleTheme.dawnAmber)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
    }

    private var impulseFunnelSection: some View {
        let funnel = BehaviorAnalyticsEngine.computeImpulseFunnel(in: store.state, at: now)
        return IsleCard {
            VStack(alignment: .leading, spacing: 10) {
                IsleSectionHeader("IMPULSE FUNNEL", title: "衝動導流漏斗", trailing: "自制率 \(Int(round(funnel.selfBrakeRate * 100)))%")
                HStack(spacing: 8) {
                    kpi("\(funnel.graceAborts)", "緩衝退回", IsleTheme.skyCyan)
                    kpi("\(funnel.studyRedirects)", "導流讀書", IsleTheme.islandMint)
                    kpi("\(funnel.calmDismissals)", "練習擊退", IsleTheme.dawnAmber)
                    kpi("\(funnel.emergencyPasses)", "緊急放行", IsleTheme.sunsetCoral)
                }
            }
        }
    }

    private var adaptiveLearningSection: some View {
        let stats = AdaptiveInterventionEngine.categoryStats(from: store.state.breachHistory)
        let dividend = BehaviorAnalyticsEngine.computeLearningDividend(in: store.state)
        return IsleCard {
            VStack(alignment: .leading, spacing: 10) {
                IsleSectionHeader("ADAPTIVE & LEARNING", title: "防麻木學習與讀書紅利")
                Text("已導流讀書 \(dividend.studyRedirectCount) 次（估計 \(dividend.estimatedStudyMinutes)m）· 閃卡複習 \(dividend.totalFlashcardReviews) 次")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.islandMint)

                ForEach(stats.prefix(3)) { item in
                    HStack {
                        Text(item.category.displayName)
                            .font(IsleTheme.body(13, weight: .semibold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Spacer()
                        Text(item.statusLabel)
                            .font(IsleTheme.body(11))
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Text("\(Int(round(item.effectivenessScore * 100)))%")
                            .font(IsleTheme.numeric(12, weight: .bold))
                            .foregroundStyle(IsleTheme.dawnAmber)
                    }
                }
            }
        }
    }

    private var focusChronotypeAndAssetsSection: some View {
        let chrono = BehaviorAnalyticsEngine.computeFocusChronotype(in: store.state)
        return IsleCard {
            VStack(alignment: .leading, spacing: 8) {
                IsleSectionHeader("CHRONOTYPE", title: "專注生理時鐘")
                HStack {
                    Text("最佳開工時段")
                        .foregroundStyle(IsleTheme.mistSecondary)
                    Spacer()
                    Text(chrono.bestTimeBandLabel)
                        .foregroundStyle(IsleTheme.foamIvory)
                }.font(IsleTheme.body(13))
                HStack {
                    Text("最佳工期長度")
                        .foregroundStyle(IsleTheme.mistSecondary)
                    Spacer()
                    Text(chrono.bestDurationBracketLabel)
                        .foregroundStyle(IsleTheme.skyCyan)
                }.font(IsleTheme.body(13))
                HStack {
                    Text("完賽率")
                        .foregroundStyle(IsleTheme.mistSecondary)
                    Spacer()
                    Text("\(Int(round(chrono.completionRate * 100)))%")
                        .font(IsleTheme.numeric(13, weight: .bold))
                        .foregroundStyle(IsleTheme.islandMint)
                }.font(IsleTheme.body(13))
            }
        }
    }

    private var sevenDayChartSection: some View {
        let data = last7DaysData()
        return IsleCard {
            VStack(alignment: .leading, spacing: 10) {
                IsleSectionHeader("7-DAY BUILD", title: "近 7 日開工分鐘")
                Chart(data, id: \.label) { pt in
                    BarMark(
                        x: .value("日", pt.label),
                        y: .value("分鐘", pt.minutes)
                    )
                    .foregroundStyle(IsleTheme.dawnAmber.gradient)
                    .cornerRadius(4)
                }
                .frame(height: 140)
            }
        }
    }

    private func kpi(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value).font(IsleTheme.numeric(16, weight: .bold)).foregroundStyle(color)
            Text(label).font(IsleTheme.body(10)).foregroundStyle(IsleTheme.mistSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(IsleTheme.elevatedDeck.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func last7DaysData() -> [(label: String, minutes: Int)] {
        let cal = Calendar.current
        let fmt = DateFormatter()
        fmt.dateFormat = "M/d"
        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: now) ?? now
            let mins = store.state.completedFocusReels
                .filter { cal.isDate($0.startedAt, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationMinutes }
            return (label: fmt.string(from: day), minutes: mins)
        }
    }
}

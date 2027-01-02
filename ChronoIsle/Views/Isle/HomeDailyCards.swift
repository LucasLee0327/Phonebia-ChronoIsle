import SwiftUI

/// 首頁的「開始三步」：做完就自動消失，取代一打開就擋在前面的設定說明。
struct StarterStepsCard: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared

    private var hasOpenedGift: Bool { store.state.isleWorld.buildings.contains { !$0.isGiftBox } }
    private var hasFocused: Bool { !store.state.completedFocusReels.isEmpty || store.state.activeFocusSession != nil }

    static func isNeeded(in state: PhonebiaState, hasShortcut: Bool) -> Bool {
        !hasShortcut || state.completedFocusReels.isEmpty && state.activeFocusSession == nil
    }

    var body: some View {
        if Self.isNeeded(in: store.state, hasShortcut: store.hasAnyShortcutSetup) {
            IsleCard(borderColor: IsleTheme.dawnAmber.opacity(0.5)) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("開始三步")
                        .font(IsleTheme.display(17, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    step("點島上的禮物，拆開第一棟建築", done: hasOpenedGift)
                    step("在下面專注一次，15 分鐘就好", done: hasFocused)
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        HStack {
                            step("設定自動攔截（一次，約 3 分鐘）", done: store.hasAnyShortcutSetup)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(IsleTheme.dawnAmber)
                        }
                    }
                    .buttonStyle(.plain)
                    if !store.hasAnyShortcutSetup {
                        Text("還沒設定前，直接打開社群 App 不會被攔下。")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.mistSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func step(_ text: String, done: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? IsleTheme.islandMint : IsleTheme.mistSecondary)
            Text(text)
                .font(IsleTheme.body(14, weight: .medium))
                .foregroundStyle(done ? IsleTheme.mistSecondary : IsleTheme.foamIvory)
        }
    }
}

/// 今天的表現換到幾箱建築：分數怎麼來、差多少、什麼時候領。
struct DailyBoxesCard: View {
    let now: Date
    @State private var store = PhonebiaStore.shared

    var body: some View {
        let report = IsleDayReport(in: store.state, on: now)
        let pending = store.pendingBoxes(at: now)
        IsleCard(borderColor: store.canHarvest(at: now) ? IsleTheme.dawnAmber : IsleTheme.hairline) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("今天的建築禮盒")
                        .font(IsleTheme.display(16, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Spacer()
                    ForEach(0..<IsleDayReport.maxBoxes, id: \.self) { index in
                        Image(systemName: index < report.boxes ? "gift.fill" : "gift")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(index < report.boxes ? IsleTheme.dawnAmber : IsleTheme.mistSecondary.opacity(0.6))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("今天的建築禮盒，累積 \(report.boxes) 箱，最多 \(IsleDayReport.maxBoxes) 箱")
                ProgressView(value: Double(min(report.score, goal)), total: Double(goal))
                    .tint(IsleTheme.dawnAmber)
                VStack(spacing: 6) {
                    line("專注 \(report.focusMinutes) 分鐘", report.focusMinutes)
                    line("擊退 \(report.repelledCount) 次（計前 \(IsleDayReport.countedRepels) 次）", report.repelPoints)
                    line(cleanText(report), report.isClean ? IsleDayReport.cleanBonus : 0)
                }
                Text(hint(report, pending: pending))
                    .font(IsleTheme.body(12, weight: .medium))
                    .foregroundStyle(IsleTheme.skyCyan)
                if let queue {
                    Text(queue)
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
                if store.canHarvest(at: now) {
                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.harvestToday(now: now)
                    } label: {
                        Label("收工，領 \(pending) 箱", systemImage: "gift.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(IsleActionButtonStyle())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var goal: Int { IsleDayReport.thresholds.last ?? 1 }

    private func cleanText(_ report: IsleDayReport) -> String {
        if !store.hasAnyShortcutSetup { return "整天沒打開限制 App（要先設定自動攔截）" }
        return report.isClean ? "到現在都沒打開限制 App" : "今天打開過限制 App"
    }

    private func hint(_ report: IsleDayReport, pending: Int) -> String {
        let next = report.minutesToNextBox.map { "再專注 \($0) 分鐘，\(report.boxes == 0 ? "就有第一箱" : "多一箱")。" } ?? "今天滿箱了！"
        return pending > 0 ? next + "晚上 \(PhonebiaStore.harvestHour - 12) 點後可以領，沒領的隔天自動送上島。" : next
    }

    /// 下次結算已經確定會來的。
    private var queue: String? {
        let world = store.state.isleWorld
        var parts: [String] = []
        if !world.orders.isEmpty { parts.append("加蓋 \(world.orders.count) 棟") }
        if !world.pendingEggs.isEmpty { parts.append("彩蛋建築 \(world.pendingEggs.count) 棟") }
        return parts.isEmpty ? nil : "排隊中：" + parts.joined(separator: "、")
    }

    private func line(_ text: String, _ points: Int) -> some View {
        HStack {
            Text(text)
                .font(IsleTheme.body(13))
                .foregroundStyle(points > 0 ? IsleTheme.foamIvory : IsleTheme.mistSecondary)
            Spacer()
            Text("+\(points)")
                .font(IsleTheme.numeric(13, weight: .bold))
                .foregroundStyle(points > 0 ? IsleTheme.islandMint : IsleTheme.mistSecondary)
        }
    }
}

/// 真的要用社群時的正門：從這裡進去，不用先被攔一次。
struct SocialAccessCard: View {
    let now: Date
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared

    private var apps: [MonitoredApp] {
        store.state.monitoredApps.filter { $0.isEnabled && $0.websiteDomain == nil }
    }

    private var declinedToday: Int {
        PurposeGate.todayGrants(in: store.state, at: now).filter { $0.purpose == .nevermind }.count
    }

    var body: some View {
        if !apps.isEmpty {
            IsleCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("要用社群？從這裡進去")
                            .font(IsleTheme.display(16, weight: .bold))
                            .foregroundStyle(IsleTheme.foamIvory)
                        Spacer()
                        if store.state.openHours.asksPurpose {
                            Text("放鬆還剩 \(PurposeGate.remainingLeisureMinutes(in: store.state, at: now)) 分")
                                .font(IsleTheme.numeric(12, weight: .semibold))
                                .foregroundStyle(IsleTheme.dawnAmber)
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(apps) { app in
                                Button { open(app) } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: icon(for: app))
                                            .foregroundStyle(IsleTheme.islandMint)
                                        Text(app.name)
                                            .font(IsleTheme.body(14, weight: .semibold))
                                            .foregroundStyle(IsleTheme.foamIvory)
                                    }
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 11)
                                    .background(IsleTheme.elevatedDeck)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    if declinedToday > 0 {
                        Text("今天有 \(declinedToday) 次想開，最後決定不開。")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.islandMint)
                    }
                }
            }
        }
    }

    private func icon(for app: MonitoredApp) -> String {
        if store.state.activePasses.contains(where: { $0.appID == app.id && $0.isActive(at: now) }) { return "clock.fill" }
        return PurposeGate.isUnderRestriction(appID: app.id, in: store.state, at: now) ? "lock.fill" : app.symbolName
    }

    @Environment(\.openURL) private var openURL

    private func open(_ app: MonitoredApp) {
        HapticAlarmEngine.shared.playHardwareClick()
        let gate = PurposeGate.resolve(app: app, in: store.state)
        if gate.decision.isBlocked {
            router.routeToSilentEmergencyPass(forAppID: app.id)
        } else if gate.needsPurpose || app.launchURL == nil {
            router.purposeGateApp = app
        } else if let url = app.launchURL {
            openURL(url)
        }
    }
}

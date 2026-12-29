import Combine
import SwiftUI

public struct ChronoIsleHomeView: View {
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var now = Date()

    @State private var buildTitle: String = ""
    @State private var selectedMinutes: Int = 25
    @State private var showStopEarlyAlert: Bool = false

    @State private var inspectorTarget: IsleTileInspectorSheet.Target?
    @State private var selectedBuildingID: UUID?
    @State private var selectedTile: IsleTile?
    @State private var pendingMoveID: UUID?
    @State private var pendingUnboxID: UUID?
    @State private var reveal: IsleUnboxReveal?

    private let quickPresets = [15, 25, 45, 60]
    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init() {}

    private var activeFocus: FocusTimerSession? {
        guard let f = store.state.activeFocusSession, f.targetEndAt > now else { return nil }
        return f
    }

    private var resolvedTime: ResolvedTimeOfDay {
        store.state.isleWorld.timeOfDayPreference.resolved(at: now)
    }

    private var focus: IsleFocus { store.state.isleWorld.resolvedFocus(router.islandFocus) }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    rendererAndTimeBar
                    islandHeroStage
                    if let toast = store.statusBannerMessage {
                        toastStrip(toast)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                            .task(id: toast) {
                                // 訊息自動淡出；計時中途換了新訊息，這個 task 會被取消重算
                                try? await Task.sleep(for: .seconds(6))
                                guard !Task.isCancelled else { return }
                                withAnimation { dismissToast(toast) }
                            }
                    }
                    StarterStepsCard()
                    buildTimerCard
                    SocialAccessCard(now: now)
                    todayMetricsStrip
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 18)
            }
            .isleScrollEdgeSafe()
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .navigationTitle("今日島嶼")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button("上課／開會不出聲 · 1 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 60, now: now)
                        }
                        Button("上課／開會不出聲 · 2 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 120, now: now)
                        }
                        Button("上課／開會不出聲 · 4 小時") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.setMeetingSilentMode(minutes: 240, now: now)
                        }
                        if store.isMeetingSilentActive(at: now) {
                            Divider()
                            Button("恢復可以出聲", role: .destructive) {
                                store.setMeetingSilentMode(minutes: nil, now: now)
                            }
                        }
                    } label: {
                        Image(systemName: store.isMeetingSilentActive(at: now) ? "speaker.slash.fill" : "speaker.slash")
                            .foregroundStyle(store.isMeetingSilentActive(at: now) ? IsleTheme.islandMint : IsleTheme.foamIvory)
                    }
                    .accessibilityLabel("上課或開會時不出聲")

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.routeToSilentEmergencyPass(forAppID: nil)
                    } label: {
                        Image(systemName: "key")
                            .foregroundStyle(IsleTheme.foamIvory)
                    }
                    .accessibilityLabel("緊急通行")

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentOnboardingWizard = true
                    } label: {
                        Image(systemName: store.hasAnyShortcutSetup ? "bolt.shield" : "bolt.slash")
                            .foregroundStyle(store.hasAnyShortcutSetup ? IsleTheme.foamIvory : IsleTheme.dawnAmber)
                    }
                    .accessibilityLabel("自動攔截設定")
                }
            }
            .onAppear {
                selectedMinutes = store.state.mayorProfile.defaultBuildMinutes
            }
            .onReceive(ticker) { tick in
                now = tick
            }
            .sheet(item: $inspectorTarget, onDismiss: finishInspecting) { target in
                IsleTileInspectorSheet(
                    target: target,
                    onStartMove: { id in pendingMoveID = id },
                    onUnbox: { id in pendingUnboxID = id }
                )
            }
            .sheet(item: $reveal) { IsleUnboxRevealView(instance: $0.instance, isNewDiscovery: $0.isNewDiscovery) }
            .alert("確定提前停工？", isPresented: $showStopEarlyAlert) {
                Button("繼續施工", role: .cancel) {}
                Button("提前停工並解鎖", role: .destructive) {
                    HapticAlarmEngine.shared.playHardwareClick()
                    _ = store.stopBuildSessionEarly(now: now)
                }
            } message: {
                Text("未滿 1 分鐘不會記入今日專注；提前停工不會發放禮盒，並會同步解除本次鎖定。")
            }
        }
    }

    // MARK: - Style A / B Switcher & Time-of-Day

    private var rendererAndTimeBar: some View {
        HStack(spacing: 8) {
            Picker("渲染引擎", selection: Binding(
                get: { store.state.isleWorld.rendererStyle },
                set: {
                    HapticAlarmEngine.shared.playHardwareClick()
                    store.setRendererStyle($0)
                }
            )) {
                ForEach(IsleRendererStyle.allCases) { style in
                    Label(style.shortTitle, systemImage: style.symbolName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            Menu {
                ForEach(IsleTimeOfDay.allCases) { pref in
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        store.setTimeOfDayPreference(pref)
                    } label: {
                        if store.state.isleWorld.timeOfDayPreference == pref {
                            Label(pref.label, systemImage: "checkmark")
                        } else {
                            Text(pref.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: timeIcon)
                    Text(store.state.isleWorld.timeOfDayPreference.label)
                        .font(IsleTheme.display(12, weight: .semibold))
                }
                .foregroundStyle(IsleTheme.foamIvory)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(IsleTheme.elevatedDeck)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(IsleTheme.hairline, lineWidth: 0.7))
            }
        }
    }

    private var timeIcon: String {
        switch resolvedTime {
        case .dawn: return "sunrise.fill"
        case .day: return "sun.max.fill"
        case .dusk: return "sunset.fill"
        case .night: return "moon.stars.fill"
        }
    }

    // MARK: - Interactive Island Stage (3D SceneKit or 2.5D SpriteKit)

    private var islandHeroStage: some View {
        let world = store.state.isleWorld
        let gifts = world.unopenedGifts.count
        let ruins = world.ruinedBuildings.count

        return ZStack(alignment: .topLeading) {
            IsleStageView(
                style: world.rendererStyle,
                stage: IsleStage(
                    world: world,
                    timeOfDay: resolvedTime,
                    focus: focus,
                    selectedBuildingID: selectedBuildingID,
                    selectedTile: selectedTile
                ),
                onSelectBuilding: handleBuildingTap,
                onSelectTile: handleTileTap
            )
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(IsleTheme.hairline, lineWidth: 0.8)
            )

            // Top floating telemetry pills
            HStack(spacing: 6) {
                pillBadge("\(world.placedBuildings.count)/\(world.capacity) 棟", color: IsleTheme.islandMint)
                if gifts > 0 {
                    pillBadge("🎁 待拆 \(gifts)", color: IsleTheme.dawnAmber)
                }
                if ruins > 0 {
                    pillBadge("🔥 廢墟 \(ruins)", color: IsleTheme.breakingRed)
                }
                Spacer()
                Text(world.rendererStyle == .sky3D ? "拖曳旋轉俯視" : "拖曳平移海島")
                    .font(IsleTheme.body(10, weight: .medium))
                    .foregroundStyle(IsleTheme.foamIvory.opacity(0.88))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Capsule())
            }
            .padding(12)
        }
        .overlay(alignment: .bottom) { stageControls(world) }
    }

    /// 畫面底部：切換島嶼、擺設、擴建。
    private func stageControls(_ world: IsleWorldState) -> some View {
        HStack(spacing: 8) {
            if world.plots.count > 1 { IsleFocusMenu(world: world, focus: Binding(get: { focus }, set: { router.islandFocus = $0 })) }
            Spacer(minLength: 0)
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.layoutEditor = .init(focus: focus)
            } label: {
                Label("擺設", systemImage: "square.grid.3x3.square").isleStageChip()
            }
            .disabled(world.buildings.isEmpty)
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.presentExpansion = true
            } label: {
                let ready = IsleExpansion.canExpand(world)
                Label(ready ? "可以擴建了" : "擴建", systemImage: "plus.square.on.square")
                    .isleStageChip(
                        fill: ready ? IsleTheme.dawnAmber : Color.black.opacity(0.5),
                        foreground: ready ? IsleTheme.deepOceanSlate : IsleTheme.foamIvory
                    )
            }
        }
        .buttonStyle(.plain)
        .padding(12)
    }

    private func pillBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(IsleTheme.eyebrow(10, weight: .bold))
            .foregroundStyle(IsleTheme.foamIvory)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.32))
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(0.75), lineWidth: 0.8))
    }

    private func toastStrip(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .foregroundStyle(IsleTheme.dawnAmber)
            Text(text)
                .font(IsleTheme.body(12, weight: .medium))
                .foregroundStyle(IsleTheme.foamIvory)
                .lineLimit(2)
            Spacer()
            Button {
                withAnimation { dismissToast(text) }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2)
                    .foregroundStyle(IsleTheme.mistSecondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("關閉訊息")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(IsleTheme.elevatedDeck)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Build Timer Card

    private var buildTimerCard: some View {
        IsleCard(borderColor: activeFocus != nil ? IsleTheme.dawnAmber.opacity(0.6) : IsleTheme.hairline) {
            if let focus = activeFocus {
                VStack(alignment: .leading, spacing: 12) {
                    IsleSectionHeader("BUILDING IN PROGRESS", title: focus.title, trailing: "\(focus.durationMinutes) MIN")

                    HStack(alignment: .firstTextBaseline) {
                        Text(formatTimer(focus.remainingSeconds(at: now)))
                            .font(IsleTheme.heroDisplay(44, weight: .bold))
                            .foregroundStyle(IsleTheme.dawnAmber)
                        Spacer()
                        Button("提前停工") {
                            showStopEarlyAlert = true
                        }
                        .buttonStyle(IsleSecondaryButtonStyle())
                    }

                    ProgressView(value: focus.progress(at: now))
                        .tint(IsleTheme.dawnAmber)
                    Text("完工後將自動在空島空投 🎁 建築禮盒（≥15m 另免費修復 1 棟廢墟）。")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    IsleSectionHeader("BUILD TIMER", title: "開工建造計時器", trailing: "完工贈禮盒")

                    TextField("輸入這次工程名稱（例如：讀內科、寫報告）", text: $buildTitle)
                        .textFieldStyle(.plain)
                        .font(IsleTheme.body(14))
                        .foregroundStyle(IsleTheme.foamIvory)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(IsleTheme.deepOceanSlate)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(IsleTheme.hairline, lineWidth: 0.7))

                    HStack(spacing: 8) {
                        ForEach(quickPresets, id: \.self) { mins in
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedMinutes = mins
                            } label: {
                                Text("\(mins)m")
                                    .font(IsleTheme.numeric(13, weight: .bold))
                                    .foregroundStyle(selectedMinutes == mins ? IsleTheme.deepOceanSlate : IsleTheme.foamIvory)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(selectedMinutes == mins ? IsleTheme.dawnAmber : IsleTheme.elevatedDeck)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack {
                        Text("自訂長度")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.mistSecondary)
                        Spacer()
                        Stepper(value: $selectedMinutes, in: 5...180, step: 5) {
                            Text("\(selectedMinutes) 分鐘")
                                .font(IsleTheme.numeric(13, weight: .bold))
                                .foregroundStyle(IsleTheme.foamIvory)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .fixedSize()
                    }

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        _ = store.startBuildSession(title: buildTitle, durationMinutes: selectedMinutes, now: now)
                        buildTitle = ""
                    } label: {
                        Label("開始動工 \(selectedMinutes) 分鐘", systemImage: "hammer.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(IsleActionButtonStyle())
                }
            }
        }
    }

    // MARK: - Bottom Compact Metrics Strip

    private var todayMetricsStrip: some View {
        let soberPct = Int(round(RuleEngine.todaySoberRatio(in: store.state, at: now) * 100))
        let todayFocus = RuleEngine.todayFocusMinutes(in: store.state, at: now)
        let weekLabel: String
        if let birthYear = store.state.mayorProfile.userBirthYear {
            let lived = LifeWeeksCalculator.livedWeeks(birthYear: birthYear, now: now)
            weekLabel = "W\(lived)/4000"
        } else {
            weekLabel = "W\(LifeWeeksCalculator.currentWeekOfYear(now: now))/52"
        }

        return HStack(spacing: 10) {
            metricTile(label: "今日清醒", value: "\(soberPct)%", color: IsleTheme.islandMint)
            metricTile(label: "今日開工", value: "\(todayFocus)m", color: IsleTheme.dawnAmber)
            metricTile(label: "人生週數", value: weekLabel, color: IsleTheme.skyCyan)
        }
    }

    private func metricTile(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(IsleTheme.numeric(16, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(IsleTheme.body(11))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(IsleTheme.islandSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(IsleTheme.hairline, lineWidth: 0.6))
    }

    // MARK: - Actions

    /// 詳情關掉後取消選取框；要開箱的話，等這張 sheet 收完才能再彈揭曉畫面。
    private func finishInspecting() {
        selectedBuildingID = nil
        selectedTile = nil
        if let id = pendingUnboxID {
            pendingUnboxID = nil
            reveal = store.unboxForReveal(id: id)
        }
        if let id = pendingMoveID {
            pendingMoveID = nil
            router.layoutEditor = .init(focus: focus, carryingID: id)
        }
    }

    private func handleBuildingTap(_ id: UUID) {
        HapticAlarmEngine.shared.playHardwareClick()
        selectedBuildingID = id
        selectedTile = nil
        inspectorTarget = .building(id)
    }

    private func handleTileTap(_ tile: IsleTile) {
        if let existing = store.state.isleWorld.building(at: tile) {
            handleBuildingTap(existing.id)
            return
        }
        HapticAlarmEngine.shared.playHardwareClick()
        selectedBuildingID = nil
        selectedTile = tile
        inspectorTarget = .emptyTile(tile)
    }

    private func dismissToast(_ text: String) {
        if store.statusBannerMessage == text { store.statusBannerMessage = nil }
    }

    private func formatTimer(_ seconds: Int) -> String {
        IsleTimeFormat.countdown(seconds)
    }
}

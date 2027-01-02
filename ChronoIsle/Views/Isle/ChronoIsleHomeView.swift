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
            GeometryReader { geo in
                VStack(spacing: 10) {
                    statusRow
                    Spacer(minLength: 0)
                    if let toast = store.statusBannerMessage {
                        toastStrip(toast)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                            .task(id: toast) {
                                // 訊息自動淡出；計時中途換了新訊息，這個 task 會被取消重算
                                try? await Task.sleep(for: .seconds(6))
                                guard !Task.isCancelled else { return }
                                withAnimation { dismissToast(toast) }
                            }
                    }
                    if !router.isHomePanelOpen { stageControls }
                    panel(maxHeight: geo.size.height * 0.68)
                }
                .padding(.horizontal, 12)
                .padding(.top, 4)
                .padding(.bottom, 10)
            }
            .background { scenery.ignoresSafeArea() }
            .isleBarsOverScenery()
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
            .onTick { tick in
                now = tick
            }
            .sheet(item: $inspectorTarget, onDismiss: finishInspecting) { target in
                IsleTileInspectorSheet(
                    target: target,
                    onStartMove: { id in pendingMoveID = id },
                    onUnbox: { id in pendingUnboxID = id }
                )
            }
            .sheet(item: $reveal) { IsleUnboxRevealView(instance: $0.instance, isNewDiscovery: $0.isNewDiscovery, completesSeries: $0.completesSeries) }
            .alert("確定提前停工？", isPresented: $showStopEarlyAlert) {
                Button("繼續施工", role: .cancel) {}
                Button("提前停工並解鎖", role: .destructive) {
                    HapticAlarmEngine.shared.playHardwareClick()
                    _ = store.stopBuildSessionEarly(now: now)
                }
            } message: {
                Text("未滿 1 分鐘不會記入今日專注；提前停工的這一場不計入今天的建築禮盒，並會同步解除本次鎖定。")
            }
        }
    }

    // MARK: - 滿版風景

    /// 島嶼鋪滿整頁，延伸到狀態列與分頁列後面；其他東西都浮在上面。
    private var scenery: some View {
        let world = store.state.isleWorld
        return IsleStageView(
            style: world.rendererStyle,
            stage: IsleStage(
                world: world,
                timeOfDay: resolvedTime,
                focus: focus,
                selectedBuildingID: selectedBuildingID,
                selectedTile: selectedTile,
                lift: 40
            ),
            onSelectBuilding: handleBuildingTap,
            onSelectTile: handleTileTap
        )
        .overlay(alignment: .top) {
            // 天空再亮，標題與圖示也看得清楚
            LinearGradient(colors: [IsleTheme.deepOceanSlate.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 170)
                .allowsHitTesting(false)
        }
    }

    /// 左邊是島上的數字，右邊換畫風與時段。
    private var statusRow: some View {
        let world = store.state.isleWorld
        let gifts = world.unopenedGifts.count
        let ruins = world.ruinedBuildings.count
        return HStack(spacing: 6) {
            pillBadge("\(world.placedBuildings.count) 棟 · \(world.usedTiles)/\(world.capacity) 格", color: IsleTheme.islandMint)
            if gifts > 0 {
                pillBadge("🎁 待拆 \(gifts)", color: IsleTheme.dawnAmber)
            }
            if ruins > 0 {
                pillBadge("🔥 廢墟 \(ruins)", color: IsleTheme.breakingRed)
            }
            Spacer(minLength: 0)
            styleMenu
            timeMenu
        }
    }

    private var styleMenu: some View {
        Menu {
            Picker("畫風", selection: Binding(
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
        } label: {
            Label(store.state.isleWorld.rendererStyle == .sky3D ? "3D" : "2.5D", systemImage: store.state.isleWorld.rendererStyle.symbolName)
                .lineLimit(1)
                .fixedSize()
                .isleStageChip()
        }
        .accessibilityLabel("切換畫風，目前是\(store.state.isleWorld.rendererStyle.shortTitle)")
    }

    private var timeMenu: some View {
        Menu {
            Picker("時段", selection: Binding(
                get: { store.state.isleWorld.timeOfDayPreference },
                set: {
                    HapticAlarmEngine.shared.playHardwareClick()
                    store.setTimeOfDayPreference($0)
                }
            )) {
                ForEach(IsleTimeOfDay.allCases) { Text($0.label).tag($0) }
            }
        } label: {
            Image(systemName: timeIcon).isleStageChip()
        }
        .accessibilityLabel("切換時段，目前是\(store.state.isleWorld.timeOfDayPreference.label)")
    }

    private var timeIcon: String {
        switch resolvedTime {
        case .dawn: return "sunrise.fill"
        case .day: return "sun.max.fill"
        case .dusk: return "sunset.fill"
        case .night: return "moon.stars.fill"
        }
    }

    // MARK: - 下方面板

    /// 平常只露出一行，風景才不會被蓋住；點一下或往上滑就拉開。
    private func panel(maxHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            panelHeader
            if router.isHomePanelOpen {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        StarterStepsCard()
                        buildTimerCard
                        DailyBoxesCard(now: now)
                        SocialAccessCard(now: now)
                        todayMetricsStrip
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 14)
                }
                .scrollDismissesKeyboard(.interactively)
                .frame(height: max(120, maxHeight))
                .transition(.opacity)
            }
        }
        .background(IsleTheme.deepOceanSlate.opacity(0.86))
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(IsleTheme.hairline, lineWidth: 0.8))
    }

    private var panelHeader: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(IsleTheme.mistSecondary.opacity(0.6))
                .frame(width: 36, height: 4)
            HStack(spacing: 10) {
                Image(systemName: "hammer.fill")
                    .foregroundStyle(IsleTheme.dawnAmber)
                VStack(alignment: .leading, spacing: 2) {
                    Text(activeFocus.map { "施工中 · \($0.title)" } ?? "開始動工")
                        .font(IsleTheme.display(15, weight: .bold))
                        .foregroundStyle(IsleTheme.foamIvory)
                    Text(panelHint)
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                if let activeFocus {
                    Text(formatTimer(activeFocus.remainingSeconds(at: now)))
                        .font(IsleTheme.numeric(17, weight: .bold))
                        .foregroundStyle(IsleTheme.dawnAmber)
                }
                Image(systemName: router.isHomePanelOpen ? "chevron.down" : "chevron.up")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(IsleTheme.mistSecondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .contentShape(Rectangle())
        .onTapGesture { setPanel(open: !router.isHomePanelOpen) }
        .gesture(DragGesture(minimumDistance: 12).onEnded { drag in
            if abs(drag.translation.height) > 24 { setPanel(open: drag.translation.height < 0) }
        })
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(router.isHomePanelOpen ? "收起面板" : "打開面板")
        .accessibilityAction { setPanel(open: !router.isHomePanelOpen) }
    }

    private var panelHint: String {
        if store.canHarvest(at: now) { return "今天的 \(store.pendingBoxes(at: now)) 箱建築可以領了" }
        if activeFocus != nil { return "完工後計入今天的建築禮盒" }
        if !store.state.isleWorld.buildings.contains(where: { !$0.isGiftBox }) { return "先點島上的禮物，拆開第一棟建築" }
        if !store.hasAnyShortcutSetup { return "還沒設定自動攔截，點這裡看步驟" }
        let report = IsleDayReport(in: store.state, on: now)
        return "今天累積 \(report.boxes)/\(IsleDayReport.maxBoxes) 箱建築 · 專注 \(report.focusMinutes) 分鐘"
    }

    private func setPanel(open: Bool) {
        guard open != router.isHomePanelOpen else { return }
        HapticAlarmEngine.shared.playHardwareClick()
        withAnimation(.snappy(duration: 0.3)) { router.isHomePanelOpen = open }
    }

    /// 面板上方：切換板塊、擺設、擴建。
    private var stageControls: some View {
        let world = store.state.isleWorld
        return HStack(spacing: 8) {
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
    }

    private func pillBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(IsleTheme.eyebrow(10, weight: .bold))
            .foregroundStyle(IsleTheme.foamIvory)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .fixedSize()
            .background(color.opacity(0.32), in: Capsule())
            .background(Color.black.opacity(0.4), in: Capsule())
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
                    Text("做滿時間就計入今天的 🎁 建築禮盒（≥15 分鐘另免費修復 1 棟廢墟）。")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    IsleSectionHeader("BUILD TIMER", title: "開工建造計時器", trailing: "累積禮盒")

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

private extension View {
    /// 導覽列透明，讓風景延伸到最上面。iOS 26 的分頁列本來就是浮動玻璃；更早的系統要補上底色，圖示才看得清楚。
    @ViewBuilder
    func isleBarsOverScenery() -> some View {
        let clear = toolbarBackground(.hidden, for: .navigationBar)
        if #available(iOS 26.0, *) {
            clear
        } else {
            clear
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
        }
    }
}

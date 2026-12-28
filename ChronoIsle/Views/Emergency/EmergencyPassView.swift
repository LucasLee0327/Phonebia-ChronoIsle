import Combine
import SwiftUI

public struct EmergencyPassView: View {
    private enum FlowStage: Equatable {
        case configureRequest
        case coolingDown(total: Int, remaining: Int)
        case verificationGate
        case passIssued(UUID)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared

    public let isPresentedAsSheet: Bool

    @State private var selectedAppID: UUID?
    @State private var selectedReason: String = EmergencyConfig.presetReasons[0]
    @State private var customReason: String = ""
    @State private var selectedDurationMinutes: Int = 5
    @State private var stage: FlowStage = .configureRequest

    @State private var typedPhrase: String = ""
    @State private var holdProgress: Double = 0.0
    @State private var isHolding: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var now: Date = Date()

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    @State private var lastWholeSecondTick: Date = Date()

    public init(isPresentedAsSheet: Bool = false) {
        self.isPresentedAsSheet = isPresentedAsSheet
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    silentChannelHeader

                    switch stage {
                    case .configureRequest:
                        requestConfigurationView
                    case .coolingDown(let total, let remaining):
                        cooldownStageView(total: total, remaining: remaining)
                    case .verificationGate:
                        verificationGateView
                    case .passIssued(let passID):
                        issuedPassView(passID: passID)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("無聲緊急通道")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if isPresentedAsSheet {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("關閉") {
                            router.emergencyFromActiveBreach = false
                            dismiss()
                        }
                        .foregroundStyle(IsleTheme.ivoryInk)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showSettingsSheet = true
                    } label: {
                        Label("阻力設定", systemImage: "slider.horizontal.3")
                            .font(IsleTheme.body(12, weight: .semibold))
                            .foregroundStyle(IsleTheme.kodakGold)
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                if store.requiresPasscodeForSettings {
                    NavigationStack {
                        SettingsLockedOverlayView(sectionTitle: "EMERGENCY CONFIG")
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("關閉") { showSettingsSheet = false }
                                }
                            }
                    }
                } else {
                    EmergencySettingsSheet()
                }
            }
            .onAppear {
                syncInitialSelection()
            }
            .onChange(of: router.emergencyPreselectedAppID) { _, newValue in
                if let newValue {
                    selectedAppID = newValue
                    syncInitialSelection()
                    stage = .configureRequest
                }
            }
            .onReceive(timer) { tick in
                now = tick
                handleTimerTick(at: tick)
            }
        }
    }

    // MARK: - Derived Properties

    private var selectedApp: MonitoredApp? {
        if let selectedAppID, let found = store.findApp(id: selectedAppID) {
            return found
        }
        return store.state.monitoredApps.first
    }

    private var resolvedReason: String {
        if selectedReason == EmergencyConfig.presetReasons.last {
            let trimmed = customReason.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "其他緊急事務" : trimmed
        }
        return selectedReason
    }

    private var effectiveCooldown: Int {
        RuleEngine.effectiveCooldownSeconds(
            for: selectedApp,
            in: store.state,
            at: now,
            fromActiveBreach: isFromActiveBreach
        )
    }

    private var isFromActiveBreach: Bool {
        router.emergencyFromActiveBreach
    }

    private var hasValidReason: Bool {
        if selectedReason == EmergencyConfig.presetReasons.last && isFromActiveBreach {
            return customReason.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
        }
        return true
    }

    private var durationOptions: [Int] {
        RuleEngine.effectivePassDurationOptions(for: selectedApp, config: store.state.emergencyConfig)
    }

    // MARK: - Subviews

    private var silentChannelHeader: some View {
        CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.45)) {
            HStack(spacing: 12) {
                Image(systemName: "speaker.slash.fill")
                    .font(.title3)
                    .foregroundStyle(IsleTheme.patinaGreen)
                    .frame(width: 40, height: 40)
                    .background(IsleTheme.patinaGreen.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("SILENT CHANNEL · 全程無聲")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.patinaGreen)
                        .tracking(1.2)
                    Text("申請與冷靜倒數期間絕不發出任何警報音，確保公眾場合真正急用時不尷尬。")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }
            }
        }
    }

    private var instantShortPassCard: some View {
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        return CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.5)) {
            VStack(alignment: .leading, spacing: 12) {
                EditorialSectionHeader(
                    "INSTANT",
                    title: "極速短時通行（免等待秒開）",
                    trailing: "限時 \(minutes) 分鐘"
                )
                Text("真的在 5 秒內急需使用？點一下目標 App 立即無聲放行，時間一到自動恢復封鎖，完全不夠坐著耍廢。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.state.monitoredApps) { app in
                            Button {
                                triggerInstantShortPass(for: app)
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: "bolt.fill")
                                        .font(.caption)
                                    Text(app.name)
                                        .font(IsleTheme.body(14, weight: .semibold))
                                }
                                .padding(.horizontal, 13)
                                .padding(.vertical, 10)
                                .background(IsleTheme.patinaGreen)
                                .foregroundStyle(IsleTheme.cinemaObsidian)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var requestConfigurationView: some View {
        VStack(spacing: 16) {
            if isFromActiveBreach {
                CelluloidCard(borderColor: IsleTheme.kodakGold.opacity(0.65)) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.shield.fill")
                            .font(.title3)
                            .foregroundStyle(IsleTheme.kodakGold)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ACTIVE BREACH ESCALATION · 嚴格審核模式")
                                .font(IsleTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(IsleTheme.kodakGold)
                            Text("由攔截畫面轉入：已停用極速秒開，須強制冷靜至少 30 秒、填寫具體理由並記錄於誠實帳本。")
                                .font(IsleTheme.body(12))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                        }
                    }
                }
            } else if store.state.emergencyConfig.instantPassEnabled && !store.state.monitoredApps.isEmpty {
                instantShortPassCard
            }

            let usedToday = RuleEngine.todayEmergencyCount(in: store.state, at: now)
            let quota = store.state.emergencyConfig.dailyFreeQuota
            let overQuota = RuleEngine.isOverDailyQuota(in: store.state, at: now)

            CelluloidCard {
                VStack(alignment: .leading, spacing: 12) {
                    EditorialSectionHeader(
                        "QUOTA",
                        title: "今日誠實額度與摩擦等級",
                        trailing: store.state.emergencyConfig.frictionMode.displayName
                    )
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("今日已申請")
                                .font(IsleTheme.body(11))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                            Text(store.state.emergencyConfig.dailyQuotaEnabled ? "\(usedToday) / \(quota) 次" : "\(usedToday) 次（無上限）")
                                .font(IsleTheme.numeric(18, weight: .bold))
                                .foregroundStyle(overQuota ? IsleTheme.kodakGold : IsleTheme.ivoryInk)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("本次冷靜等待")
                                .font(IsleTheme.body(11))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                            Text("\(effectiveCooldown) 秒")
                                .font(IsleTheme.numeric(18, weight: .bold))
                                .foregroundStyle(IsleTheme.patinaGreen)
                        }
                    }
                    if overQuota && store.state.emergencyConfig.escalateCooldownWhenOverQuota {
                        Text("已達今日免費額度上限，冷靜時間已自動加倍並將標記於每週誠實帳本。")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.kodakGold)
                    }
                }
            }

            CelluloidCard {
                VStack(alignment: .leading, spacing: 12) {
                    EditorialSectionHeader("TARGET", title: "1. 選擇急需開啟的 APP")

                    if store.state.monitoredApps.isEmpty {
                        Text("目前沒有受控 App。")
                            .font(IsleTheme.body(14))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(store.state.monitoredApps) { app in
                                    let selected = selectedApp?.id == app.id
                                    Button {
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        selectedAppID = app.id
                                        if let firstValid = durationOptions.first, !durationOptions.contains(selectedDurationMinutes) {
                                            selectedDurationMinutes = firstValid
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: app.symbolName)
                                            Text(app.name)
                                                .font(IsleTheme.body(14, weight: .semibold))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(selected ? IsleTheme.patinaGreen.opacity(0.20) : IsleTheme.elevatedReel)
                                        .foregroundStyle(selected ? IsleTheme.patinaGreen : IsleTheme.ivoryInk)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .strokeBorder(selected ? IsleTheme.patinaGreen : Color.clear, lineWidth: 1.2)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    EditorialSectionHeader("DURATION", title: "2. 選擇通行時效（逾期自動恢復封鎖）")
                        .padding(.top, 4)

                    HStack(spacing: 10) {
                        ForEach(durationOptions, id: \.self) { mins in
                            let selected = selectedDurationMinutes == mins
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedDurationMinutes = mins
                            } label: {
                                Text("\(mins) 分鐘")
                                    .font(IsleTheme.numeric(13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selected ? IsleTheme.patinaGreen : IsleTheme.elevatedReel)
                                    .foregroundStyle(selected ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    EditorialSectionHeader("REASON", title: "3. 聲明具體理由（將寫入誠實帳本）")
                        .padding(.top, 4)

                    VStack(spacing: 8) {
                        ForEach(EmergencyConfig.presetReasons, id: \.self) { reason in
                            let selected = selectedReason == reason
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedReason = reason
                            } label: {
                                HStack {
                                    Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(selected ? IsleTheme.patinaGreen : IsleTheme.silverHalideSecondary)
                                    Text(reason)
                                        .font(IsleTheme.body(14))
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                    Spacer()
                                }
                                .padding(10)
                                .background(IsleTheme.elevatedReel)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }

                        if selectedReason == EmergencyConfig.presetReasons.last {
                            TextField("請輸入實際急事內容...", text: $customReason)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }
            }

            Button {
                startCooldown()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                    Text("開始無聲冷靜倒數（\(effectiveCooldown) 秒）")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.patinaGreen, foreground: IsleTheme.cinemaObsidian))
            .disabled(selectedApp == nil || !hasValidReason)
        }
    }

    private func cooldownStageView(total: Int, remaining: Int) -> some View {
        let progress = total > 0 ? Double(total - remaining) / Double(total) : 1.0
        return CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.5)) {
            VStack(spacing: 20) {
                EditorialSectionHeader("COOLDOWN", title: "無聲冷靜期進行中", trailing: "ZERO AUDIO")

                VernierDialView(
                    progress: progress,
                    centerValue: "\(remaining)s",
                    centerCaption: "HOLD YOUR IMPULSE",
                    accentColor: IsleTheme.patinaGreen,
                    size: 196
                )

                VStack(spacing: 6) {
                    Text("正在確認你真的需要使用「\(selectedApp?.name ?? "")」")
                        .font(IsleTheme.editorialSerif(17, weight: .bold))
                        .foregroundStyle(IsleTheme.ivoryInk)
                        .multilineTextAlignment(.center)
                    Text("聲明理由：\(resolvedReason)")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }

                Button("取消申請，其實不需要看") {
                    router.emergencyFromActiveBreach = false
                    stage = .configureRequest
                }
                .font(IsleTheme.body(12, weight: .semibold))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }

    private var verificationGateView: some View {
        let cfg = store.state.emergencyConfig
        let phraseMatches = !cfg.frictionMode.requiresPhrase
            || typedPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
                == cfg.commitmentPhrase.trimmingCharacters(in: .whitespacesAndNewlines)

        return CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.55)) {
            VStack(alignment: .leading, spacing: 18) {
                EditorialSectionHeader("VERIFY", title: "意圖確認門檻", trailing: cfg.frictionMode.displayName)

                if cfg.frictionMode.requiresPhrase {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("請一字不差輸入以下承諾句：")
                            .font(IsleTheme.body(13))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                        Text(cfg.commitmentPhrase)
                            .font(IsleTheme.body(14, weight: .semibold))
                            .foregroundStyle(IsleTheme.patinaGreen)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(IsleTheme.elevatedReel)
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        TextField("在此輸入承諾句...", text: $typedPhrase)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                    }
                }

                if cfg.frictionMode.requiresHold {
                    VStack(spacing: 12) {
                        Text("長按下方按鈕 \(cfg.holdDurationSeconds) 秒不放以核發通行證")
                            .font(IsleTheme.body(13))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)

                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(IsleTheme.elevatedReel)
                                .frame(height: 58)

                            GeometryReader { geo in
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(IsleTheme.patinaGreen.opacity(0.35))
                                    .frame(width: geo.size.width * holdProgress, height: 58)
                            }
                            .frame(height: 58)

                            HStack(spacing: 8) {
                                Image(systemName: isHolding ? "hand.tap.fill" : "hand.tap")
                                Text(phraseMatches ? (isHolding ? "保持按住..." : "長按核發 \(selectedDurationMinutes) 分鐘通行證") : "請先完成上方承諾句輸入")
                                    .font(IsleTheme.body(13, weight: .semibold))
                            }
                            .foregroundStyle(phraseMatches ? IsleTheme.ivoryInk : IsleTheme.silverHalideSecondary)
                        }
                        .contentShape(Rectangle())
                        .onLongPressGesture(
                            minimumDuration: Double(cfg.holdDurationSeconds),
                            maximumDistance: 40,
                            pressing: { pressing in
                                guard phraseMatches else {
                                    isHolding = false
                                    holdProgress = 0
                                    return
                                }
                                isHolding = pressing
                                if !pressing {
                                    holdProgress = 0
                                }
                            },
                            perform: {
                                guard phraseMatches else { return }
                                issuePassNow()
                            }
                        )
                    }
                } else {
                    Button {
                        issuePassNow()
                    } label: {
                        Text("核發 \(selectedDurationMinutes) 分鐘無聲通行證")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.patinaGreen, foreground: IsleTheme.cinemaObsidian))
                    .disabled(!phraseMatches)
                }

                Button("取消並退回") {
                    router.emergencyFromActiveBreach = false
                    stage = .configureRequest
                }
                .font(IsleTheme.body(12, weight: .semibold))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func issuedPassView(passID: UUID) -> some View {
        let activePass = store.state.activePasses.first { $0.id == passID && $0.isActive(at: now) }
        return CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.55)) {
            VStack(spacing: 16) {
                EditorialSectionHeader("ISSUED", title: "無聲通行證已核發")

                if let pass = activePass {
                    VernierDialView(
                        progress: Double(pass.remainingSeconds(at: now)) / Double(max(1, selectedDurationMinutes * 60)),
                        centerValue: formatMMSS(pass.remainingSeconds(at: now)),
                        centerCaption: "PASS ACTIVE",
                        accentColor: IsleTheme.patinaGreen,
                        size: 170
                    )

                    Text(passStatusDescription(for: pass))
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                        .multilineTextAlignment(.center)

                    if let app = store.findApp(id: pass.appID), let domain = app.websiteDomain,
                       let syncURL = SafariSyncBuilder.makeSyncURL(from: store.state, returnToDomain: domain) {
                        // 網站由 Safari 擴充攔截，擴充要收到新的通行證才會放行
                        Button {
                            openURL(syncURL)
                        } label: {
                            Label("同步通行證到 Safari 並前往 \(domain)", systemImage: "safari.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.patinaGreen, foreground: IsleTheme.cinemaObsidian))
                    } else if let app = store.findApp(id: pass.appID), let url = app.launchURL {
                        Button {
                            openURL(url)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right.square.fill")
                                Text("立即開啟 \(pass.appName)")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.patinaGreen, foreground: IsleTheme.cinemaObsidian))
                    }

                    Button("我已處理完畢，提前結束通行證") {
                        store.revokeEmergencyPass(id: pass.id)
                        PassEnforcementService.shared.disarm(forAppID: pass.appID)
                        NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                        stage = .configureRequest
                    }
                    .font(IsleTheme.body(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.kodakGold)
                } else {
                    Text("此通行證已到期，防線已自動重新啟動。")
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                    Button("返回") {
                        stage = .configureRequest
                    }
                    .buttonStyle(CinemaActionButtonStyle(fill: IsleTheme.elevatedReel, foreground: IsleTheme.ivoryInk))
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Helpers

    private func syncInitialSelection() {
        if let pre = router.emergencyPreselectedAppID, store.findApp(id: pre) != nil {
            selectedAppID = pre
        } else if selectedAppID == nil {
            selectedAppID = store.state.monitoredApps.first?.id
        }
        if let firstDur = durationOptions.first, !durationOptions.contains(selectedDurationMinutes) {
            selectedDurationMinutes = firstDur
        }
    }

    private func startCooldown() {
        HapticAlarmEngine.shared.playHardwareClick()
        typedPhrase = ""
        holdProgress = 0
        isHolding = false
        let cooldown = effectiveCooldown
        lastWholeSecondTick = Date()
        stage = .coolingDown(total: cooldown, remaining: cooldown)
    }

    private func handleTimerTick(at tick: Date) {
        switch stage {
        case .coolingDown(let total, let remaining):
            if tick.timeIntervalSince(lastWholeSecondTick) >= 1.0 {
                // 逐秒推進基準點，避免 0.1 秒計時器的誤差累積讓倒數越走越慢；離開畫面太久則重新對時
                let gap = tick.timeIntervalSince(lastWholeSecondTick)
                lastWholeSecondTick = gap < 2 ? lastWholeSecondTick.addingTimeInterval(1) : tick
                let next = remaining - 1
                if next <= 0 {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    if store.state.emergencyConfig.frictionMode == .cooldownOnly {
                        issuePassNow()
                    } else {
                        stage = .verificationGate
                    }
                } else {
                    stage = .coolingDown(total: total, remaining: next)
                }
            }
        case .verificationGate:
            if isHolding {
                let holdTotal = max(1.0, Double(store.state.emergencyConfig.holdDurationSeconds))
                holdProgress = min(1.0, holdProgress + 0.1 / holdTotal)
            }
        default:
            break
        }
    }

    private func triggerInstantShortPass(for app: MonitoredApp) {
        HapticAlarmEngine.shared.playSuccessPulse()
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        selectedAppID = app.id
        selectedDurationMinutes = minutes
        let pass = store.issueInstantShortPass(for: app)
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: false)
        stage = .passIssued(pass.id)
        if app.websiteDomain == nil, let url = app.launchURL {
            openURL(url)
        }
    }

    private func issuePassNow() {
        guard let app = selectedApp else { return }
        HapticAlarmEngine.shared.playSuccessPulse()
        let wasFromActiveBreach = isFromActiveBreach
        let pass = store.issueEmergencyPass(
            for: app,
            reason: resolvedReason,
            durationMinutes: selectedDurationMinutes,
            cooldownWaitedSeconds: effectiveCooldown,
            fromActiveBreach: wasFromActiveBreach
        )
        router.emergencyFromActiveBreach = false
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: false)
        isHolding = false
        holdProgress = 0
        stage = .passIssued(pass.id)
    }

    private func passStatusDescription(for pass: EmergencyPass) -> String {
        if store.state.emergencyConfig.strictPassExpiryAlarm {
            if store.hasVerifiedAppCloseAutomation {
                return "嚴格到期守衛待命中：僅在實際開啟 \(pass.appName) 且未退出時於到期響鈴；提早關閉或離開即自動解除，不誤響。"
            } else {
                return "\(pass.appName) 目前不會跳出警報。由於尚未偵測到「App 已關閉」捷徑自動化，時間結束後僅靜默恢復封鎖，避免在未使用時誤響。"
            }
        }
        return "\(pass.appName) 目前不會跳出警報。時間結束後將立即恢復封鎖。"
    }

    private func formatMMSS(_ seconds: Int) -> String {
        IsleTimeFormat.countdown(seconds)
    }
}

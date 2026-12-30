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
            .navigationTitle("緊急通行")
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
                        Label("設定", systemImage: "slider.horizontal.3")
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
            .onTick(every: 0.1) { tick in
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
                    Text("全程不會發出聲音")
                        .font(IsleTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(IsleTheme.patinaGreen)
                        .tracking(1.2)
                    Text("在教室或辦公室也可以放心申請。")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                }
            }
        }
    }

    private var quickPassApps: [(app: MonitoredApp, remaining: Int)] {
        store.state.monitoredApps.filter(\.isEnabled).compactMap { app in
            guard case .available(let left) = PurposeGate.quickPassStatus(for: app, in: store.state, at: now) else { return nil }
            return (app, left)
        }
    }

    private var quickPassUnavailableNote: String {
        let statuses = store.state.monitoredApps.map { PurposeGate.quickPassStatus(for: $0, in: store.state, at: now) }
        return statuses.contains(.justBreached)
            ? "剛剛才被攔下，5 分鐘內不能用快速通行。真的急，用下面的一般申請。"
            : "今天的快速通行用完了。真的急，用下面的一般申請。"
    }

    private var instantShortPassCard: some View {
        let minutes = max(1, min(3, store.state.emergencyConfig.instantPassDurationMinutes))
        let options = quickPassApps
        return CelluloidCard(borderColor: IsleTheme.patinaGreen.opacity(0.5)) {
            VStack(alignment: .leading, spacing: 12) {
                EditorialSectionHeader(
                    "QUICK",
                    title: "快速通行 \(minutes) 分鐘",
                    trailing: options.first.map { "今天剩 \($0.remaining) 次" }
                )
                Text(options.isEmpty ? quickPassUnavailableNote : "收驗證碼、結帳、回一句話。不用等，點了就開。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(options.map(\.app)) { app in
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
                            Text("剛剛才被攔下")
                                .font(IsleTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(IsleTheme.kodakGold)
                            Text("所以要至少等 30 秒，並寫下理由。")
                                .font(IsleTheme.body(12))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                        }
                    }
                }
            } else if store.state.emergencyConfig.instantPassEnabled && !store.state.monitoredApps.isEmpty {
                instantShortPassCard
            }

            let usedToday = RuleEngine.todayQuotaUsage(in: store.state, at: now)
            let quota = store.state.emergencyConfig.dailyFreeQuota
            let overQuota = RuleEngine.isOverDailyQuota(in: store.state, at: now)

            CelluloidCard {
                VStack(alignment: .leading, spacing: 12) {
                    EditorialSectionHeader(
                        "QUOTA",
                        title: "今天的申請次數",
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
                            Text("這次要等")
                                .font(IsleTheme.body(11))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                            Text("\(effectiveCooldown) 秒")
                                .font(IsleTheme.numeric(18, weight: .bold))
                                .foregroundStyle(IsleTheme.patinaGreen)
                        }
                    }
                    if overQuota && store.state.emergencyConfig.escalateCooldownWhenOverQuota {
                        Text("今天的額度用完了，等待時間會加倍。")
                            .font(IsleTheme.body(12))
                            .foregroundStyle(IsleTheme.kodakGold)
                    }
                }
            }

            CelluloidCard {
                VStack(alignment: .leading, spacing: 12) {
                    EditorialSectionHeader("TARGET", title: "1. 要開哪個 App")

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

                    EditorialSectionHeader("DURATION", title: "2. 需要多久")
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

                    EditorialSectionHeader("REASON", title: "3. 為什麼現在需要")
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
                    Text("開始等待（\(effectiveCooldown) 秒）")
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
                EditorialSectionHeader("COOLDOWN", title: "先等一下")

                VernierDialView(
                    progress: progress,
                    centerValue: "\(remaining)s",
                    centerCaption: "深呼吸",
                    accentColor: IsleTheme.patinaGreen,
                    size: 196
                )

                VStack(spacing: 6) {
                    Text("正在確認你真的需要使用「\(selectedApp?.name ?? "")」")
                        .font(IsleTheme.editorialSerif(17, weight: .bold))
                        .foregroundStyle(IsleTheme.ivoryInk)
                        .multilineTextAlignment(.center)
                    Text("理由：\(resolvedReason)")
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
                EditorialSectionHeader("VERIFY", title: "最後確認", trailing: cfg.frictionMode.displayName)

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
                        Text("按住下面的按鈕 \(cfg.holdDurationSeconds) 秒")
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
                                Text(phraseMatches ? (isHolding ? "保持按住..." : "按住，開放 \(selectedDurationMinutes) 分鐘") : "請先完成上方承諾句輸入")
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
                        Text("開放 \(selectedDurationMinutes) 分鐘")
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
                EditorialSectionHeader("ISSUED", title: "可以用了")

                if let pass = activePass {
                    VernierDialView(
                        progress: Double(pass.remainingSeconds(at: now)) / Double(max(1, selectedDurationMinutes * 60)),
                        centerValue: formatMMSS(pass.remainingSeconds(at: now)),
                        centerCaption: "剩餘時間",
                        accentColor: IsleTheme.patinaGreen,
                        size: 170
                    )

                    Text(passStatusDescription(for: pass))
                        .font(IsleTheme.body(13))
                        .foregroundStyle(IsleTheme.silverHalideSecondary)
                        .multilineTextAlignment(.center)

                    if let app = store.findApp(id: pass.appID), let domain = app.websiteDomain {
                        // 網站由 Safari 擴充攔截，擴充要收到新的通行證才會放行
                        Button {
                            // 按下才產生網址：這個畫面每 0.1 秒重畫，不能每次都壓一張圖
                            if let syncURL = SafariSyncBuilder.makeSyncURL(
                                from: store.state,
                                returnToDomain: domain,
                                backdrop: CustomMediaManager.safariBackdrop(for: store.state)
                            ) {
                                openURL(syncURL)
                            }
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

                    Button("處理好了，提早結束") {
                        store.revokeEmergencyPass(id: pass.id)
                        PassEnforcementService.shared.disarm(forAppID: pass.appID)
                        NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
                        stage = .configureRequest
                    }
                    .font(IsleTheme.body(12, weight: .semibold))
                    .foregroundStyle(IsleTheme.kodakGold)
                } else {
                    Text("時間到了，已經重新封鎖。")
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
        guard case .available = PurposeGate.quickPassStatus(for: app, in: store.state) else { return }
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
                return "時間到時如果還在 \(pass.appName) 裡，警報會響；提早離開就不會。"
            } else {
                return "時間到會用通知提醒你。想讓警報直接響，請到自動攔截設定加上「關閉 App」那一條。"
            }
        }
        return "時間到會用通知提醒你，並重新封鎖 \(pass.appName)。"
    }

    private func formatMMSS(_ seconds: Int) -> String {
        IsleTimeFormat.countdown(seconds)
    }
}

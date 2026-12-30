import SwiftUI

public enum RulesEmbeddedMode: Sendable {
    case all
    case appsAndWebsites
    case schedules
}

public struct RulesView: View {
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var showAddApp = false
    @State private var showAddWebsite = false
    @State private var editingSchedule: ScheduleRule?
    @State private var showNewSchedule = false
    @State private var lockErrorAlert = false
    @State private var showPasscodeSetup = false
    @State private var showCallKitDetails = false

    public let embeddedMode: RulesEmbeddedMode?

    public init(embeddedMode: RulesEmbeddedMode? = nil) {
        self.embeddedMode = embeddedMode
    }

    public var body: some View {
        if let mode = embeddedMode {
            embeddedContent(mode: mode)
                .sheet(isPresented: $showAddApp) {
                    AddAppSheet()
                }
                .sheet(isPresented: $showAddWebsite) {
                    AddWebsiteSheet()
                }
                .sheet(isPresented: $showNewSchedule) {
                    ScheduleEditorSheet(existing: nil)
                }
                .sheet(item: $editingSchedule) { rule in
                    ScheduleEditorSheet(existing: rule)
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
                .alert("這條排程現在不能改鬆", isPresented: $lockErrorAlert) {
                    Button("明白", role: .cancel) {}
                } message: {
                    Text("它正在執行，或還在你設定的防偷改期間。等它結束後再調整；真的急需用 App，請走緊急通行。")
                }
        } else {
            NavigationStack {
                Group {
                    if store.requiresPasscodeForSettings {
                        SettingsLockedOverlayView(sectionTitle: "RULES")
                    } else {
                        ScrollView {
                            embeddedContent(mode: .all)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                        }
                        .cinemaScrollEdgeSafe()
                    }
                }
                .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
                .navigationTitle("封鎖規則與名單")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            showPasscodeSetup = true
                        } label: {
                            Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                                .symbolRenderingMode(.monochrome)
                                .foregroundStyle(store.state.settingsLockEnabled ? IsleTheme.kodakGold : IsleTheme.ivoryInk.opacity(0.85))
                        }
                    }
                    if !store.requiresPasscodeForSettings {
                        ToolbarItem(placement: .topBarTrailing) {
                            Menu {
                                Button {
                                    showAddApp = true
                                } label: {
                                    Label("選擇受控 App", systemImage: "plus.app")
                                }
                                Button {
                                    showAddWebsite = true
                                } label: {
                                    Label("新增封鎖網站", systemImage: "globe.badge.chevron.backward")
                                }
                                Button {
                                    showNewSchedule = true
                                } label: {
                                    Label("新增禁用時段", systemImage: "clock.badge.plus")
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .symbolRenderingMode(.monochrome)
                                    .foregroundStyle(IsleTheme.ivoryInk)
                            }
                        }
                    }
                }
                .sheet(isPresented: $showAddApp) {
                    AddAppSheet()
                }
                .sheet(isPresented: $showAddWebsite) {
                    AddWebsiteSheet()
                }
                .sheet(isPresented: $showNewSchedule) {
                    ScheduleEditorSheet(existing: nil)
                }
                .sheet(item: $editingSchedule) { rule in
                    ScheduleEditorSheet(existing: rule)
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
                .alert("這條排程現在不能改鬆", isPresented: $lockErrorAlert) {
                    Button("明白", role: .cancel) {}
                } message: {
                    Text("它正在執行，或還在你設定的防偷改期間。等它結束後再調整；真的急需用 App，請走緊急通行。")
                }
            }
        }
    }

    @ViewBuilder
    private func embeddedContent(mode: RulesEmbeddedMode) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            if mode == .schedules {
                DefenseStrengthCard()
                EditorialRule()
            }
            if mode == .all || mode == .appsAndWebsites {
                if let banner = store.statusBannerMessage {
                    syncToastBanner(banner)
                }
                automationConnectionBanner
                EditorialRule()
                callBypassSection
                EditorialRule()
                monitoredAppsSection
                    .ruleGuardAlert(enabled: !showAddApp)
                EditorialRule()
                blockedWebsitesSection
            }
            if mode == .all || mode == .schedules {
                if mode == .schedules {
                    quickLockControlSection
                    EditorialRule()
                }
                schedulesSection
            }
        }
    }

    private var quickLockControlSection: some View {
        let activeQL = store.state.quickLock?.endsAt ?? .distantPast > Date()
        let canClear = store.canClearQuickLock()
        return VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("QUICK LOCK", title: "即時專注鎖定")
            Text(activeQL ? "所有受控 App 都鎖著。" : "馬上把所有受控 App 鎖一段時間。鎖下去 60 秒內可以反悔，之後要等時間到。")
                .font(IsleTheme.body(13, weight: .regular))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                if activeQL {
                    store.clearQuickLock()
                } else {
                    router.presentQuickLockSheet = true
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: activeQL ? "lock.open" : "lock")
                    Text(!activeQL ? "現在就鎖" : (canClear ? "按錯了，取消鎖定" : "鎖定中，時間到會自動解除"))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle(
                fill: activeQL ? IsleTheme.elevatedReel : IsleTheme.kodakGold,
                foreground: activeQL ? IsleTheme.ivoryInk : IsleTheme.cinemaObsidian
            ))
            .disabled(activeQL && !canClear)
        }
    }

    private func syncToastBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(IsleTheme.patinaGreen)
            Text(message)
                .font(IsleTheme.body(13, weight: .medium))
                .foregroundStyle(IsleTheme.ivoryInk)
            Spacer()
            Button {
                store.statusBannerMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
        }
        .padding(12)
        .background(IsleTheme.patinaGreen.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var automationConnectionBanner: some View {
        let isReady = store.hasAnyShortcutSetup
        let health = store.shortcutHealthStatus()
        let staleDays: Int? = {
            if case .staleNeedsCheck(let days) = health { return days }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                StatusLED(
                    color: (isReady && staleDays == nil) ? IsleTheme.patinaGreen : IsleTheme.kodakGold,
                    pulsing: !isReady || staleDays != nil,
                    size: 7
                )
                Text(
                    !isReady
                    ? "還沒設定自動攔截"
                    : (staleDays != nil
                       ? "已經 \(staleDays!) 天沒有攔截紀錄"
                       : "自動攔截運作中")
                )
                .font(IsleTheme.eyebrow(10, weight: .bold))
                .foregroundStyle((isReady && staleDays == nil) ? IsleTheme.patinaGreen : IsleTheme.kodakGold)
                .tracking(1.1)
            }

            if !isReady {
                Text("要先在 iPhone 的「捷徑」加一條自動化，下面的開關才會有作用。只要設定一次。")
                    .font(IsleTheme.body(13, weight: .regular))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .lineSpacing(3)
            } else if let staleDays {
                Text("如果你這幾天有打開受控 App，代表自動化可能被關掉了，花 10 秒測一下。")
                    .font(IsleTheme.body(13, weight: .regular))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .lineSpacing(3)
            }

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                router.presentOnboardingWizard = true
            } label: {
                HStack {
                    Text(
                        !isReady
                        ? "開始設定（約 3 分鐘）"
                        : (staleDays != nil ? "測試有沒有正常運作" : "查看設定與最近一次攔截")
                    )
                    .font(IsleTheme.body(14, weight: .semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(isReady ? IsleTheme.ivoryInk : IsleTheme.cinemaObsidian)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(isReady ? IsleTheme.celluloidSurface : IsleTheme.kodakGold)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isReady ? IsleTheme.hairline : Color.clear, lineWidth: 0.6)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var callBypassSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(
                "CALLKIT BYPASS",
                title: "通話中自動放行",
                trailing: store.state.allowAccessDuringCalls ? "開" : "關"
            )

            Toggle("來電／通話時不攔截任何 App", isOn: Binding(
                get: { store.state.allowAccessDuringCalls },
                set: { newValue in
                    HapticAlarmEngine.shared.playHardwareClick()
                    store.setAllowAccessDuringCalls(newValue)
                }
            ))
            .font(IsleTheme.body(15, weight: .medium))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.patinaGreen)

            DisclosureGroup("技術原理與 LINE 通話整合建議", isExpanded: $showCallKitDetails) {
                Text("透過系統 CallKit 與語音通話音訊路由偵測，適用於電話、FaceTime、LINE、Messenger、WhatsApp 與 Discord。建議保持 LINE「設定 → 通話 → 整合 iPhone 通話功能」開啟，接聽來電時即不會誤觸封鎖。")
                    .font(IsleTheme.body(12, weight: .regular))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .lineSpacing(3)
                    .padding(.top, 4)
            }
            .font(IsleTheme.body(12, weight: .medium))
            .foregroundStyle(IsleTheme.silverHalideSecondary)
            .tint(IsleTheme.silverHalideSecondary)
        }
    }

    private var monitoredAppsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("APPS", title: "受控 App")
                Button {
                    showAddApp = true
                } label: {
                    Text("+ 選擇 App")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
                .fixedSize()
            }

            if store.state.monitoredApps.isEmpty {
                Text("尚未加入任何受控 App，點擊「+ 選擇 App」即可新增。")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            } else {
                Text("「容易滑到停不下來」的 App，平常打開會先問你要做什麼；「必要工具」平常直接開，封鎖時段可以短暫只回訊息。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 0) {
                    ForEach(store.state.monitoredApps) { app in
                        let status = appEnforcementStatus(for: app)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 12) {
                                MonitoredAppMonogramBadge(name: app.name, isEnabled: app.isEnabled)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(app.name)
                                        .font(IsleTheme.body(15, weight: .semibold))
                                        .foregroundStyle(IsleTheme.ivoryInk)
                                        .lineLimit(1)
                                    Text(status.label)
                                        .font(IsleTheme.body(12, weight: .regular))
                                        .foregroundStyle(status.color)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer(minLength: 8)

                                Toggle("", isOn: Binding(
                                    get: { app.isEnabled },
                                    set: { _ in
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        _ = store.toggleAppEnabled(id: app.id)
                                    }
                                ))
                                .labelsHidden()
                                .tint(IsleTheme.kodakGold)
                            }

                            HStack(spacing: 12) {
                                Spacer().frame(width: 46)

                                Menu {
                                    Button("標準（允許短暫緩衝）") {
                                        var copy = app
                                        copy.strictness = .standard
                                        store.updateMonitoredApp(copy)
                                    }
                                    Button("極嚴格（零容忍立即響鈴）") {
                                        var copy = app
                                        copy.strictness = .strict
                                        store.updateMonitoredApp(copy)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(app.strictness == .strict ? "極嚴格" : "標準")
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2)
                                    }
                                    .font(IsleTheme.body(11, weight: .medium))
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(IsleTheme.celluloidSurface)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().strokeBorder(IsleTheme.hairline, lineWidth: 0.5))
                                }
                                .fixedSize()

                                Menu {
                                    ForEach(AppRole.allCases) { role in
                                        Button(role.displayName) {
                                            var copy = app
                                            copy.role = role
                                            store.updateMonitoredApp(copy)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(app.role.displayName)
                                            .lineLimit(1)
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2)
                                    }
                                    .font(IsleTheme.body(11, weight: .medium))
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(IsleTheme.celluloidSurface)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().strokeBorder(IsleTheme.hairline, lineWidth: 0.5))
                                }
                                .fixedSize()

                                Spacer()

                                Button(role: .destructive) {
                                    store.deleteMonitoredApp(id: app.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(IsleTheme.silverHalideSecondary.opacity(0.8))
                                }
                            }
                        }
                        .padding(.vertical, 12)
                        EditorialRule()
                    }
                }
            }
        }
    }

    private var blockedWebsitesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("SAFARI SHIELD", title: "特定網站封鎖")
                Button {
                    showAddWebsite = true
                } label: {
                    Text("+ 新增網站")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
                .fixedSize()
            }

            if store.state.blockedWebsites.isEmpty {
                Text("可封鎖特定網域（例如 facebook.com、youtube.com、dcard.tw）。在 Safari 開啟被鎖網站時將立即擋下頁面並觸發警報。")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                    .lineSpacing(3)
            } else {
                ForEach(store.state.blockedWebsites) { site in
                    HStack(spacing: 10) {
                        MonitoredAppMonogramBadge(name: site.displayName, isEnabled: site.isEnabled)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(site.displayName)
                                .font(IsleTheme.body(15, weight: .semibold))
                                .foregroundStyle(IsleTheme.ivoryInk)
                            Text("\(site.domain) · \(site.isEnabled ? (site.alwaysBlock ? "24H 永遠鎖" : "跟隨禁用排程") : "已暫停")")
                                .font(IsleTheme.body(12))
                                .foregroundStyle(site.isEnabled ? IsleTheme.kodakGold : IsleTheme.silverHalideSecondary)
                        }

                        Spacer()

                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            store.toggleWebsiteAlwaysBlock(id: site.id)
                        } label: {
                            Text(site.alwaysBlock ? "24H" : "排程")
                                .font(IsleTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(site.alwaysBlock ? IsleTheme.ivoryInk : IsleTheme.silverHalideSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(site.alwaysBlock ? IsleTheme.safelightRed : IsleTheme.celluloidSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(IsleTheme.hairline, lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                        .fixedSize()

                        Toggle("", isOn: Binding(
                            get: { site.isEnabled },
                            set: { _ in
                                HapticAlarmEngine.shared.playHardwareClick()
                                store.toggleWebsiteEnabled(id: site.id)
                            }
                        ))
                        .labelsHidden()
                        .tint(IsleTheme.kodakGold)

                        Button(role: .destructive) {
                            store.deleteBlockedWebsite(id: site.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                        }
                    }
                    .padding(.vertical, 10)
                    EditorialRule()
                }
            }

            Toggle("在 Safari 攔截網站時自動喚起警報", isOn: Binding(
                get: { store.state.safariAutoTriggerAlarm },
                set: { store.setSafariAutoTriggerAlarm($0) }
            ))
            .font(IsleTheme.body(14, weight: .regular))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.kodakGold)

            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                if let syncURL = SafariSyncBuilder.makeSyncURL(
                    from: store.state,
                    backdrop: CustomMediaManager.safariBackdrop(for: store.state)
                ) {
                    openURL(syncURL)
                }
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("同步規則到 Safari 延伸功能")
                    Spacer()
                    if let synced = store.state.lastSafariSyncedAt {
                        Text(synced.formatted(date: .omitted, time: .shortened))
                            .font(IsleTheme.numeric(11))
                    }
                }
                .font(IsleTheme.body(14, weight: .semibold))
                .foregroundStyle(IsleTheme.ivoryInk)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(IsleTheme.celluloidSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(IsleTheme.hairline, lineWidth: 0.6))
            }
            .buttonStyle(.plain)

            Text("開啟路徑：iPhone「設定」→「App」→「Safari」→「延伸功能」→ 開啟「Chrono Isle 網站防線」。")
                .font(IsleTheme.body(11))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
        }
    }

    private var schedulesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                EditorialSectionHeader("SCHEDULES", title: "禁止開啟時段排程")
                Button {
                    showNewSchedule = true
                } label: {
                    Text("+ 新增時段")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(IsleTheme.kodakGold)
                }
                .fixedSize()
            }

            ForEach(store.state.schedules) { rule in
                let isLocked = rule.isLockedIn()
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(rule.title)
                                    .font(IsleTheme.body(16, weight: .semibold))
                                    .foregroundStyle(IsleTheme.ivoryInk)
                                if isLocked {
                                    Label("防作弊鎖定", systemImage: "lock.shield")
                                        .font(IsleTheme.body(10, weight: .semibold))
                                        .foregroundStyle(IsleTheme.kodakGold)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(IsleTheme.kodakGold.opacity(0.14))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            Text("\(rule.formattedTimeRange)  ·  \(rule.formattedWeekdays)")
                                .font(IsleTheme.numeric(12, weight: .medium))
                                .foregroundStyle(IsleTheme.silverHalideSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { rule.isEnabled },
                            set: { _ in
                                if !store.toggleSchedule(id: rule.id) {
                                    HapticAlarmEngine.shared.playWarningBump()
                                    lockErrorAlert = true
                                } else {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                }
                            }
                        ))
                        .labelsHidden()
                        .tint(IsleTheme.kodakGold)
                    }

                    ScheduleTimelineStrip(rule: rule)

                    HStack(spacing: 12) {
                        Button("編輯時段") {
                            editingSchedule = rule
                        }
                        .font(IsleTheme.body(12, weight: .medium))
                        .foregroundStyle(IsleTheme.ivoryInk)

                        if !isLocked {
                            Menu("防作弊鎖定") {
                                Button("鎖定 6 小時（今晚防偷改）") {
                                    _ = store.lockSchedule(id: rule.id, hours: 6)
                                }
                                Button("鎖定 12 小時") {
                                    _ = store.lockSchedule(id: rule.id, hours: 12)
                                }
                                Button("鎖定 24 小時") {
                                    _ = store.lockSchedule(id: rule.id, hours: 24)
                                }
                            }
                            .font(IsleTheme.body(12, weight: .medium))
                            .foregroundStyle(IsleTheme.kodakGold)
                        } else if let until = rule.lockInUntil {
                            Text("鎖定至 \(until.formatted(date: .omitted, time: .shortened))")
                                .font(IsleTheme.numeric(11))
                                .foregroundStyle(IsleTheme.kodakGold)
                        }

                        Spacer()

                        Button(role: .destructive) {
                            if !store.deleteSchedule(id: rule.id) {
                                lockErrorAlert = true
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(isLocked ? IsleTheme.hairline : IsleTheme.silverHalideSecondary)
                        }
                    }
                }
                .padding(.vertical, 10)
                EditorialRule()
            }
        }
    }

    private func appEnforcementStatus(for app: MonitoredApp) -> (label: String, color: Color) {
        if !app.isEnabled {
            return ("開關已關閉 · 不會攔截", IsleTheme.silverHalideSecondary)
        }
        if !store.hasAnyShortcutSetup && !app.shortcutConfigured {
            return ("已開啟清單 · 尚未連動捷徑", IsleTheme.kodakGold)
        }
        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: Date())
        switch decision {
        case .blocked(let reason, _):
            return ("封鎖生效中 · \(reason.title)", IsleTheme.kodakGold)
        case .allowed(let reason):
            switch reason {
            case .activeCall:
                return ("通話中自動放行", IsleTheme.patinaGreen)
            case .emergencyPass:
                return ("緊急通行證放行中", IsleTheme.patinaGreen)
            case .outsideRestrictedHours:
                return (PurposeGate.needsPurpose(app: app, decision: decision, in: store.state) ? "開放時段 · 打開前會先問你" : "開放時段 · 直接開", IsleTheme.patinaGreen)
            case .notMonitored:
                return ("已暫停監控", IsleTheme.silverHalideSecondary)
            }
        }
    }
}

public struct ScheduleTimelineStrip: View {
    public let rule: ScheduleRule

    public init(rule: ScheduleRule) {
        self.rule = rule
    }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let startRatio = CGFloat(rule.startMinute) / 1440.0
            let endRatio = CGFloat(rule.endMinute) / 1440.0
            let activeColor = rule.isEnabled ? IsleTheme.kodakGold : IsleTheme.silverHalideSecondary.opacity(0.35)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(IsleTheme.celluloidSurface)
                    .frame(height: 6)

                if !rule.isOvernight {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, (endRatio - startRatio) * w), height: 6)
                        .offset(x: startRatio * w)
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, endRatio * w), height: 6)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(activeColor)
                        .frame(width: max(4, (1.0 - startRatio) * w), height: 6)
                        .offset(x: startRatio * w)
                }
            }
        }
        .frame(height: 6)
    }
}

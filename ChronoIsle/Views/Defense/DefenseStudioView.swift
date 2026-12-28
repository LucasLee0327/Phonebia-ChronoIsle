import SwiftUI

public struct DefenseStudioView: View {
    public enum DefenseDrawer: String, CaseIterable, Identifiable {
        case appsAndWeb = "App 與網站"
        case schedules = "排程與規則"
        case directorMedia = "音畫庫"
        case costAndRedirect = "代價與導流"

        public var id: String { rawValue }
    }

    @State private var store = PhonebiaStore.shared
    @State private var selectedDrawer: DefenseDrawer = .appsAndWeb
    @State private var showPasscodeSetup: Bool = false
    @State private var newRedirectName: String = ""
    @State private var newRedirectScheme: String = ""

    public init() {}

    public var body: some View {
        NavigationStack {
            Group {
                if store.requiresPasscodeForSettings {
                    SettingsLockedOverlayView(sectionTitle: "DEFENSE STUDIO")
                } else {
                    VStack(spacing: 0) {
                        EditorialUnderlineTabs(
                            items: DefenseDrawer.allCases,
                            selection: $selectedDrawer,
                            accentColor: IsleTheme.kodakGold
                        )
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .background(IsleTheme.cinemaObsidian)

                        ScrollView {
                            VStack(spacing: 22) {
                                switch selectedDrawer {
                                case .appsAndWeb:
                                    RulesView(embeddedMode: .appsAndWebsites)
                                case .schedules:
                                    RulesView(embeddedMode: .schedules)
                                    DisclosureGroup("進階：警報怎麼升級") {
                                        escalationPreviewCard.padding(.top, 12)
                                    }
                                    .font(IsleTheme.body(14, weight: .semibold))
                                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                                    .tint(IsleTheme.silverHalideSecondary)
                                case .directorMedia:
                                    AlarmStudioView(isEmbedded: true)
                                case .costAndRedirect:
                                    costAndRedirectPlaceholderView
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            .padding(.bottom, 16)
                        }
                        .cinemaScrollEdgeSafe()
                    }
                }
            }
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("防線與工具")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showPasscodeSetup = true
                    } label: {
                        Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(store.state.settingsLockEnabled ? IsleTheme.kodakGold : IsleTheme.ivoryInk.opacity(0.85))
                    }
                    .accessibilityLabel("設定密碼保護")
                }
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
        }
    }

    private var escalationPreviewCard: some View {
        let level = store.state.escalationState.currentLevel
        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "ESCALATION",
                title: "短時間內越常破戒，警報越強",
                trailing: "目前 L\(level)"
            )

            HStack(spacing: 6) {
                ForEach(0...4, id: \.self) { tier in
                    Text("L\(tier)")
                        .font(IsleTheme.eyebrow(11, weight: .bold))
                        .foregroundStyle(tier <= level ? IsleTheme.cinemaObsidian : IsleTheme.silverHalideSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            tier <= level
                                ? (tier >= 3 ? IsleTheme.safelightRed : IsleTheme.kodakGold)
                                : IsleTheme.celluloidSurface
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(IsleTheme.hairline, lineWidth: 0.5)
                        )
                }
            }

            VStack(spacing: 12) {
                Toggle("30 分鐘內重複破戒就升級", isOn: settingsBinding(\.escalationEnabled))
                Toggle("響之前給我 2 秒反悔", isOn: settingsBinding(\.detonationCountdownEnabled))
                Toggle("夜間（23:00–07:00）只震動", isOn: Binding(
                    get: { store.state.alarmSettings.quietHours.isEnabled },
                    set: { val in
                        var s = store.state.alarmSettings
                        s.quietHours.isEnabled = val
                        store.updateAlarmSettings(s)
                    }
                ))
                Toggle("顯示小報頭條", isOn: settingsBinding(\.showTabloidHeadlines))
                Toggle("開啟最高級 L4（要掃實體 QR Code）", isOn: settingsBinding(\.l4OptInEnabled))
            }
            .font(IsleTheme.body(14, weight: .regular))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.kodakGold)
        }
    }

    private func settingsBinding(_ keyPath: WritableKeyPath<AlarmSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.state.alarmSettings[keyPath: keyPath] },
            set: { val in
                var s = store.state.alarmSettings
                s[keyPath: keyPath] = val
                store.updateAlarmSettings(s)
            }
        )
    }

    private var costAndRedirectPlaceholderView: some View {
        VStack(spacing: 20) {
            FlashcardManagerView()
            EditorialRule()
            learningRedirectTargetsCard
            EditorialRule()
            QRKeyGeneratorView()
        }
    }

    private var learningRedirectTargetsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "REDIRECT",
                title: "衝動導流學習 App 清單",
                trailing: "180s 雙倍充能"
            )

            Text("點擊攔截頁「改去讀書」將立刻停止警報並跳轉學習 App；停留滿 180 秒返回可獲雙倍充能並免費重建 L3 廢墟（每日上限 3 次）。")
                .font(IsleTheme.body(12, weight: .regular))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .lineSpacing(3)

            ForEach(store.state.learningRedirectTargets) { target in
                HStack(spacing: 12) {
                    MonitoredAppMonogramBadge(name: target.name, isEnabled: target.isEnabled)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(target.name)
                            .font(IsleTheme.body(15, weight: .semibold))
                            .foregroundStyle(IsleTheme.ivoryInk)
                        Text(target.urlScheme)
                            .font(IsleTheme.eyebrow(10, weight: .regular))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { target.isEnabled },
                        set: { enabled in
                            var list = store.state.learningRedirectTargets
                            if let idx = list.firstIndex(where: { $0.id == target.id }) {
                                list[idx].isEnabled = enabled
                                store.updateLearningRedirectTargets(list)
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(IsleTheme.kodakGold)
                }
                .padding(.vertical, 4)
                EditorialRule()
            }

            HStack(spacing: 8) {
                TextField("名稱（如 Forest）", text: $newRedirectName)
                    .font(IsleTheme.body(13))
                    .padding(10)
                    .background(IsleTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(IsleTheme.hairline, lineWidth: 0.6))
                TextField("Scheme（如 forest://）", text: $newRedirectScheme)
                    .font(IsleTheme.eyebrow(12, weight: .regular))
                    .padding(10)
                    .background(IsleTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(IsleTheme.hairline, lineWidth: 0.6))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button("加入") {
                    let cleanName = newRedirectName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let cleanScheme = newRedirectScheme.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !cleanName.isEmpty, cleanScheme.contains("://") else { return }
                    var list = store.state.learningRedirectTargets
                    list.append(LearningRedirectTarget(name: cleanName, urlScheme: cleanScheme, isEnabled: true))
                    store.updateLearningRedirectTargets(list)
                    newRedirectName = ""
                    newRedirectScheme = ""
                    HapticAlarmEngine.shared.playSuccessPulse()
                }
                .font(IsleTheme.body(13, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(IsleTheme.kodakGold)
                .foregroundStyle(IsleTheme.cinemaObsidian)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

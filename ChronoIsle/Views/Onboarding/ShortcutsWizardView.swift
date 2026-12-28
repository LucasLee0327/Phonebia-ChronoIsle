import SwiftUI

/// 做好的捷徑可以用 iCloud 連結分享，別人點一下就能加入，不用自己拼動作。
/// 自動化本身 Apple 不開放分享，仍須在每支 iPhone 上手動建立一次。
public enum IsleShortcutLinks {
    /// 填入「Isle 守門」捷徑的 iCloud 連結後，設定精靈會自動改走只要三步的版本。
    public static let gate: URL? = nil
}

public struct ShortcutsWizardView: View {
    private struct Step: Identifiable {
        let id: Int
        let title: String
        let detail: String
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var store = PhonebiaStore.shared
    @State private var verificationRequestedAt: Date?
    @State private var verificationSucceeded: Bool = false
    @State private var verificationFailed: Bool = false
    @State private var showCloseAutomation: Bool = false
    @State private var showOptions: Bool = false

    public init() {}

    private var steps: [Step] {
        let trigger = "點「新增個人自動化」→「App」→ 勾選會讓你停不下來的 App（可以一次選很多個）→ 選「已開啟」和「立即執行」→ 下一步。"
        if IsleShortcutLinks.gate != nil {
            return [
                Step(id: 1, title: "加入做好的捷徑", detail: "點下面的按鈕，再點「加入捷徑」。"),
                Step(id: 2, title: "選哪些 App 要攔", detail: trigger),
                Step(id: 3, title: "選「Isle 守門」", detail: "在清單裡點剛剛加入的「Isle 守門」，完成。")
            ]
        }
        return [
            Step(id: 1, title: "選哪些 App 要攔", detail: trigger),
            Step(id: 2, title: "取得目前的 App", detail: "點「新增空白自動化」，搜尋並加入「取得目前的 App」。"),
            Step(id: 3, title: "檢查要不要攔", detail: "搜尋「Chrono Isle」，加入「檢查 Chrono Isle 是否應攔截 App」，把「目前開啟的 App 名稱」填成上一步的「目前的 App」。"),
            Step(id: 4, title: "要攔就跳出來", detail: "加入「如果」，條件用上一步的結果「為 是」；在「如果」裡面放「啟動 Chrono Isle 警報攔截畫面」，其他都留空。")
        ]
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    introSection
                    stepsSection
                    EditorialRule()
                    verificationSection
                    EditorialRule()
                    closeAutomationSection
                    optionsSection
                    EditorialRule()
                    safariExtensionSection

                    Button {
                        store.completeOnboarding()
                        dismiss()
                    } label: {
                        Text(isWorking ? "完成" : "之後再設定")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle(
                        fill: isWorking ? IsleTheme.kodakGold : IsleTheme.celluloidSurface,
                        foreground: isWorking ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk
                    ))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .cinemaScrollEdgeSafe()
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("自動攔截設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("關閉") { dismiss() }
                        .foregroundStyle(IsleTheme.ivoryInk)
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active, verificationRequestedAt != nil else { return }
                finishVerification()
            }
        }
    }

    /// 只有真的收到過捷徑訊號才算設定完成，不靠使用者自己勾選。
    private var isWorking: Bool { store.state.lastShortcutHeartbeatAt != nil }

    // MARK: - 說明

    private var introSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isWorking ? "自動攔截已經設定好了" : "讓 Isle 在你打開社群時跳出來")
                .font(IsleTheme.display(22, weight: .bold))
                .foregroundStyle(IsleTheme.ivoryInk)
            Text("iPhone 規定這一步要你親手做，但只要一次。之後要管哪些 App，在「防線」裡開關就好。")
                .font(IsleTheme.body(14))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .lineSpacing(3)
            if let last = store.state.lastShortcutHeartbeatAt {
                Label(
                    "上次運作：\(last.formatted(date: .abbreviated, time: .shortened))",
                    systemImage: "checkmark.circle.fill"
                )
                .font(IsleTheme.body(13, weight: .medium))
                .foregroundStyle(IsleTheme.patinaGreen)
            }
        }
    }

    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(steps) { step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(step.id)")
                        .font(IsleTheme.numeric(14, weight: .bold))
                        .foregroundStyle(IsleTheme.cinemaObsidian)
                        .frame(width: 28, height: 28)
                        .background(IsleTheme.kodakGold)
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title)
                            .font(IsleTheme.body(15, weight: .semibold))
                            .foregroundStyle(IsleTheme.ivoryInk)
                        Text(step.detail)
                            .font(IsleTheme.body(13))
                            .foregroundStyle(IsleTheme.silverHalideSecondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if let gate = IsleShortcutLinks.gate {
                Button { openURL(gate) } label: {
                    Label("加入「Isle 守門」捷徑", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())
            }
            Button {
                openShortcutsAutomationCreator()
            } label: {
                Label("打開「捷徑」新增自動化", systemImage: "arrow.up.forward.app")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle())
        }
    }

    // MARK: - 測試

    private var verificationTargetApp: MonitoredApp? {
        store.state.monitoredApps.first { $0.isEnabled && $0.websiteDomain == nil && $0.launchURL != nil }
    }

    private var verificationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader("TEST", title: "測試有沒有設定成功")

            if verificationSucceeded {
                Label("成功！打開 \(store.state.lastDetectedAppName ?? "受控 App") 時 Isle 有收到。", systemImage: "checkmark.seal.fill")
                    .font(IsleTheme.body(14, weight: .semibold))
                    .foregroundStyle(IsleTheme.patinaGreen)
            } else if verificationFailed {
                Text("沒有收到。最常見的原因：\n• 自動化選成「執行前先詢問」，要改成「立即執行」\n• 選到「已關閉」，要改成「已開啟」\n• 自動化裡沒有勾到剛才打開的 App")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.kodakGold)
                    .lineSpacing(4)
            }

            if let target = verificationTargetApp, let url = target.launchURL {
                Text("會打開 \(target.name)，看到畫面後再切回這裡。")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    verificationRequestedAt = Date()
                    verificationSucceeded = false
                    verificationFailed = false
                    openURL(url)
                } label: {
                    Label("打開 \(target.name) 測試", systemImage: "arrow.up.right.square")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: IsleTheme.celluloidSurface,
                    foreground: IsleTheme.kodakGold
                ))
            } else {
                Text("先到「防線」加入至少一個 App，就能在這裡測試。")
                    .font(IsleTheme.body(13))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
        }
    }

    private func finishVerification() {
        guard let requested = verificationRequestedAt else { return }
        store.reloadFromDisk()
        // 狀態檔的時間只精確到秒，比對時留一秒餘裕
        if let heartbeat = store.state.lastShortcutHeartbeatAt, heartbeat >= requested.addingTimeInterval(-1) {
            verificationSucceeded = true
            verificationFailed = false
            HapticAlarmEngine.shared.playSuccessPulse()
        } else {
            verificationFailed = true
        }
        verificationRequestedAt = nil
    }

    // MARK: - 選用項目

    private var closeAutomationSection: some View {
        DisclosureGroup("選用：時間到還沒離開就響警報", isExpanded: $showCloseAutomation) {
            VStack(alignment: .leading, spacing: 8) {
                Text("再新增一條自動化：同樣的 App，選「已關閉」和「立即執行」，只放一個動作「通知 Chrono Isle 已離開受控 App」。")
                Text("有了它，Isle 才知道你離開了沒：提早離開不會誤響，賴著不走才會響。沒設定的話，時間到只會跳通知。")
                Text("另外，把「捷徑」App 也勾進第一條自動化，半夜想偷偷關掉它時也會被攔下。")
            }
            .font(IsleTheme.body(13))
            .foregroundStyle(IsleTheme.silverHalideSecondary)
            .lineSpacing(4)
            .padding(.top, 6)
        }
        .font(IsleTheme.body(14, weight: .medium))
        .foregroundStyle(IsleTheme.ivoryInk)
        .tint(IsleTheme.silverHalideSecondary)
    }

    private var optionsSection: some View {
        DisclosureGroup("其他選項", isExpanded: $showOptions) {
            Toggle("自動化裡新勾的 App，自動加進受控清單", isOn: Binding(
                get: { store.state.autoRegisterDetectedApps },
                set: { store.setAutoRegisterDetectedApps($0) }
            ))
            .font(IsleTheme.body(14))
            .padding(.top, 6)
        }
        .font(IsleTheme.body(14, weight: .medium))
        .foregroundStyle(IsleTheme.ivoryInk)
        .tint(IsleTheme.kodakGold)
    }

    private var safariExtensionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            EditorialSectionHeader("EXTENSIONS", title: "Sideloadly / SideStore 與 Safari 網站防線")
            Text("1. 使用 Sideloadly 安裝或自動續簽時，打開 Advanced Options 並確認「Remove App Extensions」不要勾選（若用 SideStore 則選「保留 Keep」），才能保留桌面小工具、動態島與網站防線。\n2. 至 iPhone「設定」→「App」→「Safari」→「延伸功能」開啟「Chrono Isle 網站防線」並允許所有網站。")
                .font(IsleTheme.body(12))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .lineSpacing(4)
        }
    }

    private func openShortcutsAutomationCreator() {
        if let createURL = URL(string: "shortcuts://create-automation") {
            openURL(createURL)
        }
    }
}

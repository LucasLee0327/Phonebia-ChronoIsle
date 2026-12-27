import Combine
import SwiftUI

public struct ShortcutsWizardView: View {
    private enum AutomationStep: Int, CaseIterable, Identifiable {
        case trigger = 1
        case currentApp = 2
        case checkAccess = 3
        case triggerAlarm = 4

        var id: Int { rawValue }

        var code: String { "0\(rawValue)" }

        var shortLabel: String {
            switch self {
            case .trigger: return "觸發"
            case .currentApp: return "取得 App"
            case .checkAccess: return "檢查規則"
            case .triggerAlarm: return "攔截警報"
            }
        }

        var detailText: String {
            switch self {
            case .trigger:
                return "點右上「新增自動化」→ 選「App」→ 一次勾選所有想管的 App（如 Instagram、Facebook、Threads）→ 勾「已開啟」＋「立即執行」→ 下一步。"
            case .currentApp:
                return "點「新增空白自動化」→ 加入動作「取得目前的 App」（iOS 18.2+ 內建）。"
            case .checkAccess:
                return "加入「檢查 Chrono Isle 是否應攔截 App」→ 將「目前開啟的 App 名稱」設為上一步取得的「目前的 App」。"
            case .triggerAlarm:
                return "加入「如果 (If)」：條件設「檢查結果 為 是」→ 裡面放入「啟動 Chrono Isle 警報攔截畫面」（參數皆可留空），「否則」留空即完成！"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared

    @State private var activeStepIndex: Int = 0
    @State private var verificationRequestedAt: Date?
    @State private var verificationSucceeded: Bool = false
    @State private var showStrictExpiryDetails: Bool = false

    private let flowTimer = Timer.publish(every: 2.2, on: .main, in: .common).autoconnect()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    connectionStatusSection
                    EditorialRule()
                    interactiveFlowVisualizerSection
                    EditorialRule()
                    liveHeartbeatVerificationSection
                    EditorialRule()
                    autoSyncOptionsSection
                    EditorialRule()
                    safariExtensionSection
                    EditorialRule()
                    strictExpiryDisclosureSection

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.setUniversalShortcutConfigured(true)
                        store.completeOnboarding()
                        dismiss()
                    } label: {
                        Text("我已完成通用捷徑設定，開始使用")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle())
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .cinemaScrollEdgeSafe()
            .background(IsleTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("捷徑自動化精靈 2.0")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("關閉") { dismiss() }
                        .foregroundStyle(IsleTheme.ivoryInk)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("新增自動化") {
                        openShortcutsAutomationCreator()
                    }
                    .font(IsleTheme.body(14, weight: .semibold))
                    .foregroundStyle(IsleTheme.kodakGold)
                }
            }
            .onReceive(flowTimer) { _ in
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.28)) {
                    activeStepIndex = (activeStepIndex + 1) % AutomationStep.allCases.count
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active, let requested = verificationRequestedAt else { return }
                store.reloadFromDisk()
                if let heartbeat = store.state.lastShortcutHeartbeatAt, heartbeat >= requested {
                    verificationSucceeded = true
                    HapticAlarmEngine.shared.playSuccessPulse()
                }
            }
        }
    }

    // MARK: - Status & Heartbeat Overview

    private var connectionStatusSection: some View {
        let isReady = store.hasAnyShortcutSetup
        let health = store.shortcutHealthStatus()

        return VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(
                "ONE-TIME SETUP",
                title: isReady ? "全機通用捷徑已建置" : "全機只需建立 1 條通用捷徑",
                trailing: isReady ? "CONFIGURED" : "PENDING"
            )

            Text("不用為每個 App 分開設定。建好這 1 條通用自動化後，在 Chrono Isle「防線」直接開關任何 App 都會即時生效。")
                .font(IsleTheme.body(13))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .lineSpacing(3)

            if let lastHeartbeat = store.state.lastShortcutHeartbeatAt {
                HStack(spacing: 8) {
                    Circle()
                        .fill(IsleTheme.patinaGreen)
                        .frame(width: 7, height: 7)
                    let appLabel = store.state.lastDetectedAppName ?? "受控 App"
                    Text("最近真實心跳：\(appLabel) · \(lastHeartbeat.formatted(date: .abbreviated, time: .shortened))")
                        .font(IsleTheme.body(12, weight: .medium))
                        .foregroundStyle(IsleTheme.patinaGreen)
                }
            }

            if case .staleNeedsCheck(let days) = health {
                Text("已超過 \(days) 天未收到捷徑心跳；建議點下方「實測驗證心跳」確認自動化仍維持「立即執行」。")
                    .font(IsleTheme.body(12, weight: .medium))
                    .foregroundStyle(IsleTheme.kodakGold)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(IsleTheme.kodakGold.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    // MARK: - Animated 4-Step Flow Visualizer

    private var interactiveFlowVisualizerSection: some View {
        let steps = AutomationStep.allCases
        let current = steps[activeStepIndex]

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader("4 ACTIONS FLOW", title: "60 秒建立全機通用攔截自動化")

            // Animated horizontal step flow bar
            HStack(spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { idx, step in
                    let isSelected = idx == activeStepIndex
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            activeStepIndex = idx
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(step.code)
                                .font(IsleTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(isSelected ? IsleTheme.cinemaObsidian : IsleTheme.silverHalideSecondary)
                            Text(step.shortLabel)
                                .font(IsleTheme.body(11, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk.opacity(0.8))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(isSelected ? IsleTheme.kodakGold : IsleTheme.celluloidSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(isSelected ? Color.clear : IsleTheme.hairline, lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Active step detail + complete step list
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { idx, step in
                    let isCurrent = idx == activeStepIndex
                    HStack(alignment: .top, spacing: 12) {
                        Text(step.code)
                            .font(IsleTheme.eyebrow(10, weight: .bold))
                            .foregroundStyle(isCurrent ? IsleTheme.cinemaObsidian : IsleTheme.ivoryInk)
                            .frame(width: 26, height: 26)
                            .background(isCurrent ? IsleTheme.kodakGold : IsleTheme.elevatedReel)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                        Text(step.detailText)
                            .font(IsleTheme.body(13, weight: isCurrent ? .medium : .regular))
                            .foregroundStyle(isCurrent ? IsleTheme.ivoryInk : IsleTheme.silverHalideSecondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            }

            HStack(spacing: 10) {
                Button {
                    openShortcutsAutomationCreator()
                } label: {
                    Label("開啟捷徑自動化", systemImage: "arrow.up.forward.app")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())

                Button {
                    coordinator.triggerTestCinemaBreach(level: 2)
                } label: {
                    Label("試拉警報", systemImage: "bell.badge")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle(
                    fill: IsleTheme.celluloidSurface,
                    foreground: IsleTheme.kodakGold
                ))
            }
        }
    }

    // MARK: - Real Heartbeat Verification

    private var verificationTargetApp: MonitoredApp? {
        if let ig = store.state.monitoredApps.first(where: {
            $0.name.lowercased().contains("instagram") && $0.launchURL != nil
        }) {
            return ig
        }
        return store.state.monitoredApps.first(where: { $0.isEnabled && $0.launchURL != nil })
            ?? store.state.monitoredApps.first(where: { $0.launchURL != nil })
    }

    private var liveHeartbeatVerificationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorialSectionHeader(
                "HEARTBEAT TEST",
                title: "實機心跳驗證",
                trailing: verificationSucceeded ? "VERIFIED" : nil
            )

            Text("建好自動化後，點下方按鈕跳轉開啟受控 App（如 Instagram）再切回 Chrono Isle；只要系統收到捷徑回傳的心跳紀錄，代表真實攔截鏈路已打通。")
                .font(IsleTheme.body(13))
                .foregroundStyle(IsleTheme.silverHalideSecondary)
                .lineSpacing(3)

            if verificationSucceeded {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(IsleTheme.patinaGreen)
                    Text("實機驗證成功！已收到 \(store.state.lastDetectedAppName ?? "受控 App") 回傳的真實捷徑心跳。")
                        .font(IsleTheme.body(13, weight: .semibold))
                        .foregroundStyle(IsleTheme.patinaGreen)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(IsleTheme.patinaGreen.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            if let target = verificationTargetApp, let url = target.launchURL {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    verificationRequestedAt = Date()
                    verificationSucceeded = false
                    openURL(url)
                } label: {
                    HStack {
                        Image(systemName: "waveform.path.ecg")
                        Text("實測開啟 \(target.name) 驗證心跳")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                    }
                    .font(IsleTheme.body(14, weight: .semibold))
                    .foregroundStyle(IsleTheme.ivoryInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(IsleTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(IsleTheme.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            } else {
                Text("請先於「防線 → 受控 App 清單」加入至少 1 個 App（例如 Instagram），即可在此實測心跳。")
                    .font(IsleTheme.body(12))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
        }
    }

    // MARK: - Options & Secondary Guides

    private var autoSyncOptionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("AUTO SYNC", title: "連動設定")

            Toggle("捷徑觸發時自動將新 App 收錄進受控清單", isOn: Binding(
                get: { store.state.autoRegisterDetectedApps },
                set: { store.setAutoRegisterDetectedApps($0) }
            ))
            .font(IsleTheme.body(14))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.kodakGold)

            Toggle("我已完成「通用自動化」設定", isOn: Binding(
                get: { store.state.universalShortcutConfigured },
                set: { store.setUniversalShortcutConfigured($0) }
            ))
            .font(IsleTheme.body(14))
            .foregroundStyle(IsleTheme.ivoryInk)
            .tint(IsleTheme.patinaGreen)
        }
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

    private var strictExpiryDisclosureSection: some View {
        DisclosureGroup("進階：通行證到期強化控制與防偷關建議", isExpanded: $showStrictExpiryDetails) {
            VStack(alignment: .leading, spacing: 8) {
                Text("A. 提早離開不誤響：再建一條「App 已關閉 ＋ 立即執行」→「取得目前的 App」→「通知 Chrono Isle 已離開受控 App」。")
                Text("B. 到期物理拉回：搭配 iOS「Chrono Isle 通行中」專注模式，在結束時自動檢查是否應攔截並喚醒警報。")
                Text("C. 防半夜偷關：強烈建議把「捷徑」App 本身也勾進同一條監聽自動化清單。")
            }
            .font(IsleTheme.body(12))
            .foregroundStyle(IsleTheme.silverHalideSecondary)
            .lineSpacing(4)
            .padding(.top, 6)
        }
        .font(IsleTheme.body(13, weight: .medium))
        .foregroundStyle(IsleTheme.silverHalideSecondary)
        .tint(IsleTheme.silverHalideSecondary)
    }

    private func openShortcutsAutomationCreator() {
        if let createURL = URL(string: "shortcuts://create-automation") {
            openURL(createURL)
        } else if let fallback = URL(string: "shortcuts://") {
            openURL(fallback)
        }
    }
}

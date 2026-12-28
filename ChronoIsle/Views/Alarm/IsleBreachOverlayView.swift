import Combine
import SwiftUI

public struct IsleBreachOverlayView: View {
    public let session: ActiveBreachSession

    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared
    @State private var audio = AlarmAudioEngine.shared

    @State private var showBreathing = false
    @State private var showGrounding = false
    @State private var showFlashcardChallenge = false
    @State private var showQRScanner = false
    @State private var qrFallbackSeconds = 180
    @State private var kaijuDropped = false

    private let l4Ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init(session: ActiveBreachSession) {
        self.session = session
    }

    private var customMediaItem: CustomMediaItem? {
        guard let mediaID = session.selectedMediaID else { return nil }
        return store.state.customMedia.first { $0.id == mediaID }
    }

    private var isExtremeRedActive: Bool {
        store.state.alarmSettings.extremeRedWashEnabled || session.escalationLevel >= 4
    }

    private var hasFlashcards: Bool {
        store.state.flashcardDecks.contains { !$0.cards.isEmpty }
    }

    private var headlineText: String {
        if let focusTitle = session.activeFocusTitle, !focusTitle.isEmpty {
            return "【快報】島主開工《\(focusTitle)》途中，本週第 \(session.weeklyAppBreachCount) 次偷點開 \(session.app.name)！"
        }
        return "【快報】本週第 \(session.weeklyAppBreachCount) 次違規開啟 \(session.app.name)！奇蹟島拉響防空警報！"
    }

    public var body: some View {
        ZStack {
            // Base deep disaster backdrop
            IsleTheme.deepOceanSlate.ignoresSafeArea()

            // Independent custom media / meme giant-face backdrop (stacks cleanly under red filter)
            if store.state.alarmSettings.customBackdropEnabled,
               let item = customMediaItem {
                AnimatedMediaView(item: item, contentMode: .scaleAspectFill)
                    .ignoresSafeArea()
                    .opacity(0.62)
            }

            // Stackable extreme red alert wash
            if isExtremeRedActive {
                LinearGradient(
                    colors: [
                        IsleTheme.breakingRed.opacity(0.62),
                        Color.black.opacity(0.35),
                        IsleTheme.breakingRed.opacity(0.68)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            } else {
                Color.black.opacity(0.45).ignoresSafeArea()
            }

            VStack(spacing: 0) {
                if session.escalationLevel >= 2 {
                    breakingNewsRibbon
                }

                ScrollView {
                    VStack(spacing: 18) {
                        headerBadge
                        if session.escalationLevel >= 3 {
                            giantThumbKaijuStage
                        }
                        if coordinator.graceRemainingSeconds > 0.05 && session.escalationLevel >= 2 {
                            detonatorCountdownCard
                        }
                        headlineCard
                        if session.detonationMode.isSilentHapticOnly {
                            silentModeNotice
                        } else if coordinator.isAlarmSounding {
                            OscilloscopeView(level: audio.currentMeterLevel, color: IsleTheme.cautionYellow)
                                .padding(.horizontal, 12)
                        }
                        if let ruined = session.ruinedBuildingName, session.escalationLevel >= 3 {
                            ruinAlertCard(ruined)
                        }
                        actionButtons
                    }
                    .padding(20)
                }

                if session.escalationLevel >= 2 {
                    breakingNewsRibbon
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if session.escalationLevel >= 3 {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.52).delay(0.15)) {
                    kaijuDropped = true
                }
            }
        }
        .sheet(isPresented: $showBreathing) {
            BreathingExerciseView {
                showBreathing = false
                coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "breathing")
            }
        }
        .sheet(isPresented: $showGrounding) {
            GroundingExerciseView {
                showGrounding = false
                coordinator.dismissActiveBreach(outcome: .dismissed, unlockMethod: "grounding")
            }
        }
        .onReceive(l4Ticker) { _ in
            if session.escalationLevel >= 4 && qrFallbackSeconds > 0 {
                qrFallbackSeconds -= 1
            }
        }
        .sheet(isPresented: $showFlashcardChallenge) {
            FlashcardChallengeView(requiredCount: 3) {
                showFlashcardChallenge = false
                coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "flashcard")
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(IsleTheme.deepOceanSlate.ignoresSafeArea())
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showQRScanner) {
            QRCodeScannerView(expectedPayload: store.state.qrKeyConfig.qrPayload) {
                showQRScanner = false
                coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "qr_key")
            }
        }
    }

    private var breakingNewsRibbon: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
            let phase = CGFloat(tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9.0) / 9.0)
            GeometryReader { geo in
                HStack(spacing: 32) {
                    ForEach(0..<3, id: \.self) { _ in
                        Text("BREAKING NEWS ▸ \(headlineText)")
                    }
                }
                .font(IsleTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(IsleTheme.cautionYellow)
                .fixedSize()
                // 每輪剛好位移「一則快訊＋間距」，接縫才不會跳動
                .visualEffect { content, proxy in
                    content.offset(x: -phase * (proxy.size.width + 32) / 3)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
            }
            .frame(height: 28)
            .background(IsleTheme.breakingRed)
            .overlay(alignment: .top) { Rectangle().fill(IsleTheme.cautionYellow).frame(height: 2) }
            .overlay(alignment: .bottom) { Rectangle().fill(IsleTheme.cautionYellow).frame(height: 2) }
            .clipped()
        }
    }

    private var headerBadge: some View {
        HStack(spacing: 8) {
            Text("L\(session.escalationLevel)")
                .font(IsleTheme.eyebrow(12, weight: .bold))
                .foregroundStyle(IsleTheme.deepOceanSlate)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(session.escalationLevel >= 3 ? IsleTheme.cautionYellow : IsleTheme.skyCyan)
                .clipShape(Capsule())

            Text(session.escalationLevel >= 3 ? "巨獸登陸警戒" : session.escalationLevel == 2 ? "突發社死快報" : "海港起浪提醒")
                .font(IsleTheme.display(14, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)

            Spacer()

            Text("第 \(session.takeNumber) 次")
                .font(IsleTheme.numeric(12, weight: .semibold))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
    }

    private var giantThumbKaijuStage: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(IsleTheme.breakingRed.opacity(0.28))
                    .frame(width: 126, height: 126)

                // Stylized comical Giant Thumb Kaiju
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.99, green: 0.73, blue: 0.45), Color(red: 0.85, green: 0.36, blue: 0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 72, height: 108)
                        .overlay(
                            RoundedRectangle(cornerRadius: 34, style: .continuous)
                                .strokeBorder(Color(red: 0.49, green: 0.18, blue: 0.07), lineWidth: 3)
                        )

                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(red: 1.0, green: 0.93, blue: 0.84))
                        .frame(width: 40, height: 26)
                        .offset(y: 10)

                    HStack(spacing: 12) {
                        Circle().fill(.white).frame(width: 16, height: 16)
                            .overlay(Circle().fill(.black).frame(width: 7, height: 7).offset(x: 1, y: 1))
                        Circle().fill(.white).frame(width: 16, height: 16)
                            .overlay(Circle().fill(.black).frame(width: 7, height: 7).offset(x: -1, y: 1))
                    }
                    .offset(y: 52)

                    Capsule()
                        .fill(Color(red: 0.50, green: 0.11, blue: 0.11))
                        .frame(width: 28, height: 14)
                        .offset(y: 78)
                }
                .offset(y: kaijuDropped ? 0 : -120)
                .scaleEffect(kaijuDropped ? 1.0 : 0.7)
            }
            Text("巨型大拇指怪獸登陸！")
                .font(IsleTheme.display(13, weight: .bold))
                .foregroundStyle(IsleTheme.cautionYellow)
        }
    }

    private var detonatorCountdownCard: some View {
        VStack(spacing: 6) {
            Text(session.escalationLevel >= 3 ? "現在退回主畫面，建築就不會被踩爛" : "現在退回主畫面，警報就不會響")
                .font(IsleTheme.body(12, weight: .semibold))
                .foregroundStyle(IsleTheme.cautionYellow)
            Text(String(format: "%.1f s", coordinator.graceRemainingSeconds))
                .font(IsleTheme.heroDisplay(48, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(IsleTheme.breakingRed.opacity(0.32))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(IsleTheme.cautionYellow.opacity(0.8), lineWidth: 1.5))
    }

    private var headlineCard: some View {
        VStack(spacing: 8) {
            Text(session.warningBadge)
                .font(IsleTheme.eyebrow(10, weight: .bold))
                .foregroundStyle(IsleTheme.dawnAmber)
                .tracking(1.6)
            Text(session.warningHeadline)
                .font(IsleTheme.display(22, weight: .bold))
                .foregroundStyle(IsleTheme.foamIvory)
                .multilineTextAlignment(.center)
            Text("規則：\(session.ruleTitle) · 今日清醒 \(Int(round(RuleEngine.todaySoberRatio(in: store.state) * 100)))%")
                .font(IsleTheme.body(12))
                .foregroundStyle(IsleTheme.mistSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(IsleTheme.islandSurface.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(IsleTheme.hairline, lineWidth: 0.8))
    }

    private var silentModeNotice: some View {
        Label("現在只震動、不出聲", systemImage: "iphone.radiowaves.left.and.right")
            .font(IsleTheme.body(12, weight: .semibold))
            .foregroundStyle(IsleTheme.islandMint)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(IsleTheme.islandMint.opacity(0.16))
            .clipShape(Capsule())
    }

    private func ruinAlertCard(_ name: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "flame.fill")
                .foregroundStyle(IsleTheme.cautionYellow)
            Text("「\(name)」被踩成冒煙廢墟了！完成 3 張閃卡、導流讀書 3 分鐘，或開工 15 分鐘即可免費重建。")
                .font(IsleTheme.body(12, weight: .semibold))
                .foregroundStyle(IsleTheme.foamIvory)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(IsleTheme.breakingRed.opacity(0.28))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(IsleTheme.cautionYellow.opacity(0.5), lineWidth: 0.9))
    }

    /// 必要工具在封鎖時段的短暫例外：不必長篇申請，但有時間與次數上限。
    private func replyOnly() {
        let app = session.app
        coordinator.dismissActiveBreach(outcome: .escalatedToEmergency)
        let pass = store.issueInstantShortPass(for: app)
        NotificationService.shared.scheduleEmergencyPassExpiryNotifications(for: pass, strictMode: false)
        if let url = app.launchURL { openURL(url) }
    }

    @ViewBuilder
    private var actionButtons: some View {
        VStack(spacing: 10) {
            if coordinator.isPuttingPhoneDown {
                Label("聲音已停。鎖上螢幕或回主畫面，這次就算守住。", systemImage: "moon.zzz.fill")
                    .font(IsleTheme.body(15, weight: .semibold))
                    .foregroundStyle(IsleTheme.islandMint)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(IsleTheme.islandMint.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else if !session.isTestPreview {
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    coordinator.beginPuttingPhoneDown()
                } label: {
                    Label("好，我放下手機", systemImage: "iphone.slash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle(fill: IsleTheme.islandMint, foreground: IsleTheme.deepOceanSlate))
            }

            if !session.isTestPreview, session.app.role == .essential,
               case .available(let left) = PurposeGate.quickPassStatus(for: session.app, in: store.state) {
                Button(action: replyOnly) {
                    Label("只回重要訊息（\(store.state.emergencyConfig.instantPassDurationMinutes) 分鐘，今天剩 \(left) 次）", systemImage: "bubble.left.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleSecondaryButtonStyle())
            }

            // Primary impulse redirection button
            let studyTargets = store.state.learningRedirectTargets.filter(\.isEnabled)
            if let firstTarget = studyTargets.first {
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    LearningRedirectService.shared.beginRedirect(
                        to: firstTarget,
                        fromL3Breach: session.escalationLevel >= 3
                    )
                } label: {
                    Label("改去 \(firstTarget.name) 讀 3 分鐘", systemImage: firstTarget.symbolName)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleSecondaryButtonStyle())
            }

            if session.escalationLevel >= 4 && store.state.qrKeyConfig.isEnabled {
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    showQRScanner = true
                } label: {
                    Label("掃描實體 QR Code 鑰匙解除 L4", systemImage: "qrcode.viewfinder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle(fill: IsleTheme.cautionYellow, foreground: IsleTheme.deepOceanSlate))

                Button {
                    coordinator.redeemActiveBreach(outcome: .dismissed, unlockMethod: "l4_fallback_180s")
                } label: {
                    Text(qrFallbackSeconds > 0
                         ? "出門在外容錯解除（冷靜倒數 \(qrFallbackSeconds)s）"
                         : "冷靜滿 180 秒：解除 L4 鎖定")
                        .frame(maxWidth: .infinity)
                }
                .disabled(qrFallbackSeconds > 0)
                .buttonStyle(IsleSecondaryButtonStyle())
            } else if session.escalationLevel >= 3 && !hasFlashcards {
                // 沒有任何閃卡時改走著陸練習，避免 L3 變成按了也解不開的死路
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    showGrounding = true
                } label: {
                    Label("進行 30 秒著陸練習解除", systemImage: "wind")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle())
                Text("到「防線 → 代價與導流」匯入閃卡後，答對 3 張可直接贖回廢墟。")
                    .font(IsleTheme.body(11))
                    .foregroundStyle(IsleTheme.mistSecondary)
            } else if session.escalationLevel >= 3 {
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    showFlashcardChallenge = true
                } label: {
                    Label("答對 3 張閃卡贖回並重建廢墟", systemImage: "rectangle.stack.badge.checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle())
            } else if session.escalationLevel == 2 {
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    showGrounding = true
                } label: {
                    Label("進行 30 秒著陸練習解除", systemImage: "wind")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle())
            } else {
                Button {
                    coordinator.silenceAlarmForActiveTask()
                    showBreathing = true
                } label: {
                    Label("10 秒方塊呼吸後放下手機", systemImage: "lungs.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(IsleActionButtonStyle())
            }

            if session.isTestPreview {
                Button("結束演練預覽") {
                    coordinator.dismissActiveBreach(outcome: .abortedInGraceWindow)
                }
                .buttonStyle(IsleSecondaryButtonStyle())
            } else {
                Button {
                    router.routeToEmergencyPassFromBreach(forAppID: session.app.id)
                } label: {
                    Text("真的有急事：申請緊急通行（至少等 30 秒）")
                        .font(IsleTheme.body(12))
                        .foregroundStyle(IsleTheme.mistSecondary)
                        .underline()
                }
                .padding(.top, 4)
            }
        }
    }
}

import SwiftUI

@main
public struct ChronoIsleApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared

    public init() {
        CallStateMonitor.shared.start()
    }

    public var body: some Scene {
        WindowGroup {
            RootTabView()
                .tint(IsleTheme.dawnAmber)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    router.handleDeepLink(url)
                }
                .fullScreenCover(item: $coordinator.activeBreach) { session in
                    IsleBreachOverlayView(session: session)
                        .interactiveDismissDisabled(true)
                }
                .fullScreenCover(item: $coordinator.aftermathSummary) { summary in
                    IsleAftermathView(summary: summary)
                }
                .fullScreenCover(isPresented: $router.presentYearInReview) {
                    IsleYearInReviewView()
                }
                .fullScreenCover(item: $router.purposeGateApp) { app in
                    PurposeGateView(app: app)
                }
                .fullScreenCover(item: $router.layoutEditor) { request in
                    IsleLayoutEditorView(request: request)
                }
                .sheet(isPresented: $router.presentExpansion) {
                    IsleExpansionSheet()
                }
                .sheet(isPresented: $router.presentPostcardShare) {
                    IslePostcardShareView()
                }
                .sheet(isPresented: $router.presentEmergencySheet) {
                    EmergencyPassView(isPresentedAsSheet: true)
                }
                .sheet(isPresented: $router.presentOnboardingWizard) {
                    ShortcutsWizardView()
                }
                .sheet(isPresented: $router.presentQuickLockSheet) {
                    QuickLockSheet()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        store.reloadFromDisk()
                        store.pruneExpiredSessions(now: Date(), saveIfChanged: true)
                        PassEnforcementService.shared.markReturnedToPhonebia()
                        coordinator.handleSceneDidBecomeActive()
                        LearningRedirectService.shared.evaluateReturnOnActive(store: store)
                        consumePendingWidgetControlCommandIfPresent()
                        syncSignatureResignReminder()
                        syncNightlyIslandReminder()
                    case .background:
                        PassEnforcementService.shared.markPhonebiaEnteredBackground()
                        coordinator.handleSceneDidEnterBackground()
                        router.purposeGateApp = nil
                        syncNightlyIslandReminder()
                    default:
                        break
                    }
                }
                .onAppear {
                    welcomeOnFirstLaunch()
                    applyCIPreviewScreenIfRequested()
                    consumePendingWidgetControlCommandIfPresent()
                }
                .task {
                    guard !ProcessInfo.processInfo.arguments.contains("--preview-screen") else {
                        return
                    }
                    _ = await NotificationService.shared.requestAuthorization()
                    syncSignatureResignReminder()
                    syncNightlyIslandReminder()
                }
        }
    }

    /// 第一次打開先送一份禮物，不擋一張設定說明在前面；設定步驟留在首頁的「開始三步」。
    @MainActor
    private func welcomeOnFirstLaunch() {
        guard !ProcessInfo.processInfo.arguments.contains("--preview-screen") else { return }
        if store.grantStarterGiftIfNeeded() {
            store.statusBannerMessage = "歡迎登島！島上有一份見面禮，點它拆開看看。"
        }
        if !store.state.hasCompletedOnboarding { store.completeOnboarding() }
    }

    @MainActor
    private func syncSignatureResignReminder() {
        let signatureInfo = store.signatureExpirationInfo()
        NotificationService.shared.scheduleSideStoreResignReminder(
            expirationDate: signatureInfo.expirationDate
        )
    }

    @MainActor
    private func syncNightlyIslandReminder() {
        NotificationService.shared.scheduleNightlyIslandReminder(
            enabled: store.state.alarmSettings.nightlyIslandReminderEnabled,
            unopenedGiftCount: store.state.isleWorld.unopenedGifts.count + store.pendingBoxes(),
            ruinedBuildingCount: store.state.isleWorld.ruinedBuildings.count,
            now: Date()
        )
    }

    @MainActor
    private func consumePendingWidgetControlCommandIfPresent() {
        guard let command = PendingControlCommand.consumeIfFresh() else { return }
        if command.action == "startBuild" {
            router.selectedTab = .island
            if let existing = store.state.activeFocusSession, !existing.isExpired() {
                return
            }
            _ = store.startBuildSession(title: "", durationMinutes: command.durationMinutes)
        }
    }

    @MainActor
    private func applyCIPreviewScreenIfRequested() {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--preview-screen"),
              idx + 1 < args.count else {
            return
        }
        let target = args[idx + 1].lowercased()
        switch target {
        case "home_3d":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            store.setRendererStyle(.sky3D)
            store.setTimeOfDayPreference(.dusk)
            router.selectedTab = .island
        case "home_panel":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            store.setRendererStyle(.sky3D)
            store.setTimeOfDayPreference(.night)
            router.selectedTab = .island
            router.isHomePanelOpen = true
        case "home_25d":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            store.setRendererStyle(.sea25D)
            store.setTimeOfDayPreference(.day)
            router.selectedTab = .island
        case "archipelago_3d", "archipelago_25d", "layout_3d", "layout_25d", "expansion":
            store.loadArchipelagoForCIScreenshot()
            store.setRendererStyle(target.hasSuffix("3d") ? .sky3D : .sea25D)
            store.setTimeOfDayPreference(.day)
            router.selectedTab = .island
            switch target {
            case "layout_3d", "layout_25d":
                let stored = store.state.isleWorld.warehouseBuildings.first?.id
                router.layoutEditor = .init(focus: .plot(.home), carryingID: target == "layout_3d" ? stored : nil)
            case "expansion": router.presentExpansion = true
            default: router.islandFocus = .all
            }
        case "defense":
            router.selectedTab = .defense
        case "catalog":
            store.loadArchipelagoForCIScreenshot()
            router.selectedTab = .catalog
        case "home_boxes":
            store.loadDailyBoxesForCIScreenshot()
            router.selectedTab = .island
            router.isHomePanelOpen = true
        case "building":
            store.loadArchipelagoForCIScreenshot()
            router.selectedTab = .catalog
            router.catalogDetail = IsleSeries.hanami.entries.last
        case "series":
            store.loadArchipelagoForCIScreenshot()
            router.selectedTab = .catalog
            router.catalogSeries = .hanami
        case "detail_3d", "night_25d":
            store.loadArchipelagoForCIScreenshot()
            store.setRendererStyle(target == "detail_3d" ? .sky3D : .sea25D)
            store.setTimeOfDayPreference(target == "detail_3d" ? .day : .night)
            router.selectedTab = .island
            router.islandFocus = .plot(target == "detail_3d" ? IslePlot(1, 0) : .home)
        case "profile":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.selectedTab = .profile
        case "postcard":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.presentPostcardShare = true
        case "yearreview":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.presentYearInReview = true
        case "purpose":
            router.purposeGateApp = store.state.monitoredApps.last
        case "breach":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            coordinator.triggerTestIsleBreach(level: 3)
        default:
            break
        }
    }
}

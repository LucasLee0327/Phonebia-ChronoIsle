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
                        syncNightlyIslandReminder()
                    case .background:
                        PassEnforcementService.shared.markPhonebiaEnteredBackground()
                        coordinator.handleSceneDidEnterBackground()
                        syncNightlyIslandReminder()
                    default:
                        break
                    }
                }
                .onAppear {
                    presentWizardOnFirstLaunch()
                    applyCIPreviewScreenIfRequested()
                    consumePendingWidgetControlCommandIfPresent()
                }
                .task {
                    guard !ProcessInfo.processInfo.arguments.contains("--preview-screen") else {
                        return
                    }
                    _ = await NotificationService.shared.requestAuthorization()
                    let signatureInfo = store.signatureExpirationInfo()
                    NotificationService.shared.scheduleSideStoreResignReminder(
                        expirationDate: signatureInfo.expirationDate
                    )
                    syncNightlyIslandReminder()
                }
        }
    }

    /// 沒設定捷徑，警報就永遠不會響；第一次開 App 主動帶使用者走一遍，只出現一次。
    @MainActor
    private func presentWizardOnFirstLaunch() {
        guard !ProcessInfo.processInfo.arguments.contains("--preview-screen"),
              !store.state.hasCompletedOnboarding else { return }
        let needsSetup = !store.hasAnyShortcutSetup
        store.completeOnboarding()
        if needsSetup { router.presentOnboardingWizard = true }
    }

    @MainActor
    private func syncNightlyIslandReminder() {
        NotificationService.shared.scheduleNightlyIslandReminder(
            enabled: store.state.alarmSettings.nightlyIslandReminderEnabled,
            unopenedGiftCount: store.state.isleWorld.unopenedGifts.count,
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
        case "home_25d":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            store.setRendererStyle(.sea25D)
            store.setTimeOfDayPreference(.day)
            router.selectedTab = .island
        case "defense":
            router.selectedTab = .defense
        case "catalog":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.selectedTab = .catalog
        case "profile":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.selectedTab = .profile
        case "postcard":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.presentPostcardShare = true
        case "yearreview":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            router.presentYearInReview = true
        case "breach":
            store.loadShowcaseIslandIfEmptyForCIScreenshot()
            coordinator.triggerTestIsleBreach(level: 3)
        default:
            break
        }
    }
}

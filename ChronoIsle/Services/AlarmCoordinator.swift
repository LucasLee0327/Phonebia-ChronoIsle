import Foundation
import Observation

public struct ActiveBreachSession: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let eventID: UUID?
    public let app: MonitoredApp
    public let ruleTitle: String
    public let warningHeadline: String
    public let warningBadge: String
    public let startedAt: Date
    public let isTestPreview: Bool
    public let graceWindowSeconds: Double
    public let selectedMediaID: UUID?
    public let escalationLevel: Int
    public let takeNumber: Int
    public let detonationMode: DetonationOutputMode
    public let activeFocusTitle: String?
    public let weeklyAppBreachCount: Int
    public var ruinedBuildingName: String?

    public init(
        id: UUID,
        eventID: UUID?,
        app: MonitoredApp,
        ruleTitle: String,
        warningHeadline: String,
        warningBadge: String,
        startedAt: Date,
        isTestPreview: Bool,
        graceWindowSeconds: Double,
        selectedMediaID: UUID? = nil,
        escalationLevel: Int = 0,
        takeNumber: Int = 1,
        detonationMode: DetonationOutputMode = .acousticAndVisual,
        activeFocusTitle: String? = nil,
        weeklyAppBreachCount: Int = 1,
        ruinedBuildingName: String? = nil
    ) {
        self.id = id
        self.eventID = eventID
        self.app = app
        self.ruleTitle = ruleTitle
        self.warningHeadline = warningHeadline
        self.warningBadge = warningBadge
        self.startedAt = startedAt
        self.isTestPreview = isTestPreview
        self.graceWindowSeconds = graceWindowSeconds
        self.selectedMediaID = selectedMediaID
        self.escalationLevel = escalationLevel
        self.takeNumber = takeNumber
        self.detonationMode = detonationMode
        self.activeFocusTitle = activeFocusTitle
        self.weeklyAppBreachCount = weeklyAppBreachCount
        self.ruinedBuildingName = ruinedBuildingName
    }
}

public enum BackgroundBreachAction: Equatable, Sendable {
    case ignore
    case dismissPreview
    case abortInGraceOrLowLevel
    case trackBackgroundLeave(requiredLeaveSeconds: TimeInterval)
}

public struct BreachAftermath: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let app: MonitoredApp
    public let todayBlockedCount: Int
    public let exposureSeconds: Int
    public let repairedBuildingName: String?
}

@MainActor
@Observable
public final class AlarmCoordinator {
    public static let shared = AlarmCoordinator()

    public var activeBreach: ActiveBreachSession?
    public var aftermathSummary: BreachAftermath?
    public private(set) var graceRemainingSeconds: Double = 0.0
    public private(set) var isAlarmSounding: Bool = false
    public private(set) var isAudioMutedForTask: Bool = false
    public private(set) var backgroundedBreachAt: Date?
    /// 使用者按了「放下手機」：聲音先停，離開畫面就算守住。
    public private(set) var isPuttingPhoneDown: Bool = false

    private var graceTimer: Timer?
    private var audioBurstTimer: Timer?
    private var lastPickedHeadline: String?
    private var lastPickedMediaID: UUID?

    private init() {
        CallStateMonitor.shared.setOnActiveCallDetected {
            Task { @MainActor in
                let store = PhonebiaStore.shared
                let coordinator = AlarmCoordinator.shared
                guard store.state.allowAccessDuringCalls,
                      let breach = coordinator.activeBreach,
                      !breach.isTestPreview else {
                    return
                }
                coordinator.dismissActiveBreach(outcome: .bypassedForCall)
            }
        }
    }

    public func triggerBreach(app: MonitoredApp, ruleTitle: String) {
        let store = PhonebiaStore.shared
        if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
            return
        }
        let settings = store.state.alarmSettings
        let now = Date()

        if activeBreach != nil { stopHardwareOutputsOnly() }

        let effectiveLevel: Int
        if settings.escalationEnabled {
            let adaptiveBonus = AdaptiveInterventionEngine.adaptiveHourBonus(
                for: now,
                history: store.state.breachHistory,
                enabled: settings.adaptiveLearningEnabled
            )
            let result = EscalationEngine.registerBreach(
                state: store.state.escalationState,
                at: now,
                l4OptInEnabled: settings.l4OptInEnabled,
                adaptiveBonus: adaptiveBonus
            )
            store.updateEscalationState(result.updatedState)
            effectiveLevel = result.effectiveLevel
        } else {
            effectiveLevel = 1
        }

        let detonationMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: AudioRouteDetector.isHeadphoneOrBluetoothConnected(),
            headphoneAutoSilentHaptic: settings.headphoneAutoSilentHaptic,
            quietHours: settings.quietHours,
            meetingSilentUntil: store.state.meetingSilentUntil,
            at: now
        )
        let graceSeconds: Double = effectiveLevel >= 2
            ? (settings.detonationCountdownEnabled ? 2.0 : settings.graceWindowSeconds)
            : settings.graceWindowSeconds

        let takeNum = RuleEngine.todayBreachCount(in: store.state, at: now) + 1
        let weeklyCount = store.weeklyBreachCount(for: app.id, now: now) + 1
        let focusTitle = store.state.activeFocusSession?.title

        let copy = AdaptiveInterventionEngine.pickAdaptiveWarningCopy(
            settings: settings,
            history: store.state.breachHistory,
            avoiding: lastPickedHeadline
        )
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let eventID = store.recordBreachStart(
            app: app,
            ruleTitle: ruleTitle,
            escalationLevel: effectiveLevel,
            quoteCategoryRaw: copy.category?.rawValue,
            soundProfileRaw: settings.soundProfile.rawValue,
            at: now
        )
        let session = ActiveBreachSession(
            id: UUID(),
            eventID: eventID,
            app: app,
            ruleTitle: ruleTitle,
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: now,
            isTestPreview: false,
            graceWindowSeconds: graceSeconds,
            selectedMediaID: pickedMedia?.id,
            escalationLevel: effectiveLevel,
            takeNumber: takeNum,
            detonationMode: detonationMode,
            activeFocusTitle: focusTitle,
            weeklyAppBreachCount: weeklyCount,
            ruinedBuildingName: nil
        )
        beginSession(session, settings: settings)
    }

    public func triggerPassExpiryBreach(app: MonitoredApp, ruleTitle: String = "通行證時間已到") {
        let store = PhonebiaStore.shared
        if store.state.allowAccessDuringCalls && CallStateMonitor.shared.isCallActiveSync() {
            return
        }
        let settings = store.state.alarmSettings
        let now = Date()

        if activeBreach != nil {
            stopHardwareOutputsOnly(deactivateAudioSession: false)
        }

        let effectiveLevel = max(2, store.state.escalationState.currentLevel)
        let detonationMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: AudioRouteDetector.isHeadphoneOrBluetoothConnected(),
            headphoneAutoSilentHaptic: settings.headphoneAutoSilentHaptic,
            quietHours: settings.quietHours,
            meetingSilentUntil: store.state.meetingSilentUntil,
            at: now
        )
        let takeNum = RuleEngine.todayBreachCount(in: store.state, at: now) + 1
        let weeklyCount = store.weeklyBreachCount(for: app.id, now: now) + 1

        let copy = AdaptiveInterventionEngine.pickAdaptiveWarningCopy(
            settings: settings,
            history: store.state.breachHistory,
            avoiding: lastPickedHeadline
        )
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let eventID = store.recordBreachStart(
            app: app,
            ruleTitle: ruleTitle,
            escalationLevel: effectiveLevel,
            quoteCategoryRaw: copy.category?.rawValue,
            soundProfileRaw: settings.soundProfile.rawValue,
            at: now
        )
        let session = ActiveBreachSession(
            id: UUID(),
            eventID: eventID,
            app: app,
            ruleTitle: ruleTitle,
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: now,
            isTestPreview: false,
            graceWindowSeconds: 0.0,
            selectedMediaID: pickedMedia?.id,
            escalationLevel: effectiveLevel,
            takeNumber: takeNum,
            detonationMode: detonationMode,
            activeFocusTitle: store.state.activeFocusSession?.title,
            weeklyAppBreachCount: weeklyCount,
            ruinedBuildingName: nil
        )
        beginSession(session, settings: settings, interruptOtherAudio: true)
        NotificationService.shared.schedulePassExpiryAlarmActiveNotification(appName: app.name)
    }

    public func triggerTestAlarm(customSettings: AlarmSettings? = nil) {
        triggerTestIsleBreach(level: 2, customSettings: customSettings)
    }

    public func triggerTestCinemaBreach(level: Int) {
        triggerTestIsleBreach(level: level)
    }

    public func triggerTestIsleBreach(level: Int, customSettings: AlarmSettings? = nil) {
        let store = PhonebiaStore.shared
        let settings = customSettings ?? store.state.alarmSettings
        let now = Date()
        let clampedLevel = max(1, min(4, level))
        let sampleApp = store.state.monitoredApps.first
            ?? MonitoredAppPreset.catalog[0].toMonitoredApp()

        let detonationMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: AudioRouteDetector.isHeadphoneOrBluetoothConnected(),
            headphoneAutoSilentHaptic: settings.headphoneAutoSilentHaptic,
            quietHours: settings.quietHours,
            meetingSilentUntil: store.state.meetingSilentUntil,
            at: now
        )
        let graceSeconds: Double = clampedLevel >= 2
            ? (settings.detonationCountdownEnabled ? 2.0 : settings.graceWindowSeconds)
            : settings.graceWindowSeconds

        let copy = settings.pickWarningCopy(avoiding: lastPickedHeadline)
        lastPickedHeadline = copy.headline
        let pickedMedia = settings.pickCustomMedia(from: store.state.customMedia, avoiding: lastPickedMediaID)
        lastPickedMediaID = pickedMedia?.id

        let ruinedSample = clampedLevel >= 3
            ? (store.state.isleWorld.intactBuildings.last?.definition.name ?? "海港燈塔")
            : nil

        let session = ActiveBreachSession(
            id: UUID(),
            eventID: nil,
            app: sampleApp,
            ruleTitle: "L\(clampedLevel) 怪獸災難演練",
            warningHeadline: copy.headline,
            warningBadge: copy.badge,
            startedAt: now,
            isTestPreview: true,
            graceWindowSeconds: graceSeconds,
            selectedMediaID: pickedMedia?.id,
            escalationLevel: clampedLevel,
            takeNumber: max(1, RuleEngine.todayBreachCount(in: store.state, at: now) + 1),
            detonationMode: detonationMode,
            activeFocusTitle: store.state.activeFocusSession?.title ?? "讀內科",
            weeklyAppBreachCount: max(1, store.weeklyBreachCount(for: sampleApp.id, now: now) + 1),
            ruinedBuildingName: ruinedSample
        )
        beginSession(session, settings: settings)
    }

    public func redeemActiveBreach(outcome: BreachOutcome = .dismissed, unlockMethod: String? = nil) {
        let repaired = PhonebiaStore.shared.repairOneRuinedBuildingFromRedemption()
        dismissActiveBreach(
            outcome: outcome,
            unlockMethod: unlockMethod,
            repairedBuildingName: repaired?.definition.name
        )
    }

    public func silenceAlarmForActiveTask() {
        guard activeBreach != nil else { return }
        stopHardwareOutputsOnly()
        isAudioMutedForTask = true
    }

    /// 立刻安靜，但不直接放行；若又跑回受控 App，捷徑會再觸發一次並升級。
    public func beginPuttingPhoneDown() {
        guard activeBreach != nil else { return }
        silenceAlarmForActiveTask()
        isPuttingPhoneDown = true
    }

    public func dismissActiveBreach(
        outcome: BreachOutcome = .dismissed,
        unlockMethod: String? = nil,
        repairedBuildingName: String? = nil
    ) {
        guard let session = activeBreach else { return }
        stopHardwareOutputsOnly()
        isAudioMutedForTask = false
        activeBreach = nil
        isPuttingPhoneDown = false
        backgroundedBreachAt = nil
        NotificationService.shared.cancelPassExpiryAlarmActiveNotifications()

        let now = Date()
        let exposure = max(0, Int(now.timeIntervalSince(session.startedAt)))

        if let eventID = session.eventID {
            let store = PhonebiaStore.shared
            store.finalizeBreach(id: eventID, outcome: outcome, unlockMethod: unlockMethod, dismissedAt: now)
            if outcome == .dismissed {
                let blockedCount = RuleEngine.todayBlockedCount(in: store.state, at: now)
                aftermathSummary = BreachAftermath(
                    id: UUID(),
                    app: session.app,
                    todayBlockedCount: blockedCount,
                    exposureSeconds: exposure,
                    repairedBuildingName: repairedBuildingName
                )
            }
        }
    }

    public func clearAftermath() {
        aftermathSummary = nil
    }

    public static func evaluateBackgroundAction(
        session: ActiveBreachSession?,
        graceRemainingSeconds: Double
    ) -> BackgroundBreachAction {
        guard let session else { return .ignore }
        if session.isTestPreview { return .dismissPreview }
        if graceRemainingSeconds > 0.02 || session.escalationLevel <= 1 {
            return .abortInGraceOrLowLevel
        }
        return .trackBackgroundLeave(requiredLeaveSeconds: 30.0)
    }

    public func handleSceneDidEnterBackground(now: Date = Date()) {
        PhonebiaStore.shared.relockSettings()
        if isPuttingPhoneDown {
            dismissActiveBreach(outcome: .abortedInGraceWindow)
            return
        }
        switch Self.evaluateBackgroundAction(session: activeBreach, graceRemainingSeconds: graceRemainingSeconds) {
        case .ignore:
            return
        case .dismissPreview, .abortInGraceOrLowLevel:
            dismissActiveBreach(outcome: .abortedInGraceWindow)
        case .trackBackgroundLeave:
            guard let session = activeBreach else { return }
            backgroundedBreachAt = now
            stopHardwareOutputsOnly()
            NotificationService.shared.scheduleBackgroundEscapeReminder(appName: session.app.name)
        }
    }

    public func handleSceneDidBecomeActive(now: Date = Date()) {
        guard let leftAt = backgroundedBreachAt else { return }
        backgroundedBreachAt = nil
        if activeBreach != nil && EscalationEngine.shouldSettleBackgroundLeave(leftAt: leftAt, returnedAt: now) {
            dismissActiveBreach(outcome: .abortedInGraceWindow)
        }
    }

    private func beginSession(_ session: ActiveBreachSession, settings: AlarmSettings, interruptOtherAudio: Bool = false) {
        // 前一個警報還沒解除就被新的取代時，先幫舊紀錄補上結束時間
        if let replaced = activeBreach?.eventID {
            PhonebiaStore.shared.finalizeBreach(id: replaced, outcome: .dismissed, dismissedAt: session.startedAt)
        }
        graceTimer?.invalidate()
        graceTimer = nil
        audioBurstTimer?.invalidate()
        audioBurstTimer = nil
        isAudioMutedForTask = false
        isPuttingPhoneDown = false
        backgroundedBreachAt = nil
        aftermathSummary = nil
        AppRouter.shared.purposeGateApp = nil
        AppRouter.shared.closeSheets()
        activeBreach = session

        if settings.hapticsEnabled && session.escalationLevel <= 1 {
            HapticAlarmEngine.shared.playClapperboardDoubleTap()
        }

        if session.graceWindowSeconds > 0.1 {
            isAlarmSounding = false
            graceRemainingSeconds = session.graceWindowSeconds
            let startTime = Date()
            graceTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] timer in
                Task { @MainActor [weak self] in
                    guard let self, let current = self.activeBreach, current.id == session.id else {
                        timer.invalidate()
                        return
                    }
                    let elapsed = Date().timeIntervalSince(startTime)
                    let remaining = max(0.0, session.graceWindowSeconds - elapsed)
                    self.graceRemainingSeconds = remaining
                    if remaining <= 0.0 {
                        timer.invalidate()
                        self.graceTimer = nil
                        self.triggerDetonationOutput(for: current, settings: settings, interruptOtherAudio: interruptOtherAudio)
                    }
                }
            }
        } else {
            graceRemainingSeconds = 0
            triggerDetonationOutput(for: session, settings: settings, interruptOtherAudio: interruptOtherAudio)
        }
    }

    private func triggerDetonationOutput(for session: ActiveBreachSession, settings: AlarmSettings, interruptOtherAudio: Bool) {
        guard activeBreach?.id == session.id else { return }
        // 倒數結束才毀建築：畫面承諾「立刻退回主畫面免罰」，就不能一出現就先踩爛
        if session.escalationLevel >= 3 && !session.isTestPreview {
            activeBreach?.ruinedBuildingName = PhonebiaStore.shared.ruinLatestBuildingFromBreach()?.definition.name
        }
        if session.escalationLevel <= 1 {
            isAlarmSounding = false
            if settings.hapticsEnabled { HapticAlarmEngine.shared.playClapperboardDoubleTap() }
            return
        }
        if session.detonationMode.isSilentHapticOnly {
            isAlarmSounding = false
            HapticAlarmEngine.shared.startMaxIntensitySilentHaptics()
            return
        }
        if settings.hapticsEnabled { HapticAlarmEngine.shared.startAlarmHaptics(profile: settings.soundProfile) }
        startAudioNow(settings: settings, appName: session.app.name, interruptOtherAudio: interruptOtherAudio)
    }

    private func startAudioNow(settings: AlarmSettings, appName: String, interruptOtherAudio: Bool = false) {
        guard let session = activeBreach else { return }
        isAlarmSounding = true
        AlarmAudioEngine.shared.startAlarm(settings: settings, appName: appName, interruptOtherAudio: interruptOtherAudio)

        audioBurstTimer?.invalidate()
        audioBurstTimer = nil
        if settings.maxAlarmBurstSeconds >= 1.0 {
            let sessionID = session.id
            audioBurstTimer = Timer.scheduledTimer(withTimeInterval: settings.maxAlarmBurstSeconds, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.activeBreach?.id == sessionID else { return }
                    self.silenceAlarmForActiveTask()
                }
            }
        }
    }

    private func stopHardwareOutputsOnly(deactivateAudioSession: Bool = true) {
        graceTimer?.invalidate()
        graceTimer = nil
        audioBurstTimer?.invalidate()
        audioBurstTimer = nil
        graceRemainingSeconds = 0
        isAlarmSounding = false
        AlarmAudioEngine.shared.stop(restoreVolume: true, deactivateSession: deactivateAudioSession)
        HapticAlarmEngine.shared.stop()
    }
}

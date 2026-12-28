import AVFoundation
import Foundation
import Observation
import UIKit

public enum ExpiryEnforcementAction: Equatable, Sendable {
    case triggerAlarm
    case deferForCall
    case skipDisabled
    case skipMissingAppCloseAutomation
    case skipAppNotOpened
    case skipUserExitedApp
    case skipPhonebiaInForeground
    case skipNotRestricted
}

/// Keeps a lightweight `.mixWithOthers` background audio session alive while an emergency
/// pass is active so Chrono Isle can immediately interrupt media and fire the expiry alarm
/// the exact second the pass runs out (even while the user is inside the target app).
@MainActor
@Observable
public final class PassEnforcementService {
    public static let shared = PassEnforcementService()

    public private(set) var isArmed: Bool = false
    public private(set) var armedAppName: String?
    public private(set) var armedExpiresAt: Date?
    public private(set) var isPhonebiaForeground: Bool = false

    private var keepAlivePlayer: AVAudioPlayer?
    private var expiryTimer: Timer?
    private var deferredCallTimer: Timer?
    private var monitoredPass: EmergencyPass?
    private var interruptionObserver: NSObjectProtocol?
    private var keepAliveWAVCache: Data?

    private init() {
        observeAudioInterruptions()
    }

    // MARK: - Pure Testable Decision Logic

    public static func evaluateExpiryAction(
        pass: EmergencyPass,
        isStillRestrictedAfterExpiry: Bool,
        strictAlarmEnabled: Bool,
        hasVerifiedAppCloseAutomation: Bool,
        allowAccessDuringCalls: Bool,
        isCallActive: Bool,
        appOpenedAt: Date?,
        appClosedAt: Date?,
        isPhonebiaInForeground: Bool
    ) -> ExpiryEnforcementAction {
        guard strictAlarmEnabled else {
            return .skipDisabled
        }
        guard hasVerifiedAppCloseAutomation else {
            return .skipMissingAppCloseAutomation
        }
        guard let appOpenedAt, appOpenedAt >= pass.issuedAt else {
            return .skipAppNotOpened
        }
        if let appClosedAt, appClosedAt >= appOpenedAt {
            return .skipUserExitedApp
        }
        if isPhonebiaInForeground {
            return .skipPhonebiaInForeground
        }
        guard isStillRestrictedAfterExpiry else {
            return .skipNotRestricted
        }
        if allowAccessDuringCalls && isCallActive {
            return .deferForCall
        }
        return .triggerAlarm
    }

    // MARK: - Public Controls

    public func armEnforcement(for pass: EmergencyPass, openedAt: Date? = nil) {
        let store = PhonebiaStore.shared
        guard store.state.emergencyConfig.strictPassExpiryAlarm,
              store.hasVerifiedAppCloseAutomation else {
            if isArmed {
                disarm(deactivateAudio: true)
            }
            return
        }
        guard pass.expiresAt > Date() else { return }
        // 到期時若是開放時段就不必響警報，通知提醒即可
        guard PurposeGate.isUnderRestriction(appID: pass.appID, in: store.state, at: pass.expiresAt) else { return }
        guard let effectiveOpenedAt = openedAt ?? lastOpenedAt(for: pass.appID),
              effectiveOpenedAt >= pass.issuedAt else {
            return
        }
        if let closedAt = lastClosedAt(for: pass.appID), closedAt >= effectiveOpenedAt {
            return
        }

        disarm(deactivateAudio: false)

        monitoredPass = pass
        isArmed = true
        armedAppName = pass.appName
        armedExpiresAt = pass.expiresAt

        startKeepAliveAudio()
        startExpiryCountdownTimer(for: pass)
        Task {
            _ = await AlarmKitScheduler.shared.schedulePassExpiry(pass: pass)
        }
    }

    public func disarm(forAppID appID: UUID? = nil, deactivateAudio: Bool = true) {
        if let appID, let current = monitoredPass, current.appID != appID {
            AlarmKitScheduler.shared.cancelPassExpiry(appID: appID)
            return
        }

        let targetAppID = appID ?? monitoredPass?.appID

        expiryTimer?.invalidate()
        expiryTimer = nil

        deferredCallTimer?.invalidate()
        deferredCallTimer = nil

        keepAlivePlayer?.stop()
        keepAlivePlayer = nil

        monitoredPass = nil
        isArmed = false
        armedAppName = nil
        armedExpiresAt = nil

        if let targetAppID {
            AlarmKitScheduler.shared.cancelPassExpiry(appID: targetAppID)
        } else {
            AlarmKitScheduler.shared.cancelAllPassExpiries()
        }

        if deactivateAudio && !AlarmAudioEngine.shared.isPlaying {
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    public func markAppOpened(appID: UUID, at date: Date = Date()) {
        AppGroupContainer.sharedUserDefaults().set(date.timeIntervalSince1970, forKey: openedTimestampKey(for: appID))
        clearClosedTimestamp(for: appID)
    }

    public func markAppClosed(appID: UUID, at date: Date = Date()) {
        AppGroupContainer.sharedUserDefaults().set(date.timeIntervalSince1970, forKey: closedTimestampKey(for: appID))
        disarm(forAppID: appID, deactivateAudio: true)
        NotificationService.shared.cancelEmergencyPassNotifications(for: appID)
    }

    public func markReturnedToPhonebia(at date: Date = Date()) {
        isPhonebiaForeground = true

        var affectedAppIDs: Set<UUID> = []
        if let armedID = monitoredPass?.appID {
            affectedAppIDs.insert(armedID)
        }

        let store = PhonebiaStore.shared
        if let tracked = store.state.activeTrackedSession, tracked.isEmergencyPass {
            affectedAppIDs.insert(tracked.appID)
            _ = store.settleActiveTrackedSession(at: date)
        }

        for id in affectedAppIDs {
            markAppClosed(appID: id, at: date)
        }

        if isArmed {
            disarm(deactivateAudio: true)
        }
    }

    public func markPhonebiaEnteredBackground() {
        isPhonebiaForeground = false
    }

    public func syncActivePasses(now: Date = Date()) {
        let store = PhonebiaStore.shared
        guard !isPhonebiaForeground,
              store.state.emergencyConfig.strictPassExpiryAlarm,
              store.hasVerifiedAppCloseAutomation else {
            if isArmed {
                disarm(deactivateAudio: true)
            }
            return
        }

        let validPasses = store.state.activePasses
            .filter { pass in
                guard pass.expiresAt > now else { return false }
                guard let openedAt = lastOpenedAt(for: pass.appID), openedAt >= pass.issuedAt else {
                    return false
                }
                if let closedAt = lastClosedAt(for: pass.appID), closedAt >= openedAt {
                    return false
                }
                return true
            }
            .sorted { $0.expiresAt < $1.expiresAt }

        guard let nextPass = validPasses.first else {
            if isArmed {
                disarm(deactivateAudio: true)
            }
            return
        }

        if monitoredPass?.id != nextPass.id {
            armEnforcement(for: nextPass, openedAt: lastOpenedAt(for: nextPass.appID))
        }
    }

    // MARK: - Internals

    private func openedTimestampKey(for appID: UUID) -> String {
        "chronoisle.lastOpenedAt.\(appID.uuidString)"
    }

    private func lastOpenedAt(for appID: UUID) -> Date? {
        let raw = AppGroupContainer.sharedUserDefaults().double(forKey: openedTimestampKey(for: appID))
        guard raw > 0 else { return nil }
        return Date(timeIntervalSince1970: raw)
    }

    private func clearOpenedTimestamp(for appID: UUID) {
        AppGroupContainer.sharedUserDefaults().removeObject(forKey: openedTimestampKey(for: appID))
    }

    private func closedTimestampKey(for appID: UUID) -> String {
        "chronoisle.lastClosedAt.\(appID.uuidString)"
    }

    private func lastClosedAt(for appID: UUID) -> Date? {
        let raw = AppGroupContainer.sharedUserDefaults().double(forKey: closedTimestampKey(for: appID))
        guard raw > 0 else { return nil }
        return Date(timeIntervalSince1970: raw)
    }

    private func clearClosedTimestamp(for appID: UUID) {
        AppGroupContainer.sharedUserDefaults().removeObject(forKey: closedTimestampKey(for: appID))
    }

    private func startKeepAliveAudio() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal in simulator or restricted environments
        }

        let wavData = keepAliveWAVCache ?? {
            let generated = AlarmWaveSynthesizer.makeKeepAliveWAVData()
            keepAliveWAVCache = generated
            return generated
        }()

        do {
            let player = try AVAudioPlayer(data: wavData)
            player.numberOfLoops = -1
            player.volume = 0.02
            player.prepareToPlay()
            player.play()
            keepAlivePlayer = player
        } catch {
            keepAlivePlayer = nil
        }
    }

    private func startExpiryCountdownTimer(for pass: EmergencyPass) {
        expiryTimer?.invalidate()
        expiryTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isArmed, self.monitoredPass?.id == pass.id else { return }
                if Date() >= pass.expiresAt {
                    self.handlePassExpired(pass: pass)
                }
            }
        }
    }

    private func handlePassExpired(pass: EmergencyPass) {
        expiryTimer?.invalidate()
        expiryTimer = nil

        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let now = Date()
        store.pruneExpiredSessions(now: now, saveIfChanged: true)

        let isStillRestricted = RuleEngine.evaluate(
            appID: pass.appID,
            in: store.state,
            at: now,
            isCallActive: false
        ).isBlocked

        let inForeground = isPhonebiaForeground || UIApplication.shared.applicationState == .active
        let action = Self.evaluateExpiryAction(
            pass: pass,
            isStillRestrictedAfterExpiry: isStillRestricted,
            strictAlarmEnabled: store.state.emergencyConfig.strictPassExpiryAlarm,
            hasVerifiedAppCloseAutomation: store.hasVerifiedAppCloseAutomation,
            allowAccessDuringCalls: store.state.allowAccessDuringCalls,
            isCallActive: CallStateMonitor.shared.isCallActiveSync(),
            appOpenedAt: lastOpenedAt(for: pass.appID),
            appClosedAt: lastClosedAt(for: pass.appID),
            isPhonebiaInForeground: inForeground
        )

        switch action {
        case .triggerAlarm:
            disarm(forAppID: pass.appID, deactivateAudio: false)
            NotificationService.shared.cancelEmergencyPassNotifications(for: pass.appID)
            let app = store.findApp(id: pass.appID) ?? MonitoredApp(id: pass.appID, name: pass.appName)
            AlarmCoordinator.shared.triggerPassExpiryBreach(app: app)

        case .deferForCall:
            startDeferredCallCheck(for: pass)

        case .skipDisabled,
             .skipMissingAppCloseAutomation,
             .skipAppNotOpened,
             .skipUserExitedApp,
             .skipPhonebiaInForeground,
             .skipNotRestricted:
            disarm(forAppID: pass.appID, deactivateAudio: true)
        }
    }

    private func startDeferredCallCheck(for pass: EmergencyPass) {
        deferredCallTimer?.invalidate()
        let deadline = pass.expiresAt.addingTimeInterval(30 * 60)
        deferredCallTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isArmed, self.monitoredPass?.id == pass.id else { return }
                let now = Date()
                if now >= deadline {
                    self.disarm(forAppID: pass.appID, deactivateAudio: true)
                    return
                }
                if !CallStateMonitor.shared.isCallActiveSync() {
                    self.deferredCallTimer?.invalidate()
                    self.deferredCallTimer = nil
                    self.handlePassExpired(pass: pass)
                }
            }
        }
    }

    private func observeAudioInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let userInfo = notification.userInfo,
                  let typeVal = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else {
                return
            }
            Task { @MainActor [weak self] in
                guard let self,
                      self.isArmed,
                      self.monitoredPass != nil,
                      !AlarmAudioEngine.shared.isPlaying else {
                    return
                }
                if type == .ended {
                    let session = AVAudioSession.sharedInstance()
                    try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                    try? session.setActive(true)
                    self.keepAlivePlayer?.play()
                }
            }
        }
    }
}

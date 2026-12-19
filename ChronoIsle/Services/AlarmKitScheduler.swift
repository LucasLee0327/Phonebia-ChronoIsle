import Foundation
import SwiftUI
import UserNotifications
#if canImport(AlarmKit)
import AlarmKit
#endif

public enum AlarmScheduleBackend: String, Sendable {
    case alarmKit
    case localNotificationFallback
}

#if canImport(AlarmKit)
@available(iOS 26.0, *)
nonisolated private struct Chrono IsleAlarmMetadata: AlarmMetadata {
    var category: String
    var label: String
}
#endif

@MainActor
public final class AlarmKitScheduler {
    public static let shared = AlarmKitScheduler()

    private var scheduledFilmingAlarmID: UUID?
    private var scheduledPassAlarmIDs: [UUID: UUID] = [:]

    private init() {}

    private var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    public var isAlarmKitAvailableOnOS: Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            return true
        }
        #endif
        return false
    }

    @discardableResult
    public func scheduleFilmingCompletion(session: FocusTimerSession) async -> AlarmScheduleBackend {
        let remaining = session.targetEndAt.timeIntervalSinceNow
        guard remaining > 1 else {
            return .localNotificationFallback
        }

        cancelFilmingCompletion()

        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *) {
            if await scheduleViaAlarmKit(
                duration: remaining,
                alertTitle: "《\(session.title)》已殺青！",
                category: "filming",
                label: session.title,
                tintColor: IsleTheme.kodakGold,
                assignID: { [weak self] id in
                    self?.scheduledFilmingAlarmID = id
                }
            ) {
                return .alarmKit
            }
        }
        #endif

        if !isRunningTests {
            scheduleFallbackNotification(
                identifier: "chronoisle.filming.complete",
                title: "《\(session.title)》已殺青",
                body: "恭喜完成 \(session.durationMinutes) 分鐘深度開拍，回到 Chrono Isle 檢視今晚膠捲曝光！",
                inSeconds: remaining
            )
        }
        return .localNotificationFallback
    }

    public func cancelFilmingCompletion() {
        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *), let id = scheduledFilmingAlarmID {
            try? AlarmManager.shared.cancel(id: id)
        }
        #endif
        scheduledFilmingAlarmID = nil
        if !isRunningTests {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: ["chronoisle.filming.complete"])
            center.removeDeliveredNotifications(withIdentifiers: ["chronoisle.filming.complete"])
        }
    }

    @discardableResult
    public func schedulePassExpiry(pass: EmergencyPass) async -> AlarmScheduleBackend {
        let remaining = pass.expiresAt.timeIntervalSinceNow
        guard remaining > 1 else {
            return .localNotificationFallback
        }

        cancelPassExpiry(appID: pass.appID)

        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *) {
            if await scheduleViaAlarmKit(
                duration: remaining,
                alertTitle: "\(pass.appName) 通行證已到期",
                category: "emergencyPass",
                label: pass.appName,
                tintColor: IsleTheme.safelightRed,
                assignID: { [weak self] id in
                    self?.scheduledPassAlarmIDs[pass.appID] = id
                }
            ) {
                return .alarmKit
            }
        }
        #endif

        return .localNotificationFallback
    }

    public func cancelPassExpiry(appID: UUID) {
        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *), let id = scheduledPassAlarmIDs.removeValue(forKey: appID) {
            try? AlarmManager.shared.cancel(id: id)
        } else {
            scheduledPassAlarmIDs.removeValue(forKey: appID)
        }
        #else
        scheduledPassAlarmIDs.removeValue(forKey: appID)
        #endif
    }

    public func cancelAllPassExpiries() {
        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *) {
            for id in scheduledPassAlarmIDs.values {
                try? AlarmManager.shared.cancel(id: id)
            }
        }
        #endif
        scheduledPassAlarmIDs.removeAll()
    }

    #if canImport(AlarmKit)
    @available(iOS 26.0, *)
    private func scheduleViaAlarmKit(
        duration: TimeInterval,
        alertTitle: String,
        category: String,
        label: String,
        tintColor: Color,
        assignID: (UUID) -> Void
    ) async -> Bool {
        let manager = AlarmManager.shared
        do {
            let authorized: Bool
            switch manager.authorizationState {
            case .authorized:
                authorized = true
            case .notDetermined:
                authorized = try await manager.requestAuthorization() == .authorized
            default:
                authorized = false
            }
            guard authorized else { return false }

            let alertPresentation = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: alertTitle),
                stopButton: AlarmButton(
                    text: "回到片場",
                    textColor: .white,
                    systemImageName: "camera.aperture"
                )
            )
            let attributes = AlarmAttributes(
                presentation: AlarmPresentation(alert: alertPresentation),
                metadata: Chrono IsleAlarmMetadata(category: category, label: label),
                tintColor: tintColor
            )
            let alarmID = UUID()
            let config = AlarmManager.AlarmConfiguration<Chrono IsleAlarmMetadata>.timer(
                duration: duration,
                attributes: attributes,
                stopIntent: nil,
                secondaryIntent: nil,
                sound: .default
            )
            _ = try await manager.schedule(id: alarmID, configuration: config)
            assignID(alarmID)
            return true
        } catch {
            return false
        }
    }
    #endif

    private func scheduleFallbackNotification(
        identifier: String,
        title: String,
        body: String,
        inSeconds: TimeInterval
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, inSeconds), repeats: false)
        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }
}

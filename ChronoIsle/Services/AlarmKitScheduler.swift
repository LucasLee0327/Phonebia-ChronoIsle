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
nonisolated private struct ChronoIsleAlarmMetadata: AlarmMetadata {
    var category: String
    var label: String
}
#endif

@MainActor
public final class AlarmKitScheduler {
    public static let shared = AlarmKitScheduler()

    // 存進 UserDefaults：App 被系統收掉再重開後，仍找得到先前排好的鬧鐘來取消
    private static let filmingIDKey = "chronoisle.alarmkit.build.id"
    private static let passIDsKey = "chronoisle.alarmkit.pass.ids"

    private var scheduledFilmingAlarmID: UUID? {
        get { UserDefaults.standard.string(forKey: Self.filmingIDKey).flatMap(UUID.init(uuidString:)) }
        set { UserDefaults.standard.set(newValue?.uuidString, forKey: Self.filmingIDKey) }
    }

    private var scheduledPassAlarmIDs: [UUID: UUID] {
        get {
            let raw = UserDefaults.standard.dictionary(forKey: Self.passIDsKey) as? [String: String] ?? [:]
            return Dictionary(uniqueKeysWithValues: raw.compactMap { key, value in
                guard let app = UUID(uuidString: key), let alarm = UUID(uuidString: value) else { return nil }
                return (app, alarm)
            })
        }
        set {
            let raw = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.uuidString, $0.value.uuidString) })
            UserDefaults.standard.set(raw, forKey: Self.passIDsKey)
        }
    }

    /// 每次排程／取消就換新：等待授權視窗期間若已停工，回來時會發現不符而作廢。
    private var filmingRequest = UUID()
    private var passRequests: [UUID: UUID] = [:]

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
        let request = filmingRequest

        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *) {
            if await scheduleViaAlarmKit(
                duration: remaining,
                alertTitle: "《\(session.title)》完工！",
                category: "filming",
                label: session.title,
                tintColor: IsleTheme.kodakGold,
                isStillWanted: { [weak self] in self?.filmingRequest == request },
                assignID: { [weak self] id in
                    self?.scheduledFilmingAlarmID = id
                }
            ) {
                return .alarmKit
            }
        }
        #endif

        if !isRunningTests, filmingRequest == request {
            scheduleFallbackNotification(
                identifier: "chronoisle.filming.complete",
                title: "《\(session.title)》完工",
                body: "恭喜完成 \(session.durationMinutes) 分鐘專注，成果已算進今天的建築禮盒，回 Chrono Isle 看看累積幾箱！",
                inSeconds: remaining
            )
        }
        return .localNotificationFallback
    }

    public func cancelFilmingCompletion() {
        filmingRequest = UUID()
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
        let request = UUID()
        passRequests[pass.appID] = request

        #if canImport(AlarmKit)
        if !isRunningTests, #available(iOS 26.0, *) {
            if await scheduleViaAlarmKit(
                duration: remaining,
                alertTitle: "\(pass.appName) 通行證已到期",
                category: "emergencyPass",
                label: pass.appName,
                tintColor: IsleTheme.safelightRed,
                isStillWanted: { [weak self] in self?.passRequests[pass.appID] == request },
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
        passRequests[appID] = nil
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
        passRequests.removeAll()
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
        isStillWanted: () -> Bool,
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
            guard isStillWanted() else { return true }

            let alertPresentation = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: alertTitle),
                stopButton: AlarmButton(
                    text: "回到島上",
                    textColor: .white,
                    systemImageName: "gift.fill"
                )
            )
            let attributes = AlarmAttributes(
                presentation: AlarmPresentation(alert: alertPresentation),
                metadata: ChronoIsleAlarmMetadata(category: category, label: label),
                tintColor: tintColor
            )
            let alarmID = UUID()
            let config = AlarmManager.AlarmConfiguration<ChronoIsleAlarmMetadata>.timer(
                duration: duration,
                attributes: attributes,
                stopIntent: nil,
                secondaryIntent: nil,
                sound: .default
            )
            _ = try await manager.schedule(id: alarmID, configuration: config)
            guard isStillWanted() else {
                try? manager.cancel(id: alarmID)
                return true
            }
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

import Foundation
import UserNotifications

@MainActor
public final class NotificationService {
    public static let shared = NotificationService()

    private init() {}

    public func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    public func scheduleEmergencyPassExpiryNotifications(for pass: EmergencyPass, strictMode: Bool = false) {
        let center = UNUserNotificationCenter.current()
        let ids = passNotificationIDs(for: pass.appID)
        center.removePendingNotificationRequests(withIdentifiers: ids)

        let totalSeconds = pass.expiresAt.timeIntervalSinceNow
        if totalSeconds > 75 {
            let warnContent = UNMutableNotificationContent()
            warnContent.title = "緊急通行證即將到期"
            warnContent.body = "\(pass.appName) 剩餘 1 分鐘通行時間，請準備收尾關閉。"
            warnContent.sound = .default
            warnContent.interruptionLevel = strictMode ? .timeSensitive : .active

            let warnTrigger = UNTimeIntervalNotificationTrigger(
                timeInterval: totalSeconds - 60,
                repeats: false
            )
            center.add(UNNotificationRequest(
                identifier: "chronoisle.pass.warn.\(pass.appID.uuidString)",
                content: warnContent,
                trigger: warnTrigger
            ))
        }

        if totalSeconds > 5 {
            if strictMode {
                let offsets: [TimeInterval] = [0, 12, 28]
                for (index, offset) in offsets.enumerated() {
                    let expireContent = UNMutableNotificationContent()
                    expireContent.title = index == 0 ? "通行時間已結束" : "⚠️ \(pass.appName) 已超時！"
                    expireContent.body = index == 0
                        ? "\(pass.appName) 已恢復封鎖警戒。請立刻離開該 App。"
                        : "\(pass.appName) 通行證已過期 \(Int(offset)) 秒，請立刻退出並返回 Chrono Isle。"
                    expireContent.sound = .default
                    expireContent.interruptionLevel = .timeSensitive

                    let expireTrigger = UNTimeIntervalNotificationTrigger(
                        timeInterval: totalSeconds + offset,
                        repeats: false
                    )
                    center.add(UNNotificationRequest(
                        identifier: "chronoisle.pass.expire.\(index).\(pass.appID.uuidString)",
                        content: expireContent,
                        trigger: expireTrigger
                    ))
                }
            } else {
                let expireContent = UNMutableNotificationContent()
                expireContent.title = "通行證已到期"
                expireContent.body = "\(pass.appName) 已自動恢復封鎖警戒。"
                expireContent.sound = .default
                expireContent.interruptionLevel = .active

                let expireTrigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: totalSeconds,
                    repeats: false
                )
                center.add(UNNotificationRequest(
                    identifier: "chronoisle.pass.expire.0.\(pass.appID.uuidString)",
                    content: expireContent,
                    trigger: expireTrigger
                ))
            }
        }
    }

    public func cancelEmergencyPassNotifications(for appID: UUID) {
        let center = UNUserNotificationCenter.current()
        let ids = passNotificationIDs(for: appID)
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    public func schedulePassExpiryAlarmActiveNotification(appName: String) {
        let center = UNUserNotificationCenter.current()
        let id = "chronoisle.pass.alarm.active"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "⏰ 通行時間已到・警報啟動"
        content.body = "\(appName) 已超時！請立刻離開並點此回到 Chrono Isle 關閉警報。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func cancelPassExpiryAlarmActiveNotifications() {
        let center = UNUserNotificationCenter.current()
        let id = "chronoisle.pass.alarm.active"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }

    private func passNotificationIDs(for appID: UUID) -> [String] {
        let key = appID.uuidString
        return [
            "chronoisle.pass.warn.\(key)",
            "chronoisle.pass.expire.\(key)",
            "chronoisle.pass.expire.0.\(key)",
            "chronoisle.pass.expire.1.\(key)",
            "chronoisle.pass.expire.2.\(key)"
        ]
    }

    public func scheduleBackgroundEscapeReminder(appName: String) {
        let content = UNMutableNotificationContent()
        content.title = "警報尚未解除"
        content.body = "偵測到離開 Chrono Isle，\(appName) 仍處於禁止時段，請回畫面確認關閉。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.5, repeats: false)
        let req = UNNotificationRequest(
            identifier: "chronoisle.escape.reminder",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(req)
    }

    public struct ResignReminderItem: Equatable, Sendable {
        public let id: String
        public let fireDate: Date
        public let title: String
        public let body: String
        public let isTimeSensitive: Bool

        public init(
            id: String,
            fireDate: Date,
            title: String,
            body: String,
            isTimeSensitive: Bool
        ) {
            self.id = id
            self.fireDate = fireDate
            self.title = title
            self.body = body
            self.isTimeSensitive = isTimeSensitive
        }
    }

    public static let resignReminderIDs: [String] = [
        "chronoisle.sidestore.resign",
        "chronoisle.sidestore.resign.48h",
        "chronoisle.sidestore.resign.24h",
        "chronoisle.sidestore.resign.6h"
    ]

    public static func resignReminderSchedule(expirationDate: Date, now: Date = Date()) -> [ResignReminderItem] {
        let candidates: [ResignReminderItem] = [
            ResignReminderItem(
                id: "chronoisle.sidestore.resign.48h",
                fireDate: expirationDate.addingTimeInterval(-48 * 3600),
                title: "Chrono Isle 簽章剩餘 2 天",
                body: "這兩天有碰電腦時，把手機插上 USB 15 秒讓 Sideloadly 自動續簽即可（不需要 Wi-Fi）。",
                isTimeSensitive: false
            ),
            ResignReminderItem(
                id: "chronoisle.sidestore.resign.24h",
                fireDate: expirationDate.addingTimeInterval(-24 * 3600),
                title: "Chrono Isle 簽章明天到期",
                body: "今天記得把手機插上電腦自動續簽，避免防線停擺。萬一過期請直接重簽覆蓋，絕對不要刪除 App！",
                isTimeSensitive: true
            ),
            ResignReminderItem(
                id: "chronoisle.sidestore.resign.6h",
                fireDate: expirationDate.addingTimeInterval(-6 * 3600),
                title: "⚠️ Chrono Isle 簽章只剩 6 小時",
                body: "請盡快把手機插上電腦續簽。若不慎過期打不開，千萬別刪除 App，直接用 Sideloadly 重簽覆蓋就能保留整座島！",
                isTimeSensitive: true
            )
        ]
        return candidates.filter { $0.fireDate > now }
    }

    public func scheduleSideStoreResignReminder(from signedAt: Date) {
        scheduleSideStoreResignReminder(expirationDate: signedAt.addingTimeInterval(7 * 24 * 3600))
    }

    public func scheduleSideStoreResignReminder(expirationDate: Date, now: Date = Date()) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.resignReminderIDs)

        let items = Self.resignReminderSchedule(expirationDate: expirationDate, now: now)
        for item in items {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.interruptionLevel = item.isTimeSensitive ? .timeSensitive : .active

            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
        }
    }

    public func scheduleNightlyIslandReminder(
        enabled: Bool,
        unopenedGiftCount: Int,
        ruinedBuildingCount: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) {
        let center = UNUserNotificationCenter.current()
        let id = "chronoisle.island.nightly"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard enabled, (unopenedGiftCount > 0 || ruinedBuildingCount > 0) else { return }

        var comps = calendar.dateComponents([.year, .month, .day], from: now)
        comps.hour = 21
        comps.minute = 30
        guard let fireDate = calendar.date(from: comps), fireDate > now else { return }

        let content = UNMutableNotificationContent()
        if unopenedGiftCount > 0 && ruinedBuildingCount > 0 {
            content.title = "空島有 \(unopenedGiftCount) 箱禮盒待拆與 \(ruinedBuildingCount) 棟廢墟待修"
            content.body = "睡前回空島拆開今天的專注獎勵，並修復被怪獸踩踏的建築吧。"
        } else if unopenedGiftCount > 0 {
            content.title = "空島有 \(unopenedGiftCount) 箱待拆禮盒"
            content.body = "今天辛苦守住專注了，回 Chrono Isle 拆開你的驚喜奇蹟建築吧。"
        } else {
            content.title = "空島還有 \(ruinedBuildingCount) 棟冒煙廢墟"
            content.body = "答對 3 張閃卡或導流讀書 3 分鐘，就能免費重建你的建築。"
        }
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func cancelNightlyIslandReminder() {
        let center = UNUserNotificationCenter.current()
        let id = "chronoisle.island.nightly"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }
}

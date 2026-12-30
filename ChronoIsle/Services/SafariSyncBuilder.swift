import Foundation

public struct SafariSyncPayload: Codable, Equatable, Sendable {
    public struct WebsiteEntry: Codable, Equatable, Sendable {
        public let domain: String
        public let displayName: String
        public let isEnabled: Bool
        public let alwaysBlock: Bool
    }

    public struct ScheduleEntry: Codable, Equatable, Sendable {
        public let title: String
        public let startMinute: Int
        public let endMinute: Int
        public let weekdays: [Int]
        public let isEnabled: Bool
    }

    public struct PassEntry: Codable, Equatable, Sendable {
        public let target: String
        public let expiresAt: Double
    }

    public let v: Int
    public let syncedAt: Double
    public let autoTriggerAlarm: Bool
    public let websites: [WebsiteEntry]
    public let schedules: [ScheduleEntry]
    public let quickLockEndsAt: Double?
    public let passes: [PassEntry]
    public let quotes: [String]
    /// 同步完成後可直接前往的網域（剛核發網站通行證時使用）。
    public var returnTo: String?
}

public enum SafariSyncBuilder {
    public static let syncBaseURL = "https://github.com/LucasLee0327/Phonebia-ChronoIsle"
    public static let hashPrefix = "chronoisle_sync="
    /// 封鎖頁背景圖接在規則後面，不塞進 JSON，避免多一次 Base64 膨脹。
    public static let imageSeparator = "&img="

    public static func buildPayload(
        from state: PhonebiaState,
        returnToDomain: String? = nil,
        now: Date = Date()
    ) -> SafariSyncPayload {
        let websites = state.blockedWebsites.map {
            SafariSyncPayload.WebsiteEntry(
                domain: BlockedWebsite.normalizeDomain($0.domain),
                displayName: $0.displayName,
                isEnabled: $0.isEnabled,
                alwaysBlock: $0.alwaysBlock
            )
        }

        let schedules = state.schedules
            .filter { $0.isEnabled }
            .map {
                SafariSyncPayload.ScheduleEntry(
                    title: $0.title,
                    startMinute: $0.startMinute,
                    endMinute: $0.endMinute,
                    weekdays: Array($0.weekdays).sorted(),
                    isEnabled: $0.isEnabled
                )
            }

        let quickLockEndsAt: Double? = {
            if let ql = state.quickLock, ql.endsAt > now {
                return ql.endsAt.timeIntervalSince1970
            }
            return nil
        }()

        let passes = state.activePasses
            .filter { $0.isActive(at: now) }
            .map {
                SafariSyncPayload.PassEntry(
                    target: $0.appName.lowercased(),
                    expiresAt: $0.expiresAt.timeIntervalSince1970
                )
            }

        var quotes: [String] = []
        for cat in WarningCopyCategory.allCases where state.alarmSettings.enabledQuoteCategories.contains(cat) {
            quotes.append(contentsOf: cat.quotes)
        }
        for q in state.alarmSettings.customQuotes {
            let trimmed = q.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                quotes.append(trimmed)
            }
        }
        if quotes.isEmpty {
            quotes = ["非開放時段，請先放下手機"]
        }

        return SafariSyncPayload(
            v: 1,
            syncedAt: now.timeIntervalSince1970,
            autoTriggerAlarm: state.safariAutoTriggerAlarm,
            websites: websites,
            schedules: schedules,
            quickLockEndsAt: quickLockEndsAt,
            passes: passes,
            quotes: Array(quotes.prefix(20)),
            returnTo: returnToDomain
        )
    }

    public static func makeSyncURL(
        from state: PhonebiaState,
        returnToDomain: String? = nil,
        backdrop: Data? = nil,
        now: Date = Date()
    ) -> URL? {
        let payload = buildPayload(from: state, returnToDomain: returnToDomain, now: now)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(payload) else { return nil }
        let image = backdrop.map { imageSeparator + base64URL($0) } ?? ""
        return URL(string: "\(syncBaseURL)#\(hashPrefix)\(base64URL(data))\(image)")
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    public static func decodeSyncPayload(from url: URL) -> SafariSyncPayload? {
        guard let fragment = url.fragment, fragment.hasPrefix(hashPrefix) else { return nil }
        let encoded = fragment.dropFirst(hashPrefix.count)
        var base64 = String(encoded.range(of: imageSeparator).map { encoded[..<$0.lowerBound] } ?? encoded)
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }
        guard let data = Data(base64Encoded: base64) else { return nil }
        return try? JSONDecoder().decode(SafariSyncPayload.self, from: data)
    }
}

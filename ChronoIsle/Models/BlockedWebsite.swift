import Foundation

public struct BlockedWebsite: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var domain: String
    public var displayName: String
    public var category: String
    public var isEnabled: Bool
    /// When true, blocks 24/7 regardless of schedule (still respects Quick Lock and Emergency Pass).
    public var alwaysBlock: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        domain: String,
        displayName: String? = nil,
        category: String = "自訂網站",
        isEnabled: Bool = true,
        alwaysBlock: Bool = false,
        createdAt: Date = Date()
    ) {
        let normalized = Self.normalizeDomain(domain)
        self.id = id
        self.domain = normalized
        let cleanName = displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.displayName = cleanName.isEmpty ? normalized : cleanName
        self.category = category
        self.isEnabled = isEnabled
        self.alwaysBlock = alwaysBlock
        self.createdAt = createdAt
    }

    public static func normalizeDomain(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let schemeRange = value.range(of: "://") {
            value = String(value[schemeRange.upperBound...])
        }
        if let slashIndex = value.firstIndex(of: "/") {
            value = String(value[..<slashIndex])
        }
        if let queryIndex = value.firstIndex(of: "?") {
            value = String(value[..<queryIndex])
        }
        if let hashIndex = value.firstIndex(of: "#") {
            value = String(value[..<hashIndex])
        }
        if let colonIndex = value.firstIndex(of: ":") {
            value = String(value[..<colonIndex])
        }
        if value.hasPrefix("www.") {
            value = String(value.dropFirst(4))
        }
        while value.hasPrefix(".") {
            value.removeFirst()
        }
        while value.hasSuffix(".") {
            value.removeLast()
        }
        return value
    }

    public func matches(host: String) -> Bool {
        let normalizedHost = Self.normalizeDomain(host)
        guard !domain.isEmpty, !normalizedHost.isEmpty else { return false }
        return normalizedHost == domain || normalizedHost.hasSuffix(".\(domain)")
    }
}

public struct BlockedWebsitePreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let domain: String
    public let displayName: String
    public let category: String

    public func toBlockedWebsite(alwaysBlock: Bool = false) -> BlockedWebsite {
        BlockedWebsite(
            domain: domain,
            displayName: displayName,
            category: category,
            isEnabled: true,
            alwaysBlock: alwaysBlock
        )
    }

    public static let catalog: [BlockedWebsitePreset] = [
        BlockedWebsitePreset(id: "facebook", domain: "facebook.com", displayName: "Facebook", category: "社群媒體"),
        BlockedWebsitePreset(id: "instagram", domain: "instagram.com", displayName: "Instagram", category: "社群媒體"),
        BlockedWebsitePreset(id: "threads", domain: "threads.net", displayName: "Threads", category: "社群媒體"),
        BlockedWebsitePreset(id: "youtube", domain: "youtube.com", displayName: "YouTube", category: "影音娛樂"),
        BlockedWebsitePreset(id: "tiktok", domain: "tiktok.com", displayName: "TikTok", category: "短影音"),
        BlockedWebsitePreset(id: "x", domain: "x.com", displayName: "X (x.com)", category: "社群媒體"),
        BlockedWebsitePreset(id: "twitter", domain: "twitter.com", displayName: "Twitter (twitter.com)", category: "社群媒體"),
        BlockedWebsitePreset(id: "dcard", domain: "dcard.tw", displayName: "Dcard", category: "論壇"),
        BlockedWebsitePreset(id: "reddit", domain: "reddit.com", displayName: "Reddit", category: "論壇"),
        BlockedWebsitePreset(id: "ptt", domain: "ptt.cc", displayName: "PTT 批踢踢", category: "論壇"),
        BlockedWebsitePreset(id: "gamer", domain: "gamer.com.tw", displayName: "巴哈姆特", category: "論壇遊戲"),
        BlockedWebsitePreset(id: "twitch", domain: "twitch.tv", displayName: "Twitch", category: "直播影音"),
        BlockedWebsitePreset(id: "bilibili", domain: "bilibili.com", displayName: "bilibili", category: "影音娛樂"),
        BlockedWebsitePreset(id: "netflix", domain: "netflix.com", displayName: "Netflix", category: "影音串流"),
        BlockedWebsitePreset(id: "shopee", domain: "shopee.tw", displayName: "蝦皮購物", category: "網購"),
        BlockedWebsitePreset(id: "mobile01", domain: "mobile01.com", displayName: "Mobile01", category: "論壇")
    ]
}

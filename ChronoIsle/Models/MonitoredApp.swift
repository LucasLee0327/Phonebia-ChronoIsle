import CryptoKit
import Foundation

public enum StrictnessLevel: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case standard = "standard"
    case strict = "strict"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: return "標準攔截"
        case .strict: return "極嚴格"
        }
    }

    public var description: String {
        switch self {
        case .standard: return "依排程封鎖，支援已設定之無聲緊急通道"
        case .strict: return "觸發時強制最高摩擦驗證且縮短緊急通行上限"
        }
    }
}

public struct MonitoredApp: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var urlScheme: String
    public var symbolName: String
    public var accentHex: String
    public var isEnabled: Bool
    public var strictness: StrictnessLevel
    public var shortcutConfigured: Bool
    public var lastInterceptedAt: Date?
    public var createdAt: Date
    public var role: AppRole

    public init(
        id: UUID = UUID(),
        name: String,
        urlScheme: String = "",
        symbolName: String = "app.badge.fill",
        accentHex: String = "#FF3B1D",
        isEnabled: Bool = true,
        strictness: StrictnessLevel = .standard,
        shortcutConfigured: Bool = false,
        lastInterceptedAt: Date? = nil,
        createdAt: Date = Date(),
        role: AppRole? = nil
    ) {
        self.id = id
        self.name = name
        self.urlScheme = urlScheme
        self.symbolName = symbolName
        self.accentHex = accentHex
        self.isEnabled = isEnabled
        self.strictness = strictness
        self.shortcutConfigured = shortcutConfigured
        self.lastInterceptedAt = lastInterceptedAt
        self.createdAt = createdAt
        self.role = role ?? AppRole.inferred(fromName: name)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.urlScheme = try container.decodeIfPresent(String.self, forKey: .urlScheme) ?? ""
        self.symbolName = try container.decodeIfPresent(String.self, forKey: .symbolName) ?? "app.badge.fill"
        self.accentHex = try container.decodeIfPresent(String.self, forKey: .accentHex) ?? "#FF3B1D"
        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        self.strictness = try container.decodeIfPresent(StrictnessLevel.self, forKey: .strictness) ?? .standard
        self.shortcutConfigured = try container.decodeIfPresent(Bool.self, forKey: .shortcutConfigured) ?? false
        self.lastInterceptedAt = try container.decodeIfPresent(Date.self, forKey: .lastInterceptedAt)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        self.role = try container.decodeIfPresent(AppRole.self, forKey: .role) ?? AppRole.inferred(fromName: name)
    }

    private static let websiteNamePrefix = "網站："

    /// 由網域推導出固定 ID，讓同一個網站的警報次數與通行證對得起來。
    public static func website(domain: String) -> MonitoredApp {
        let b = Array(SHA256.hash(data: Data("chronoisle.website.\(domain)".utf8)))
        let id = UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
                             b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]))
        return MonitoredApp(
            id: id,
            name: websiteNamePrefix + domain,
            urlScheme: "https://\(domain)",
            symbolName: "globe",
            accentHex: "#DC2626",
            role: .essential
        )
    }

    /// 這個對象若是 Safari 網站，回傳其網域。
    public var websiteDomain: String? {
        guard name.hasPrefix(Self.websiteNamePrefix) else { return nil }
        let domain = String(name.dropFirst(Self.websiteNamePrefix.count))
        return domain.isEmpty ? nil : domain
    }

    public var launchURL: URL? {
        let trimmed = urlScheme.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.contains("://") ? trimmed : "\(trimmed)://"
        return URL(string: normalized)
    }
}

public struct MonitoredAppPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let urlScheme: String
    public let symbolName: String
    public let accentHex: String
    public let category: String
    public let aliases: [String]

    public init(
        id: String,
        name: String,
        urlScheme: String,
        symbolName: String,
        accentHex: String,
        category: String,
        aliases: [String] = []
    ) {
        self.id = id
        self.name = name
        self.urlScheme = urlScheme
        self.symbolName = symbolName
        self.accentHex = accentHex
        self.category = category
        self.aliases = aliases
    }

    public func toMonitoredApp(strictness: StrictnessLevel = .standard) -> MonitoredApp {
        MonitoredApp(
            name: name,
            urlScheme: urlScheme,
            symbolName: symbolName,
            accentHex: accentHex,
            isEnabled: true,
            strictness: strictness,
            shortcutConfigured: false
        )
    }

    public static func matchPreset(forName incoming: String) -> MonitoredAppPreset? {
        let norm = normalizeAppToken(incoming)
        guard !norm.isEmpty else { return nil }
        return catalog.first { preset in
            if normalizeAppToken(preset.name) == norm || normalizeAppToken(preset.id) == norm {
                return true
            }
            return preset.aliases.contains { normalizeAppToken($0) == norm }
        }
    }

    public static func fuzzyMatchName(_ incoming: String, against app: MonitoredApp) -> Bool {
        let normIncoming = normalizeAppToken(incoming)
        let normApp = normalizeAppToken(app.name)
        guard !normIncoming.isEmpty, !normApp.isEmpty else { return false }
        if normIncoming == normApp { return true }
        if let presetA = matchPreset(forName: incoming),
           let presetB = matchPreset(forName: app.name),
           presetA.id == presetB.id {
            return true
        }
        return false
    }

    private static func normalizeAppToken(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
    }

    public static let catalog: [MonitoredAppPreset] = [
        MonitoredAppPreset(id: "facebook", name: "Facebook", urlScheme: "fb://", symbolName: "person.2.wave.2.fill", accentHex: "#1877F2", category: "社群媒體", aliases: ["fb", "臉書"]),
        MonitoredAppPreset(id: "instagram", name: "Instagram", urlScheme: "instagram://", symbolName: "camera.aperture", accentHex: "#E4405F", category: "社群媒體", aliases: ["ig"]),
        MonitoredAppPreset(id: "threads", name: "Threads", urlScheme: "barcelona://", symbolName: "at.circle.fill", accentHex: "#A8ACB8", category: "社群媒體", aliases: ["脆"]),
        MonitoredAppPreset(id: "youtube", name: "YouTube", urlScheme: "youtube://", symbolName: "play.rectangle.fill", accentHex: "#FF0033", category: "影音娛樂", aliases: ["yt"]),
        MonitoredAppPreset(id: "tiktok", name: "TikTok", urlScheme: "snssdk1233://", symbolName: "waveform.path.ecg", accentHex: "#00E5D4", category: "短影音", aliases: ["抖音國際版"]),
        MonitoredAppPreset(id: "x", name: "X (Twitter)", urlScheme: "twitter://", symbolName: "xmark.circle.fill", accentHex: "#9BA3B4", category: "社群媒體", aliases: ["x", "twitter"]),
        MonitoredAppPreset(id: "line", name: "LINE", urlScheme: "line://", symbolName: "bubble.left.and.bubble.right.fill", accentHex: "#06C755", category: "即時通訊"),
        MonitoredAppPreset(id: "dcard", name: "Dcard", urlScheme: "dcard://", symbolName: "flame.fill", accentHex: "#006AA6", category: "論壇"),
        MonitoredAppPreset(id: "reddit", name: "Reddit", urlScheme: "reddit://", symbolName: "globe.americas.fill", accentHex: "#FF4500", category: "論壇"),
        MonitoredAppPreset(id: "discord", name: "Discord", urlScheme: "discord://", symbolName: "headphones.circle.fill", accentHex: "#5865F2", category: "即時通訊", aliases: ["dc"]),
        MonitoredAppPreset(id: "twitch", name: "Twitch", urlScheme: "twitch://", symbolName: "video.fill", accentHex: "#9146FF", category: "直播影音"),
        MonitoredAppPreset(id: "bilibili", name: "bilibili", urlScheme: "bilibili://", symbolName: "play.tv.fill", accentHex: "#FB7299", category: "影音娛樂", aliases: ["b站", "嗶哩嗶哩"]),
        MonitoredAppPreset(id: "netflix", name: "Netflix", urlScheme: "nflx://", symbolName: "film.fill", accentHex: "#E50914", category: "影音串流"),
        MonitoredAppPreset(id: "disneyplus", name: "Disney+", urlScheme: "disneyplus://", symbolName: "sparkles.tv.fill", accentHex: "#113CCF", category: "影音串流"),
        MonitoredAppPreset(id: "spotify", name: "Spotify", urlScheme: "spotify://", symbolName: "music.note.list", accentHex: "#1DB954", category: "影音娛樂"),
        MonitoredAppPreset(id: "shopee", name: "蝦皮購物", urlScheme: "shopeetw://", symbolName: "bag.fill", accentHex: "#EE4D2D", category: "網購", aliases: ["shopee", "蝦皮"]),
        MonitoredAppPreset(id: "xiaohongshu", name: "小紅書", urlScheme: "xhsdiscover://", symbolName: "book.closed.fill", accentHex: "#FF2442", category: "社群媒體", aliases: ["rednote", "xiaohongshu"]),
        MonitoredAppPreset(id: "weibo", name: "微博", urlScheme: "sinaweibo://", symbolName: "eye.circle.fill", accentHex: "#E6162D", category: "社群媒體", aliases: ["weibo"]),
        MonitoredAppPreset(id: "douyin", name: "抖音", urlScheme: "douyin://", symbolName: "music.note.tv.fill", accentHex: "#FE2C55", category: "短影音", aliases: ["douyin"]),
        MonitoredAppPreset(id: "pinterest", name: "Pinterest", urlScheme: "pinterest://", symbolName: "pin.circle.fill", accentHex: "#E60023", category: "社群媒體"),
        MonitoredAppPreset(id: "snapchat", name: "Snapchat", urlScheme: "snapchat://", symbolName: "camera.circle.fill", accentHex: "#FFFC00", category: "社群媒體"),
        MonitoredAppPreset(id: "telegram", name: "Telegram", urlScheme: "tg://", symbolName: "paperplane.fill", accentHex: "#26A5E4", category: "即時通訊", aliases: ["tg"]),
        MonitoredAppPreset(id: "whatsapp", name: "WhatsApp", urlScheme: "whatsapp://", symbolName: "phone.bubble.fill", accentHex: "#25D366", category: "即時通訊"),
        MonitoredAppPreset(id: "messenger", name: "Messenger", urlScheme: "fb-messenger://", symbolName: "message.fill", accentHex: "#0084FF", category: "即時通訊"),
        MonitoredAppPreset(id: "kakaotalk", name: "KakaoTalk", urlScheme: "kakaotalk://", symbolName: "ellipsis.message.fill", accentHex: "#FEE500", category: "即時通訊"),
        MonitoredAppPreset(id: "linkedin", name: "LinkedIn", urlScheme: "linkedin://", symbolName: "briefcase.fill", accentHex: "#0A66C2", category: "社群媒體"),
        MonitoredAppPreset(id: "plurk", name: "Plurk", urlScheme: "plurk://", symbolName: "text.bubble.fill", accentHex: "#FF574D", category: "社群媒體", aliases: ["噗浪"]),
        MonitoredAppPreset(id: "zhihu", name: "知乎", urlScheme: "zhihu://", symbolName: "questionmark.circle.fill", accentHex: "#0066FF", category: "論壇"),
        MonitoredAppPreset(id: "bahamut", name: "巴哈姆特", urlScheme: "bahamut://", symbolName: "gamecontroller.fill", accentHex: "#00B4D8", category: "論壇"),
        MonitoredAppPreset(id: "jptt", name: "JPTT", urlScheme: "jptt://", symbolName: "newspaper.fill", accentHex: "#38B6FF", category: "論壇"),
        MonitoredAppPreset(id: "moptt", name: "Mo PTT", urlScheme: "moptt://", symbolName: "doc.text.fill", accentHex: "#2EC4B6", category: "論壇"),
        MonitoredAppPreset(id: "pitt", name: "PiTT", urlScheme: "pitt://", symbolName: "terminal.fill", accentHex: "#64DFDF", category: "論壇"),
        MonitoredAppPreset(id: "safari", name: "Safari", urlScheme: "", symbolName: "safari.fill", accentHex: "#007AFF", category: "瀏覽器"),
        MonitoredAppPreset(id: "chrome", name: "Chrome", urlScheme: "googlechrome://", symbolName: "globe", accentHex: "#4285F4", category: "瀏覽器", aliases: ["google chrome"]),
        MonitoredAppPreset(id: "edge", name: "Edge", urlScheme: "microsoft-edge-https://", symbolName: "network", accentHex: "#0078D7", category: "瀏覽器", aliases: ["microsoft edge"]),
        MonitoredAppPreset(id: "brave", name: "Brave", urlScheme: "brave://", symbolName: "shield.fill", accentHex: "#FB542B", category: "瀏覽器"),
        MonitoredAppPreset(id: "firefox", name: "Firefox", urlScheme: "firefox://", symbolName: "flame.circle.fill", accentHex: "#FF7139", category: "瀏覽器"),
        MonitoredAppPreset(id: "steam", name: "Steam", urlScheme: "steam://", symbolName: "gamecontroller", accentHex: "#1B2838", category: "遊戲"),
        MonitoredAppPreset(id: "genshin", name: "原神", urlScheme: "yuanshen://", symbolName: "sparkles", accentHex: "#D4AF37", category: "遊戲", aliases: ["genshin impact"]),
        MonitoredAppPreset(id: "hsr", name: "崩壞：星穹鐵道", urlScheme: "honkaistarrail://", symbolName: "star.fill", accentHex: "#7B61FF", category: "遊戲", aliases: ["honkai: star rail", "星穹鐵道"]),
        MonitoredAppPreset(id: "pokemongo", name: "Pokémon GO", urlScheme: "pokemongo://", symbolName: "circle.circle.fill", accentHex: "#EF5350", category: "遊戲"),
        MonitoredAppPreset(id: "clashroyale", name: "皇室戰爭", urlScheme: "clashroyale://", symbolName: "crown.fill", accentHex: "#3B82F6", category: "遊戲", aliases: ["clash royale"]),
        MonitoredAppPreset(id: "brawlstars", name: "荒野亂鬥", urlScheme: "brawlstars://", symbolName: "star.circle.fill", accentHex: "#F59E0B", category: "遊戲", aliases: ["brawl stars"]),
        MonitoredAppPreset(id: "roblox", name: "Roblox", urlScheme: "roblox://", symbolName: "cube.fill", accentHex: "#E2231A", category: "遊戲"),
        MonitoredAppPreset(id: "shortcuts", name: "捷徑", urlScheme: "shortcuts://", symbolName: "square.stack.3d.up.fill", accentHex: "#FF6B35", category: "防偷關自動化", aliases: ["shortcuts"])
    ]
}

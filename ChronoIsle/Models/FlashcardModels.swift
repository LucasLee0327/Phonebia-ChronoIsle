import Foundation

public enum FlashcardSourceType: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case ankiAPKG = "ankiAPKG"
    case ankiText = "ankiText"
    case quizletTSV = "quizletTSV"
    case csv = "csv"
    case markdown = "markdown"
    case clipboard = "clipboard"
    case manual = "manual"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ankiAPKG: return "Anki (.apkg)"
        case .ankiText: return "Anki (.txt)"
        case .quizletTSV: return "Quizlet (.tsv)"
        case .csv: return "CSV"
        case .markdown: return "Markdown (.md)"
        case .clipboard: return "剪貼簿"
        case .manual: return "手動建立"
        }
    }
}

public struct Flashcard: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var front: String
    public var back: String
    public var frontImagePath: String?
    public var sourceType: FlashcardSourceType
    public var guid: String?
    public var intervalDays: Double
    public var easeFactor: Double
    public var repetitions: Int
    public var dueAt: Date
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        front: String,
        back: String,
        frontImagePath: String? = nil,
        sourceType: FlashcardSourceType = .manual,
        guid: String? = nil,
        intervalDays: Double = 0,
        easeFactor: Double = 2.5,
        repetitions: Int = 0,
        dueAt: Date = Date(),
        createdAt: Date = Date()
    ) {
        self.id = id
        self.front = front
        self.back = back
        self.frontImagePath = frontImagePath
        self.sourceType = sourceType
        self.guid = guid
        self.intervalDays = max(0, intervalDays)
        self.easeFactor = max(1.3, easeFactor)
        self.repetitions = max(0, repetitions)
        self.dueAt = dueAt
        self.createdAt = createdAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.front = try container.decode(String.self, forKey: .front)
        self.back = try container.decode(String.self, forKey: .back)
        self.frontImagePath = try container.decodeIfPresent(String.self, forKey: .frontImagePath)
        self.sourceType = try container.decodeIfPresent(FlashcardSourceType.self, forKey: .sourceType) ?? .manual
        self.guid = try container.decodeIfPresent(String.self, forKey: .guid)
        self.intervalDays = max(0, try container.decodeIfPresent(Double.self, forKey: .intervalDays) ?? 0)
        self.easeFactor = max(1.3, try container.decodeIfPresent(Double.self, forKey: .easeFactor) ?? 2.5)
        self.repetitions = max(0, try container.decodeIfPresent(Int.self, forKey: .repetitions) ?? 0)
        self.dueAt = try container.decodeIfPresent(Date.self, forKey: .dueAt) ?? Date()
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    public func isDue(at date: Date = Date()) -> Bool {
        dueAt <= date
    }
}

public struct FlashcardDeck: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var sourceType: FlashcardSourceType
    public var cards: [Flashcard]
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        sourceType: FlashcardSourceType,
        cards: [Flashcard] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.sourceType = sourceType
        self.cards = cards
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? "未命名牌組"
        self.sourceType = try container.decodeIfPresent(FlashcardSourceType.self, forKey: .sourceType) ?? .manual
        self.cards = try container.decodeIfPresent([Flashcard].self, forKey: .cards) ?? []
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        self.updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    public func dueCount(at date: Date = Date()) -> Int {
        cards.filter { $0.isDue(at: date) }.count
    }
}

public struct LearningRedirectTarget: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var urlScheme: String
    public var symbolName: String
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        urlScheme: String,
        symbolName: String = "book.fill",
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.urlScheme = urlScheme
        self.symbolName = symbolName
        self.isEnabled = isEnabled
    }

    public static let defaultTargets: [LearningRedirectTarget] = [
        LearningRedirectTarget(name: "Anki", urlScheme: "anki://", symbolName: "rectangle.stack.fill", isEnabled: true),
        LearningRedirectTarget(name: "Notion", urlScheme: "notion://", symbolName: "doc.text.fill", isEnabled: true),
        LearningRedirectTarget(name: "GoodNotes", urlScheme: "goodnotes://", symbolName: "pencil.and.outline", isEnabled: true),
        LearningRedirectTarget(name: "Obsidian", urlScheme: "obsidian://", symbolName: "diamond.fill", isEnabled: false),
        LearningRedirectTarget(name: "Duolingo", urlScheme: "duolingo://", symbolName: "character.bubble.fill", isEnabled: false)
    ]
}

public struct RedirectPendingClaim: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var targetName: String
    public var urlScheme: String
    public var leftAt: Date
    public var fromL3Breach: Bool

    public init(
        id: UUID = UUID(),
        targetName: String,
        urlScheme: String,
        leftAt: Date = Date(),
        fromL3Breach: Bool = false
    ) {
        self.id = id
        self.targetName = targetName
        self.urlScheme = urlScheme
        self.leftAt = leftAt
        self.fromL3Breach = fromL3Breach
    }
}

public struct QRKeyConfig: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var secretToken: String
    public var requireForL4: Bool

    public init(
        isEnabled: Bool = false,
        secretToken: String = UUID().uuidString,
        requireForL4: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.secretToken = secretToken
        self.requireForL4 = requireForL4
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = QRKeyConfig()
        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? defaults.isEnabled
        self.secretToken = try container.decodeIfPresent(String.self, forKey: .secretToken) ?? defaults.secretToken
        self.requireForL4 = try container.decodeIfPresent(Bool.self, forKey: .requireForL4) ?? defaults.requireForL4
    }

    public var qrPayload: String {
        "phonebia-key://\(secretToken)"
    }
}

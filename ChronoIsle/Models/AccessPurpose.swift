import Foundation

/// 受控 App 對使用者的角色：會滑到停不下來的，還是生活、工作少不了的。
public enum AppRole: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case distracting
    case essential

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .distracting: return "容易滑到停不下來"
        case .essential: return "必要工具"
        }
    }

    /// 沒有明確設定時由 App 名稱推測；認不得的一律當成容易分心。
    public static func inferred(fromName name: String) -> AppRole {
        guard let preset = MonitoredAppPreset.matchPreset(forName: name) else { return .distracting }
        let essentialCategories: Set<String> = ["即時通訊", "瀏覽器", "防偷關自動化"]
        let essentialIDs: Set<String> = ["spotify", "linkedin"]
        return essentialCategories.contains(preset.category) || essentialIDs.contains(preset.id) ? .essential : .distracting
    }
}

/// 打開社群 App 前先說清楚要做什麼。
public enum AccessPurpose: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case reply
    case lookup
    case work
    case leisure
    /// 想開、但看到畫面後決定算了。
    case nevermind

    public var id: String { rawValue }

    public static let choices: [AccessPurpose] = [.reply, .lookup, .work, .leisure]

    public var displayName: String {
        switch self {
        case .reply: return "回訊息"
        case .lookup: return "查一件事"
        case .work: return "工作或課業要用"
        case .leisure: return "放鬆滑一下"
        case .nevermind: return "算了，不開"
        }
    }

    public var symbolName: String {
        switch self {
        case .reply: return "bubble.left.and.text.bubble.right.fill"
        case .lookup: return "magnifyingglass"
        case .work: return "briefcase.fill"
        case .leisure: return "cup.and.saucer.fill"
        case .nevermind: return "hand.raised.fill"
        }
    }

    public var baseMinutes: Int {
        switch self {
        case .reply: return 5
        case .lookup: return 3
        case .work, .leisure: return 15
        case .nevermind: return 0
        }
    }

    public var baseWaitSeconds: Int {
        switch self {
        case .reply, .lookup: return 3
        case .work: return 5
        case .leisure: return 10
        case .nevermind: return 0
        }
    }
}

public struct PurposeGrant: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var purpose: AccessPurpose
    public var minutes: Int
    public var grantedAt: Date

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        purpose: AccessPurpose,
        minutes: Int,
        grantedAt: Date = Date()
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.purpose = purpose
        self.minutes = max(0, minutes)
        self.grantedAt = grantedAt
    }
}

/// 開放時段的設定：打開容易分心的 App 前先問目的，並限制每天純放鬆的時間。
public struct OpenHoursConfig: Codable, Hashable, Sendable {
    public var asksPurpose: Bool
    public var dailyLeisureMinutes: Int

    public init(asksPurpose: Bool = true, dailyLeisureMinutes: Int = 45) {
        self.asksPurpose = asksPurpose
        self.dailyLeisureMinutes = max(0, min(180, dailyLeisureMinutes))
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = OpenHoursConfig()
        self.init(
            asksPurpose: try container.decodeIfPresent(Bool.self, forKey: .asksPurpose) ?? defaults.asksPurpose,
            dailyLeisureMinutes: try container.decodeIfPresent(Int.self, forKey: .dailyLeisureMinutes) ?? defaults.dailyLeisureMinutes
        )
    }

    public func isAtLeastAsStrict(as other: OpenHoursConfig) -> Bool {
        (asksPurpose || !other.asksPurpose) && dailyLeisureMinutes <= other.dailyLeisureMinutes
    }
}

/// 一次決定整體力道，不必逐項研究二十幾個開關。
public enum DefenseStrength: String, CaseIterable, Hashable, Sendable, Identifiable {
    case gentle
    case standard
    case strict

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gentle: return "溫和"
        case .standard: return "標準"
        case .strict: return "嚴格"
        }
    }

    public var summary: String {
        switch self {
        case .gentle: return "只跳畫面提醒，不出聲、不毀建築。每天放鬆 60 分鐘。"
        case .standard: return "連續破戒才會升級並出聲；手機靜音時只震動。每天放鬆 45 分鐘。"
        case .strict: return "靜音也會響，緊急通行更難申請。每天放鬆 20 分鐘。"
        }
    }

    public func apply(to state: inout PhonebiaState) {
        state.alarmSettings.escalationEnabled = self != .gentle
        state.alarmSettings.bypassSilentSwitch = self == .strict
        state.alarmSettings.boostSystemVolume = self == .strict
        switch self {
        case .gentle:
            state.emergencyConfig.cooldownSeconds = 10
            state.emergencyConfig.frictionMode = .cooldownOnly
            state.emergencyConfig.dailyFreeQuota = 3
            state.emergencyConfig.dailyInstantPassLimit = 5
            state.openHours.dailyLeisureMinutes = 60
        case .standard:
            state.emergencyConfig.cooldownSeconds = 25
            state.emergencyConfig.frictionMode = .holdButton
            state.emergencyConfig.dailyFreeQuota = 2
            state.emergencyConfig.dailyInstantPassLimit = 3
            state.openHours.dailyLeisureMinutes = 45
        case .strict:
            state.emergencyConfig.cooldownSeconds = 45
            state.emergencyConfig.frictionMode = .holdAndType
            state.emergencyConfig.dailyFreeQuota = 1
            state.emergencyConfig.dailyInstantPassLimit = 1
            state.openHours.dailyLeisureMinutes = 20
        }
    }

    /// 目前設定剛好等於哪一檔；自己調過細項就回傳 nil。
    public static func current(in state: PhonebiaState) -> DefenseStrength? {
        allCases.first { strength in
            var copy = state
            strength.apply(to: &copy)
            return copy.alarmSettings == state.alarmSettings
                && copy.emergencyConfig == state.emergencyConfig
                && copy.openHours == state.openHours
        }
    }
}

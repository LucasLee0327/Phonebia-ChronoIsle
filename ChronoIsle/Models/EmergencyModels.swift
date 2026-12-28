import Foundation

public enum EmergencyFrictionMode: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case cooldownOnly = "cooldownOnly"
    case holdButton = "holdButton"
    case typePhrase = "typePhrase"
    case holdAndType = "holdAndType"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cooldownOnly: return "純冷靜倒數"
        case .holdButton: return "冷靜 + 長按確認"
        case .typePhrase: return "冷靜 + 手動宣誓"
        case .holdAndType: return "雙重高摩擦（長按 + 手動宣誓）"
        }
    }

    public var summary: String {
        switch self {
        case .cooldownOnly: return "僅需等待冷靜倒數並填寫理由，適合偶發急用"
        case .holdButton: return "倒數後須持續長按按鈕數秒不放，阻斷盲按反射"
        case .typePhrase: return "倒數後須一字不差輸入承諾句，強迫大腦清醒確認"
        case .holdAndType: return "同時要求輸入承諾句與持續長按，最高防禦規格"
        }
    }

    public var requiresHold: Bool {
        self == .holdButton || self == .holdAndType
    }

    public var requiresPhrase: Bool {
        self == .typePhrase || self == .holdAndType
    }
}

public struct EmergencyConfig: Codable, Hashable, Sendable {
    public var cooldownSeconds: Int
    public var frictionMode: EmergencyFrictionMode
    public var holdDurationSeconds: Int
    public var commitmentPhrase: String
    public var availablePassDurationsMinutes: [Int]
    public var defaultPassDurationMinutes: Int
    public var dailyQuotaEnabled: Bool
    public var dailyFreeQuota: Int
    public var escalateCooldownWhenOverQuota: Bool
    public var instantPassEnabled: Bool
    public var instantPassDurationMinutes: Int
    public var strictPassExpiryAlarm: Bool
    public var autoRevokePassOnAppClose: Bool
    /// 免等待的快速通行每天最多幾次；沒有上限就等於沒有封鎖。
    public var dailyInstantPassLimit: Int

    public init(
        cooldownSeconds: Int = 25,
        frictionMode: EmergencyFrictionMode = .holdButton,
        holdDurationSeconds: Int = 8,
        commitmentPhrase: String = "我只處理這件事就立刻關閉",
        availablePassDurationsMinutes: [Int] = [3, 5, 10],
        defaultPassDurationMinutes: Int = 5,
        dailyQuotaEnabled: Bool = true,
        dailyFreeQuota: Int = 2,
        escalateCooldownWhenOverQuota: Bool = true,
        instantPassEnabled: Bool = true,
        instantPassDurationMinutes: Int = 2,
        strictPassExpiryAlarm: Bool = true,
        autoRevokePassOnAppClose: Bool = false,
        dailyInstantPassLimit: Int = 3
    ) {
        self.cooldownSeconds = cooldownSeconds
        self.frictionMode = frictionMode
        self.holdDurationSeconds = holdDurationSeconds
        self.commitmentPhrase = commitmentPhrase
        self.availablePassDurationsMinutes = availablePassDurationsMinutes
        self.defaultPassDurationMinutes = defaultPassDurationMinutes
        self.dailyQuotaEnabled = dailyQuotaEnabled
        self.dailyFreeQuota = dailyFreeQuota
        self.escalateCooldownWhenOverQuota = escalateCooldownWhenOverQuota
        self.instantPassEnabled = instantPassEnabled
        self.instantPassDurationMinutes = max(1, min(3, instantPassDurationMinutes))
        self.strictPassExpiryAlarm = strictPassExpiryAlarm
        self.autoRevokePassOnAppClose = autoRevokePassOnAppClose
        self.dailyInstantPassLimit = max(1, min(10, dailyInstantPassLimit))
    }

    /// 封鎖時段內只能改得更嚴，這裡判斷新設定有沒有任何一項變鬆。
    public func isAtLeastAsStrict(as other: EmergencyConfig) -> Bool {
        (frictionMode.requiresHold || !other.frictionMode.requiresHold)
            && (frictionMode.requiresPhrase || !other.frictionMode.requiresPhrase)
            && cooldownSeconds >= other.cooldownSeconds
            && holdDurationSeconds >= other.holdDurationSeconds
            && (availablePassDurationsMinutes.max() ?? 0) <= (other.availablePassDurationsMinutes.max() ?? 0)
            && (dailyQuotaEnabled || !other.dailyQuotaEnabled)
            && (dailyFreeQuota <= other.dailyFreeQuota || !other.dailyQuotaEnabled)
            && (escalateCooldownWhenOverQuota || !other.escalateCooldownWhenOverQuota)
            && (!instantPassEnabled || other.instantPassEnabled)
            && instantPassDurationMinutes <= other.instantPassDurationMinutes
            && dailyInstantPassLimit <= other.dailyInstantPassLimit
            && (strictPassExpiryAlarm || !other.strictPassExpiryAlarm)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = EmergencyConfig()
        self.cooldownSeconds = try container.decodeIfPresent(Int.self, forKey: .cooldownSeconds) ?? defaults.cooldownSeconds
        self.frictionMode = try container.decodeIfPresent(EmergencyFrictionMode.self, forKey: .frictionMode) ?? defaults.frictionMode
        self.holdDurationSeconds = try container.decodeIfPresent(Int.self, forKey: .holdDurationSeconds) ?? defaults.holdDurationSeconds
        self.commitmentPhrase = try container.decodeIfPresent(String.self, forKey: .commitmentPhrase) ?? defaults.commitmentPhrase
        self.availablePassDurationsMinutes = try container.decodeIfPresent([Int].self, forKey: .availablePassDurationsMinutes) ?? defaults.availablePassDurationsMinutes
        self.defaultPassDurationMinutes = try container.decodeIfPresent(Int.self, forKey: .defaultPassDurationMinutes) ?? defaults.defaultPassDurationMinutes
        self.dailyQuotaEnabled = try container.decodeIfPresent(Bool.self, forKey: .dailyQuotaEnabled) ?? defaults.dailyQuotaEnabled
        self.dailyFreeQuota = try container.decodeIfPresent(Int.self, forKey: .dailyFreeQuota) ?? defaults.dailyFreeQuota
        self.escalateCooldownWhenOverQuota = try container.decodeIfPresent(Bool.self, forKey: .escalateCooldownWhenOverQuota) ?? defaults.escalateCooldownWhenOverQuota
        self.instantPassEnabled = try container.decodeIfPresent(Bool.self, forKey: .instantPassEnabled) ?? defaults.instantPassEnabled
        let rawMinutes = try container.decodeIfPresent(Int.self, forKey: .instantPassDurationMinutes) ?? defaults.instantPassDurationMinutes
        self.instantPassDurationMinutes = max(1, min(3, rawMinutes))
        self.strictPassExpiryAlarm = try container.decodeIfPresent(Bool.self, forKey: .strictPassExpiryAlarm) ?? defaults.strictPassExpiryAlarm
        self.autoRevokePassOnAppClose = try container.decodeIfPresent(Bool.self, forKey: .autoRevokePassOnAppClose) ?? defaults.autoRevokePassOnAppClose
        let rawLimit = try container.decodeIfPresent(Int.self, forKey: .dailyInstantPassLimit) ?? defaults.dailyInstantPassLimit
        self.dailyInstantPassLimit = max(1, min(10, rawLimit))
    }

    public static let presetReasons: [String] = [
        "回覆家人或重要對象緊急訊息",
        "工作／課業臨時聯絡或查證資料",
        "查詢交通路線、票券或活動集合資訊",
        "接收雙重驗證碼或帳戶安全通知",
        "其他不可延後之事務"
    ]
}

public struct EmergencyPass: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var reason: String
    public var issuedAt: Date
    public var expiresAt: Date

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        reason: String,
        issuedAt: Date = Date(),
        expiresAt: Date
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.reason = reason
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
    }

    public func isActive(at date: Date = Date()) -> Bool {
        expiresAt > date
    }

    public func remainingSeconds(at date: Date = Date()) -> Int {
        max(0, Int(ceil(expiresAt.timeIntervalSince(date))))
    }
}

public struct EmergencyAuditLog: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var reason: String
    public var durationMinutes: Int
    public var cooldownWaitedSeconds: Int
    public var frictionMode: EmergencyFrictionMode
    public var wasOverQuota: Bool
    public var isInstantShortPass: Bool
    public var fromActiveBreach: Bool
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        reason: String,
        durationMinutes: Int,
        cooldownWaitedSeconds: Int,
        frictionMode: EmergencyFrictionMode,
        wasOverQuota: Bool,
        isInstantShortPass: Bool = false,
        fromActiveBreach: Bool = false,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.reason = reason
        self.durationMinutes = durationMinutes
        self.cooldownWaitedSeconds = cooldownWaitedSeconds
        self.frictionMode = frictionMode
        self.wasOverQuota = wasOverQuota
        self.isInstantShortPass = isInstantShortPass
        self.fromActiveBreach = fromActiveBreach
        self.timestamp = timestamp
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.appID = try container.decode(UUID.self, forKey: .appID)
        self.appName = try container.decode(String.self, forKey: .appName)
        self.reason = try container.decode(String.self, forKey: .reason)
        self.durationMinutes = try container.decode(Int.self, forKey: .durationMinutes)
        self.cooldownWaitedSeconds = try container.decode(Int.self, forKey: .cooldownWaitedSeconds)
        self.frictionMode = try container.decode(EmergencyFrictionMode.self, forKey: .frictionMode)
        self.wasOverQuota = try container.decode(Bool.self, forKey: .wasOverQuota)
        self.isInstantShortPass = try container.decodeIfPresent(Bool.self, forKey: .isInstantShortPass) ?? false
        self.fromActiveBreach = try container.decodeIfPresent(Bool.self, forKey: .fromActiveBreach) ?? false
        self.timestamp = try container.decodeIfPresent(Date.self, forKey: .timestamp) ?? Date()
    }
}

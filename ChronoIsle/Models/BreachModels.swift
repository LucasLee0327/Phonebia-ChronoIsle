import Foundation

public enum BreachOutcome: String, Codable, Hashable, Sendable {
    case dismissed = "dismissed"
    case escalatedToEmergency = "escalatedToEmergency"
    case abortedInGraceWindow = "abortedInGraceWindow"
    case bypassedForCall = "bypassedForCall"
    case redirectedToStudy = "redirectedToStudy"

    public var displayName: String {
        switch self {
        case .dismissed: return "成功擊退"
        case .escalatedToEmergency: return "轉入緊急通道"
        case .abortedInGraceWindow: return "緩衝退回"
        case .bypassedForCall: return "通話自動放行"
        case .redirectedToStudy: return "導流去讀書"
        }
    }

    public var countsAsBlocked: Bool {
        self == .dismissed || self == .abortedInGraceWindow || self == .redirectedToStudy
    }
}

public struct BreachEvent: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var triggeredAt: Date
    public var dismissedAt: Date?
    public var ruleTitle: String
    public var outcome: BreachOutcome
    public var escalationLevel: Int?
    public var quoteCategoryRaw: String?
    public var soundProfileRaw: String?
    public var unlockMethod: String?
    public var reboundedWithin30m: Bool?

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        triggeredAt: Date = Date(),
        dismissedAt: Date? = nil,
        ruleTitle: String,
        outcome: BreachOutcome = .dismissed,
        escalationLevel: Int? = nil,
        quoteCategoryRaw: String? = nil,
        soundProfileRaw: String? = nil,
        unlockMethod: String? = nil,
        reboundedWithin30m: Bool? = nil
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.triggeredAt = triggeredAt
        self.dismissedAt = dismissedAt
        self.ruleTitle = ruleTitle
        self.outcome = outcome
        self.escalationLevel = escalationLevel
        self.quoteCategoryRaw = quoteCategoryRaw
        self.soundProfileRaw = soundProfileRaw
        self.unlockMethod = unlockMethod
        self.reboundedWithin30m = reboundedWithin30m
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.appID = try container.decode(UUID.self, forKey: .appID)
        self.appName = try container.decode(String.self, forKey: .appName)
        self.triggeredAt = try container.decode(Date.self, forKey: .triggeredAt)
        self.dismissedAt = try container.decodeIfPresent(Date.self, forKey: .dismissedAt)
        self.ruleTitle = try container.decodeIfPresent(String.self, forKey: .ruleTitle) ?? "警戒規則"
        self.outcome = try container.decodeIfPresent(BreachOutcome.self, forKey: .outcome) ?? .dismissed
        self.escalationLevel = try container.decodeIfPresent(Int.self, forKey: .escalationLevel)
        self.quoteCategoryRaw = try container.decodeIfPresent(String.self, forKey: .quoteCategoryRaw)
        self.soundProfileRaw = try container.decodeIfPresent(String.self, forKey: .soundProfileRaw)
        self.unlockMethod = try container.decodeIfPresent(String.self, forKey: .unlockMethod)
        self.reboundedWithin30m = try container.decodeIfPresent(Bool.self, forKey: .reboundedWithin30m)
    }

    public var exposureSeconds: Int {
        guard let dismissedAt else { return 0 }
        return max(0, Int(dismissedAt.timeIntervalSince(triggeredAt)))
    }
}

public struct QuickLockSession: Codable, Hashable, Sendable {
    public var startedAt: Date
    public var endsAt: Date
    public var appliesToAllApps: Bool
    public var targetAppIDs: Set<UUID>

    public init(
        startedAt: Date = Date(),
        endsAt: Date,
        appliesToAllApps: Bool = true,
        targetAppIDs: Set<UUID> = []
    ) {
        self.startedAt = startedAt
        self.endsAt = endsAt
        self.appliesToAllApps = appliesToAllApps
        self.targetAppIDs = targetAppIDs
    }

    public func isActive(for appID: UUID, at date: Date = Date()) -> Bool {
        guard endsAt > date else { return false }
        return appliesToAllApps || targetAppIDs.contains(appID)
    }

    public func remainingSeconds(at date: Date = Date()) -> Int {
        max(0, Int(ceil(endsAt.timeIntervalSince(date))))
    }
}

public struct EscalationState: Codable, Hashable, Sendable {
    public var currentLevel: Int
    public var lastBreachAt: Date?
    public var lastLevelDecayAt: Date?
    public var recentBreachTimestamps: [Date]

    public init(
        currentLevel: Int = 0,
        lastBreachAt: Date? = nil,
        lastLevelDecayAt: Date? = nil,
        recentBreachTimestamps: [Date] = []
    ) {
        self.currentLevel = max(0, min(4, currentLevel))
        self.lastBreachAt = lastBreachAt
        self.lastLevelDecayAt = lastLevelDecayAt
        self.recentBreachTimestamps = recentBreachTimestamps
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawLevel = try container.decodeIfPresent(Int.self, forKey: .currentLevel) ?? 0
        self.currentLevel = max(0, min(4, rawLevel))
        self.lastBreachAt = try container.decodeIfPresent(Date.self, forKey: .lastBreachAt)
        self.lastLevelDecayAt = try container.decodeIfPresent(Date.self, forKey: .lastLevelDecayAt)
        self.recentBreachTimestamps = try container.decodeIfPresent([Date].self, forKey: .recentBreachTimestamps) ?? []
    }
}

public struct TrackedAppSession: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var openedAt: Date
    public var intentPurpose: String
    public var grantedMinutes: Int?
    public var isEmergencyPass: Bool

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        openedAt: Date = Date(),
        intentPurpose: String = "",
        grantedMinutes: Int? = nil,
        isEmergencyPass: Bool = false
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.openedAt = openedAt
        self.intentPurpose = intentPurpose
        self.grantedMinutes = grantedMinutes
        self.isEmergencyPass = isEmergencyPass
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.appID = try container.decode(UUID.self, forKey: .appID)
        self.appName = try container.decode(String.self, forKey: .appName)
        self.openedAt = try container.decode(Date.self, forKey: .openedAt)
        self.intentPurpose = try container.decodeIfPresent(String.self, forKey: .intentPurpose) ?? ""
        self.grantedMinutes = try container.decodeIfPresent(Int.self, forKey: .grantedMinutes)
        self.isEmergencyPass = try container.decodeIfPresent(Bool.self, forKey: .isEmergencyPass) ?? false
    }
}

public struct AppUsageRecord: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var openedAt: Date
    public var closedAt: Date
    public var durationSeconds: Int
    public var intentPurpose: String
    public var isEmergencyPass: Bool

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        openedAt: Date,
        closedAt: Date,
        durationSeconds: Int,
        intentPurpose: String = "",
        isEmergencyPass: Bool = false
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.openedAt = openedAt
        self.closedAt = closedAt
        self.durationSeconds = max(0, durationSeconds)
        self.intentPurpose = intentPurpose
        self.isEmergencyPass = isEmergencyPass
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.appID = try container.decode(UUID.self, forKey: .appID)
        self.appName = try container.decode(String.self, forKey: .appName)
        self.openedAt = try container.decode(Date.self, forKey: .openedAt)
        self.closedAt = try container.decode(Date.self, forKey: .closedAt)
        self.durationSeconds = max(0, try container.decodeIfPresent(Int.self, forKey: .durationSeconds) ?? 0)
        self.intentPurpose = try container.decodeIfPresent(String.self, forKey: .intentPurpose) ?? ""
        self.isEmergencyPass = try container.decodeIfPresent(Bool.self, forKey: .isEmergencyPass) ?? false
    }
}

public struct PhonebiaState: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    public var monitoredApps: [MonitoredApp]
    public var blockedWebsites: [BlockedWebsite]
    public var schedules: [ScheduleRule]
    public var emergencyConfig: EmergencyConfig
    public var activePasses: [EmergencyPass]
    public var quickLock: QuickLockSession?
    public var alarmSettings: AlarmSettings
    public var customSounds: [CustomSoundItem]
    public var customMedia: [CustomMediaItem]
    public var settingsPasscodeHash: String?
    public var settingsLockEnabled: Bool
    public var breachHistory: [BreachEvent]
    public var emergencyLogs: [EmergencyAuditLog]
    public var lastSignedAt: Date
    public var hasCompletedOnboarding: Bool
    public var universalShortcutConfigured: Bool
    public var autoRegisterDetectedApps: Bool
    public var lastDetectedAppName: String?
    public var lastShortcutHeartbeatAt: Date?
    public var safariAutoTriggerAlarm: Bool
    public var lastSafariSyncedAt: Date?
    public var allowAccessDuringCalls: Bool
    public var escalationState: EscalationState
    public var activeTrackedSession: TrackedAppSession?
    public var usageRecords: [AppUsageRecord]
    public var activeFocusSession: FocusTimerSession?
    public var completedFocusReels: [CompletedFocusSession]
    public var mayorProfile: MayorProfileState
    public var flashcardDecks: [FlashcardDeck]
    public var learningRedirectTargets: [LearningRedirectTarget]
    public var pendingRedirectClaim: RedirectPendingClaim?
    public var dailyDoubleBonusCount: Int
    public var dailyDoubleBonusDate: Date?
    public var totalDoubleBonusCredits: Int
    public var qrKeyConfig: QRKeyConfig
    public var isleWorld: IsleWorldState
    public var meetingSilentUntil: Date?
    public var lastAppClosedSignalAt: Date?
    public var openHours: OpenHoursConfig
    public var purposeGrants: [PurposeGrant]
    /// 封鎖進行中不能把規則改鬆。
    public var protectRulesWhileBlocked: Bool
    public var hasReceivedStarterGift: Bool

    public init(
        schemaVersion: Int = 3,
        monitoredApps: [MonitoredApp] = [],
        blockedWebsites: [BlockedWebsite] = [],
        schedules: [ScheduleRule] = [],
        emergencyConfig: EmergencyConfig = EmergencyConfig(),
        activePasses: [EmergencyPass] = [],
        quickLock: QuickLockSession? = nil,
        alarmSettings: AlarmSettings = AlarmSettings(),
        customSounds: [CustomSoundItem] = [],
        customMedia: [CustomMediaItem] = [],
        settingsPasscodeHash: String? = nil,
        settingsLockEnabled: Bool = false,
        breachHistory: [BreachEvent] = [],
        emergencyLogs: [EmergencyAuditLog] = [],
        lastSignedAt: Date = Date(),
        hasCompletedOnboarding: Bool = false,
        universalShortcutConfigured: Bool = false,
        autoRegisterDetectedApps: Bool = true,
        lastDetectedAppName: String? = nil,
        lastShortcutHeartbeatAt: Date? = nil,
        safariAutoTriggerAlarm: Bool = true,
        lastSafariSyncedAt: Date? = nil,
        allowAccessDuringCalls: Bool = true,
        escalationState: EscalationState = EscalationState(),
        activeTrackedSession: TrackedAppSession? = nil,
        usageRecords: [AppUsageRecord] = [],
        activeFocusSession: FocusTimerSession? = nil,
        completedFocusReels: [CompletedFocusSession] = [],
        mayorProfile: MayorProfileState = MayorProfileState(),
        flashcardDecks: [FlashcardDeck] = [],
        learningRedirectTargets: [LearningRedirectTarget] = LearningRedirectTarget.defaultTargets,
        pendingRedirectClaim: RedirectPendingClaim? = nil,
        dailyDoubleBonusCount: Int = 0,
        dailyDoubleBonusDate: Date? = nil,
        totalDoubleBonusCredits: Int = 0,
        qrKeyConfig: QRKeyConfig = QRKeyConfig(),
        isleWorld: IsleWorldState = IsleWorldState(),
        meetingSilentUntil: Date? = nil,
        lastAppClosedSignalAt: Date? = nil,
        openHours: OpenHoursConfig = OpenHoursConfig(),
        purposeGrants: [PurposeGrant] = [],
        protectRulesWhileBlocked: Bool = true,
        hasReceivedStarterGift: Bool = false
    ) {
        self.schemaVersion = schemaVersion
        self.monitoredApps = monitoredApps
        self.blockedWebsites = blockedWebsites
        self.schedules = schedules
        self.emergencyConfig = emergencyConfig
        self.activePasses = activePasses
        self.quickLock = quickLock
        self.alarmSettings = alarmSettings
        self.customSounds = customSounds
        self.customMedia = customMedia
        self.settingsPasscodeHash = settingsPasscodeHash
        self.settingsLockEnabled = settingsLockEnabled
        self.breachHistory = breachHistory
        self.emergencyLogs = emergencyLogs
        self.lastSignedAt = lastSignedAt
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.universalShortcutConfigured = universalShortcutConfigured
        self.autoRegisterDetectedApps = autoRegisterDetectedApps
        self.lastDetectedAppName = lastDetectedAppName
        self.lastShortcutHeartbeatAt = lastShortcutHeartbeatAt
        self.safariAutoTriggerAlarm = safariAutoTriggerAlarm
        self.lastSafariSyncedAt = lastSafariSyncedAt
        self.allowAccessDuringCalls = allowAccessDuringCalls
        self.escalationState = escalationState
        self.activeTrackedSession = activeTrackedSession
        self.usageRecords = usageRecords
        self.activeFocusSession = activeFocusSession
        self.completedFocusReels = completedFocusReels
        self.mayorProfile = mayorProfile
        self.flashcardDecks = flashcardDecks
        self.learningRedirectTargets = learningRedirectTargets
        self.pendingRedirectClaim = pendingRedirectClaim
        self.dailyDoubleBonusCount = dailyDoubleBonusCount
        self.dailyDoubleBonusDate = dailyDoubleBonusDate
        self.totalDoubleBonusCredits = totalDoubleBonusCredits
        self.qrKeyConfig = qrKeyConfig
        self.isleWorld = isleWorld
        self.meetingSilentUntil = meetingSilentUntil
        self.lastAppClosedSignalAt = lastAppClosedSignalAt
        self.openHours = openHours
        self.purposeGrants = purposeGrants
        self.protectRulesWhileBlocked = protectRulesWhileBlocked
        self.hasReceivedStarterGift = hasReceivedStarterGift
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        self.monitoredApps = try container.decodeIfPresent([MonitoredApp].self, forKey: .monitoredApps) ?? []
        self.blockedWebsites = try container.decodeIfPresent([BlockedWebsite].self, forKey: .blockedWebsites) ?? []
        self.schedules = try container.decodeIfPresent([ScheduleRule].self, forKey: .schedules) ?? []
        self.emergencyConfig = try container.decodeIfPresent(EmergencyConfig.self, forKey: .emergencyConfig) ?? EmergencyConfig()
        self.activePasses = try container.decodeIfPresent([EmergencyPass].self, forKey: .activePasses) ?? []
        self.quickLock = try container.decodeIfPresent(QuickLockSession.self, forKey: .quickLock)
        self.alarmSettings = try container.decodeIfPresent(AlarmSettings.self, forKey: .alarmSettings) ?? AlarmSettings()
        self.customSounds = try container.decodeIfPresent([CustomSoundItem].self, forKey: .customSounds) ?? []
        self.customMedia = try container.decodeIfPresent([CustomMediaItem].self, forKey: .customMedia) ?? []
        self.settingsPasscodeHash = try container.decodeIfPresent(String.self, forKey: .settingsPasscodeHash)
        self.settingsLockEnabled = try container.decodeIfPresent(Bool.self, forKey: .settingsLockEnabled) ?? false
        self.breachHistory = try container.decodeIfPresent([BreachEvent].self, forKey: .breachHistory) ?? []
        self.emergencyLogs = try container.decodeIfPresent([EmergencyAuditLog].self, forKey: .emergencyLogs) ?? []
        self.lastSignedAt = try container.decodeIfPresent(Date.self, forKey: .lastSignedAt) ?? Date()
        self.hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.universalShortcutConfigured = try container.decodeIfPresent(Bool.self, forKey: .universalShortcutConfigured) ?? false
        self.autoRegisterDetectedApps = try container.decodeIfPresent(Bool.self, forKey: .autoRegisterDetectedApps) ?? true
        self.lastDetectedAppName = try container.decodeIfPresent(String.self, forKey: .lastDetectedAppName)
        self.lastShortcutHeartbeatAt = try container.decodeIfPresent(Date.self, forKey: .lastShortcutHeartbeatAt)
        self.safariAutoTriggerAlarm = try container.decodeIfPresent(Bool.self, forKey: .safariAutoTriggerAlarm) ?? true
        self.lastSafariSyncedAt = try container.decodeIfPresent(Date.self, forKey: .lastSafariSyncedAt)
        self.allowAccessDuringCalls = try container.decodeIfPresent(Bool.self, forKey: .allowAccessDuringCalls) ?? true
        self.escalationState = try container.decodeIfPresent(EscalationState.self, forKey: .escalationState) ?? EscalationState()
        self.activeTrackedSession = try container.decodeIfPresent(TrackedAppSession.self, forKey: .activeTrackedSession)
        self.usageRecords = try container.decodeIfPresent([AppUsageRecord].self, forKey: .usageRecords) ?? []
        self.activeFocusSession = try container.decodeIfPresent(FocusTimerSession.self, forKey: .activeFocusSession)
        self.completedFocusReels = try container.decodeIfPresent([CompletedFocusSession].self, forKey: .completedFocusReels) ?? []
        self.mayorProfile = try container.decodeIfPresent(MayorProfileState.self, forKey: .mayorProfile) ?? MayorProfileState()
        self.flashcardDecks = try container.decodeIfPresent([FlashcardDeck].self, forKey: .flashcardDecks) ?? []
        self.learningRedirectTargets = try container.decodeIfPresent([LearningRedirectTarget].self, forKey: .learningRedirectTargets) ?? LearningRedirectTarget.defaultTargets
        self.pendingRedirectClaim = try container.decodeIfPresent(RedirectPendingClaim.self, forKey: .pendingRedirectClaim)
        self.dailyDoubleBonusCount = try container.decodeIfPresent(Int.self, forKey: .dailyDoubleBonusCount) ?? 0
        self.dailyDoubleBonusDate = try container.decodeIfPresent(Date.self, forKey: .dailyDoubleBonusDate)
        self.totalDoubleBonusCredits = try container.decodeIfPresent(Int.self, forKey: .totalDoubleBonusCredits) ?? 0
        self.qrKeyConfig = try container.decodeIfPresent(QRKeyConfig.self, forKey: .qrKeyConfig) ?? QRKeyConfig()
        self.isleWorld = try container.decodeIfPresent(IsleWorldState.self, forKey: .isleWorld) ?? IsleWorldState()
        self.meetingSilentUntil = try container.decodeIfPresent(Date.self, forKey: .meetingSilentUntil)
        self.lastAppClosedSignalAt = try container.decodeIfPresent(Date.self, forKey: .lastAppClosedSignalAt)
        self.openHours = try container.decodeIfPresent(OpenHoursConfig.self, forKey: .openHours) ?? OpenHoursConfig()
        self.purposeGrants = try container.decodeIfPresent([PurposeGrant].self, forKey: .purposeGrants) ?? []
        self.protectRulesWhileBlocked = try container.decodeIfPresent(Bool.self, forKey: .protectRulesWhileBlocked) ?? true
        // 舊使用者早就開始玩了，不補發新手禮
        self.hasReceivedStarterGift = try container.decodeIfPresent(Bool.self, forKey: .hasReceivedStarterGift) ?? true
    }

    public static func seededDefault(now: Date = Date()) -> PhonebiaState {
        let facebook = MonitoredAppPreset.catalog[0].toMonitoredApp(strictness: .standard)
        let instagram = MonitoredAppPreset.catalog[1].toMonitoredApp(strictness: .standard)

        let overnightSchedule = ScheduleRule(
            title: "深夜戒嚴時段",
            startMinute: 23 * 60 + 30,
            endMinute: 7 * 60,
            weekdays: Weekday.allDays,
            appliesToAllApps: true,
            isEnabled: true
        )

        let daytimeFocusSchedule = ScheduleRule(
            title: "平日專注黃金時段",
            startMinute: 9 * 60,
            endMinute: 12 * 60,
            weekdays: Weekday.weekdays,
            appliesToAllApps: true,
            isEnabled: false
        )

        var seeded = PhonebiaState(
            schemaVersion: 3,
            monitoredApps: [facebook, instagram],
            schedules: [overnightSchedule, daytimeFocusSchedule],
            emergencyConfig: EmergencyConfig(),
            activePasses: [],
            quickLock: nil,
            alarmSettings: AlarmSettings(),
            breachHistory: [],
            emergencyLogs: [],
            lastSignedAt: now,
            hasCompletedOnboarding: false
        )
        // 新使用者從「標準」開始：手機靜音時不出聲，避免上課、開會當場出糗
        DefenseStrength.standard.apply(to: &seeded)
        return seeded
    }

    public func hasUnfixedRuins(
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        _ = date; _ = calendar
        return isleWorld.hasUnfixedRuins
    }
}

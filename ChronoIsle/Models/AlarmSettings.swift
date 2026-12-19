import Foundation

public enum WarningTheme: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case clinicalAudit = "clinicalAudit"
    case surveillance = "surveillance"
    case tacticalStealth = "tacticalStealth"
    case customMedia = "customMedia"
    case redAlert = "redAlert"

    public var id: String { rawValue }

    public var isExtreme: Bool {
        self == .redAlert
    }

    public var displayName: String {
        switch self {
        case .clinicalAudit: return "CLINICAL AUDIT · 自我審問"
        case .surveillance: return "SURVEILLANCE · 監視紀錄"
        case .tacticalStealth: return "STEALTH PULSE · 深色潛行"
        case .customMedia: return "CUSTOM MEDIA · 自訂圖片 / GIF"
        case .redAlert: return "RED ALERT · 核廠高壓警示"
        }
    }

    public var shortCode: String {
        switch self {
        case .clinicalAudit: return "AUDIT-01"
        case .surveillance: return "REC-02"
        case .tacticalStealth: return "STL-03"
        case .customMedia: return "MEDIA-04"
        case .redAlert: return "EXTREME-05"
        }
    }

    public var subtitle: String {
        switch self {
        case .clinicalAudit: return "冷峻醫療儀器高對比白底黑字，用理性提問打斷滑手機衝動"
        case .surveillance: return "錄影紅點與時間碼準星，製造被監督的心理界線"
        case .tacticalStealth: return "極簡暗色微脈衝，適合夜間低光源不刺眼"
        case .customMedia: return "滿版顯示你上傳的照片或動態 GIF（梗圖／目標照／提醒圖）"
        case .redAlert: return "高壓紅黑警戒條紋與脈衝（極端模式，需確認警告後解鎖）"
        }
    }
}

public enum WarningCopyCategory: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case warning = "warning"
    case calmReminder = "calmReminder"
    case challenge = "challenge"
    case scientific = "scientific"
    case roast = "roast"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .warning: return "警告"
        case .calmReminder: return "冷靜提醒"
        case .challenge: return "質問／激將"
        case .scientific: return "科學研究"
        case .roast: return "嘲笑"
        }
    }

    public var badgeCode: String {
        switch self {
        case .warning: return "WARN"
        case .calmReminder: return "CALM"
        case .challenge: return "CHALLENGE"
        case .scientific: return "RESEARCH"
        case .roast: return "ROAST"
        }
    }

    public var quotes: [String] {
        switch self {
        case .warning:
            return [
                "警告：立刻關閉！",
                "偵測到違規開啟，請立即停止使用！",
                "現在不是滑手機的時間，立刻退出！"
            ]
        case .calmReminder:
            return [
                "非開放時段，請先放下手機",
                "這只是無意識的手指反射，深呼吸，現在關掉。",
                "把螢幕鎖上，五秒後你會感謝現在的自己。"
            ]
        case .challenge:
            return [
                "你真的要繼續滑手機嗎？",
                "不努力被別人超越也沒關係嗎？",
                "十分鐘後你會為現在點開它感到後悔嗎？"
            ]
        case .scientific:
            return [
                "研究顯示：每次被手機分心打斷，大腦平均需要 23 分鐘 15 秒才能重回深度專注（Gloria Mark, UC Irvine）",
                "研究顯示：就算手機螢幕朝下放在桌上，單純存在感就會佔用大腦工作記憶與認知容量（Ward et al., 2017 Brain Drain）",
                "賓州大學隨機對照研究：將社群媒體限制在每天 30 分鐘內，三週後孤獨感與憂鬱情緒顯著下降（Hunt et al., 2018）",
                "PNAS 睡眠研究：睡前看發光螢幕會抑制褪黑激素、推遲生理時鐘並降低隔天清醒度（Chang et al., 2015）"
            ]
        case .roast:
            return [
                "Bro 真的急了 🤣🤣🤣",
                "大拇指又比大腦快了是吧 👀",
                "才剛說要認真，結果馬上破防？"
            ]
        }
    }
}

public enum CustomSoundSource: String, Codable, Hashable, Sendable {
    case recorded = "recorded"
    case imported = "imported"

    public var badgeLabel: String {
        switch self {
        case .recorded: return "錄音"
        case .imported: return "匯入"
        }
    }
}

public struct CustomSoundItem: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var fileName: String
    public var source: CustomSoundSource
    public var durationSeconds: Double
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        fileName: String,
        source: CustomSoundSource,
        durationSeconds: Double,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.fileName = fileName
        self.source = source
        self.durationSeconds = max(0, durationSeconds)
        self.createdAt = createdAt
    }

    public var formattedDuration: String {
        let total = max(1, Int(round(durationSeconds)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

public struct CustomMediaItem: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var fileName: String
    public var isGIF: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        fileName: String,
        isGIF: Bool,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.fileName = fileName
        self.isGIF = isGIF
        self.createdAt = createdAt
    }
}

public enum AlarmSoundProfile: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case classicAlarm = "classicAlarm"
    case firmChime = "firmChime"
    case marimbaPulse = "marimbaPulse"
    case retroArcade = "retroArcade"
    case voiceReminder = "voiceReminder"
    case customAudio = "customAudio"
    case extremeKlaxon = "extremeKlaxon"
    case extremeSharpBeep = "extremeSharpBeep"

    public var id: String { rawValue }

    public var isExtreme: Bool {
        self == .extremeKlaxon || self == .extremeSharpBeep
    }

    public var displayName: String {
        switch self {
        case .classicAlarm: return "經典雙鈴機械鬧鐘"
        case .firmChime: return "沉穩重複提醒鐘"
        case .marimbaPulse: return "節奏木琴喚醒音"
        case .retroArcade: return "復古電子警示音"
        case .voiceReminder: return "中文語音清醒提醒"
        case .customAudio: return "自訂錄音／音樂（支援隨機輪播）"
        case .extremeKlaxon: return "核廠雙音高壓警笛"
        case .extremeSharpBeep: return "高頻急促警示蜂鳴"
        }
    }

    public var technicalTag: String {
        switch self {
        case .classicAlarm: return "CLASSIC BELL · CHIME"
        case .firmChime: return "WARM 440/660Hz HARMONIC"
        case .marimbaPulse: return "MARIMBA RHYTHMIC PULSE"
        case .retroArcade: return "8-BIT CAUTION LOOP"
        case .voiceReminder: return "TTS ZH-TW + SOFT CHIME"
        case .customAudio: return "USER AUDIO / RANDOM SHUFFLE"
        case .extremeKlaxon: return "EXTREME DUAL-FM 720/980Hz"
        case .extremeSharpBeep: return "EXTREME 2200Hz TRIPLE"
        }
    }

    public static var standardBuiltInProfiles: [AlarmSoundProfile] {
        [.classicAlarm, .firmChime, .marimbaPulse, .retroArcade, .voiceReminder]
    }

    public static var extremeBuiltInProfiles: [AlarmSoundProfile] {
        [.extremeKlaxon, .extremeSharpBeep]
    }
}

public enum DismissStyle: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case instantConfirm = "instantConfirm"
    case holdTwoSeconds = "holdTwoSeconds"
    case slideToConfirm = "slideToConfirm"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .instantConfirm: return "單擊確認關閉"
        case .holdTwoSeconds: return "長按 2 秒確認"
        case .slideToConfirm: return "滑動推桿確認"
        }
    }
}

public struct AlarmSettings: Codable, Hashable, Sendable {
    public var theme: WarningTheme
    public var soundProfile: AlarmSoundProfile
    public var selectedCustomSoundID: UUID?
    public var customSoundShuffleEnabled: Bool
    public var customLoopPauseSeconds: Double
    public var selectedCustomMediaID: UUID?
    public var customMediaShuffleEnabled: Bool
    public var shuffledCustomMediaIDs: Set<UUID>
    public var extremeModeUnlocked: Bool
    public var enabledQuoteCategories: Set<WarningCopyCategory>
    public var customQuotes: [String]
    /// Normalized 0.1 ... 1.0
    public var alarmVolume: Float
    public var bypassSilentSwitch: Bool
    public var boostSystemVolume: Bool
    public var restoreOriginalVolumeOnDismiss: Bool
    public var headphoneSafetyCap: Bool
    public var hapticsEnabled: Bool
    /// 0, 0.8, 1.5 seconds of visual/haptic pre-warning before sound starts
    public var graceWindowSeconds: Double
    /// 0, 2, 4 seconds volume fade-in curve
    public var rampUpSeconds: Double
    public var dismissStyle: DismissStyle
    public var customHeadline: String
    public var customSubheadline: String
    public var escalationEnabled: Bool
    public var detonationCountdownEnabled: Bool
    public var headphoneAutoSilentHaptic: Bool
    public var quietHours: QuietHoursConfig
    public var l4OptInEnabled: Bool
    public var showTabloidHeadlines: Bool
    public var autoSilenceOnEngagement: Bool
    /// 0.0 = continuous until manually silenced / task engagement; otherwise 1...60s
    public var maxAlarmBurstSeconds: Double
    /// Backdrop opacity when customMedia is active (0.25...0.85)
    public var customMediaOpacity: Double
    public var adaptiveLearningEnabled: Bool
    public var customBackdropEnabled: Bool
    public var extremeRedWashEnabled: Bool
    public var nightlyIslandReminderEnabled: Bool

    public init(
        theme: WarningTheme = .clinicalAudit,
        soundProfile: AlarmSoundProfile = .classicAlarm,
        selectedCustomSoundID: UUID? = nil,
        customSoundShuffleEnabled: Bool = false,
        customLoopPauseSeconds: Double = 1.2,
        selectedCustomMediaID: UUID? = nil,
        customMediaShuffleEnabled: Bool = false,
        shuffledCustomMediaIDs: Set<UUID> = [],
        extremeModeUnlocked: Bool = false,
        enabledQuoteCategories: Set<WarningCopyCategory> = [.calmReminder, .warning, .scientific],
        customQuotes: [String] = [],
        alarmVolume: Float = 0.65,
        bypassSilentSwitch: Bool = true,
        boostSystemVolume: Bool = true,
        restoreOriginalVolumeOnDismiss: Bool = true,
        headphoneSafetyCap: Bool = true,
        hapticsEnabled: Bool = true,
        graceWindowSeconds: Double = 0.8,
        rampUpSeconds: Double = 2.0,
        dismissStyle: DismissStyle = .instantConfirm,
        customHeadline: String = "非開放時段・請先停下來",
        customSubheadline: String = "你正在打開自己設定要節制的 App。現在關掉，把時間留給更重要的事。",
        escalationEnabled: Bool = true,
        detonationCountdownEnabled: Bool = true,
        headphoneAutoSilentHaptic: Bool = true,
        quietHours: QuietHoursConfig = QuietHoursConfig(),
        l4OptInEnabled: Bool = false,
        showTabloidHeadlines: Bool = true,
        autoSilenceOnEngagement: Bool = true,
        maxAlarmBurstSeconds: Double = 10.0,
        customMediaOpacity: Double = 0.48,
        adaptiveLearningEnabled: Bool = true,
        customBackdropEnabled: Bool? = nil,
        extremeRedWashEnabled: Bool? = nil,
        nightlyIslandReminderEnabled: Bool = true
    ) {
        self.theme = theme
        self.soundProfile = soundProfile
        self.selectedCustomSoundID = selectedCustomSoundID
        self.customSoundShuffleEnabled = customSoundShuffleEnabled
        self.customLoopPauseSeconds = max(0.0, min(5.0, customLoopPauseSeconds))
        self.selectedCustomMediaID = selectedCustomMediaID
        self.customMediaShuffleEnabled = customMediaShuffleEnabled
        self.shuffledCustomMediaIDs = shuffledCustomMediaIDs
        self.extremeModeUnlocked = extremeModeUnlocked
        self.enabledQuoteCategories = enabledQuoteCategories
        self.customQuotes = customQuotes
        self.alarmVolume = max(0.1, min(1.0, alarmVolume))
        self.bypassSilentSwitch = bypassSilentSwitch
        self.boostSystemVolume = boostSystemVolume
        self.restoreOriginalVolumeOnDismiss = restoreOriginalVolumeOnDismiss
        self.headphoneSafetyCap = headphoneSafetyCap
        self.hapticsEnabled = hapticsEnabled
        self.graceWindowSeconds = max(0.0, min(3.0, graceWindowSeconds))
        self.rampUpSeconds = max(0.0, min(5.0, rampUpSeconds))
        self.dismissStyle = dismissStyle
        self.customHeadline = customHeadline
        self.customSubheadline = customSubheadline
        self.escalationEnabled = escalationEnabled
        self.detonationCountdownEnabled = detonationCountdownEnabled
        self.headphoneAutoSilentHaptic = headphoneAutoSilentHaptic
        self.quietHours = quietHours
        self.l4OptInEnabled = l4OptInEnabled
        self.showTabloidHeadlines = showTabloidHeadlines
        self.autoSilenceOnEngagement = autoSilenceOnEngagement
        self.maxAlarmBurstSeconds = max(0.0, min(60.0, maxAlarmBurstSeconds))
        self.customMediaOpacity = max(0.25, min(0.85, customMediaOpacity))
        self.adaptiveLearningEnabled = adaptiveLearningEnabled
        self.customBackdropEnabled = customBackdropEnabled ?? (theme == .customMedia)
        self.extremeRedWashEnabled = extremeRedWashEnabled ?? (theme == .redAlert)
        self.nightlyIslandReminderEnabled = nightlyIslandReminderEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AlarmSettings()
        let decodedTheme = try container.decodeIfPresent(WarningTheme.self, forKey: .theme) ?? defaults.theme
        self.theme = decodedTheme
        self.soundProfile = try container.decodeIfPresent(AlarmSoundProfile.self, forKey: .soundProfile) ?? defaults.soundProfile
        self.selectedCustomSoundID = try container.decodeIfPresent(UUID.self, forKey: .selectedCustomSoundID)
        self.customSoundShuffleEnabled = try container.decodeIfPresent(Bool.self, forKey: .customSoundShuffleEnabled) ?? defaults.customSoundShuffleEnabled
        let rawPause = try container.decodeIfPresent(Double.self, forKey: .customLoopPauseSeconds) ?? defaults.customLoopPauseSeconds
        self.customLoopPauseSeconds = max(0.0, min(5.0, rawPause))
        self.selectedCustomMediaID = try container.decodeIfPresent(UUID.self, forKey: .selectedCustomMediaID)
        self.customMediaShuffleEnabled = try container.decodeIfPresent(Bool.self, forKey: .customMediaShuffleEnabled) ?? defaults.customMediaShuffleEnabled
        self.shuffledCustomMediaIDs = try container.decodeIfPresent(Set<UUID>.self, forKey: .shuffledCustomMediaIDs) ?? defaults.shuffledCustomMediaIDs
        self.extremeModeUnlocked = try container.decodeIfPresent(Bool.self, forKey: .extremeModeUnlocked) ?? defaults.extremeModeUnlocked
        self.enabledQuoteCategories = try container.decodeIfPresent(Set<WarningCopyCategory>.self, forKey: .enabledQuoteCategories) ?? defaults.enabledQuoteCategories
        self.customQuotes = try container.decodeIfPresent([String].self, forKey: .customQuotes) ?? defaults.customQuotes
        let rawVolume = try container.decodeIfPresent(Float.self, forKey: .alarmVolume) ?? defaults.alarmVolume
        self.alarmVolume = max(0.1, min(1.0, rawVolume))
        self.bypassSilentSwitch = try container.decodeIfPresent(Bool.self, forKey: .bypassSilentSwitch) ?? defaults.bypassSilentSwitch
        self.boostSystemVolume = try container.decodeIfPresent(Bool.self, forKey: .boostSystemVolume) ?? defaults.boostSystemVolume
        self.restoreOriginalVolumeOnDismiss = try container.decodeIfPresent(Bool.self, forKey: .restoreOriginalVolumeOnDismiss) ?? defaults.restoreOriginalVolumeOnDismiss
        self.headphoneSafetyCap = try container.decodeIfPresent(Bool.self, forKey: .headphoneSafetyCap) ?? defaults.headphoneSafetyCap
        self.hapticsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? defaults.hapticsEnabled
        let rawGrace = try container.decodeIfPresent(Double.self, forKey: .graceWindowSeconds) ?? defaults.graceWindowSeconds
        self.graceWindowSeconds = max(0.0, min(3.0, rawGrace))
        let rawRamp = try container.decodeIfPresent(Double.self, forKey: .rampUpSeconds) ?? defaults.rampUpSeconds
        self.rampUpSeconds = max(0.0, min(5.0, rawRamp))
        self.dismissStyle = try container.decodeIfPresent(DismissStyle.self, forKey: .dismissStyle) ?? defaults.dismissStyle
        self.customHeadline = try container.decodeIfPresent(String.self, forKey: .customHeadline) ?? defaults.customHeadline
        self.customSubheadline = try container.decodeIfPresent(String.self, forKey: .customSubheadline) ?? defaults.customSubheadline
        self.escalationEnabled = try container.decodeIfPresent(Bool.self, forKey: .escalationEnabled) ?? defaults.escalationEnabled
        self.detonationCountdownEnabled = try container.decodeIfPresent(Bool.self, forKey: .detonationCountdownEnabled) ?? defaults.detonationCountdownEnabled
        self.headphoneAutoSilentHaptic = try container.decodeIfPresent(Bool.self, forKey: .headphoneAutoSilentHaptic) ?? defaults.headphoneAutoSilentHaptic
        self.quietHours = try container.decodeIfPresent(QuietHoursConfig.self, forKey: .quietHours) ?? defaults.quietHours
        self.l4OptInEnabled = try container.decodeIfPresent(Bool.self, forKey: .l4OptInEnabled) ?? defaults.l4OptInEnabled
        self.showTabloidHeadlines = try container.decodeIfPresent(Bool.self, forKey: .showTabloidHeadlines) ?? defaults.showTabloidHeadlines
        self.autoSilenceOnEngagement = try container.decodeIfPresent(Bool.self, forKey: .autoSilenceOnEngagement) ?? defaults.autoSilenceOnEngagement
        let rawBurst = try container.decodeIfPresent(Double.self, forKey: .maxAlarmBurstSeconds) ?? defaults.maxAlarmBurstSeconds
        self.maxAlarmBurstSeconds = max(0.0, min(60.0, rawBurst))
        let rawOpacity = try container.decodeIfPresent(Double.self, forKey: .customMediaOpacity) ?? defaults.customMediaOpacity
        self.customMediaOpacity = max(0.25, min(0.85, rawOpacity))
        self.adaptiveLearningEnabled = try container.decodeIfPresent(Bool.self, forKey: .adaptiveLearningEnabled) ?? defaults.adaptiveLearningEnabled
        self.customBackdropEnabled = try container.decodeIfPresent(Bool.self, forKey: .customBackdropEnabled) ?? (decodedTheme == .customMedia)
        self.extremeRedWashEnabled = try container.decodeIfPresent(Bool.self, forKey: .extremeRedWashEnabled) ?? (decodedTheme == .redAlert)
        self.nightlyIslandReminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .nightlyIslandReminderEnabled) ?? true
    }

    public func pickCustomMedia(from items: [CustomMediaItem], avoiding previousID: UUID? = nil) -> CustomMediaItem? {
        guard !items.isEmpty else { return nil }
        if customMediaShuffleEnabled {
            let selectedPool = items.filter { shuffledCustomMediaIDs.contains($0.id) }
            let pool = selectedPool.isEmpty ? items : selectedPool
            if let previousID, pool.count > 1 {
                let filtered = pool.filter { $0.id != previousID }
                if let chosen = filtered.randomElement() {
                    return chosen
                }
            }
            return pool.randomElement()
        }
        if let id = selectedCustomMediaID, let match = items.first(where: { $0.id == id }) {
            return match
        }
        return items.first
    }

    public func pickWarningCopy(avoiding previous: String? = nil) -> (headline: String, badge: String) {
        var pool: [(headline: String, badge: String)] = []

        for category in WarningCopyCategory.allCases where enabledQuoteCategories.contains(category) {
            for q in category.quotes {
                pool.append((q, category.badgeCode))
            }
        }

        for quote in customQuotes {
            let trimmed = quote.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                pool.append((trimmed, "CUSTOM"))
            }
        }

        if pool.isEmpty {
            let fallback = customHeadline.trimmingCharacters(in: .whitespacesAndNewlines)
            return (fallback.isEmpty ? "非開放時段，請先放下手機" : fallback, "NOTICE")
        }

        if let previous, pool.count > 1 {
            let filtered = pool.filter { $0.headline != previous }
            if let chosen = filtered.randomElement() {
                return chosen
            }
        }
        return pool.randomElement() ?? (customHeadline, "NOTICE")
    }
}

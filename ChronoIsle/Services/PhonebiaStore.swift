import CryptoKit
import Foundation
import Observation

@MainActor
@Observable
public final class PhonebiaStore {
    public static let shared = PhonebiaStore()

    public private(set) var state: PhonebiaState
    public private(set) var lastPersistError: String?
    public private(set) var isSettingsUnlocked: Bool = false
    public var statusBannerMessage: String?

    public var requiresPasscodeForSettings: Bool {
        state.settingsLockEnabled && state.settingsPasscodeHash != nil && !isSettingsUnlocked
    }

    public enum ShortcutHealthStatus: Equatable, Sendable {
        case unconfigured
        case healthy
        case staleNeedsCheck(daysSinceLastHeartbeat: Int)
    }

    public var hasAnyShortcutSetup: Bool {
        state.hasAnyShortcutSetup
    }

    public var hasVerifiedAppCloseAutomation: Bool {
        state.lastAppClosedSignalAt != nil
    }

    public func recordAppClosedAutomationSignal(at date: Date = Date()) {
        state.lastAppClosedSignalAt = date
        save()
    }

    /// Returns `.staleNeedsCheck` ONLY when shortcuts were previously configured, at least one monitored
    /// app is actively enabled, and we have a recorded heartbeat baseline older than 72 hours.
    public func shortcutHealthStatus(now: Date = Date()) -> ShortcutHealthStatus {
        guard hasAnyShortcutSetup else { return .unconfigured }
        let hasActiveTargets = state.monitoredApps.contains(where: \.isEnabled)
        guard hasActiveTargets else { return .healthy }
        guard let lastHeartbeat = state.lastShortcutHeartbeatAt else { return .healthy }

        let elapsed = now.timeIntervalSince(lastHeartbeat)
        if elapsed >= 3 * 24 * 3600 {
            let days = max(3, Int(elapsed / 86_400))
            return .staleNeedsCheck(daysSinceLastHeartbeat: days)
        }
        return .healthy
    }

    /// 規則保護擋下修改時的說明，由畫面上的提示框顯示。
    public var guardNotice: String?

    private func refuseLoosening() -> Bool {
        guardNotice = "現在正在封鎖中（或今天的放鬆額度已用完），規則只能改嚴、不能改鬆。真的需要用，請走緊急通行；想調整規則，等開放時段再改。"
        return false
    }

    private let fileURL: URL

    /// Why the file on disk must not be overwritten yet. `nil` means writes are allowed.
    private enum WriteBlock {
        /// Exists but was never loaded; blocked until `reloadFromDisk` succeeds.
        case unreadable
        /// Must be backed up before the next write.
        case undecodable
    }

    private enum LoadResult {
        case loaded(PhonebiaState)
        case missing
        case unreadable
        case undecodable
    }

    @ObservationIgnored private var writeBlock: WriteBlock?
    /// 整理過、但還沒寫進檔案（`reloadFromDisk` 不寫檔，留給下一次整理時存）。
    @ObservationIgnored private var hasUnsavedChanges = false
    /// 過去幾天的禮盒在哪一天結算過；換日或資料有變時才需要重算。
    @ObservationIgnored private var settledDayKey: String?

    public init(fileURL: URL? = nil) {
        let resolvedURL = fileURL ?? Self.defaultStateURL()
        self.fileURL = resolvedURL
        let initial = Self.loadOrSeed(from: resolvedURL)
        self.state = initial.state
        self.writeBlock = initial.writeBlock
        if initial.writeBlock == .undecodable {
            save()
        }
        pruneExpiredSessions()
    }

    // MARK: - Persistence

    public static func defaultStateURL() -> URL {
        AppGroupContainer.stateFileURL()
    }

    private static func readDataCoordinated(from url: URL) throws -> Data {
        var result: Result<Data, Error>?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: nil) { coordinatedURL in
            result = Result { try Data(contentsOf: coordinatedURL) }
        }
        if let result {
            return try result.get()
        }
        return try Data(contentsOf: url)
    }

    private static func writeDataCoordinated(_ data: Data, to url: URL) throws {
        var coordinatorError: NSError?
        var writeError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(writingItemAt: url, options: [.forReplacing], error: &coordinatorError) { coordinatedURL in
            do {
                try data.write(to: coordinatedURL, options: [.atomic])
            } catch {
                writeError = error
            }
        }
        if let writeError {
            throw writeError
        }
        if let coordinatorError {
            throw coordinatorError
        }
    }

    private static func load(from url: URL) -> LoadResult {
        let data: Data
        do {
            data = try readDataCoordinated(from: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .missing
        } catch {
            return .unreadable
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(PhonebiaState.self, from: data) else {
            return .undecodable
        }
        return .loaded(decoded)
    }

    private static func loadOrSeed(from url: URL) -> (state: PhonebiaState, writeBlock: WriteBlock?) {
        switch load(from: url) {
        case .loaded(var decoded):
            if decoded.schemaVersion < 3 {
                decoded.schemaVersion = 3
                persist(state: decoded, to: url)
            }
            return (decoded, nil)
        case .missing:
            let seeded = PhonebiaState.seededDefault()
            persist(state: seeded, to: url)
            return (seeded, nil)
        case .unreadable:
            return (PhonebiaState.seededDefault(), .unreadable)
        case .undecodable:
            return (PhonebiaState.seededDefault(), .undecodable)
        }
    }

    /// Copies the original bytes to a uniquely named sibling file.
    private static func backUpStateFile(at url: URL) -> Bool {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withYear, .withMonth, .withDay, .withTime, .withTimeZone]
        let stamp = formatter.string(from: Date())
        let baseName = url.deletingPathExtension().lastPathComponent
        let backupURL = url.deletingLastPathComponent()
            .appendingPathComponent("\(baseName).corrupt-\(stamp)-\(UUID().uuidString).json")
        do {
            try readDataCoordinated(from: url).write(to: backupURL, options: [.atomic])
            return true
        } catch {
            return false
        }
    }

    @discardableResult
    private static func persist(state: PhonebiaState, to url: URL) -> Error? {
        do {
            let dir = url.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: dir.path) {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(state)
            try writeDataCoordinated(data, to: url)
            return nil
        } catch {
            return error
        }
    }

    /// Never writes to disk. On failure the in-memory state is kept.
    public func reloadFromDisk() {
        switch Self.load(from: fileURL) {
        case .loaded(var decoded):
            if decoded.schemaVersion < 3 {
                decoded.schemaVersion = 3
            }
            writeBlock = nil
            self.state = decoded
            hasUnsavedChanges = false
            settledDayKey = nil
            pruneExpiredSessions(saveIfChanged: false)
        case .missing:
            writeBlock = nil
        case .unreadable:
            // Keep `writeBlock` as is: if the file was loaded earlier, memory is still current.
            break
        case .undecodable:
            writeBlock = .undecodable
        }
    }

    private func save() {
        if writeBlock == .undecodable, Self.backUpStateFile(at: fileURL) {
            writeBlock = nil
        }
        guard writeBlock == nil else {
            // Skip the widget snapshot too: memory may only hold defaults here.
            lastPersistError = "原有紀錄暫時無法讀取或備份，已暫停寫入以免覆蓋"
            return
        }
        if let err = Self.persist(state: state, to: fileURL) {
            lastPersistError = err.localizedDescription
        } else {
            lastPersistError = nil
            hasUnsavedChanges = false
        }
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            syncWidgetSnapshot()
        }
    }

    public func syncWidgetSnapshot(now: Date = Date()) {
        let snap = buildWidgetSnapshot(now: now)
        WidgetSharedSnapshot.save(snap)
    }

    public func buildWidgetSnapshot(now: Date = Date()) -> WidgetSharedSnapshot {
        let activeFocus = state.activeFocusSession.flatMap { $0.targetEndAt > now ? $0 : nil }
        let activePass = state.activePasses.first { $0.isActive(at: now) }
        return WidgetSharedSnapshot(
            updatedAt: now,
            todayFocusMinutes: RuleEngine.todayFocusMinutes(in: state, at: now),
            todayFocusSessions: RuleEngine.todayFocusSessionCount(in: state, at: now),
            todayBlockedCount: RuleEngine.todayBlockedCount(in: state, at: now),
            todaySoberPercent: Int(round(RuleEngine.todaySoberRatio(in: state, at: now) * 100)),
            enabledAppCount: state.monitoredApps.filter(\.isEnabled).count,
            hasShortcutSetup: hasAnyShortcutSetup,
            activeBuildTitle: activeFocus?.title,
            activeBuildStart: activeFocus?.startedAt,
            activeBuildEnd: activeFocus?.targetEndAt,
            activePassAppName: activePass?.appName,
            activePassEnd: activePass?.expiresAt,
            islandBuildingCount: state.isleWorld.intactBuildings.count,
            islandRuinedCount: state.isleWorld.ruinedBuildings.count,
            islandGiftCount: state.isleWorld.unopenedGifts.count,
            hourlyFocusMinutes: LifeWeeksCalculator.hourlyFocusMinutes(in: state, on: now)
        )
    }

    public func pruneExpiredSessions(now: Date = Date(), saveIfChanged: Bool = true) {
        var changed = false
        if state.isleWorld.rewardStart == nil {
            // 更新時正在進行的那一場還沒領過禮盒，要算進來
            state.isleWorld.rewardStart = min(now, state.activeFocusSession?.startedAt ?? now)
            changed = true
        }
        let filteredPasses = state.activePasses.filter { $0.isActive(at: now) }
        if filteredPasses.count != state.activePasses.count {
            state.activePasses = filteredPasses
            changed = true
        }
        if let ql = state.quickLock, ql.endsAt <= now {
            state.quickLock = nil
            changed = true
        }
        if let silentUntil = state.meetingSilentUntil, silentUntil <= now {
            state.meetingSilentUntil = nil
            changed = true
        }
        if let focus = state.activeFocusSession, focus.targetEndAt <= now {
            let reel = CompletedFocusReel(
                title: focus.title,
                startedAt: focus.startedAt,
                endedAt: focus.targetEndAt,
                durationMinutes: focus.durationMinutes,
                completedNormally: true
            )
            state.completedFocusReels.insert(reel, at: 0)
            if state.completedFocusReels.count > 500 {
                state.completedFocusReels = Array(state.completedFocusReels.prefix(500))
            }
            state.activeFocusSession = nil
            let redirects = state.breachHistory.filter { $0.outcome == .redirectedToStudy }.count
            let streak = RuleEngine.currentStreakDays(in: state, at: focus.targetEndAt)
            let progress = RuleEngine.completedFocusProgress(in: state, at: focus.targetEndAt)
            let eggs = IsleDropEngine.earnedEggs(
                world: state.isleWorld,
                focusMinutes: focus.durationMinutes,
                streakDays: streak,
                studyRedirectCount: redirects,
                totalCompletedSessions: progress.totalSessions,
                todaySessionCount: progress.todaySessions,
                totalFocusMinutes: progress.totalMinutes,
                at: focus.targetEndAt
            )
            state.isleWorld.pendingEggs += eggs
            var message = "完工！" + Self.boxSummary(IsleDayReport(in: state, on: focus.startedAt))
            if !eggs.isEmpty { message += "，還達成 \(eggs.count) 個彩蛋條件" }
            if focus.durationMinutes >= 15,
               let repaired = IsleDropEngine.repairBuilding(in: &state.isleWorld, at: focus.targetEndAt) {
                message += "，並重建了「\(repaired.definition.name)」"
            }
            statusBannerMessage = message
            settledDayKey = nil
            LiveActivityManager.shared.endAllBuildActivities()
            AlarmKitScheduler.shared.cancelFilmingCompletion()
            changed = true
        }
        if settlePastDays(now: now) { changed = true }
        let decayed = EscalationEngine.applyingDecay(to: state.escalationState, at: now)
        if decayed != state.escalationState {
            state.escalationState = decayed
            changed = true
        }
        if changed { hasUnsavedChanges = true }
        if hasUnsavedChanges && saveIfChanged {
            save()
        }
    }

    // MARK: - 每日建築禮盒

    /// 幾點以後可以提早領今天的禮盒；沒領的隔天自動送達。
    public static let harvestHour = 21

    private static func boxSummary(_ report: IsleDayReport) -> String {
        let next = report.minutesToNextBox.map { "，再專注 \($0) 分鐘多一箱" } ?? "，今天滿箱了"
        return "累積 \(report.boxes)/\(IsleDayReport.maxBoxes) 箱建築\(next)"
    }

    /// 今天已經累積、還沒領的箱數。
    public func pendingBoxes(at now: Date = Date(), calendar: Calendar = .current) -> Int {
        let granted = state.isleWorld.dailyGrants[IsleDropEngine.dayKey(for: now, calendar: calendar)] ?? 0
        return max(0, IsleDayReport(in: state, on: now, calendar: calendar).boxes - granted)
    }

    public func canHarvest(at now: Date = Date(), calendar: Calendar = .current) -> Bool {
        calendar.component(.hour, from: now) >= Self.harvestHour && pendingBoxes(at: now, calendar: calendar) > 0
    }

    /// 晚上收工時領今天的禮盒。之後又專注的話，差額會再補。
    @discardableResult
    public func harvestToday(now: Date = Date(), calendar: Calendar = .current) -> Int {
        guard canHarvest(at: now, calendar: calendar) else { return 0 }
        let count = deliverBoxes(for: now, now: now, calendar: calendar)
        statusBannerMessage = "今天換到 \(count) 箱建築，已送上島，點禮盒拆開看看！"
        save()
        return count
    }

    private func deliverBoxes(for day: Date, now: Date, calendar: Calendar = .current) -> Int {
        IsleDropEngine.deliverDailyBoxes(
            into: &state.isleWorld,
            report: IsleDayReport(in: state, on: day, calendar: calendar),
            day: day,
            streakDays: RuleEngine.currentStreakDays(in: state, at: day),
            at: now,
            calendar: calendar
        ).count
    }

    /// 把今天以前還沒領的禮盒送上島。
    private func settlePastDays(now: Date, calendar: Calendar = .current) -> Bool {
        let key = IsleDropEngine.dayKey(for: now, calendar: calendar)
        guard settledDayKey != key else { return false }
        settledDayKey = key
        let today = calendar.startOfDay(for: now)
        let days = Set(state.completedFocusReels.filter { $0.startedAt < today }.map { calendar.startOfDay(for: $0.startedAt) })
        let count = days.sorted().reduce(0) { $0 + deliverBoxes(for: $1, now: now, calendar: calendar) }
        guard count > 0 else { return false }
        statusBannerMessage = "之前的表現換到 \(count) 箱建築，已送上島，點禮盒拆開看看！"
        return true
    }

    /// 再蓋一棟已收集的建築，會用掉之後的一箱。
    @discardableResult
    public func orderBuilding(_ key: String) -> Bool {
        let ok = IsleDropEngine.order(key, in: &state.isleWorld)
        if ok { save() }
        return ok
    }

    @discardableResult
    public func cancelBuildingOrder(_ key: String) -> Bool {
        let ok = IsleDropEngine.cancelOrder(key, in: &state.isleWorld)
        if ok { save() }
        return ok
    }

    // MARK: - Monitored Apps CRUD

    public func addMonitoredApp(_ app: MonitoredApp) {
        guard !state.monitoredApps.contains(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                == app.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }) else {
            return
        }
        state.monitoredApps.append(app)
        save()
    }

    /// 這個 App 正被封鎖、而且開著規則保護：不能把它關掉、刪掉或改鬆。
    private func isAppGuarded(id: UUID, at now: Date) -> Bool {
        state.protectRulesWhileBlocked && PurposeGate.isUnderRestriction(appID: id, in: state, at: now)
    }

    @discardableResult
    public func updateMonitoredApp(_ app: MonitoredApp, now: Date = Date()) -> Bool {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == app.id }) else { return false }
        let old = state.monitoredApps[idx]
        let loosens = (old.isEnabled && !app.isEnabled)
            || (old.strictness == .strict && app.strictness == .standard)
            || (old.role == .distracting && app.role == .essential)
        guard !(loosens && isAppGuarded(id: app.id, at: now)) else { return refuseLoosening() }
        state.monitoredApps[idx] = app
        save()
        return true
    }

    @discardableResult
    public func toggleAppEnabled(id: UUID, now: Date = Date()) -> Bool {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == id }) else { return false }
        guard !(state.monitoredApps[idx].isEnabled && isAppGuarded(id: id, at: now)) else { return refuseLoosening() }
        state.monitoredApps[idx].isEnabled.toggle()
        save()
        return true
    }

    public func markShortcutConfigured(id: UUID, configured: Bool) {
        guard let idx = state.monitoredApps.firstIndex(where: { $0.id == id }) else { return }
        state.monitoredApps[idx].shortcutConfigured = configured
        save()
    }

    @discardableResult
    public func deleteMonitoredApp(id: UUID, now: Date = Date()) -> Bool {
        guard !isAppGuarded(id: id, at: now) else { return refuseLoosening() }
        state.monitoredApps.removeAll { $0.id == id }
        state.activePasses.removeAll { $0.appID == id }
        for idx in state.schedules.indices {
            state.schedules[idx].assignedAppIDs.remove(id)
        }
        save()
        return true
    }

    public func findApp(id: UUID?) -> MonitoredApp? {
        guard let id else { return state.monitoredApps.first }
        return state.monitoredApps.first { $0.id == id }
    }

    public func findApp(named name: String) -> MonitoredApp? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let norm = trimmed.lowercased()
        if let exact = state.monitoredApps.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == norm
        }) {
            return exact
        }
        return state.monitoredApps.first {
            MonitoredAppPreset.fuzzyMatchName(trimmed, against: $0)
        }
    }

    /// 網站沒有對應的 App，但警報統計與緊急通行都需要穩定的身分：同一網域永遠得到同一個 ID。
    /// `register` 為 true 時（申請通行證）會存進清單，否則只回傳臨時對象。
    public func websiteTarget(forDomain rawDomain: String, register: Bool) -> MonitoredApp {
        let domain = BlockedWebsite.normalizeDomain(rawDomain)
        let target = MonitoredApp.website(domain: domain)
        if let existing = state.monitoredApps.first(where: { $0.id == target.id || $0.name == target.name }) {
            return existing
        }
        if register {
            state.monitoredApps.append(target)
            save()
        }
        return target
    }

    public func setUniversalShortcutConfigured(_ configured: Bool) {
        state.universalShortcutConfigured = configured
        save()
    }

    public func setAutoRegisterDetectedApps(_ enabled: Bool) {
        state.autoRegisterDetectedApps = enabled
        save()
    }

    public func setAllowAccessDuringCalls(_ enabled: Bool) {
        state.allowAccessDuringCalls = enabled
        save()
    }

    @discardableResult
    public func recordShortcutHeartbeat(
        appName: String,
        autoRegisterIfMissing: Bool = true,
        at date: Date = Date()
    ) -> MonitoredApp? {
        let trimmed = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        state.universalShortcutConfigured = true
        state.lastDetectedAppName = trimmed
        state.lastShortcutHeartbeatAt = date

        if let existing = findApp(named: trimmed),
           let idx = state.monitoredApps.firstIndex(where: { $0.id == existing.id }) {
            state.monitoredApps[idx].shortcutConfigured = true
            state.monitoredApps[idx].lastInterceptedAt = date
            save()
            return state.monitoredApps[idx]
        }

        guard autoRegisterIfMissing && state.autoRegisterDetectedApps else {
            save()
            return nil
        }

        let created: MonitoredApp
        if let preset = MonitoredAppPreset.matchPreset(forName: trimmed) {
            created = MonitoredApp(
                name: preset.name,
                urlScheme: preset.urlScheme,
                symbolName: preset.symbolName,
                accentHex: preset.accentHex,
                isEnabled: true,
                strictness: .standard,
                shortcutConfigured: true,
                lastInterceptedAt: date,
                createdAt: date
            )
        } else {
            created = MonitoredApp(
                name: trimmed,
                urlScheme: "",
                symbolName: "app.badge.fill",
                accentHex: "#FF3B1D",
                isEnabled: true,
                strictness: .standard,
                shortcutConfigured: true,
                lastInterceptedAt: date,
                createdAt: date
            )
        }
        state.monitoredApps.append(created)
        save()
        return created
    }

    // MARK: - Blocked Websites CRUD (Safari Extension Sync)

    public func addBlockedWebsite(_ site: BlockedWebsite) {
        let normalized = BlockedWebsite.normalizeDomain(site.domain)
        guard !normalized.isEmpty else { return }
        guard !state.blockedWebsites.contains(where: {
            BlockedWebsite.normalizeDomain($0.domain) == normalized
        }) else {
            return
        }
        var copy = site
        copy.domain = normalized
        state.blockedWebsites.append(copy)
        save()
    }

    public func toggleWebsiteEnabled(id: UUID) {
        guard let idx = state.blockedWebsites.firstIndex(where: { $0.id == id }) else { return }
        state.blockedWebsites[idx].isEnabled.toggle()
        save()
    }

    public func toggleWebsiteAlwaysBlock(id: UUID) {
        guard let idx = state.blockedWebsites.firstIndex(where: { $0.id == id }) else { return }
        state.blockedWebsites[idx].alwaysBlock.toggle()
        save()
    }

    public func deleteBlockedWebsite(id: UUID) {
        state.blockedWebsites.removeAll { $0.id == id }
        save()
    }

    public func setSafariAutoTriggerAlarm(_ enabled: Bool) {
        state.safariAutoTriggerAlarm = enabled
        save()
    }

    public func markSafariSyncedNow(at date: Date = Date()) {
        state.lastSafariSyncedAt = date
        statusBannerMessage = "Safari 網站封鎖規則已同步完成"
        save()
    }

    // MARK: - Schedules CRUD (Respects Lock-In Protection)

    public func addSchedule(_ rule: ScheduleRule) {
        state.schedules.append(rule)
        save()
    }

    /// 排程正在執行時不能臨時改鬆；想改就趁它沒在跑的時候。
    private func isScheduleGuarded(_ rule: ScheduleRule, at now: Date) -> Bool {
        state.protectRulesWhileBlocked && rule.isActive(at: now)
    }

    @discardableResult
    public func updateSchedule(_ rule: ScheduleRule, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == rule.id }) else { return false }
        let existing = state.schedules[idx]
        if existing.isLockedIn(at: now) || isScheduleGuarded(existing, at: now) {
            // 鎖定期間只能加嚴：不可停用、提早解鎖、縮短時段、減少星期或移除套用對象
            guard rule.isAtLeastAsStrict(as: existing) else { return false }
        }
        state.schedules[idx] = rule
        save()
        return true
    }

    @discardableResult
    public func toggleSchedule(id: UUID, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == id }) else { return false }
        let rule = state.schedules[idx]
        if rule.isEnabled && (rule.isLockedIn(at: now) || isScheduleGuarded(rule, at: now)) {
            return false
        }
        state.schedules[idx].isEnabled.toggle()
        save()
        return true
    }

    @discardableResult
    public func lockSchedule(id: UUID, hours: Int, now: Date = Date()) -> Bool {
        guard let idx = state.schedules.firstIndex(where: { $0.id == id }) else { return false }
        let target = now.addingTimeInterval(TimeInterval(hours * 3600))
        if let currentLock = state.schedules[idx].lockInUntil, currentLock > target {
            return false
        }
        state.schedules[idx].isEnabled = true
        state.schedules[idx].lockInUntil = target
        save()
        return true
    }

    @discardableResult
    public func deleteSchedule(id: UUID, now: Date = Date()) -> Bool {
        guard let existing = state.schedules.first(where: { $0.id == id }) else { return false }
        guard !existing.isLockedIn(at: now), !isScheduleGuarded(existing, at: now) else { return false }
        state.schedules.removeAll { $0.id == id }
        save()
        return true
    }

    // MARK: - Quick Lock

    public func activateQuickLock(
        durationMinutes: Int,
        appliesToAllApps: Bool = true,
        targetAppIDs: Set<UUID> = [],
        now: Date = Date()
    ) {
        let clamped = max(5, min(720, durationMinutes))
        let session = QuickLockSession(
            startedAt: now,
            endsAt: now.addingTimeInterval(TimeInterval(clamped * 60)),
            appliesToAllApps: appliesToAllApps,
            targetAppIDs: targetAppIDs
        )
        // 既有的全 App 鎖定若比較晚結束就保留，避免「再鎖一次短的」反而提早解鎖
        if let current = state.quickLock, current.appliesToAllApps, current.endsAt > session.endsAt { return }
        state.quickLock = session
        // 決定要鎖了，先前「放鬆滑一下」剩下的時間就作廢
        state.activePasses.removeAll()
        save()
    }

    /// 剛按下的 60 秒內可以反悔；之後就得等時間到，否則「鎖」只是一個隨時能關的開關。
    public func canClearQuickLock(at now: Date = Date()) -> Bool {
        guard state.protectRulesWhileBlocked, let lock = state.quickLock, lock.endsAt > now else { return true }
        return abs(now.timeIntervalSince(lock.startedAt)) <= 60
    }

    @discardableResult
    public func clearQuickLock(now: Date = Date()) -> Bool {
        guard canClearQuickLock(at: now) else { return false }
        state.quickLock = nil
        save()
        return true
    }

    // MARK: - Emergency Config & Passes

    @discardableResult
    public func updateEmergencyConfig(_ config: EmergencyConfig, now: Date = Date()) -> Bool {
        if isLooseningBlocked(at: now), !config.isAtLeastAsStrict(as: state.emergencyConfig) { return refuseLoosening() }
        var sanitized = config
        // 承諾句留空會讓「手動宣誓」形同虛設，改回預設句。
        if sanitized.commitmentPhrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sanitized.commitmentPhrase = EmergencyConfig().commitmentPhrase
        }
        state.emergencyConfig = sanitized
        save()
        if !config.strictPassExpiryAlarm {
            PassEnforcementService.shared.disarm(deactivateAudio: true)
        }
        return true
    }

    // MARK: - 開放時段目的與規則保護

    /// 現在是不是「不准改鬆」的時刻：有 App 正被封鎖，或今天的放鬆額度已經用完。
    public func isLooseningBlocked(at now: Date = Date()) -> Bool {
        guard state.protectRulesWhileBlocked else { return false }
        if PurposeGate.isAnyAppUnderRestriction(in: state, at: now) { return true }
        return state.openHours.asksPurpose
            && state.openHours.dailyLeisureMinutes > 0
            && PurposeGate.remainingLeisureMinutes(in: state, at: now) == 0
    }

    @discardableResult
    public func updateOpenHours(_ config: OpenHoursConfig, now: Date = Date()) -> Bool {
        if isLooseningBlocked(at: now), !config.isAtLeastAsStrict(as: state.openHours) { return refuseLoosening() }
        state.openHours = config
        save()
        return true
    }

    @discardableResult
    public func setProtectRulesWhileBlocked(_ enabled: Bool, now: Date = Date()) -> Bool {
        if !enabled, isLooseningBlocked(at: now) { return refuseLoosening() }
        state.protectRulesWhileBlocked = enabled
        save()
        return true
    }

    @discardableResult
    public func applyStrength(_ strength: DefenseStrength, now: Date = Date()) -> Bool {
        var next = state
        strength.apply(to: &next)
        if isLooseningBlocked(at: now) {
            guard next.emergencyConfig.isAtLeastAsStrict(as: state.emergencyConfig),
                  next.openHours.isAtLeastAsStrict(as: state.openHours) else { return refuseLoosening() }
        }
        state = next
        save()
        return true
    }

    /// 依目的發一段有時限的使用時間。不算緊急通行，也不寫進緊急紀錄。
    @discardableResult
    public func grantPurpose(_ purpose: AccessPurpose, for app: MonitoredApp, now: Date = Date()) -> EmergencyPass? {
        pruneExpiredSessions(now: now, saveIfChanged: false)
        guard purpose != .nevermind,
              !PurposeGate.isUnderRestriction(appID: app.id, in: state, at: now),
              var minutes = PurposeGate.minutes(for: purpose, in: state, at: now) else { return nil }
        // 快到封鎖時段時縮短到時段開始為止，不讓它跨進去
        while minutes > 1, PurposeGate.isUnderRestriction(
            appID: app.id, in: state, at: now.addingTimeInterval(TimeInterval(minutes * 60 - 1))
        ) {
            minutes -= 1
        }
        let pass = EmergencyPass(
            appID: app.id,
            appName: app.name,
            reason: purpose.displayName,
            issuedAt: now,
            expiresAt: now.addingTimeInterval(TimeInterval(minutes * 60))
        )
        state.activePasses.removeAll { $0.appID == app.id }
        state.activePasses.append(pass)
        recordPurpose(purpose, app: app, minutes: minutes, at: now)
        return pass
    }

    public func recordPurposeDeclined(for app: MonitoredApp, now: Date = Date()) {
        recordPurpose(.nevermind, app: app, minutes: 0, at: now)
    }

    private func recordPurpose(_ purpose: AccessPurpose, app: MonitoredApp, minutes: Int, at now: Date) {
        state.purposeGrants.insert(
            PurposeGrant(appID: app.id, appName: app.name, purpose: purpose, minutes: minutes, grantedAt: now),
            at: 0
        )
        state.purposeGrants = Array(state.purposeGrants.prefix(1000))
        save()
    }

    /// 捷徑有觸發、但沒有傳 App 名稱時，也要記下「自動化是活的」。
    public func recordNamelessHeartbeat(at date: Date = Date()) {
        state.universalShortcutConfigured = true
        state.lastShortcutHeartbeatAt = date
        save()
    }

    /// 第一次打開就有一份禮物可拆，先看到這座島好玩在哪，再談設定。
    @discardableResult
    public func grantStarterGiftIfNeeded(now: Date = Date()) -> Bool {
        guard !state.hasReceivedStarterGift else { return false }
        state.hasReceivedStarterGift = true
        guard state.isleWorld.buildings.isEmpty else {
            save()
            return false
        }
        _ = spawnBonusGiftBox(title: "登島見面禮", focusMinutes: 25, at: now)
        return true
    }

    @discardableResult
    public func issueInstantShortPass(for app: MonitoredApp, now: Date = Date()) -> EmergencyPass {
        let minutes = max(1, min(3, state.emergencyConfig.instantPassDurationMinutes))
        return issueEmergencyPass(
            for: app,
            reason: "極速短時通行（\(minutes) 分鐘）",
            durationMinutes: minutes,
            cooldownWaitedSeconds: 0,
            isInstantShortPass: true,
            now: now
        )
    }

    @discardableResult
    public func issueEmergencyPass(
        for app: MonitoredApp,
        reason: String,
        durationMinutes: Int,
        cooldownWaitedSeconds: Int,
        isInstantShortPass: Bool = false,
        fromActiveBreach: Bool = false,
        now: Date = Date()
    ) -> EmergencyPass {
        pruneExpiredSessions(now: now, saveIfChanged: false)

        let wasOverQuota = !isInstantShortPass && RuleEngine.isOverDailyQuota(in: state, at: now)
        let expiresAt = now.addingTimeInterval(TimeInterval(durationMinutes * 60))
        let pass = EmergencyPass(
            appID: app.id,
            appName: app.name,
            reason: reason.trimmingCharacters(in: .whitespacesAndNewlines),
            issuedAt: now,
            expiresAt: expiresAt
        )

        state.activePasses.removeAll { $0.appID == app.id }
        state.activePasses.append(pass)

        let log = EmergencyAuditLog(
            appID: app.id,
            appName: app.name,
            reason: pass.reason,
            durationMinutes: durationMinutes,
            cooldownWaitedSeconds: cooldownWaitedSeconds,
            frictionMode: state.emergencyConfig.frictionMode,
            wasOverQuota: wasOverQuota,
            isInstantShortPass: isInstantShortPass,
            fromActiveBreach: fromActiveBreach,
            timestamp: now
        )
        state.emergencyLogs.insert(log, at: 0)
        if state.emergencyLogs.count > 500 {
            state.emergencyLogs = Array(state.emergencyLogs.prefix(500))
        }
        save()
        return pass
    }

    public func revokeEmergencyPass(id: UUID) {
        if let existing = state.activePasses.first(where: { $0.id == id }) {
            PassEnforcementService.shared.disarm(forAppID: existing.appID, deactivateAudio: true)
            AlarmKitScheduler.shared.cancelPassExpiry(appID: existing.appID)
            NotificationService.shared.cancelEmergencyPassNotifications(for: existing.appID)
        }
        state.activePasses.removeAll { $0.id == id }
        save()
    }

    // MARK: - Alarm Settings, Custom Sounds & Breach History

    public func updateAlarmSettings(_ settings: AlarmSettings) {
        state.alarmSettings = settings
        save()
    }

    public func addCustomSound(_ item: CustomSoundItem, selectImmediately: Bool = true) {
        state.customSounds.insert(item, at: 0)
        if selectImmediately {
            state.alarmSettings.soundProfile = .customAudio
            state.alarmSettings.selectedCustomSoundID = item.id
        }
        save()
    }

    public func deleteCustomSound(id: UUID) {
        if let existing = state.customSounds.first(where: { $0.id == id }) {
            CustomAudioRecorder.deleteFile(for: existing)
        }
        state.customSounds.removeAll { $0.id == id }
        if state.alarmSettings.selectedCustomSoundID == id {
            if let next = state.customSounds.first {
                state.alarmSettings.selectedCustomSoundID = next.id
            } else {
                state.alarmSettings.selectedCustomSoundID = nil
                if state.alarmSettings.soundProfile == .customAudio {
                    state.alarmSettings.soundProfile = .classicAlarm
                }
            }
        }
        save()
    }

    // MARK: - Custom Media (Photos / GIFs)

    public func addCustomMedia(_ item: CustomMediaItem, selectImmediately: Bool = true) {
        state.customMedia.insert(item, at: 0)
        if state.alarmSettings.customMediaShuffleEnabled {
            state.alarmSettings.shuffledCustomMediaIDs.insert(item.id)
        }
        if selectImmediately {
            state.alarmSettings.selectedCustomMediaID = item.id
            state.alarmSettings.customBackdropEnabled = true
            if !state.alarmSettings.extremeRedWashEnabled {
                state.alarmSettings.theme = .customMedia
            }
        }
        save()
    }

    public func deleteCustomMedia(id: UUID) {
        if let existing = state.customMedia.first(where: { $0.id == id }) {
            CustomMediaManager.deleteFile(for: existing)
        }
        state.customMedia.removeAll { $0.id == id }
        state.alarmSettings.shuffledCustomMediaIDs.remove(id)
        if state.alarmSettings.selectedCustomMediaID == id {
            if let next = state.customMedia.first {
                state.alarmSettings.selectedCustomMediaID = next.id
            } else {
                state.alarmSettings.selectedCustomMediaID = nil
                state.alarmSettings.customBackdropEnabled = false
                if state.alarmSettings.theme == .customMedia {
                    state.alarmSettings.theme = state.alarmSettings.extremeRedWashEnabled ? .redAlert : .clinicalAudit
                }
            }
        }
        save()
    }

    // MARK: - Extreme Mode Gate & Settings PIN Lock

    public func unlockExtremeMode() {
        state.alarmSettings.extremeModeUnlocked = true
        save()
    }

    public func relockExtremeMode() {
        state.alarmSettings.extremeModeUnlocked = false
        state.alarmSettings.extremeRedWashEnabled = false
        if state.alarmSettings.theme.isExtreme {
            state.alarmSettings.theme = state.alarmSettings.customBackdropEnabled ? .customMedia : .clinicalAudit
        }
        if state.alarmSettings.soundProfile.isExtreme {
            state.alarmSettings.soundProfile = .classicAlarm
        }
        save()
    }

    // MARK: - Meeting Stealth Mode

    public func isMeetingSilentActive(at now: Date = Date()) -> Bool {
        guard let until = state.meetingSilentUntil else { return false }
        return until > now
    }

    public func meetingSilentRemainingSeconds(at now: Date = Date()) -> Int {
        guard let until = state.meetingSilentUntil, until > now else { return 0 }
        return max(0, Int(ceil(until.timeIntervalSince(now))))
    }

    public func setMeetingSilentMode(minutes: Int?, now: Date = Date()) {
        if let minutes, minutes > 0 {
            state.meetingSilentUntil = now.addingTimeInterval(TimeInterval(minutes * 60))
        } else {
            state.meetingSilentUntil = nil
        }
        save()
    }

    public static func hashPasscode(_ pin: String) -> String {
        let salted = "phonebia.pin.v1.\(pin)"
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public func enableSettingsPasscode(_ pin: String) {
        let trimmed = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 4 else { return }
        state.settingsPasscodeHash = Self.hashPasscode(trimmed)
        state.settingsLockEnabled = true
        isSettingsUnlocked = true
        save()
    }

    @discardableResult
    public func unlockSettings(with pin: String) -> Bool {
        guard let expectedHash = state.settingsPasscodeHash else {
            isSettingsUnlocked = true
            return true
        }
        let candidate = Self.hashPasscode(pin.trimmingCharacters(in: .whitespacesAndNewlines))
        if candidate == expectedHash {
            isSettingsUnlocked = true
            return true
        }
        return false
    }

    @discardableResult
    public func disableSettingsPasscode(with pin: String) -> Bool {
        guard unlockSettings(with: pin) else { return false }
        state.settingsLockEnabled = false
        state.settingsPasscodeHash = nil
        isSettingsUnlocked = false
        save()
        return true
    }

    public func relockSettings() {
        if state.settingsLockEnabled && state.settingsPasscodeHash != nil {
            isSettingsUnlocked = false
        }
    }

    public func recordBreachStart(
        app: MonitoredApp,
        ruleTitle: String,
        escalationLevel: Int? = nil,
        quoteCategoryRaw: String? = nil,
        soundProfileRaw: String? = nil,
        at date: Date = Date()
    ) -> UUID {
        if let prevIdx = state.breachHistory.indices.first(where: { state.breachHistory[$0].outcome != .bypassedForCall }) {
            let delta = date.timeIntervalSince(state.breachHistory[prevIdx].triggeredAt)
            if delta >= 0 && delta <= AdaptiveInterventionEngine.reboundWindowSeconds {
                state.breachHistory[prevIdx].reboundedWithin30m = true
            }
        }

        let event = BreachEvent(
            appID: app.id,
            appName: app.name,
            triggeredAt: date,
            dismissedAt: nil,
            ruleTitle: ruleTitle,
            outcome: .dismissed,
            escalationLevel: escalationLevel,
            quoteCategoryRaw: quoteCategoryRaw,
            soundProfileRaw: soundProfileRaw
        )
        state.breachHistory.insert(event, at: 0)
        if state.breachHistory.count > 1000 {
            state.breachHistory = Array(state.breachHistory.prefix(1000))
        }
        save()
        return event.id
    }

    public func finalizeBreach(
        id: UUID,
        outcome: BreachOutcome,
        unlockMethod: String? = nil,
        dismissedAt: Date = Date()
    ) {
        guard let idx = state.breachHistory.firstIndex(where: { $0.id == id }) else { return }
        state.breachHistory[idx].dismissedAt = dismissedAt
        state.breachHistory[idx].outcome = outcome
        if let unlockMethod {
            state.breachHistory[idx].unlockMethod = unlockMethod
        }
        if state.breachHistory[idx].reboundedWithin30m == nil {
            state.breachHistory[idx].reboundedWithin30m = (outcome == .escalatedToEmergency)
        }
        save()
    }

    // MARK: - Tracked App Sessions

    public func startTrackedSession(
        app: MonitoredApp,
        intentPurpose: String,
        grantedMinutes: Int? = nil,
        isEmergencyPass: Bool = false,
        at date: Date = Date()
    ) {
        if let existing = state.activeTrackedSession, existing.appID != app.id {
            _ = settleActiveTrackedSession(at: date)
        }
        state.activeTrackedSession = TrackedAppSession(
            appID: app.id,
            appName: app.name,
            openedAt: date,
            intentPurpose: intentPurpose,
            grantedMinutes: grantedMinutes,
            isEmergencyPass: isEmergencyPass
        )
        save()
    }

    @discardableResult
    public func settleActiveTrackedSession(at date: Date = Date(), maxSeconds: Int = 3600) -> AppUsageRecord? {
        guard let session = state.activeTrackedSession else { return nil }
        let clampedElapsed = min(maxSeconds, max(0, Int(date.timeIntervalSince(session.openedAt))))
        let record = AppUsageRecord(
            appID: session.appID,
            appName: session.appName,
            openedAt: session.openedAt,
            closedAt: max(session.openedAt, date),
            durationSeconds: clampedElapsed,
            intentPurpose: session.intentPurpose,
            isEmergencyPass: session.isEmergencyPass
        )
        state.usageRecords.insert(record, at: 0)
        if state.usageRecords.count > 1000 {
            state.usageRecords = Array(state.usageRecords.prefix(1000))
        }
        state.activeTrackedSession = nil
        save()
        return record
    }

    // MARK: - Escalation & Nightly Poster NG Seal

    public func updateEscalationState(_ newState: EscalationState) {
        state.escalationState = newState
        save()
    }

    public func refreshEscalationDecay(now: Date = Date()) {
        let decayed = EscalationEngine.applyingDecay(to: state.escalationState, at: now)
        if decayed != state.escalationState {
            state.escalationState = decayed
            save()
        }
    }

    @discardableResult
    public func ruinLatestBuildingFromBreach(at date: Date = Date()) -> IsleBuildingInstance? {
        _ = date
        let ruined = IsleDropEngine.ruinLatestIntactBuilding(in: &state.isleWorld)
        save()
        return ruined
    }

    @discardableResult
    public func repairOneRuinedBuildingFromRedemption(at date: Date = Date()) -> IsleBuildingInstance? {
        let repaired = IsleDropEngine.repairBuilding(in: &state.isleWorld, at: date)
        if repaired != nil { save() }
        return repaired
    }

    @discardableResult
    public func repairBuilding(id: UUID, at date: Date = Date()) -> IsleBuildingInstance? {
        let repaired = IsleDropEngine.repairBuilding(id: id, in: &state.isleWorld, at: date)
        if repaired != nil { save() }
        return repaired
    }

    public func weeklyBreachCount(for appID: UUID, now: Date = Date()) -> Int {
        let cutoff = now.addingTimeInterval(-7 * 24 * 3600)
        return state.breachHistory.filter {
            $0.appID == appID && $0.triggeredAt >= cutoff
        }.count
    }

    // MARK: - Filming Focus Sessions & Cinema Profile

    @discardableResult
    public func startBuildSession(
        title: String,
        durationMinutes: Int,
        now: Date = Date()
    ) -> FocusTimerSession {
        pruneExpiredSessions(now: now, saveIfChanged: false)
        let clamped = max(5, min(180, durationMinutes))
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = trimmedTitle.isEmpty
            ? "建造工程 #\(RuleEngine.todayFocusSessionCount(in: state, at: now) + 1)"
            : trimmedTitle

        let targetEndAt = now.addingTimeInterval(TimeInterval(clamped * 60))
        let session = FocusTimerSession(
            title: resolvedTitle,
            startedAt: now,
            targetEndAt: targetEndAt,
            durationMinutes: clamped,
            isActive: true,
            priorQuickLock: state.quickLock
        )
        state.activeFocusSession = session
        state.activePasses.removeAll()
        state.mayorProfile.defaultBuildMinutes = clamped
        let existingLockOutlastsBuild = state.quickLock.map { $0.appliesToAllApps && $0.endsAt >= targetEndAt } ?? false
        if !existingLockOutlastsBuild {
            state.quickLock = QuickLockSession(
                startedAt: now,
                endsAt: targetEndAt,
                appliesToAllApps: true,
                targetAppIDs: []
            )
        }
        save()
        LiveActivityManager.shared.startBuildActivity(
            session: session,
            lockedAppCount: state.monitoredApps.filter(\.isEnabled).count
        )
        Task {
            _ = await AlarmKitScheduler.shared.scheduleFilmingCompletion(session: session)
        }
        return session
    }

    @discardableResult
    public func stopBuildSessionEarly(now: Date = Date()) -> CompletedFocusReel? {
        guard let focus = state.activeFocusSession else { return nil }
        let elapsedSec = focus.elapsedSeconds(at: now)
        state.activeFocusSession = nil
        if let ql = state.quickLock, ql.endsAt == focus.targetEndAt {
            // 開工前若已有即時鎖定，提早收工要還原它，而不是連同原本的鎖一起解除
            state.quickLock = focus.priorQuickLock.flatMap { $0.endsAt > now ? $0 : nil }
        }
        LiveActivityManager.shared.endAllBuildActivities()
        AlarmKitScheduler.shared.cancelFilmingCompletion()

        var recordedReel: CompletedFocusReel?
        if elapsedSec >= 60 {
            let reel = CompletedFocusReel(
                title: focus.title,
                startedAt: focus.startedAt,
                endedAt: now,
                durationMinutes: max(1, elapsedSec / 60),
                completedNormally: false
            )
            state.completedFocusReels.insert(reel, at: 0)
            if state.completedFocusReels.count > 500 {
                state.completedFocusReels = Array(state.completedFocusReels.prefix(500))
            }
            recordedReel = reel
        }
        save()
        return recordedReel
    }

    public func updateUserBirthYear(_ year: Int?) {
        if let year {
            state.mayorProfile.userBirthYear = max(1930, min(2020, year))
        } else {
            state.mayorProfile.userBirthYear = nil
        }
        save()
    }

    // MARK: - Flashcards, Learning Redirects & QR Key

    @discardableResult
    public func addOrMergeFlashcardDeck(
        name: String,
        sourceType: FlashcardSourceType,
        cards: [Flashcard],
        at now: Date = Date()
    ) -> FlashcardDeck {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = cleanName.isEmpty ? "匯入牌組" : cleanName

        if let idx = state.flashcardDecks.firstIndex(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == resolvedName.lowercased()
        }) {
            var existing = state.flashcardDecks[idx]
            var seenKeys = Set(existing.cards.map { card in
                card.guid ?? "\(card.front.lowercased())::\(card.back.lowercased())"
            })
            for card in cards {
                let key = card.guid ?? "\(card.front.lowercased())::\(card.back.lowercased())"
                if !seenKeys.contains(key) {
                    seenKeys.insert(key)
                    existing.cards.append(card)
                }
            }
            existing.updatedAt = now
            state.flashcardDecks[idx] = existing
            save()
            return existing
        }

        let deck = FlashcardDeck(
            name: resolvedName,
            sourceType: sourceType,
            cards: cards,
            createdAt: now,
            updatedAt: now
        )
        state.flashcardDecks.insert(deck, at: 0)
        save()
        return deck
    }

    public func deleteFlashcardDeck(id: UUID) {
        state.flashcardDecks.removeAll { $0.id == id }
        save()
    }

    public func recordFlashcardReview(
        deckID: UUID,
        cardID: UUID,
        quality: Int,
        at now: Date = Date()
    ) {
        guard let deckIdx = state.flashcardDecks.firstIndex(where: { $0.id == deckID }),
              let cardIdx = state.flashcardDecks[deckIdx].cards.firstIndex(where: { $0.id == cardID }) else {
            return
        }
        let updated = SM2Scheduler.review(
            card: state.flashcardDecks[deckIdx].cards[cardIdx],
            quality: quality,
            at: now
        )
        state.flashcardDecks[deckIdx].cards[cardIdx] = updated
        state.flashcardDecks[deckIdx].updatedAt = now
        save()
    }

    public func updateLearningRedirectTargets(_ targets: [LearningRedirectTarget]) {
        state.learningRedirectTargets = targets
        save()
    }

    public func setPendingRedirectClaim(_ claim: RedirectPendingClaim?) {
        state.pendingRedirectClaim = claim
        save()
    }

    @discardableResult
    public func recordDoubleBonusGrant(
        at now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        if let date = state.dailyDoubleBonusDate, !calendar.isDate(date, inSameDayAs: now) {
            state.dailyDoubleBonusCount = 0
        }
        state.dailyDoubleBonusDate = now
        guard state.dailyDoubleBonusCount < 3 else {
            save()
            return false
        }
        state.dailyDoubleBonusCount += 1
        state.totalDoubleBonusCredits += 1
        save()
        return true
    }

    public func updateQRKeyConfig(_ config: QRKeyConfig) {
        state.qrKeyConfig = config
        save()
    }

    public func regenerateQRKeyToken() {
        state.qrKeyConfig.secretToken = UUID().uuidString
        save()
    }

    // MARK: - Chrono Isle World Management

    public func setRendererStyle(_ style: IsleRendererStyle) {
        state.isleWorld.rendererStyle = style
        save()
    }

    public func setTimeOfDayPreference(_ pref: IsleTimeOfDay) {
        state.isleWorld.timeOfDayPreference = pref
        save()
    }

    @discardableResult
    public func spawnBonusGiftBox(title: String = "手動獎勵空投", focusMinutes: Int = 25, at date: Date = Date()) -> IsleBuildingInstance {
        let redirects = state.breachHistory.filter { $0.outcome == .redirectedToStudy }.count
        let streak = RuleEngine.currentStreakDays(in: state, at: date)
        let progress = RuleEngine.completedFocusProgress(in: state, at: date)
        let gift = IsleDropEngine.spawnGiftBox(
            into: &state.isleWorld,
            title: title,
            focusMinutes: focusMinutes,
            streakDays: streak,
            studyRedirectCount: redirects,
            totalCompletedSessions: progress.totalSessions,
            todaySessionCount: progress.todaySessions,
            totalFocusMinutes: progress.totalMinutes,
            at: date
        )
        save()
        return gift
    }

    @discardableResult
    public func unboxGift(id: UUID) -> IsleBuildingInstance? {
        guard let unboxed = IsleDropEngine.unboxGift(id: id, in: &state.isleWorld) else {
            return nil
        }
        NotificationService.shared.cancelNightlyIslandReminder()
        save()
        return unboxed
    }

    /// 開箱並附上「是不是第一次拿到」，給揭曉畫面用。
    public func unboxForReveal(id: UUID) -> IsleUnboxReveal? {
        let known = state.isleWorld.discoveredKeys
        guard let unboxed = unboxGift(id: id) else { return nil }
        let isNew = !known.contains(unboxed.buildingKey)
        return IsleUnboxReveal(
            instance: unboxed, isNewDiscovery: isNew,
            completesSeries: isNew && unboxed.definition.series.isComplete(in: state.isleWorld.discoveredKeys)
        )
    }

    /// 把倉庫裡的建築放到第一個空位；島滿時回傳 false。
    @discardableResult
    public func placeFromWarehouse(id: UUID) -> Bool {
        guard let index = state.isleWorld.buildings.firstIndex(where: { $0.id == id && $0.isInWarehouse }),
              let spot = IsleDropEngine.nextSpot(for: state.isleWorld.buildings[index].footprint, in: state.isleWorld) else { return false }
        state.isleWorld.buildings[index].turn = spot.turn
        return moveBuilding(id: id, toX: spot.tile.x, toY: spot.tile.y)
    }

    /// 只在空島時載入示範建築，而且不碰歷史紀錄，避免假資料混進使用者的統計。
    @discardableResult
    public func loadShowcaseIsland(now: Date = Date()) -> Bool {
        guard state.isleWorld.buildings.isEmpty else { return false }
        let demo = IsleDropEngine.seededShowcaseWorld(now: now)
        state.isleWorld.buildings = demo.buildings
        state.isleWorld.discoveredKeys.formUnion(demo.discoveredKeys)
        save()
        return true
    }

    @discardableResult
    public func moveBuilding(id: UUID, toX gx: Int, toY gy: Int) -> Bool {
        let ok = IsleDropEngine.moveBuilding(id: id, toX: gx, toY: gy, in: &state.isleWorld)
        if ok { save() }
        return ok
    }

    @discardableResult
    public func moveBuildingToWarehouse(id: UUID) -> Bool {
        let ok = IsleDropEngine.moveToWarehouse(id: id, in: &state.isleWorld)
        if ok { save() }
        return ok
    }

    /// 擺設模式：放到空地、對調，或把擋到的換下來。
    @discardableResult
    public func placeBuilding(id: UUID, at tile: IsleTile) -> IsleDropEngine.Placement? {
        let result = IsleDropEngine.place(id: id, at: tile, in: &state.isleWorld)
        if result != nil { save() }
        return result
    }

    /// 套用一份擺設（自動整理的結果，或復原）。只動位置，不碰建築本身與新落成的禮盒。
    public func applyLayout(_ layout: IsleDropEngine.Layout) {
        IsleDropEngine.restore(layout, in: &state.isleWorld)
        save()
    }

    @discardableResult
    public func rotateBuilding(id: UUID) -> Bool {
        let ok = IsleDropEngine.rotate(id: id, in: &state.isleWorld)
        if ok { save() }
        return ok
    }

    /// 心願系列；nil 表示不指定。
    public func setWishSeries(_ series: IsleSeries?) {
        state.isleWorld.wishSeries = series?.rawValue
        save()
    }

    @discardableResult
    public func expandIsland(at slot: IslePlot, plate: IslePlate, turn: Int = 0) -> Bool {
        let ok = IsleExpansion.expand(&state.isleWorld, at: slot, plate: plate, turn: turn)
        if ok { save() }
        return ok
    }

    /// 截圖用：七塊相連的板塊、每個系列都有幾棟，部分建築還在倉庫。
    public func loadArchipelagoForCIScreenshot(now: Date = Date()) {
        var world = IsleDropEngine.seededShowcaseWorld(now: now)
        world.lands = [
            .home, IsleLand(IslePlot(1, 0), .sakuraLane), IsleLand(IslePlot(0, 1), .brook), IsleLand(IslePlot(0, -1), .lavenderHill),
            IsleLand(IslePlot(-1, 0), .snowfield), IsleLand(IslePlot(1, 1), .terraces), IsleLand(IslePlot(1, -1), .crescentBay),
        ]
        world.offerSeed = 7
        // 每個系列各挑幾棟，畫面才看得出變化
        let pool = (0..<IsleSeries.size).flatMap { rank in IsleSeries.allCases.compactMap { $0.entries.dropFirst(rank).first } }
        for (index, def) in pool.enumerated() where index < 96 && !world.discoveredKeys.contains(def.key) {
            let spot = index % 9 == 0 ? nil : IsleDropEngine.nextSpot(for: def.footprint, in: world)
            world.buildings.append(IsleBuildingInstance(
                buildingKey: def.key, gridX: spot?.tile.x ?? 0, gridY: spot?.tile.y ?? 0, unlockedAt: now,
                isInWarehouse: spot == nil, turn: spot?.turn ?? 0
            ))
            world.discoveredKeys.insert(def.key)
        }
        world.discoveredKeys.formUnion(IsleSeries.hanami.entries.map(\.key))
        world.wishSeries = IsleSeries.yukemuri.rawValue
        world.totalGiftsUnboxed = 104
        state.isleWorld = world
    }

    public func loadShowcaseIslandIfEmptyForCIScreenshot(now: Date = Date()) {
        if state.isleWorld.buildings.isEmpty {
            state.isleWorld = IsleDropEngine.seededShowcaseWorld(now: now)
        }
        if state.completedFocusReels.isEmpty {
            state.completedFocusReels = [
                CompletedFocusSession(
                    title: "內科學導讀",
                    startedAt: now.addingTimeInterval(-3600),
                    endedAt: now.addingTimeInterval(-900),
                    durationMinutes: 45,
                    completedNormally: true
                ),
                CompletedFocusSession(
                    title: "英文單字複習",
                    startedAt: now.addingTimeInterval(-10800),
                    endedAt: now.addingTimeInterval(-9300),
                    durationMinutes: 25,
                    completedNormally: true
                )
            ]
        }
        if state.breachHistory.isEmpty {
            let app = state.monitoredApps.first ?? MonitoredAppPreset.catalog[1].toMonitoredApp()
            state.breachHistory = [
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now.addingTimeInterval(-7200), dismissedAt: now.addingTimeInterval(-7185), ruleTitle: "深夜戒嚴時段", outcome: .redirectedToStudy, escalationLevel: 2),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now.addingTimeInterval(-14400), dismissedAt: now.addingTimeInterval(-14392), ruleTitle: "深夜戒嚴時段", outcome: .dismissed, escalationLevel: 1),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now.addingTimeInterval(-20000), dismissedAt: now.addingTimeInterval(-19995), ruleTitle: "平日專注黃金時段", outcome: .abortedInGraceWindow, escalationLevel: 0)
            ]
        }
    }

    /// 截圖用：今天累積兩箱、還排了一棟加蓋，正在施工。要存檔，否則 App 變成前景時重新讀檔會蓋掉。
    public func loadDailyBoxesForCIScreenshot(now: Date = Date()) {
        loadShowcaseIslandIfEmptyForCIScreenshot(now: now)
        state.activeFocusSession = FocusTimerSession(
            title: "寫報告", startedAt: now, targetEndAt: now.addingTimeInterval(1_500), durationMinutes: 25
        )
        let start = Calendar.current.startOfDay(for: now)
        state.completedFocusReels = [CompletedFocusSession(title: "內科學導讀", startedAt: start, endedAt: start, durationMinutes: 70)]
        state.universalShortcutConfigured = true
        state.isleWorld.orders = ["sakura_cabin"]
        save()
    }

    public func clearIslandBuildings() {
        state.isleWorld.buildings.removeAll()
        save()
    }

    // MARK: - Onboarding & SideStore 7-Day Signature Tracker

    public func completeOnboarding() {
        state.hasCompletedOnboarding = true
        save()
    }

    public func markResignedNow(now: Date = Date()) {
        state.lastSignedAt = now
        save()
    }

    public func signatureExpirationInfo(bundle: Bundle = .main) -> ProvisioningProfileInfo {
        ProvisioningProfileReader.resolveSignatureExpiration(
            fallbackLastSignedAt: state.lastSignedAt,
            bundle: bundle
        )
    }

    public func daysUntilSignatureExpiry(now: Date = Date(), bundle: Bundle = .main) -> Int {
        let info = signatureExpirationInfo(bundle: bundle)
        return ProvisioningProfileReader.daysRemaining(until: info.expirationDate, now: now)
    }

    public enum StateBackupError: LocalizedError, Equatable, Sendable {
        case unreadableActiveStore
        case invalidBackupFormat
        case rulesProtected
        case settingsLocked

        public var errorDescription: String? {
            switch self {
            case .unreadableActiveStore:
                return "目前的紀錄檔暫時無法讀取，已暫停還原以避免覆蓋原有資料。"
            case .invalidBackupFormat:
                return "這份備份檔格式不正確或已損毀，未更動你目前的島嶼資料。"
            case .rulesProtected:
                return "現在正在封鎖中（或今天的放鬆額度已用完），還原會換掉目前的規則。等開放時段再還原，你的資料沒有更動。"
            case .settingsLocked:
                return "設定已用 PIN 鎖住。請先到「防線」輸入 PIN 解鎖，再回來還原。"
            }
        }
    }

    public func exportBackupData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(state)
    }

    public func importBackupData(_ data: Data, now: Date = Date()) throws {
        if writeBlock == .unreadable {
            throw StateBackupError.unreadableActiveStore
        }
        // 還原會整份換掉規則，等於一次改鬆所有設定，所以守同樣的門檻
        if requiresPasscodeForSettings { throw StateBackupError.settingsLocked }
        if isLooseningBlocked(at: now) { throw StateBackupError.rulesProtected }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard var decoded = try? decoder.decode(PhonebiaState.self, from: data) else {
            throw StateBackupError.invalidBackupFormat
        }
        if decoded.schemaVersion < 3 {
            decoded.schemaVersion = 3
        }
        // 今天已用掉的次數與額度要留著，否則還原舊備份就能重新補滿。紀錄由新到舊排，所以插在最前面
        let calendar = Calendar.current
        let knownLogs = Set(decoded.emergencyLogs.map(\.id))
        let todaysLogs = state.emergencyLogs.filter {
            calendar.isDate($0.timestamp, inSameDayAs: now) && !knownLogs.contains($0.id)
        }
        decoded.emergencyLogs.insert(contentsOf: todaysLogs, at: 0)
        let knownGrants = Set(decoded.purposeGrants.map(\.id))
        let todaysGrants = state.purposeGrants.filter {
            calendar.isDate($0.grantedAt, inSameDayAs: now) && !knownGrants.contains($0.id)
        }
        decoded.purposeGrants.insert(contentsOf: todaysGrants, at: 0)
        state = decoded
        settledDayKey = nil
        pruneExpiredSessions(saveIfChanged: false)
        save()
    }

    public func clearAnalyticsHistory() {
        // 紀錄清掉就算不出今天的表現了，先把已經賺到的禮盒發掉
        _ = deliverBoxes(for: Date(), now: Date())
        state.breachHistory.removeAll()
        // 今天的次數與額度要留著，否則「清除紀錄」就成了重置限制的後門
        state.emergencyLogs.removeAll { !Calendar.current.isDateInToday($0.timestamp) }
        state.purposeGrants.removeAll { !Calendar.current.isDateInToday($0.grantedAt) }
        state.usageRecords.removeAll()
        state.activeTrackedSession = nil
        state.completedFocusReels.removeAll()
        save()
    }
}

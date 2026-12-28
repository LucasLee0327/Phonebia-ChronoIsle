import XCTest
@testable import ChronoIsle

/// 每個測試都對應一個修過的 bug。
@MainActor
final class ReliabilityRegressionTests: XCTestCase {
    private let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        utc.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func withStore(_ body: (PhonebiaStore) throws -> Void) rethrows {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_reliability_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try body(PhonebiaStore(fileURL: url))
    }

    // MARK: - 專注進度

    func testAbandonedSessionsDoNotCountTowardUnlocks() {
        let now = date(2026, 9, 16)
        var state = PhonebiaState.seededDefault()
        state.completedFocusReels = [true, false].map {
            CompletedFocusReel(
                title: "t", startedAt: now.addingTimeInterval(-1800), endedAt: now,
                durationMinutes: 30, completedNormally: $0
            )
        }
        let progress = RuleEngine.completedFocusProgress(in: state, at: now, calendar: utc)
        XCTAssertEqual(progress.totalSessions, 1)
        XCTAssertEqual(progress.todaySessions, 1)
        XCTAssertEqual(progress.totalMinutes, 30)
    }

    func testWeekOfYearDoesNotResetInLateDecember() {
        XCTAssertEqual(LifeWeeksCalculator.currentWeekOfYear(now: date(2026, 1, 1), calendar: utc), 1)
        XCTAssertEqual(LifeWeeksCalculator.currentWeekOfYear(now: date(2026, 12, 31), calendar: utc), 52)
    }

    func testCountdownShowsHours() {
        XCTAssertEqual(IsleTimeFormat.countdown(-5), "00:00")
        XCTAssertEqual(IsleTimeFormat.countdown(3599), "59:59")
        XCTAssertEqual(IsleTimeFormat.countdown(43_200), "12:00:00")
    }

    func testNightlyReminderRollsToTomorrowOnceMissed() {
        XCTAssertEqual(NotificationService.nextNightlyReminderDate(after: date(2026, 9, 16, 20), calendar: utc), date(2026, 9, 16, 21, 30))
        XCTAssertEqual(NotificationService.nextNightlyReminderDate(after: date(2026, 9, 16, 22), calendar: utc), date(2026, 9, 17, 21, 30))
    }

    // MARK: - 鎖定不能被繞過

    func testLockedScheduleRejectsWeakeningButAcceptsTightening() {
        withStore { store in
            let now = date(2026, 9, 16)
            let rule = ScheduleRule(title: "夜間", startMinute: 1380, endMinute: 420, lockInUntil: now.addingTimeInterval(86_400))
            store.addSchedule(rule)

            var weaker = rule
            weaker.endMinute = 360
            XCTAssertFalse(store.updateSchedule(weaker, now: now))
            weaker = rule
            weaker.isEnabled = false
            XCTAssertFalse(store.updateSchedule(weaker, now: now))
            weaker = rule
            weaker.lockInUntil = nil
            XCTAssertFalse(store.updateSchedule(weaker, now: now))
            XCTAssertEqual(store.state.schedules.first { $0.id == rule.id }, rule)

            var stricter = rule
            stricter.startMinute = 1320
            XCTAssertTrue(store.updateSchedule(stricter, now: now))
        }
    }

    func testShorterQuickLockCannotReplaceLongerOne() {
        withStore { store in
            let now = Date()
            store.clearQuickLock()
            store.activateQuickLock(durationMinutes: 120, now: now)
            store.activateQuickLock(durationMinutes: 5, now: now)
            XCTAssertEqual(store.state.quickLock?.endsAt, now.addingTimeInterval(7200))
        }
    }

    func testStoppingBuildRestoresPriorQuickLock() {
        withStore { store in
            let now = Date()
            store.clearQuickLock()
            store.activateQuickLock(durationMinutes: 30, now: now)
            store.startBuildSession(title: "", durationMinutes: 60, now: now)
            XCTAssertEqual(store.state.quickLock?.endsAt, now.addingTimeInterval(3600))
            store.stopBuildSessionEarly(now: now.addingTimeInterval(120))
            XCTAssertEqual(store.state.quickLock?.endsAt, now.addingTimeInterval(1800))
        }
    }

    func testBlankCommitmentPhraseFallsBackToDefault() {
        withStore { store in
            var config = EmergencyConfig(frictionMode: .typePhrase)
            config.commitmentPhrase = "   "
            store.updateEmergencyConfig(config)
            XCTAssertEqual(store.state.emergencyConfig.commitmentPhrase, EmergencyConfig().commitmentPhrase)
        }
    }

    func testFocusSessionDecodesStateSavedBeforePriorQuickLockExisted() throws {
        let session = FocusTimerSession(title: "t", startedAt: Date(), targetEndAt: Date(), durationMinutes: 25)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(session)) as? [String: Any])
        json.removeValue(forKey: "priorQuickLock")
        let decoded = try JSONDecoder().decode(FocusTimerSession.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(decoded.priorQuickLock)
        XCTAssertEqual(decoded.title, "t")
    }

    // MARK: - Safari 與導流

    func testWebsiteTargetKeepsOneIdentityPerDomain() {
        XCTAssertEqual(MonitoredApp.website(domain: "x.com").id, MonitoredApp.website(domain: "x.com").id)
        XCTAssertNotEqual(MonitoredApp.website(domain: "x.com").id, MonitoredApp.website(domain: "threads.net").id)
        withStore { store in
            let before = store.state.monitoredApps.count
            let a = store.websiteTarget(forDomain: "https://www.X.com/home", register: true)
            let b = store.websiteTarget(forDomain: "x.com", register: true)
            XCTAssertEqual(a.id, b.id)
            XCTAssertEqual(store.state.monitoredApps.count, before + 1)
        }
    }

    func testSafariSyncURLRoundTripsReturnDomain() throws {
        let url = try XCTUnwrap(SafariSyncBuilder.makeSyncURL(from: .seededDefault(), returnToDomain: "x.com"))
        XCTAssertEqual(SafariSyncBuilder.decodeSyncPayload(from: url)?.returnTo, "x.com")
    }

    func testFailedRedirectWithdrawsPendingReward() {
        withStore { store in
            store.setPendingRedirectClaim(RedirectPendingClaim(targetName: "Anki", urlScheme: "anki://", leftAt: Date(), fromL3Breach: false))
            LearningRedirectService.shared.handleRedirectOpenFailure(
                target: LearningRedirectTarget(name: "Anki", urlScheme: "anki://"), eventID: nil, store: store
            )
            XCTAssertNil(store.state.pendingRedirectClaim)
            XCTAssertNotNil(store.statusBannerMessage)
        }
    }

    // MARK: - 閃卡匯入

    func testEscapedEntitiesDecodeOnlyOnce() {
        XCTAssertEqual(FlashcardImporter.stripHTMLAndSoundTags("&amp;lt;b&amp;gt;"), "&lt;b&gt;")
        XCTAssertEqual(FlashcardImporter.stripHTMLAndSoundTags("A &amp; B"), "A & B")
    }

    func testUTF16TextWithBOMIsNotReadAsBig5() throws {
        var data = Data([0xFF, 0xFE])
        for unit in "正面\t背面".utf16 { data.append(UInt8(unit & 0xFF)); data.append(UInt8(unit >> 8)) }
        XCTAssertEqual(FlashcardImporter.decodeTextWithTraditionalChineseFallback(data), "正面\t背面")
    }
}

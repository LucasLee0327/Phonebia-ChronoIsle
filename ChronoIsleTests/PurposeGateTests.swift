import XCTest
@testable import ChronoIsle

@MainActor
final class PurposeGateTests: XCTestCase {
    private let calendar = Calendar.current

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 9, day: 16, hour: hour, minute: minute))!
    }

    /// 23:30–07:00 封鎖；Instagram 容易分心、LINE 是必要工具。
    private func withStore(_ body: (PhonebiaStore, _ instagram: MonitoredApp, _ line: MonitoredApp) throws -> Void) rethrows {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("purpose_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = PhonebiaStore(fileURL: url)
        store.addMonitoredApp(MonitoredApp(name: "LINE", urlScheme: "line://"))
        try body(store, store.findApp(named: "Instagram")!, store.findApp(named: "LINE")!)
    }

    // MARK: - 開放時段

    func testOpenHoursAskOnlyDistractingApps() {
        withStore { store, instagram, line in
            XCTAssertTrue(PurposeGate.resolve(app: instagram, in: store.state, at: at(15)).shouldIntercept)
            XCTAssertFalse(PurposeGate.resolve(app: line, in: store.state, at: at(15)).shouldIntercept)
            store.updateOpenHours(OpenHoursConfig(asksPurpose: false), now: at(15))
            XCTAssertFalse(PurposeGate.resolve(app: instagram, in: store.state, at: at(15)).shouldIntercept)
        }
    }

    func testGrantOpensAppThenAsksAgainAndIsNotAnEmergency() {
        withStore { store, instagram, _ in
            XCTAssertNotNil(store.grantPurpose(.reply, for: instagram, now: at(15)))
            XCTAssertFalse(PurposeGate.resolve(app: instagram, in: store.state, at: at(15, 4)).shouldIntercept)
            XCTAssertTrue(PurposeGate.resolve(app: instagram, in: store.state, at: at(15, 6)).needsPurpose)
            XCTAssertTrue(store.state.emergencyLogs.isEmpty)
        }
    }

    func testLeisureBudgetRunsOutAndResetsNextDay() {
        withStore { store, instagram, _ in
            for i in 0..<3 {
                XCTAssertNotNil(store.grantPurpose(.leisure, for: instagram, now: at(10 + i)))
            }
            XCTAssertEqual(PurposeGate.remainingLeisureMinutes(in: store.state, at: at(14)), 0)
            XCTAssertNil(store.grantPurpose(.leisure, for: instagram, now: at(14)))
            XCTAssertNotNil(store.grantPurpose(.reply, for: instagram, now: at(14)), "放鬆額度用完，正事還是能用")
            let tomorrow = at(14).addingTimeInterval(86_400)
            XCTAssertEqual(PurposeGate.minutes(for: .leisure, in: store.state, at: tomorrow), 15)
        }
    }

    func testReopeningOftenWaitsLongerAndDecliningDoesNot() {
        withStore { store, instagram, _ in
            XCTAssertEqual(PurposeGate.waitSeconds(for: .reply, in: store.state, at: at(15)), 3)
            store.recordPurposeDeclined(for: instagram, now: at(15))
            XCTAssertEqual(PurposeGate.waitSeconds(for: .reply, in: store.state, at: at(15, 1)), 3)
            for i in 0..<10 { store.grantPurpose(.reply, for: instagram, now: at(15, 2 + i)) }
            XCTAssertEqual(PurposeGate.waitSeconds(for: .reply, in: store.state, at: at(15, 20)), 30)
            XCTAssertEqual(PurposeGate.waitSeconds(for: .reply, in: store.state, at: at(17)), 3)
        }
    }

    func testGrantCannotCrossIntoRestrictedHoursOrStartInside() {
        withStore { store, instagram, _ in
            let pass = store.grantPurpose(.leisure, for: instagram, now: at(23, 20))
            XCTAssertEqual(pass?.expiresAt, at(23, 30))
            XCTAssertNil(store.grantPurpose(.reply, for: instagram, now: at(23, 45)))
        }
    }

    func testStartingFocusCancelsLeftoverTime() {
        withStore { store, instagram, _ in
            let now = Date()
            _ = store.issueInstantShortPass(for: instagram, now: now)
            _ = store.startBuildSession(title: "讀書", durationMinutes: 25, now: now)
            XCTAssertTrue(RuleEngine.evaluate(appID: instagram.id, in: store.state, at: now).isBlocked)
        }
    }

    // MARK: - 捷徑沒傳 App 名稱

    func testNamelessShortcutStillBlocksButRespectsPass() {
        withStore { store, _, line in
            XCTAssertFalse(PurposeGate.resolve(app: nil, in: store.state, at: at(15)).shouldIntercept)
            XCTAssertTrue(PurposeGate.resolve(app: nil, in: store.state, at: at(23, 45)).decision.isBlocked)
            _ = store.issueInstantShortPass(for: line, now: at(23, 45))
            XCTAssertFalse(PurposeGate.resolve(app: nil, in: store.state, at: at(23, 46)).shouldIntercept)
        }
    }

    // MARK: - 快速通行

    func testQuickPassHasDailyLimitAndDoesNotEatNormalQuota() {
        withStore { store, instagram, _ in
            for i in 0..<3 {
                XCTAssertEqual(PurposeGate.quickPassStatus(for: instagram, in: store.state, at: at(12, i)), .available(remaining: 3 - i))
                _ = store.issueInstantShortPass(for: instagram, now: at(12, i))
            }
            XCTAssertEqual(PurposeGate.quickPassStatus(for: instagram, in: store.state, at: at(12, 9)), .usedUp)
            XCTAssertFalse(RuleEngine.isOverDailyQuota(in: store.state, at: at(12, 9)))
        }
    }

    func testQuickPassClosedRightAfterBreachExceptEssentialApps() {
        withStore { store, instagram, line in
            _ = store.recordBreachStart(app: instagram, ruleTitle: "深夜", at: at(23, 40))
            _ = store.recordBreachStart(app: line, ruleTitle: "深夜", at: at(23, 40))
            XCTAssertEqual(PurposeGate.quickPassStatus(for: instagram, in: store.state, at: at(23, 42)), .justBreached)
            XCTAssertEqual(PurposeGate.quickPassStatus(for: instagram, in: store.state, at: at(23, 46)), .available(remaining: 3))
            XCTAssertEqual(PurposeGate.quickPassStatus(for: line, in: store.state, at: at(23, 42)), .available(remaining: 3))
        }
    }

    // MARK: - 封鎖中不能改鬆

    func testRulesCannotBeLoosenedWhileBlocked() {
        withStore { store, instagram, _ in
            let night = at(23, 45), day = at(15)
            let schedule = store.state.schedules[0]
            _ = store.issueInstantShortPass(for: instagram, now: night)

            XCTAssertFalse(store.toggleAppEnabled(id: instagram.id, now: night), "有通行證也不能趁機關掉")
            XCTAssertFalse(store.deleteMonitoredApp(id: instagram.id, now: night))
            XCTAssertFalse(store.toggleSchedule(id: schedule.id, now: night))
            XCTAssertFalse(store.deleteSchedule(id: schedule.id, now: night))
            XCTAssertFalse(store.setProtectRulesWhileBlocked(false, now: night))
            XCTAssertFalse(store.applyStrength(.gentle, now: night))
            var looser = store.state.emergencyConfig
            looser.cooldownSeconds = 5
            XCTAssertFalse(store.updateEmergencyConfig(looser, now: night))
            XCTAssertNotNil(store.guardNotice)
            XCTAssertTrue(store.applyStrength(.strict, now: night), "改嚴隨時可以")

            XCTAssertTrue(store.applyStrength(.gentle, now: day))
            XCTAssertTrue(store.toggleSchedule(id: schedule.id, now: day))
            XCTAssertTrue(store.deleteMonitoredApp(id: instagram.id, now: day))
        }
    }

    func testQuickLockCanOnlyBeUndoneInTheFirstMinute() {
        withStore { store, _, _ in
            store.activateQuickLock(durationMinutes: 60, now: at(15))
            XCTAssertFalse(store.clearQuickLock(now: at(15, 2)))
            XCTAssertNotNil(store.state.quickLock)
            XCTAssertTrue(store.clearQuickLock(now: at(15).addingTimeInterval(30)))
        }
    }

    func testLeisureLimitCannotBeRaisedAfterItRunsOut() {
        withStore { store, instagram, _ in
            for i in 0..<3 { store.grantPurpose(.leisure, for: instagram, now: at(10 + i)) }
            XCTAssertFalse(store.updateOpenHours(OpenHoursConfig(dailyLeisureMinutes: 120), now: at(14)))
            XCTAssertTrue(store.updateOpenHours(OpenHoursConfig(dailyLeisureMinutes: 120), now: at(14).addingTimeInterval(86_400)))
        }
    }

    func testClearingHistoryKeepsTodaysLimits() {
        withStore { store, instagram, _ in
            let now = Date()
            _ = store.issueInstantShortPass(for: instagram, now: now)
            _ = store.issueInstantShortPass(for: instagram, now: now.addingTimeInterval(-3 * 86_400))
            store.clearAnalyticsHistory()
            XCTAssertEqual(store.state.emergencyLogs.count, 1)
        }
    }

    // MARK: - 警報

    func testBuildingSurvivesIfUserLeavesDuringCountdown() throws {
        let store = PhonebiaStore.shared
        let coordinator = AlarmCoordinator.shared
        store.clearIslandBuildings()
        defer { store.clearIslandBuildings() }
        XCTAssertNotNil(store.unboxGift(id: store.spawnBonusGiftBox().id))

        let app = MonitoredApp(name: "Instagram")
        for _ in 0..<3 { coordinator.triggerBreach(app: app, ruleTitle: "深夜") }
        let breach = try XCTUnwrap(coordinator.activeBreach)
        XCTAssertGreaterThanOrEqual(breach.escalationLevel, 3)
        XCTAssertNil(breach.ruinedBuildingName)
        coordinator.handleSceneDidEnterBackground()
        XCTAssertNil(coordinator.activeBreach)
        XCTAssertTrue(store.state.isleWorld.ruinedBuildings.isEmpty)
    }

    func testPuttingPhoneDownSilencesFirstAndSettlesOnLeaving() {
        let coordinator = AlarmCoordinator.shared
        let session = ActiveBreachSession(
            id: UUID(), eventID: nil, app: MonitoredApp(name: "Instagram"), ruleTitle: "r",
            warningHeadline: "", warningBadge: "", startedAt: Date(), isTestPreview: false, graceWindowSeconds: 2
        )
        coordinator.activeBreach = session
        coordinator.beginPuttingPhoneDown()
        XCTAssertNotNil(coordinator.activeBreach, "只是靜音，還沒離開不算過關")
        coordinator.handleSceneDidEnterBackground()
        XCTAssertNil(coordinator.activeBreach)
        XCTAssertFalse(coordinator.isPuttingPhoneDown)
    }

    // MARK: - 設定與相容

    func testStrengthPresetsRoundTripAndNewUsersStartStandard() {
        var state = PhonebiaState.seededDefault()
        XCTAssertEqual(DefenseStrength.current(in: state), .standard)
        XCTAssertFalse(state.alarmSettings.bypassSilentSwitch)
        for strength in DefenseStrength.allCases {
            strength.apply(to: &state)
            XCTAssertEqual(DefenseStrength.current(in: state), strength)
        }
        state.emergencyConfig.cooldownSeconds = 17
        XCTAssertNil(DefenseStrength.current(in: state))
    }

    func testOldStateFileDecodesWithSafeDefaults() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(PhonebiaState.seededDefault())) as? [String: Any])
        for key in ["openHours", "purposeGrants", "protectRulesWhileBlocked", "hasReceivedStarterGift"] { json[key] = nil }
        json["monitoredApps"] = [
            ["id": UUID().uuidString, "name": "LINE"], ["id": UUID().uuidString, "name": "Threads"]
        ]
        json["emergencyConfig"] = ["cooldownSeconds": 60]
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let state = try decoder.decode(PhonebiaState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(state.monitoredApps.map(\.role), [.essential, .distracting])
        XCTAssertEqual(state.openHours, OpenHoursConfig())
        XCTAssertEqual(state.emergencyConfig.dailyInstantPassLimit, 3)
        XCTAssertEqual(state.emergencyConfig.cooldownSeconds, 60)
        XCTAssertTrue(state.protectRulesWhileBlocked)
        XCTAssertTrue(state.hasReceivedStarterGift, "老使用者不補發新手禮")
    }

    func testStarterGiftIsGivenOnce() {
        withStore { store, _, _ in
            XCTAssertTrue(store.grantStarterGiftIfNeeded())
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 1)
            XCTAssertFalse(store.grantStarterGiftIfNeeded())
        }
    }
}

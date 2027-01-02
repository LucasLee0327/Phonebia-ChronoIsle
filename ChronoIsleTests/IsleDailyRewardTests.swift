import XCTest
@testable import ChronoIsle

/// 每日結算、加蓋與「不抽到重複」。
@MainActor
final class IsleDailyRewardTests: XCTestCase {
    /// 固定在某一天；用目前時區，才和 store 內部的歸日方式一致。
    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 16) -> Date {
        Calendar.current.date(from: DateComponents(year: 2040, month: 3, day: day, hour: hour, minute: minute))!
    }

    private func session(_ minutes: Int, _ start: Date, finished: Bool = true) -> CompletedFocusSession {
        CompletedFocusSession(
            title: "t", startedAt: start, endedAt: start.addingTimeInterval(Double(minutes * 60)),
            durationMinutes: minutes, completedNormally: finished
        )
    }

    private func breach(_ outcome: BreachOutcome, _ date: Date) -> BreachEvent {
        BreachEvent(appID: UUID(), appName: "IG", triggeredAt: date, ruleTitle: "r", outcome: outcome)
    }

    private func blankState() -> PhonebiaState {
        var state = PhonebiaState.seededDefault()
        state.isleWorld = IsleWorldState()
        state.completedFocusReels = []
        state.breachHistory = []
        state.purposeGrants = []
        state.emergencyLogs = []
        state.universalShortcutConfigured = true
        // 連勝從註冊那天算起；設成測試當天，才不會觸發連勝彩蛋
        for index in state.monitoredApps.indices { state.monitoredApps[index].createdAt = at(0) }
        return state
    }

    /// 測試日期在未來，建立 store 時的整理不會動到它們。
    private func withStore(_ state: PhonebiaState, _ body: (PhonebiaStore, URL) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_daily_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try encoder.encode(state).write(to: url)
        try body(PhonebiaStore(fileURL: url), url)
    }

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    // MARK: - 計分

    func testScoreTurnsIntoBoxes() {
        func boxes(_ minutes: Int, _ repels: Int = 0, _ clean: Bool = false) -> Int {
            IsleDayReport(focusMinutes: minutes, repelledCount: repels, isClean: clean).boxes
        }
        XCTAssertEqual(boxes(0, 9, true), 0, "沒專注就沒有禮盒")
        XCTAssertEqual(boxes(14, 9), 0)
        XCTAssertEqual(boxes(15), 1)
        XCTAssertEqual(boxes(59), 1)
        XCTAssertEqual(boxes(45, 3), 2)
        XCTAssertEqual(boxes(45, 2), 1)
        XCTAssertEqual(boxes(100, 0, true), 3)
        XCTAssertEqual(boxes(600, 50, true), 3, "每天有上限")
        XCTAssertEqual(IsleDayReport(focusMinutes: 50).minutesToNextBox, 10)
        XCTAssertEqual(IsleDayReport(focusMinutes: 0, isClean: true).minutesToNextBox, 15)
        XCTAssertNil(IsleDayReport(focusMinutes: 200).minutesToNextBox)
        XCTAssertLessThan(
            IsleDayReport(focusMinutes: 15, repelledCount: 99).score, IsleDayReport(focusMinutes: 15, isClean: true).score,
            "故意去打開再被擋下，不能比不打開划算"
        )
    }

    func testReportCountsOnlyThatDaysFinishedSessions() {
        var state = blankState()
        state.completedFocusReels = [
            session(30, at(23, 50)), session(40, at(10)), session(50, at(12), finished: false), session(60, at(10, day: 15)),
        ]
        XCTAssertEqual(IsleDayReport(in: state, on: at(20)), IsleDayReport(focusMinutes: 70, isClean: true))

        state.breachHistory = [breach(.dismissed, at(9)), breach(.escalatedToEmergency, at(9)), breach(.dismissed, at(9, day: 15))]
        XCTAssertEqual(IsleDayReport(in: state, on: at(20)), IsleDayReport(focusMinutes: 70, repelledCount: 1))

        state.breachHistory = [breach(.bypassedForCall, at(9))]
        XCTAssertTrue(IsleDayReport(in: state, on: at(20)).isClean, "通話放行不算打開")
        state.purposeGrants = [PurposeGrant(appID: UUID(), appName: "IG", purpose: .leisure, minutes: 15, grantedAt: at(9))]
        XCTAssertFalse(IsleDayReport(in: state, on: at(20)).isClean)

        state = blankState()
        state.universalShortcutConfigured = false
        for index in state.monitoredApps.indices {
            state.monitoredApps[index].shortcutConfigured = false
            state.monitoredApps[index].lastInterceptedAt = nil
        }
        XCTAssertFalse(IsleDayReport(in: state, on: at(20)).isClean, "沒設定攔截就無從得知")
    }

    // MARK: - 結算

    func testFinishingSessionsNoLongerDropsABoxEach() throws {
        try withStore(blankState()) { store, _ in
            for hour in [9, 10, 11, 13] {
                store.startBuildSession(title: "", durationMinutes: 25, now: at(hour))
                store.pruneExpiredSessions(now: at(hour, 30))
            }
            XCTAssertTrue(store.state.isleWorld.unopenedGifts.isEmpty, "白天只累積")
            XCTAssertEqual(store.pendingBoxes(at: at(14)), 3)
            XCTAssertFalse(store.canHarvest(at: at(20, 59)))
            XCTAssertEqual(store.harvestToday(now: at(20, 59)), 0)
            XCTAssertEqual(store.harvestToday(now: at(21)), 3)
            XCTAssertEqual(store.harvestToday(now: at(22)), 0, "不能重複領")
            store.pruneExpiredSessions(now: at(8, day: 17))
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 3, "領過的隔天不再送")
        }
    }

    func testUnclaimedBoxesArriveNextDayAndSurviveReopening() throws {
        var state = blankState()
        state.completedFocusReels = [session(70, at(10))]
        try withStore(state) { store, url in
            store.pruneExpiredSessions(now: at(23))
            XCTAssertTrue(store.state.isleWorld.unopenedGifts.isEmpty)
            store.pruneExpiredSessions(now: at(7, day: 18))
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 2)

            let reopened = PhonebiaStore(fileURL: url)
            reopened.pruneExpiredSessions(now: at(7, day: 19))
            XCTAssertEqual(reopened.state.isleWorld.unopenedGifts.map(\.id), store.state.isleWorld.unopenedGifts.map(\.id))
        }
    }

    func testWorkAfterHarvestAndPastMidnightTopsUp() throws {
        var state = blankState()
        state.completedFocusReels = [session(20, at(10))]
        state.universalShortcutConfigured = false
        state.breachHistory = [breach(.escalatedToEmergency, at(9))]
        try withStore(state) { store, _ in
            XCTAssertEqual(store.harvestToday(now: at(21)), 1)
            store.startBuildSession(title: "", durationMinutes: 45, now: at(23, 40))
            store.pruneExpiredSessions(now: at(0, 1, day: 17))
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 1)
            store.pruneExpiredSessions(now: at(0, 30, day: 17))
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 2, "跨夜的一場補到開工那天")
            XCTAssertEqual(store.pendingBoxes(at: at(0, 30, day: 17)), 0)
        }
    }

    /// 從磁碟重新讀取時補發的禮盒，下一次整理一定要存檔，否則每次打開都會重抽。
    func testBoxesDeliveredWhileReloadingAreSaved() throws {
        var state = blankState()
        let yesterday = Calendar.current.startOfDay(for: Date()).addingTimeInterval(-43_200)
        try withStore(state) { store, url in
            state.completedFocusReels = [session(70, yesterday)]
            try encoder.encode(state).write(to: url)
            store.reloadFromDisk()
            let ids = store.state.isleWorld.unopenedGifts.map(\.id)
            XCTAssertEqual(ids.count, 2)
            store.pruneExpiredSessions()
            store.reloadFromDisk()
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.map(\.id), ids)
        }
    }

    /// 舊版每場都已經發過禮盒，更新後不能再發一次；更新時進行中的那一場要算。
    func testUpgradeDoesNotRewardOldSessionsTwice() throws {
        let now = Date(), start = now.addingTimeInterval(-600)
        var state = blankState()
        state.completedFocusReels = [session(90, now.addingTimeInterval(-90_000)), session(90, now.addingTimeInterval(-7_000))]
        state.activeFocusSession = FocusTimerSession(
            title: "t", startedAt: start, targetEndAt: start.addingTimeInterval(1_500), durationMinutes: 25
        )
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(state)) as? [String: Any])
        var world = try XCTUnwrap(json["isleWorld"] as? [String: Any])
        for key in ["dailyGrants", "rewardStart", "pendingEggs", "orders"] { world[key] = nil }
        world["buildings"] = [["buildingKey": "harbor_lighthouse", "gridX": 0, "gridY": 0, "isGiftBox": true]]
        json["isleWorld"] = world
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("isle_daily_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONSerialization.data(withJSONObject: json).write(to: url)

        let store = PhonebiaStore(fileURL: url)
        XCTAssertEqual(store.state.isleWorld.buildings.map(\.buildingKey), ["harbor_lighthouse"])
        XCTAssertFalse(store.state.isleWorld.buildings[0].isOrdered)
        store.pruneExpiredSessions(now: start.addingTimeInterval(1_501))
        XCTAssertEqual(store.state.completedFocusReels.count, 3)
        XCTAssertEqual(IsleDayReport(in: store.state, on: start).focusMinutes, 25)
    }

    func testClearingHistoryPaysOutFirst() throws {
        var state = blankState()
        state.completedFocusReels = [session(70, Calendar.current.startOfDay(for: Date()).addingTimeInterval(1))]
        try withStore(state) { store, _ in
            store.clearAnalyticsHistory()
            XCTAssertEqual(store.state.isleWorld.unopenedGifts.count, 2)
        }
    }

    // MARK: - 彩蛋

    func testEarnedEggsQueueUpOnePerDay() throws {
        try withStore(blankState()) { store, _ in
            store.startBuildSession(title: "", durationMinutes: 90, now: at(13))
            store.pruneExpiredSessions(now: at(14, 31))
            XCTAssertEqual(store.state.isleWorld.pendingEggs, ["night_express_tram", "emerald_greenhouse"])
            store.startBuildSession(title: "", durationMinutes: 90, now: at(15))
            store.pruneExpiredSessions(now: at(16, 31))
            XCTAssertEqual(Set(store.state.isleWorld.pendingEggs).count, store.state.isleWorld.pendingEggs.count, "同一個彩蛋不重複排")

            let waiting = store.state.isleWorld.pendingEggs.count
            XCTAssertEqual(store.harvestToday(now: at(21)), 3)
            XCTAssertEqual(store.state.isleWorld.pendingEggs.count, waiting - 1, "一天最多送一個，其餘留著")
            XCTAssertTrue(store.state.isleWorld.unopenedGifts.contains { $0.buildingKey == "night_express_tram" })
        }
    }

    // MARK: - 重複與加蓋

    private func draw(_ world: IsleWorldState, roll: Int) -> IsleBuildingDefinition {
        IsleDropEngine.randomDefinition(world: world, focusMinutes: 25, streakDays: 0, randomRoll: roll, wishGranted: false)
    }

    func testRandomDrawNeverRepeatsWhileSomethingIsMissing() {
        let pool = IsleBuildingCatalog.allEntries.filter { !$0.isConditionalEasterEgg || $0.canDropRandomly }
        for missing in [BuildingRarity.ed1Common, .ed4Wonder] {
            let last = pool.first { $0.rarity == missing }!
            var world = IsleWorldState()
            world.discoveredKeys = Set(pool.map(\.key)).subtracting([last.key])
            for roll in [1, 15, 40, 100] { XCTAssertEqual(draw(world, roll: roll).key, last.key) }
        }
        var world = IsleWorldState()
        world.discoveredKeys = Set(pool.map(\.key))
        XCTAssertEqual(draw(world, roll: 100).rarity, .ed1Common, "全部收齊後照機率抽")
    }

    func testOrderedCopiesUseABoxAndLeavePityAlone() throws {
        var state = blankState()
        state.isleWorld.discoveredKeys = ["cloud_castle"]
        state.isleWorld.pityCounter = 5
        state.completedFocusReels = [session(70, at(10))]
        try withStore(state) { store, url in
            XCTAssertFalse(store.orderBuilding("star_rocket"), "沒收集過的不能加蓋")
            for _ in 0..<3 { XCTAssertTrue(store.orderBuilding("cloud_castle")) }
            XCTAssertFalse(store.orderBuilding("cloud_castle"), "最多排三棟")
            XCTAssertTrue(store.cancelBuildingOrder("cloud_castle"))
            XCTAssertTrue(store.cancelBuildingOrder("cloud_castle"))
            XCTAssertEqual(PhonebiaStore(fileURL: url).state.isleWorld.orders, ["cloud_castle"])

            XCTAssertEqual(store.harvestToday(now: at(21)), 2, "加蓋用掉名額，不會多給")
            XCTAssertTrue(store.state.isleWorld.orders.isEmpty)
            let gifts = store.state.isleWorld.unopenedGifts
            XCTAssertEqual(gifts.map(\.isOrdered), [true, false])
            XCTAssertNotEqual(gifts[1].buildingKey, "cloud_castle")
            XCTAssertEqual(IsleDropEngine.effectivePityCounter(in: store.state.isleWorld), gifts[1].definition.rarity == .ed4Wonder ? 0 : 6)
            XCTAssertEqual(store.unboxForReveal(id: gifts[0].id)?.isNewDiscovery, false)
            XCTAssertEqual(store.state.isleWorld.pityCounter, 5)
        }
    }
}

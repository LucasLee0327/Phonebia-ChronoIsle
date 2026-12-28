import Foundation
import XCTest
@testable import ChronoIsle

@MainActor
final class BackupAndResignTests: XCTestCase {
    /// 固定在預設封鎖時段（23:30–07:00）以外，測試結果才不會隨執行時間改變。
    private var noon: Date { Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())! }

    func testExportAndImportBackupRoundTrip() throws {
        let sourceURL = try makeTempStateURL()
        let sourceStore = PhonebiaStore(fileURL: sourceURL)
        sourceStore.addMonitoredApp(MonitoredApp(name: "BackupSentinel", urlScheme: "sentinel://"))
        sourceStore.updateUserBirthYear(2007)

        let backupData = try sourceStore.exportBackupData()

        let destURL = try makeTempStateURL()
        let destStore = PhonebiaStore(fileURL: destURL)
        XCTAssertFalse(destStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertNil(destStore.state.mayorProfile.userBirthYear)

        try destStore.importBackupData(backupData, now: noon)

        XCTAssertTrue(destStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertEqual(destStore.state.mayorProfile.userBirthYear, 2007)

        let reloadedStore = PhonebiaStore(fileURL: destURL)
        XCTAssertTrue(reloadedStore.state.monitoredApps.contains { $0.name == "BackupSentinel" })
        XCTAssertEqual(reloadedStore.state.mayorProfile.userBirthYear, 2007)
    }

    func testImportLegacySchemaV1BackupMigratesToV3() throws {
        let destURL = try makeTempStateURL()
        let destStore = PhonebiaStore(fileURL: destURL)
        let legacyJSON = Data("""
        {
          "schemaVersion": 1,
          "monitoredApps": [],
          "schedules": []
        }
        """.utf8)

        try destStore.importBackupData(legacyJSON, now: noon)

        XCTAssertEqual(destStore.state.schemaVersion, 3)
        XCTAssertEqual(destStore.state.isleWorld.rendererStyle, .sky3D)
    }

    func testImportInvalidBackupLeavesExistingStateUntouched() throws {
        let fileURL = try makeTempStateURL()
        let store = PhonebiaStore(fileURL: fileURL)
        store.addMonitoredApp(MonitoredApp(name: "OriginalApp"))
        let originalDiskBytes = try Data(contentsOf: fileURL)

        XCTAssertThrowsError(try store.importBackupData(Data("not json".utf8), now: noon)) { error in
            XCTAssertEqual(error as? PhonebiaStore.StateBackupError, .invalidBackupFormat)
        }

        XCTAssertTrue(store.state.monitoredApps.contains { $0.name == "OriginalApp" })
        XCTAssertEqual(try Data(contentsOf: fileURL), originalDiskBytes)
    }

    // MARK: - 還原不能當成繞過限制的後門

    func testImportIsRefusedWhileBlockedAndLeavesStateUntouched() throws {
        let url = try makeTempStateURL()
        let store = PhonebiaStore(fileURL: url)
        let backup = try store.exportBackupData()
        store.addMonitoredApp(MonitoredApp(name: "AddedLater"))
        let bytes = try Data(contentsOf: url)
        let night = Calendar.current.date(bySettingHour: 23, minute: 45, second: 0, of: Date())!

        XCTAssertThrowsError(try store.importBackupData(backup, now: night)) { error in
            XCTAssertEqual(error as? PhonebiaStore.StateBackupError, .rulesProtected)
        }
        XCTAssertTrue(store.state.monitoredApps.contains { $0.name == "AddedLater" })
        XCTAssertEqual(try Data(contentsOf: url), bytes)

        XCTAssertNoThrow(try store.importBackupData(backup, now: noon))
        XCTAssertFalse(store.state.monitoredApps.contains { $0.name == "AddedLater" })
    }

    func testImportIsAllowedWhileBlockedWhenProtectionIsOff() throws {
        let store = PhonebiaStore(fileURL: try makeTempStateURL())
        let backup = try store.exportBackupData()
        XCTAssertTrue(store.setProtectRulesWhileBlocked(false, now: noon))
        let night = Calendar.current.date(bySettingHour: 23, minute: 45, second: 0, of: Date())!
        XCTAssertNoThrow(try store.importBackupData(backup, now: night))
    }

    func testImportKeepsTodaysUsageWithoutDuplicating() throws {
        let store = PhonebiaStore(fileURL: try makeTempStateURL())
        let app = try XCTUnwrap(store.findApp(named: "Instagram"))
        XCTAssertNotNil(store.grantPurpose(.reply, for: app, now: noon.addingTimeInterval(-7200)))
        let morning = try store.exportBackupData()
        XCTAssertNotNil(store.grantPurpose(.leisure, for: app, now: noon.addingTimeInterval(-3600)))
        let used = PurposeGate.remainingLeisureMinutes(in: store.state, at: noon)

        try store.importBackupData(morning, now: noon)
        XCTAssertEqual(PurposeGate.remainingLeisureMinutes(in: store.state, at: noon), used, "還原舊備份不能把今天的額度補滿")
        XCTAssertEqual(store.state.purposeGrants.map(\.purpose), [.leisure, .reply], "維持由新到舊")

        try store.importBackupData(try store.exportBackupData(), now: noon)
        XCTAssertEqual(store.state.purposeGrants.count, 2)
    }

    func testImportNeedsUnlockedSettingsWhenPasscodeIsSet() throws {
        let store = PhonebiaStore(fileURL: try makeTempStateURL())
        let backup = try store.exportBackupData()
        store.enableSettingsPasscode("1234")
        store.relockSettings()

        XCTAssertThrowsError(try store.importBackupData(backup, now: noon)) { error in
            XCTAssertEqual(error as? PhonebiaStore.StateBackupError, .settingsLocked)
        }
        XCTAssertTrue(store.state.settingsLockEnabled)

        XCTAssertTrue(store.unlockSettings(with: "1234"))
        XCTAssertNoThrow(try store.importBackupData(backup, now: noon))
    }

    func testResignReminderScheduleProducesThreeStagesAndSkipsPast() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let fullSchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(7 * 24 * 3600),
            now: now
        )
        XCTAssertEqual(fullSchedule.count, 3)
        XCTAssertEqual(fullSchedule.map(\.id), [
            "chronoisle.sidestore.resign.48h",
            "chronoisle.sidestore.resign.24h",
            "chronoisle.sidestore.resign.6h"
        ])
        XCTAssertEqual(fullSchedule.map(\.isTimeSensitive), [false, true, true])

        let nearExpirySchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(12 * 3600),
            now: now
        )
        XCTAssertEqual(nearExpirySchedule.count, 1)
        XCTAssertEqual(nearExpirySchedule.first?.id, "chronoisle.sidestore.resign.6h")
        XCTAssertEqual(nearExpirySchedule.first?.isTimeSensitive, true)

        let expiredSchedule = NotificationService.resignReminderSchedule(
            expirationDate: now.addingTimeInterval(-60),
            now: now
        )
        XCTAssertTrue(expiredSchedule.isEmpty)
    }

    func testAppGroupIdentifierResolverParsesSideloadlyRewrittenGroup() {
        let mockProfile = Data("""
        binary-header-bytes
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0">
        <dict>
            <key>Entitlements</key>
            <dict>
                <key>com.apple.security.application-groups</key>
                <array>
                    <string>group.com.phonebia.isle.TEAM123456</string>
                </array>
            </dict>
        </dict>
        </plist>
        binary-trailer-bytes
        """.utf8)

        let parsed = AppGroupIdentifierResolver.parseAppGroups(fromProvisioningData: mockProfile)
        XCTAssertEqual(parsed, ["group.com.phonebia.isle.TEAM123456"])
    }

    private func makeTempStateURL() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("backup_resign_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: dir)
        }
        return dir.appendingPathComponent("state_v1.json")
    }
}

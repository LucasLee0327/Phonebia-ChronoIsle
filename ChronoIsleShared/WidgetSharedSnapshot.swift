import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct WidgetSharedSnapshot: Codable, Hashable, Sendable {
    public static let appGroupID = "group.com.phonebia.isle"
    public static let subdirectory = "ChronoIsle"
    public static let snapshotFileName = "widget_snapshot.json"
    public static let pendingCommandFileName = "pending_control_command.json"

    public var updatedAt: Date
    public var todayFocusMinutes: Int
    public var todayFocusSessions: Int
    public var todayBlockedCount: Int
    public var todaySoberPercent: Int
    public var enabledAppCount: Int
    public var hasShortcutSetup: Bool
    public var activeBuildTitle: String?
    public var activeBuildStart: Date?
    public var activeBuildEnd: Date?
    public var activePassAppName: String?
    public var activePassEnd: Date?
    public var islandBuildingCount: Int
    public var islandRuinedCount: Int
    public var islandGiftCount: Int
    public var hourlyFocusMinutes: [Int]

    public init(
        updatedAt: Date = Date(),
        todayFocusMinutes: Int = 0,
        todayFocusSessions: Int = 0,
        todayBlockedCount: Int = 0,
        todaySoberPercent: Int = 100,
        enabledAppCount: Int = 0,
        hasShortcutSetup: Bool = false,
        activeBuildTitle: String? = nil,
        activeBuildStart: Date? = nil,
        activeBuildEnd: Date? = nil,
        activePassAppName: String? = nil,
        activePassEnd: Date? = nil,
        islandBuildingCount: Int = 0,
        islandRuinedCount: Int = 0,
        islandGiftCount: Int = 0,
        hourlyFocusMinutes: [Int] = Array(repeating: 0, count: 24)
    ) {
        self.updatedAt = updatedAt
        self.todayFocusMinutes = todayFocusMinutes
        self.todayFocusSessions = todayFocusSessions
        self.todayBlockedCount = todayBlockedCount
        self.todaySoberPercent = todaySoberPercent
        self.enabledAppCount = enabledAppCount
        self.hasShortcutSetup = hasShortcutSetup
        self.activeBuildTitle = activeBuildTitle
        self.activeBuildStart = activeBuildStart
        self.activeBuildEnd = activeBuildEnd
        self.activePassAppName = activePassAppName
        self.activePassEnd = activePassEnd
        self.islandBuildingCount = islandBuildingCount
        self.islandRuinedCount = islandRuinedCount
        self.islandGiftCount = islandGiftCount
        self.hourlyFocusMinutes = hourlyFocusMinutes.count == 24
            ? hourlyFocusMinutes
            : Array(repeating: 0, count: 24)
    }

    public func isBuildActive(at date: Date = Date()) -> Bool {
        guard let end = activeBuildEnd else { return false }
        return end > date
    }

    public static func snapshotURL(fileManager: FileManager = .default) -> URL? {
        guard let group = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return nil
        }
        let dir = group.appendingPathComponent(subdirectory, isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent(snapshotFileName)
    }

    public static func load(fileManager: FileManager = .default) -> WidgetSharedSnapshot {
        guard let url = snapshotURL(fileManager: fileManager),
              fileManager.fileExists(atPath: url.path) else {
            return WidgetSharedSnapshot()
        }
        var data: Data?
        var error: NSError?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: &error) { coordinatedURL in
            data = try? Data(contentsOf: coordinatedURL)
        }
        guard let data,
              let decoded = try? JSONDecoder().decode(WidgetSharedSnapshot.self, from: data) else {
            return WidgetSharedSnapshot()
        }
        return decoded
    }

    public static func save(_ snapshot: WidgetSharedSnapshot, fileManager: FileManager = .default) {
        guard let url = snapshotURL(fileManager: fileManager),
              let data = try? JSONEncoder().encode(snapshot) else {
            return
        }
        var error: NSError?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &error) { coordinatedURL in
            try? data.write(to: coordinatedURL, options: .atomic)
        }
        #if canImport(WidgetKit)
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            WidgetCenter.shared.reloadAllTimelines()
        }
        #endif
    }
}

public struct PendingControlCommand: Codable, Hashable, Sendable {
    public var id: UUID
    public var action: String
    public var durationMinutes: Int
    public var createdAt: Date

    private static let defaultsKey = "chronoisle.pending_control_command.v1"

    public init(
        id: UUID = UUID(),
        action: String = "startBuild",
        durationMinutes: Int = 25,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.action = action
        self.durationMinutes = max(5, min(180, durationMinutes))
        self.createdAt = createdAt
    }

    public static func commandURL(fileManager: FileManager = .default) -> URL? {
        guard let group = fileManager.containerURL(forSecurityApplicationGroupIdentifier: WidgetSharedSnapshot.appGroupID) else {
            return nil
        }
        let dir = group.appendingPathComponent(WidgetSharedSnapshot.subdirectory, isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent(WidgetSharedSnapshot.pendingCommandFileName)
    }

    public static func write(
        _ command: PendingControlCommand,
        fileManager: FileManager = .default,
        defaults: UserDefaults? = UserDefaults(suiteName: WidgetSharedSnapshot.appGroupID)
    ) {
        guard let data = try? JSONEncoder().encode(command) else { return }
        if let url = commandURL(fileManager: fileManager) {
            var error: NSError?
            let coordinator = NSFileCoordinator(filePresenter: nil)
            coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &error) { coordinatedURL in
                try? data.write(to: coordinatedURL, options: .atomic)
            }
        }
        defaults?.set(data, forKey: defaultsKey)
    }

    public static func consumeIfFresh(
        now: Date = Date(),
        maxAgeSeconds: TimeInterval = 120,
        fileManager: FileManager = .default,
        defaults: UserDefaults? = UserDefaults(suiteName: WidgetSharedSnapshot.appGroupID)
    ) -> PendingControlCommand? {
        var loadedData: Data?
        if let url = commandURL(fileManager: fileManager), fileManager.fileExists(atPath: url.path) {
            var error: NSError?
            let coordinator = NSFileCoordinator(filePresenter: nil)
            coordinator.coordinate(writingItemAt: url, options: .forDeleting, error: &error) { coordinatedURL in
                loadedData = try? Data(contentsOf: coordinatedURL)
                try? fileManager.removeItem(at: coordinatedURL)
            }
        }
        if loadedData == nil {
            loadedData = defaults?.data(forKey: defaultsKey)
        }
        defaults?.removeObject(forKey: defaultsKey)

        guard let loadedData,
              let command = try? JSONDecoder().decode(PendingControlCommand.self, from: loadedData) else {
            return nil
        }
        guard now.timeIntervalSince(command.createdAt) <= maxAgeSeconds else {
            return nil
        }
        return command
    }
}

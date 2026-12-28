import Foundation

public enum Weekday: Int, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    public var id: Int { rawValue }

    public var shortLabel: String {
        switch self {
        case .sunday: return "日"
        case .monday: return "一"
        case .tuesday: return "二"
        case .wednesday: return "三"
        case .thursday: return "四"
        case .friday: return "五"
        case .saturday: return "六"
        }
    }

    public static let allDays: Set<Int> = Set(allCases.map(\.rawValue))
    public static let weekdays: Set<Int> = [2, 3, 4, 5, 6]
    public static let weekends: Set<Int> = [1, 7]

    public static let displayOrder: [Weekday] = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ]
}

public struct ScheduleRule: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    /// Minutes from midnight (0...1439)
    public var startMinute: Int
    /// Minutes from midnight (0...1439). If <= startMinute, wraps across midnight into the next day.
    public var endMinute: Int
    /// Calendar weekday integers: 1 = Sunday ... 7 = Saturday
    public var weekdays: Set<Int>
    public var appliesToAllApps: Bool
    public var assignedAppIDs: Set<UUID>
    public var isEnabled: Bool
    /// When set to a future date, prevents disabling, shortening, or deleting the schedule until unlocked.
    public var lockInUntil: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        startMinute: Int,
        endMinute: Int,
        weekdays: Set<Int> = Weekday.allDays,
        appliesToAllApps: Bool = true,
        assignedAppIDs: Set<UUID> = [],
        isEnabled: Bool = true,
        lockInUntil: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.startMinute = max(0, min(1439, startMinute))
        self.endMinute = max(0, min(1439, endMinute))
        self.weekdays = weekdays
        self.appliesToAllApps = appliesToAllApps
        self.assignedAppIDs = assignedAppIDs
        self.isEnabled = isEnabled
        self.lockInUntil = lockInUntil
    }

    public var isOvernight: Bool {
        endMinute <= startMinute
    }

    public func isLockedIn(at date: Date = Date()) -> Bool {
        guard let lockInUntil else { return false }
        return lockInUntil > date
    }

    private var coveredWeekMinutes: Set<Int> {
        let length = isOvernight ? 1440 - startMinute + endMinute : endMinute - startMinute
        return Set(weekdays.flatMap { day in
            (0..<length).map { ((day - 1) * 1440 + startMinute + $0) % (7 * 1440) }
        })
    }

    /// 是否至少和 `other` 一樣嚴格：涵蓋同樣的時間與 App，且沒有停用或提早解鎖。
    public func isAtLeastAsStrict(as other: ScheduleRule) -> Bool {
        guard isEnabled || !other.isEnabled else { return false }
        if let otherLock = other.lockInUntil {
            guard let lockInUntil, lockInUntil >= otherLock else { return false }
        }
        if !appliesToAllApps {
            guard !other.appliesToAllApps, assignedAppIDs.isSuperset(of: other.assignedAppIDs) else { return false }
        }
        return coveredWeekMinutes.isSuperset(of: other.coveredWeekMinutes)
    }

    public func applies(to appID: UUID) -> Bool {
        appliesToAllApps || assignedAppIDs.contains(appID)
    }

    public func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        guard isEnabled, !weekdays.isEmpty else { return false }

        let components = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let currentWeekday = components.weekday,
              let hour = components.hour,
              let minute = components.minute else {
            return false
        }

        let currentMinute = hour * 60 + minute

        if !isOvernight {
            // Same-day window: [startMinute, endMinute)
            return weekdays.contains(currentWeekday)
                && currentMinute >= startMinute
                && currentMinute < endMinute
        } else {
            // Cross-midnight window:
            // Either today's schedule started at >= startMinute,
            // OR yesterday's schedule carried over until < endMinute today.
            if currentMinute >= startMinute && weekdays.contains(currentWeekday) {
                return true
            }
            if currentMinute < endMinute {
                let previousWeekday = currentWeekday == 1 ? 7 : currentWeekday - 1
                return weekdays.contains(previousWeekday)
            }
            return false
        }
    }

    public var formattedTimeRange: String {
        let start = Self.formatMinute(startMinute)
        let end = Self.formatMinute(endMinute)
        return isOvernight ? "\(start) – 次日 \(end)" : "\(start) – \(end)"
    }

    public var formattedCompactRange: String {
        "\(Self.formatMinute(startMinute)) - \(Self.formatMinute(endMinute))"
    }

    public var formattedWeekdays: String {
        if weekdays == Weekday.allDays { return "每日" }
        if weekdays == Weekday.weekdays { return "平日 (一至五)" }
        if weekdays == Weekday.weekends { return "週末 (六日)" }
        let labels = Weekday.displayOrder
            .filter { weekdays.contains($0.rawValue) }
            .map(\.shortLabel)
        return labels.isEmpty ? "未設定天數" : "週" + labels.joined(separator: " ")
    }

    public static func formatMinute(_ minute: Int) -> String {
        let clamped = max(0, min(1439, minute))
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }
}

import Foundation
#if canImport(ActivityKit)
import ActivityKit

public struct BuildActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var lockedAppCount: Int
        public var isRedAlert: Bool
        public var statusTag: String

        public init(lockedAppCount: Int, isRedAlert: Bool, statusTag: String) {
            self.lockedAppCount = lockedAppCount
            self.isRedAlert = isRedAlert
            self.statusTag = statusTag
        }
    }

    public var sessionID: UUID
    public var title: String
    public var startedAt: Date
    public var targetEndAt: Date
    public var durationMinutes: Int

    public init(
        sessionID: UUID,
        title: String,
        startedAt: Date,
        targetEndAt: Date,
        durationMinutes: Int
    ) {
        self.sessionID = sessionID
        self.title = title
        self.startedAt = startedAt
        self.targetEndAt = targetEndAt
        self.durationMinutes = durationMinutes
    }
}
#endif

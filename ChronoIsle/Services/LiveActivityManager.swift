import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
public final class LiveActivityManager {
    public static let shared = LiveActivityManager()

    private init() {}

    private var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    public func startBuildActivity(session: FocusTimerSession, lockedAppCount: Int) {
        guard !isRunningTests else { return }
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        endAllBuildActivities()

        let attributes = BuildActivityAttributes(
            sessionID: session.id,
            title: session.title,
            startedAt: session.startedAt,
            targetEndAt: session.targetEndAt,
            durationMinutes: session.durationMinutes
        )
        let state = BuildActivityAttributes.ContentState(
            lockedAppCount: lockedAppCount,
            isRedAlert: false,
            statusTag: "REC · 24 FPS"
        )
        let content = ActivityContent(state: state, staleDate: session.targetEndAt)
        _ = try? Activity<BuildActivityAttributes>.request(
            attributes: attributes,
            content: content,
            pushType: nil
        )
        #endif
    }

    public func endAllBuildActivities() {
        guard !isRunningTests else { return }
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        let activities = Activity<BuildActivityAttributes>.activities
        guard !activities.isEmpty else { return }
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #endif
    }
}

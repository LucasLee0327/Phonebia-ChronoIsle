import AVFoundation
import CallKit
import Foundation

public struct CallSnapshot: Hashable, Sendable {
    public let uuid: UUID
    public let isOutgoing: Bool
    public let isOnHold: Bool
    public let hasConnected: Bool
    public let hasEnded: Bool

    public init(
        uuid: UUID = UUID(),
        isOutgoing: Bool = false,
        isOnHold: Bool = false,
        hasConnected: Bool = false,
        hasEnded: Bool = false
    ) {
        self.uuid = uuid
        self.isOutgoing = isOutgoing
        self.isOnHold = isOnHold
        self.hasConnected = hasConnected
        self.hasEnded = hasEnded
    }

    public init(call: CXCall) {
        self.uuid = call.uuid
        self.isOutgoing = call.isOutgoing
        self.isOnHold = call.isOnHold
        self.hasConnected = call.hasConnected
        self.hasEnded = call.hasEnded
    }

    public var isActive: Bool {
        !hasEnded
    }
}

/// Observes system cellular and CallKit VoIP calls (Phone, FaceTime, LINE, Messenger, etc.)
/// plus voice-call audio routes as a fallback, requiring no paid entitlements.
public final class CallStateMonitor: NSObject, @unchecked Sendable, CXCallObserverDelegate {
    public static let shared = CallStateMonitor()

    private let callObserver = CXCallObserver()
    private let observerQueue = DispatchQueue(label: "com.chronoisle.call-monitor", qos: .userInitiated)
    private let lock = NSLock()
    private let createdAt = Date()
    private var onActiveCallDetected: (@Sendable () -> Void)?

    private override init() {
        super.init()
        callObserver.setDelegate(self, queue: observerQueue)
    }

    // MARK: - Pure Testable Helpers

    public static func hasActiveCall(in calls: [CallSnapshot]) -> Bool {
        calls.contains { $0.isActive }
    }

    public static func isCallAudioOutputPort(_ portType: AVAudioSession.Port) -> Bool {
        portType == .builtInReceiver || portType == .bluetoothHFP
    }

    public static func isCallAudioRoute(outputs: [AVAudioSession.Port]) -> Bool {
        outputs.contains(where: isCallAudioOutputPort)
    }

    // MARK: - Public Interface

    public func start() {}

    public func setOnActiveCallDetected(_ handler: (@Sendable () -> Void)?) {
        lock.lock()
        onActiveCallDetected = handler
        lock.unlock()
    }

    public func isAudioRouteInCallMode() -> Bool {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portType)
        return Self.isCallAudioRoute(outputs: outputs)
    }

    public func isCallActiveSync() -> Bool {
        let snapshots = callObserver.calls.map(CallSnapshot.init(call:))
        return Self.hasActiveCall(in: snapshots) || isAudioRouteInCallMode()
    }

    /// Checks whether a call is active, allowing a short cold-start window for `CXCallObserver`
    /// XPC sync with `callservicesd` when launched in the background by iOS Shortcuts.
    public func isCallActiveAsync(coldStartWaitNanoseconds: UInt64 = 210_000_000) async -> Bool {
        if isCallActiveSync() {
            return true
        }
        if Date().timeIntervalSince(createdAt) >= 0.35 {
            return false
        }
        let stepNanoseconds: UInt64 = 35_000_000
        let iterations = max(1, Int(coldStartWaitNanoseconds / stepNanoseconds))
        for _ in 0..<iterations {
            try? await Task.sleep(nanoseconds: stepNanoseconds)
            if isCallActiveSync() {
                return true
            }
        }
        return isCallActiveSync()
    }

    // MARK: - CXCallObserverDelegate

    public func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        guard !call.hasEnded else { return }
        lock.lock()
        let handler = onActiveCallDetected
        lock.unlock()
        handler?()
    }
}

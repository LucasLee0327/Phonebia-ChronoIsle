import Foundation

public enum EscalationEngine {
    public static let rollingWindowSeconds: TimeInterval = 30 * 60
    public static let decayIntervalSeconds: TimeInterval = 60 * 60
    public static let requiredBackgroundLeaveSeconds: TimeInterval = 30.0

    public static func isLateNightBoostActive(
        at date: Date,
        calendar: Calendar = .current
    ) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return (1..<5).contains(hour)
    }

    public static func decayedLevel(
        for state: EscalationState,
        at now: Date
    ) -> Int {
        guard state.currentLevel > 0 else { return 0 }
        guard let anchor = state.lastLevelDecayAt ?? state.lastBreachAt else {
            return state.currentLevel
        }
        let elapsed = max(0, now.timeIntervalSince(anchor))
        let steps = Int(elapsed / decayIntervalSeconds)
        return max(0, state.currentLevel - steps)
    }

    public static func applyingDecay(
        to state: EscalationState,
        at now: Date
    ) -> EscalationState {
        let decayed = decayedLevel(for: state, at: now)
        let prunedTimestamps = state.recentBreachTimestamps.filter {
            let delta = now.timeIntervalSince($0)
            return delta >= 0 && delta <= rollingWindowSeconds
        }
        var updatedDecayAnchor = state.lastLevelDecayAt
        if decayed < state.currentLevel {
            if decayed == 0 {
                updatedDecayAnchor = now
            } else if let anchor = state.lastLevelDecayAt ?? state.lastBreachAt {
                let steps = state.currentLevel - decayed
                updatedDecayAnchor = anchor.addingTimeInterval(Double(steps) * decayIntervalSeconds)
            }
        }
        return EscalationState(
            currentLevel: decayed,
            lastBreachAt: state.lastBreachAt,
            lastLevelDecayAt: updatedDecayAnchor,
            recentBreachTimestamps: prunedTimestamps
        )
    }

    public static func registerBreach(
        state: EscalationState,
        at now: Date = Date(),
        calendar: Calendar = .current,
        l4OptInEnabled: Bool = false,
        adaptiveBonus: Int = 0
    ) -> (updatedState: EscalationState, effectiveLevel: Int) {
        var recent = state.recentBreachTimestamps.filter {
            let delta = now.timeIntervalSince($0)
            return delta >= 0 && delta <= rollingWindowSeconds
        }
        let decayed = decayedLevel(for: state, at: now)
        recent.append(now)

        let lateNightBonus = isLateNightBoostActive(at: now, calendar: calendar) ? 1 : 0
        let maxLevel = l4OptInEnabled ? 4 : 3
        let fromRecent = recent.count + lateNightBonus + max(0, adaptiveBonus)

        let effectiveLevel: Int
        if decayed > 0 {
            effectiveLevel = min(maxLevel, max(fromRecent, decayed + 1))
        } else {
            effectiveLevel = min(maxLevel, fromRecent)
        }

        let updatedState = EscalationState(
            currentLevel: effectiveLevel,
            lastBreachAt: now,
            lastLevelDecayAt: now,
            recentBreachTimestamps: recent
        )
        return (updatedState, effectiveLevel)
    }

    public static func shouldSettleBackgroundLeave(
        leftAt: Date,
        returnedAt: Date
    ) -> Bool {
        returnedAt.timeIntervalSince(leftAt) >= requiredBackgroundLeaveSeconds
    }

    public static func gossipHeadline(
        appName: String,
        focusTitle: String?,
        weeklyAppBreaches: Int
    ) -> String {
        let count = max(1, weeklyAppBreaches)
        if let focusTitle, !focusTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "【片場外流】主角拍攝《\(focusTitle)》途中，本週第 \(count) 次宣稱只回訊息卻點開 \(appName)！"
        }
        return "【片場外流】主角本週第 \(count) 次大拇指叛變，宣稱只看一眼卻點開 \(appName)！"
    }
}

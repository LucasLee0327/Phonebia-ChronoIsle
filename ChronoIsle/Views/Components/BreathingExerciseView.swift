import Combine
import SwiftUI

public struct BreathingExerciseView: View {
    public let durationSeconds: Int
    public let onComplete: () -> Void

    @State private var remainingSeconds: Int
    @State private var elapsed: Double = 0.0

    private let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    public init(durationSeconds: Int = 10, onComplete: @escaping () -> Void) {
        self.durationSeconds = max(4, durationSeconds)
        self.onComplete = onComplete
        self._remainingSeconds = State(initialValue: max(4, durationSeconds))
    }

    public var body: some View {
        let cycle = elapsed.truncatingRemainder(dividingBy: 8.0)
        let phaseText: String = cycle < 3.5 ? "吸氣 4 秒" : (cycle < 5.0 ? "屏息" : "慢吐氣")
        let ringScale: CGFloat = cycle < 3.5
            ? 0.65 + 0.35 * CGFloat(cycle / 3.5)
            : (cycle < 5.0 ? 1.0 : 1.0 - 0.35 * CGFloat((cycle - 5.0) / 3.0))

        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(IsleTheme.kodakGold.opacity(0.25), lineWidth: 3)
                    .frame(width: 96, height: 96)

                Circle()
                    .fill(IsleTheme.kodakGold.opacity(0.22))
                    .frame(width: 92 * ringScale, height: 92 * ringScale)

                VStack(spacing: 2) {
                    Text(phaseText)
                        .font(IsleTheme.rounded(13, weight: .bold))
                        .foregroundStyle(IsleTheme.ivoryInk)
                    Text("\(remainingSeconds)s")
                        .font(IsleTheme.mono(15, weight: .bold))
                        .foregroundStyle(IsleTheme.kodakGold)
                        .monospacedDigit()
                }
            }

            Text("跟著光圈放慢呼吸，中斷手指反射")
                .font(.caption)
                .foregroundStyle(IsleTheme.silverHalideSecondary)
        }
        .padding(.vertical, 6)
        .onReceive(ticker) { _ in
            elapsed += 0.1
            let left = max(0, durationSeconds - Int(floor(elapsed)))
            if left != remainingSeconds {
                remainingSeconds = left
            }
            if elapsed >= Double(durationSeconds) {
                HapticAlarmEngine.shared.playSuccessPulse()
                onComplete()
            }
        }
    }
}

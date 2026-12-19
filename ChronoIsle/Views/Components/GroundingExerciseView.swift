import Combine
import SwiftUI

public struct GroundingExerciseView: View {
    public let durationSeconds: Int
    public let onUserEngaged: (() -> Void)?
    public let onComplete: () -> Void

    private static let prompts: [(index: Int, badge: String, prompt: String)] = [
        (5, "5 見", "環顧四周，點出 5 個你眼前看見的物體"),
        (4, "4 觸", "感受 4 種觸感（椅子、桌面、衣服、空氣）"),
        (3, "3 聽", "聽見環境中 3 個細微的聲音"),
        (2, "2 聞", "深吸一口氣，注意 2 種周圍的氣味"),
        (1, "1 念", "說出 1 件你現在真正想完成的事")
    ]

    @State private var remainingSeconds: Int
    @State private var checkedSteps: Set<Int> = []

    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    public init(
        durationSeconds: Int = 30,
        onUserEngaged: (() -> Void)? = nil,
        onComplete: @escaping () -> Void
    ) {
        self.durationSeconds = max(5, durationSeconds)
        self.onUserEngaged = onUserEngaged
        self.onComplete = onComplete
        self._remainingSeconds = State(initialValue: max(5, durationSeconds))
    }

    private var canComplete: Bool {
        remainingSeconds <= 0 && checkedSteps.count == Self.prompts.count
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("5-4-3-2-1 感官著陸練習")
                    .font(IsleTheme.mono(11, weight: .bold))
                    .foregroundStyle(IsleTheme.kodakGold)
                Spacer()
                Text(remainingSeconds > 0 ? "剩餘 \(remainingSeconds)s" : "倒數完成")
                    .font(IsleTheme.mono(11, weight: .bold))
                    .foregroundStyle(remainingSeconds > 0 ? IsleTheme.silverHalideSecondary : IsleTheme.tealAccent)
                    .monospacedDigit()
            }

            ForEach(Self.prompts, id: \.index) { step in
                let checked = checkedSteps.contains(step.index)
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    onUserEngaged?()
                    if checked {
                        checkedSteps.remove(step.index)
                    } else {
                        checkedSteps.insert(step.index)
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(checked ? IsleTheme.kodakGold : IsleTheme.silverHalideSecondary)
                        Text(step.badge)
                            .font(IsleTheme.mono(11, weight: .bold))
                            .foregroundStyle(IsleTheme.kodakGold)
                            .frame(width: 36, alignment: .leading)
                        Text(step.prompt)
                            .font(.caption)
                            .foregroundStyle(IsleTheme.ivoryInk)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(8)
                    .background(IsleTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }

            Button {
                HapticAlarmEngine.shared.playSuccessPulse()
                onComplete()
            } label: {
                Text(canComplete ? "完成著陸，放下手機" : "請完成倒數與 5 項確認（\(checkedSteps.count)/5）")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle(
                fill: canComplete ? IsleTheme.kodakGold : IsleTheme.elevatedReel,
                foreground: canComplete ? IsleTheme.cinemaObsidian : IsleTheme.silverHalideSecondary
            ))
            .disabled(!canComplete)
        }
        .onReceive(ticker) { _ in
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            }
        }
    }
}

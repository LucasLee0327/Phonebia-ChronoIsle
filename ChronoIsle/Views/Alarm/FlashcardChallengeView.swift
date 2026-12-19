import SwiftUI
import UIKit

public struct FlashcardChallengeView: View {
    public let requiredCount: Int
    public let onUserEngaged: (() -> Void)?
    public let onRedeemed: () -> Void

    @State private var store = PhonebiaStore.shared
    @State private var queue: [(deckID: UUID, card: Flashcard)] = []
    @State private var solvedCount: Int = 0
    @State private var isFlipped: Bool = false

    public init(
        requiredCount: Int = 3,
        onUserEngaged: (() -> Void)? = nil,
        onRedeemed: @escaping () -> Void
    ) {
        self.requiredCount = max(1, requiredCount)
        self.onUserEngaged = onUserEngaged
        self.onRedeemed = onRedeemed
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("閃卡贖回挑戰（答對 \(solvedCount) / \(requiredCount)）")
                    .font(IsleTheme.mono(11, weight: .bold))
                    .foregroundStyle(IsleTheme.kodakGold)
                Spacer()
                Text("SM-2 到期優先")
                    .font(IsleTheme.mono(10))
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }

            if let current = queue.first {
                VStack(spacing: 12) {
                    if let imgName = current.card.frontImagePath,
                       let uiImg = UIImage(contentsOfFile: FlashcardMediaStorage.imageURL(for: imgName).path) {
                        Image(uiImage: uiImg)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 130)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    Text(isFlipped ? current.card.back : current.card.front)
                        .font(IsleTheme.serif(17, weight: .bold))
                        .foregroundStyle(isFlipped ? IsleTheme.kodakGold : IsleTheme.ivoryInk)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 84)
                        .padding(12)
                        .background(IsleTheme.elevatedReel)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    if !isFlipped {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            onUserEngaged?()
                            isFlipped = true
                        } label: {
                            Text("翻開背面答案")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle())
                    } else {
                        HStack(spacing: 10) {
                            Button {
                                HapticAlarmEngine.shared.playWarningBump()
                                onUserEngaged?()
                                store.recordFlashcardReview(
                                    deckID: current.deckID,
                                    cardID: current.card.id,
                                    quality: 1
                                )
                                let moved = queue.removeFirst()
                                queue.append(moved)
                                isFlipped = false
                            } label: {
                                Text("忘了，再複習")
                                    .font(IsleTheme.mono(12, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(IsleTheme.elevatedReel)
                                    .foregroundStyle(IsleTheme.safelightRed)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                onUserEngaged?()
                                store.recordFlashcardReview(
                                    deckID: current.deckID,
                                    cardID: current.card.id,
                                    quality: 4
                                )
                                queue.removeFirst()
                                solvedCount += 1
                                isFlipped = false

                                if solvedCount >= requiredCount || queue.isEmpty {
                                    onRedeemed()
                                }
                            } label: {
                                Text("答對了（\(solvedCount + 1)/\(requiredCount)）")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(CinemaActionButtonStyle())
                        }
                    }
                }
            } else {
                Text("目前無可抽卡的牌組。")
                    .font(.caption)
                    .foregroundStyle(IsleTheme.silverHalideSecondary)
            }
        }
        .onAppear {
            loadQueue()
        }
    }

    private func loadQueue() {
        queue = SM2Scheduler.dueCardsFirst(
            from: store.state.flashcardDecks,
            limit: max(requiredCount, 6)
        )
        solvedCount = 0
        isFlipped = false
    }
}

import Foundation

public enum SM2Scheduler {
    public static func review(
        card: Flashcard,
        quality: Int,
        at now: Date = Date()
    ) -> Flashcard {
        let q = max(0, min(5, quality))
        var updated = card

        if q < 3 {
            updated.repetitions = 0
            updated.intervalDays = 1
        } else {
            switch updated.repetitions {
            case 0:
                updated.intervalDays = 1
            case 1:
                updated.intervalDays = 6
            default:
                updated.intervalDays = max(1, round(updated.intervalDays * updated.easeFactor))
            }
            updated.repetitions += 1
        }

        let delta = 0.1 - Double(5 - q) * (0.08 + Double(5 - q) * 0.02)
        updated.easeFactor = max(1.3, updated.easeFactor + delta)
        updated.dueAt = now.addingTimeInterval(updated.intervalDays * 86400)
        return updated
    }

    public static func dueCardsFirst(
        from decks: [FlashcardDeck],
        limit: Int = 3,
        at now: Date = Date()
    ) -> [(deckID: UUID, card: Flashcard)] {
        guard limit > 0 else { return [] }
        let allPairs: [(deckID: UUID, card: Flashcard)] = decks.flatMap { deck in
            deck.cards.map { (deckID: deck.id, card: $0) }
        }

        let due = allPairs
            .filter { $0.card.isDue(at: now) }
            .sorted { $0.card.dueAt < $1.card.dueAt }
        let upcoming = allPairs
            .filter { !$0.card.isDue(at: now) }
            .sorted { $0.card.dueAt < $1.card.dueAt }

        return Array((due + upcoming).prefix(limit))
    }
}

public enum FlashcardMediaStorage {
    public static func mediaDirectory() -> URL {
        AppGroupContainer.subdirectory(named: "FlashcardMedia")
    }

    public static func imageURL(for fileName: String) -> URL {
        mediaDirectory().appendingPathComponent(fileName)
    }
}

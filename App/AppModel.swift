import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var data: AppData

    init() {
        var loaded = Store.load()
        loaded.applyStreakFreezes()
        data = loaded
        Store.save(data)
    }

    func reload() {
        var loaded = Store.load()
        loaded.applyStreakFreezes()
        data = loaded
        Store.save(data)
    }

    func persist() { Store.save(data) }

    @discardableResult
    func review(cardID: UUID, grade: Grade) -> ReviewOutcome {
        let outcome = data.review(cardID: cardID, grade: grade)
        persist()
        return outcome
    }

    // MARK: Seviye / ilk açılış

    func completeOnboarding(level: CEFR, goal: Int) {
        data.completeOnboarding(level: level, goal: goal)
        persist()
    }

    func restartOnboarding() {
        data.onboardingDone = false
        persist()
    }

    @discardableResult
    func addLevelDeck(_ level: CEFR) -> Int {
        let n = data.addLevelDeck(level)
        persist()
        return n
    }

    // MARK: Kart / deste

    func addCard(_ card: Card) {
        data.cards.append(card)
        persist()
    }

    func updateCard(_ card: Card) {
        guard let i = data.cards.firstIndex(where: { $0.id == card.id }) else { return }
        data.cards[i] = card
        persist()
    }

    func deleteCard(_ id: UUID) {
        data.cards.removeAll { $0.id == id }
        persist()
    }

    func addDeck(name: String, language: String) {
        data.decks.append(Deck(name: name, language: language))
        persist()
    }

    func deleteDeck(_ id: UUID) {
        data.decks.removeAll { $0.id == id }
        data.cards.removeAll { $0.deckID == id }
        persist()
    }

    /// Her satır: kelime - anlamı - örnek cümle  (ayraç olarak tab, " - ", ";", "=" veya ":" olabilir)
    func importLines(_ text: String, deckID: UUID) -> Int {
        var added = 0
        let base = Date()
        for (i, raw) in text.components(separatedBy: .newlines).enumerated() {
            let line = raw.trimmed
            if line.isEmpty { continue }
            let separators = ["\t", " - ", ";", "=", ":"]
            guard let sep = separators.first(where: { line.contains($0) }) else { continue }
            let parts = line.components(separatedBy: sep).map { $0.trimmed }
            guard parts.count >= 2, !parts[0].isEmpty, !parts[1].isEmpty else { continue }
            let example = parts.count > 2 ? parts[2...].joined(separator: sep.trimmed.isEmpty ? " " : sep) : ""
            data.cards.append(Card(front: parts[0], back: parts[1], example: example, deckID: deckID,
                                   created: base.addingTimeInterval(Double(i))))
            added += 1
        }
        persist()
        return added
    }
}

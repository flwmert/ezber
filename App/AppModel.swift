import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppModel: ObservableObject {
    @Published var data: AppData
    /// Ekranın üstünde sırayla gösterilen küçük bildirimler
    @Published var toasts: [String] = []

    init() {
        var loaded = Store.load()
        loaded.applyStreakFreezes()
        loaded.syncWordBank()
        loaded.ensureQuests()
        data = loaded
        Store.save(data)
    }

    func reload() {
        var loaded = Store.load()
        loaded.applyStreakFreezes()
        loaded.syncWordBank()
        loaded.ensureQuests()
        data = loaded
        Store.save(data)
        refreshReminders()
    }

    func persist() { Store.save(data) }

    // MARK: Bildirimler

    func show(_ events: [GameEvent]) {
        guard !events.isEmpty else { return }
        toasts.append(contentsOf: events.map(\.message))
        if events.contains(where: { if case .levelUp = $0 { return true }; return false }) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    func popToast() {
        if !toasts.isEmpty { toasts.removeFirst() }
    }

    func refreshReminders() {
        let snapshot = data
        Task { await Reminder.reschedule(for: snapshot) }
    }

    // MARK: Çalışma

    @discardableResult
    func review(cardID: UUID, grade: Grade, typed: Bool = false) -> ReviewOutcome {
        let outcome = data.review(cardID: cardID, grade: grade, typed: typed)
        persist()
        show(outcome.events)
        if outcome.goalJustMet || outcome.events.contains(where: { if case .streakRepaired = $0 { return true }; return false }) {
            Reminder.cancelToday()
            refreshReminders()
        }
        return outcome
    }

    func recordPractice(_ kind: PracticeKind, correct: Bool) {
        let events = data.recordPractice(kind, correct: correct)
        persist()
        show(events)
    }

    func passLevelExam() {
        let events = data.passLevelExam()
        persist()
        show(events)
    }

    // MARK: Seviye / ilk açılış

    func completeOnboarding(level: CEFR, goal: Int) {
        data.completeOnboarding(level: level, goal: goal)
        data.ensureQuests()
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

    @discardableResult
    func addTopicDeck(_ topic: Topic) -> Int {
        let n = data.addTopicDeck(topic)
        persist()
        return n
    }

    // MARK: Ayarlar

    func update(_ change: (inout AppData) -> Void) {
        change(&data)
        persist()
    }

    func setReminder(enabled: Bool) async -> Bool {
        if enabled {
            let granted = await Reminder.requestPermission()
            data.reminderEnabled = granted
        } else {
            data.reminderEnabled = false
        }
        persist()
        await Reminder.reschedule(for: data)
        return data.reminderEnabled == enabled
    }

    func speak(_ text: String, for card: Card) {
        Speaker.shared.speak(text, language: data.voice(for: card), slow: data.slowSpeech)
    }

    // MARK: Yedekleme

    func backupData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(data)
    }

    func markBackedUp() {
        data.lastBackup = Date()
        persist()
    }

    /// Yedek dosyasını okur; başarılıysa mevcut verinin yerine koyar
    func restore(from raw: Data) -> Bool {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard var restored = try? decoder.decode(AppData.self, from: raw) else { return false }
        restored.onboardingDone = true
        restored.applyStreakFreezes()
        restored.syncWordBank()
        restored.ensureQuests()
        data = restored
        persist()
        refreshReminders()
        return true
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

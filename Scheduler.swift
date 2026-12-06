import Foundation

/// Aralıklı tekrar hesabı (SM-2'nin sadeleştirilmiş hali).
/// Yeni kart: 1 gün → 3 gün → ~1 hafta → ~3 hafta → ~2 ay ...
enum Scheduler {
    static func nextInterval(for card: Card, grade: Grade) -> Int {
        let current = max(card.interval, 1)
        switch grade {
        case .again:
            return 0
        case .hard:
            if card.reps == 0 { return 1 }
            return max(current + 1, Int((Double(current) * 1.2).rounded()))
        case .good:
            if card.reps == 0 { return 1 }
            if card.reps == 1 { return 3 }
            return max(current + 1, Int((Double(current) * card.ease).rounded()))
        case .easy:
            if card.reps == 0 { return 4 }
            return max(current + 2, Int((Double(current) * card.ease * 1.3).rounded()))
        }
    }

    static func apply(_ grade: Grade, to card: inout Card, now: Date = Date()) {
        let next = nextInterval(for: card, grade: grade)
        switch grade {
        case .again:
            card.lapses += 1
            card.reps = 0
            card.ease = max(1.3, card.ease - 0.2)
        case .hard:
            card.reps += 1
            card.ease = max(1.3, card.ease - 0.15)
        case .good:
            card.reps += 1
        case .easy:
            card.reps += 1
            card.ease = min(3.5, card.ease + 0.15)
        }
        card.interval = next
        card.lastReview = now
        if grade == .again {
            // Bilemediğin kart 10 dakika sonra tekrar gelir
            card.due = now.addingTimeInterval(10 * 60)
        } else {
            let start = Calendar.current.startOfDay(for: now)
            card.due = Calendar.current.date(byAdding: .day, value: next, to: start) ?? now
        }
    }

    /// Butonların altında görünen "3 gün", "2 ay" yazısı
    static func label(for card: Card, grade: Grade) -> String {
        let d = nextInterval(for: card, grade: grade)
        if d == 0 { return "10 dk" }
        if d < 30 { return "\(d) gün" }
        if d < 365 { return "\(Int((Double(d) / 30).rounded())) ay" }
        return String(format: "%.1f yıl", Double(d) / 365)
    }
}

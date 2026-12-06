import Foundation

// MARK: - Kart

struct Card: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var front: String
    var back: String
    var example: String = ""
    var deckID: UUID
    /// Bir sonraki tekrara kadar gün sayısı
    var interval: Int = 0
    /// Kolaylık katsayısı (SM-2)
    var ease: Double = 2.5
    /// Arka arkaya doğru bilme sayısı
    var reps: Int = 0
    /// Kaç kez unutuldu
    var lapses: Int = 0
    var due: Date = Date()
    var created: Date = Date()
    var lastReview: Date? = nil

    var isNew: Bool { lastReview == nil }
}

// MARK: - Deste

struct Deck: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    /// Öğrenilen dilin kodu (en, de, fr...)
    var language: String = "en"
}

// MARK: - Puan

enum Grade: Int, Codable, CaseIterable {
    case again = 0, hard = 1, good = 2, easy = 3

    var title: String {
        switch self {
        case .again: return "Bilemedim"
        case .hard: return "Zorlandım"
        case .good: return "Bildim"
        case .easy: return "Çok kolay"
        }
    }

    var shortTitle: String {
        switch self {
        case .again: return "Tekrar"
        case .hard: return "Zor"
        case .good: return "İyi"
        case .easy: return "Kolay"
        }
    }
}

// MARK: - Diller

struct StudyLanguage: Identifiable, Hashable {
    let code: String
    let name: String
    let voice: String
    var id: String { code }
}

enum Languages {
    static let all: [StudyLanguage] = [
        StudyLanguage(code: "en", name: "İngilizce", voice: "en-US"),
        StudyLanguage(code: "de", name: "Almanca", voice: "de-DE"),
        StudyLanguage(code: "fr", name: "Fransızca", voice: "fr-FR"),
        StudyLanguage(code: "es", name: "İspanyolca", voice: "es-ES"),
        StudyLanguage(code: "it", name: "İtalyanca", voice: "it-IT"),
        StudyLanguage(code: "ru", name: "Rusça", voice: "ru-RU"),
        StudyLanguage(code: "ja", name: "Japonca", voice: "ja-JP"),
        StudyLanguage(code: "ko", name: "Korece", voice: "ko-KR"),
        StudyLanguage(code: "ar", name: "Arapça", voice: "ar-SA"),
    ]

    static func find(_ code: String) -> StudyLanguage {
        all.first { $0.code == code } ?? all[0]
    }
}

// MARK: - Tüm uygulama verisi

struct AppData: Codable {
    var decks: [Deck] = []
    var cards: [Card] = []
    var dailyGoal: Int = 20
    var newPerDay: Int = 10
    /// "yyyy-MM-dd" -> o gün yapılan tekrar sayısı
    var history: [String: Int] = [:]
    /// "yyyy-MM-dd" -> o gün ilk kez görülen yeni kart sayısı
    var newHistory: [String: Int] = [:]
    /// Widget'ta arkası çevrilmiş kart
    var widgetRevealedCardID: UUID? = nil
    var reminderEnabled: Bool = false
    var reminderHour: Int = 20
    var reminderMinute: Int = 0

    init(decks: [Deck], cards: [Card]) {
        self.decks = decks
        self.cards = cards
    }

    enum CodingKeys: String, CodingKey {
        case decks, cards, dailyGoal, newPerDay, history, newHistory
        case widgetRevealedCardID, reminderEnabled, reminderHour, reminderMinute
    }

    // Eski sürümlerin kaydettiği dosyalar da açılabilsin diye her alan isteğe bağlı okunuyor
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        decks = try c.decodeIfPresent([Deck].self, forKey: .decks) ?? []
        cards = try c.decodeIfPresent([Card].self, forKey: .cards) ?? []
        dailyGoal = try c.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? 20
        newPerDay = try c.decodeIfPresent(Int.self, forKey: .newPerDay) ?? 10
        history = try c.decodeIfPresent([String: Int].self, forKey: .history) ?? [:]
        newHistory = try c.decodeIfPresent([String: Int].self, forKey: .newHistory) ?? [:]
        widgetRevealedCardID = try c.decodeIfPresent(UUID.self, forKey: .widgetRevealedCardID)
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? false
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 20
        reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
    }
}

extension AppData {
    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    func deck(id: UUID) -> Deck? {
        decks.first { $0.id == id }
    }

    var todayCount: Int { history[Self.dayKey()] ?? 0 }

    /// Şu an çalışılması gereken kartlar: vakti gelen tekrarlar + günlük yeni kart kotası
    func studyQueue(deckID: UUID? = nil, now: Date = Date()) -> [Card] {
        let pool = cards.filter { deckID == nil || $0.deckID == deckID }
        let reviews = pool
            .filter { !$0.isNew && $0.due <= now }
            .sorted { $0.due < $1.due }
        let remainingNew = max(0, newPerDay - (newHistory[Self.dayKey(now)] ?? 0))
        let news = pool
            .filter { $0.isNew }
            .sorted { $0.created < $1.created }
            .prefix(remainingNew)
        return reviews + Array(news)
    }

    var nextReviewDate: Date? {
        let now = Date()
        return cards.filter { !$0.isNew && $0.due > now }.map(\.due).min()
    }

    var learnedCount: Int { cards.filter { $0.interval >= 21 }.count }

    var streak: Int {
        let cal = Calendar.current
        var day = Date()
        if (history[Self.dayKey(day)] ?? 0) == 0 {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while (history[Self.dayKey(day)] ?? 0) > 0 {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    mutating func review(cardID: UUID, grade: Grade, now: Date = Date()) {
        guard let i = cards.firstIndex(where: { $0.id == cardID }) else { return }
        let key = Self.dayKey(now)
        if cards[i].isNew { newHistory[key, default: 0] += 1 }
        Scheduler.apply(grade, to: &cards[i], now: now)
        history[key, default: 0] += 1
        if widgetRevealedCardID == cardID { widgetRevealedCardID = nil }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

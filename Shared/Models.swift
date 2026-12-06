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
    /// Hazır seviye destesiyse "A1"..."C2"
    var level: String? = nil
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

// MARK: - İngilizce seviyeleri

enum CEFR: String, CaseIterable, Codable, Identifiable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .a1: return "Başlangıç"
        case .a2: return "Temel"
        case .b1: return "Orta"
        case .b2: return "Orta Üstü"
        case .c1: return "İleri"
        case .c2: return "Uzman"
        }
    }

    var summary: String {
        switch self {
        case .a1: return "Çok az biliyorum ya da sıfırdan başlıyorum"
        case .a2: return "Basit cümleleri anlıyorum"
        case .b1: return "Günlük konuşmaları idare ediyorum"
        case .b2: return "Dizi ve videoları büyük ölçüde anlıyorum"
        case .c1: return "Rahat konuşuyor, akıcı okuyorum"
        case .c2: return "Ana dili gibi; nadir kelimeleri öğrenmek istiyorum"
        }
    }

    var emoji: String {
        switch self {
        case .a1: return "🌱"
        case .a2: return "🌿"
        case .b1: return "🌳"
        case .b2: return "🚀"
        case .c1: return "🏆"
        case .c2: return "👑"
        }
    }

    var next: CEFR? {
        guard let i = CEFR.allCases.firstIndex(of: self), i + 1 < CEFR.allCases.count else { return nil }
        return CEFR.allCases[i + 1]
    }

    var deckName: String { "\(rawValue) · \(title)" }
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

// MARK: - Tekrar sonucu

struct ReviewOutcome {
    var goalJustMet = false
    var freezeEarned = false
    var streak = 0
}

// MARK: - Tüm uygulama verisi

struct AppData: Codable {
    var decks: [Deck] = []
    var cards: [Card] = []
    var dailyGoal: Int = 10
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

    // Seviye / ilk açılış
    var onboardingDone: Bool = false
    var level: String? = nil

    // Seri (Duolingo tarzı)
    /// Günlük hedefin tamamlandığı günler
    var metDays: [String] = []
    /// Seri dondurucunun kurtardığı günler
    var frozenDays: [String] = []
    var streakFreezes: Int = 0
    var freezeAwardedAt: Int = 0
    var bestStreak: Int = 0
    var lastStreakCheck: String? = nil

    init(decks: [Deck], cards: [Card]) {
        self.decks = decks
        self.cards = cards
    }

    enum CodingKeys: String, CodingKey {
        case decks, cards, dailyGoal, newPerDay, history, newHistory
        case widgetRevealedCardID, reminderEnabled, reminderHour, reminderMinute
        case onboardingDone, level
        case metDays, frozenDays, streakFreezes, freezeAwardedAt, bestStreak, lastStreakCheck
    }

    // Eski sürümlerin kaydettiği dosyalar da açılabilsin diye her alan isteğe bağlı okunuyor
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        decks = try c.decodeIfPresent([Deck].self, forKey: .decks) ?? []
        cards = try c.decodeIfPresent([Card].self, forKey: .cards) ?? []
        dailyGoal = try c.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? 10
        newPerDay = try c.decodeIfPresent(Int.self, forKey: .newPerDay) ?? 10
        history = try c.decodeIfPresent([String: Int].self, forKey: .history) ?? [:]
        newHistory = try c.decodeIfPresent([String: Int].self, forKey: .newHistory) ?? [:]
        widgetRevealedCardID = try c.decodeIfPresent(UUID.self, forKey: .widgetRevealedCardID)
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? false
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 20
        reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
        onboardingDone = try c.decodeIfPresent(Bool.self, forKey: .onboardingDone) ?? false
        level = try c.decodeIfPresent(String.self, forKey: .level)
        frozenDays = try c.decodeIfPresent([String].self, forKey: .frozenDays) ?? []
        streakFreezes = try c.decodeIfPresent(Int.self, forKey: .streakFreezes) ?? 0
        freezeAwardedAt = try c.decodeIfPresent(Int.self, forKey: .freezeAwardedAt) ?? 0
        bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0
        lastStreakCheck = try c.decodeIfPresent(String.self, forKey: .lastStreakCheck)
        if let met = try c.decodeIfPresent([String].self, forKey: .metDays) {
            metDays = met
        } else {
            // 1.0 sürümünden geçiş: hedefe ulaşılan eski günleri say
            let goal = max(dailyGoal, 1)
            metDays = history.filter { $0.value >= goal }.map(\.key).sorted()
        }
    }
}

extension AppData {
    // MARK: Tarih yardımcıları

    private static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func dayKey(_ date: Date = Date()) -> String {
        keyFormatter.string(from: date)
    }

    static func date(fromKey key: String) -> Date? {
        keyFormatter.date(from: key)
    }

    private static func previousDay(_ date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date.addingTimeInterval(-86400)
    }

    // MARK: Kartlar

    func deck(id: UUID) -> Deck? {
        decks.first { $0.id == id }
    }

    var todayCount: Int { history[Self.dayKey()] ?? 0 }

    var currentLevel: CEFR? { level.flatMap { CEFR(rawValue: $0) } }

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

    // MARK: Seri

    var todayMet: Bool { metDays.contains(Self.dayKey()) }

    /// Verilen günden geriye doğru kesintisiz seri (dondurulan günler seriyi bozmaz ama saymaz)
    func streakCount(endingAt date: Date) -> Int {
        var day = date
        var count = 0
        var guardCounter = 0
        while guardCounter < 4000 {
            guardCounter += 1
            let key = Self.dayKey(day)
            if metDays.contains(key) {
                count += 1
            } else if !frozenDays.contains(key) {
                break
            }
            day = Self.previousDay(day)
        }
        return count
    }

    var streak: Int {
        let now = Date()
        return todayMet ? streakCount(endingAt: now) : streakCount(endingAt: Self.previousDay(now))
    }

    /// Kaçırılan günlerde, dondurucu varsa seriyi otomatik kurtar
    mutating func applyStreakFreezes(now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let yesterday = Self.previousDay(today)
        var day: Date
        if let last = lastStreakCheck, let lastDate = Self.date(fromKey: last) {
            day = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: lastDate)) ?? today
        } else {
            day = yesterday
        }
        while day <= yesterday {
            let key = Self.dayKey(day)
            if !metDays.contains(key) && !frozenDays.contains(key) && streakFreezes > 0 {
                if streakCount(endingAt: Self.previousDay(day)) > 0 {
                    frozenDays.append(key)
                    streakFreezes -= 1
                }
            }
            guard let nextDay = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = nextDay
        }
        lastStreakCheck = Self.dayKey(yesterday)
    }

    /// Son 7 günün durumu (takvim şeridi için)
    func weekStatus(now: Date = Date()) -> [(date: Date, met: Bool, frozen: Bool)] {
        var result: [(date: Date, met: Bool, frozen: Bool)] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            guard let d = Calendar.current.date(byAdding: .day, value: -offset, to: now) else { continue }
            let key = Self.dayKey(d)
            result.append((d, metDays.contains(key), frozenDays.contains(key)))
        }
        return result
    }

    // MARK: Tekrar

    @discardableResult
    mutating func review(cardID: UUID, grade: Grade, now: Date = Date()) -> ReviewOutcome {
        var outcome = ReviewOutcome()
        guard let i = cards.firstIndex(where: { $0.id == cardID }) else { return outcome }
        let key = Self.dayKey(now)
        if cards[i].isNew { newHistory[key, default: 0] += 1 }
        Scheduler.apply(grade, to: &cards[i], now: now)
        history[key, default: 0] += 1
        if widgetRevealedCardID == cardID { widgetRevealedCardID = nil }

        if history[key, default: 0] >= max(dailyGoal, 1) && !metDays.contains(key) {
            metDays.append(key)
            outcome.goalJustMet = true
            let s = streakCount(endingAt: now)
            outcome.streak = s
            bestStreak = max(bestStreak, s)
            // Her 7 günde bir seri dondurucu kazan (en fazla 2)
            if s > 0 && s % 7 == 0 && freezeAwardedAt != s && streakFreezes < 2 {
                streakFreezes += 1
                freezeAwardedAt = s
                outcome.freezeEarned = true
            }
        }
        return outcome
    }

    // MARK: Seviye desteleri

    /// Hazır seviye destesini ekler; zaten olan kelimeleri tekrar eklemez
    @discardableResult
    mutating func addLevelDeck(_ level: CEFR) -> Int {
        if decks.contains(where: { $0.level == level.rawValue }) { return 0 }
        let deck = Deck(name: level.deckName, language: "en", level: level.rawValue)
        let existing = Set(cards.map { $0.front.lowercased() })
        let base = Date()
        var added = 0
        for (i, w) in WordBank.words(for: level).enumerated() where !existing.contains(w.0.lowercased()) {
            cards.append(Card(front: w.0, back: w.1, example: w.2, deckID: deck.id,
                              created: base.addingTimeInterval(Double(i))))
            added += 1
        }
        decks.append(deck)
        return added
    }

    mutating func completeOnboarding(level: CEFR, goal: Int) {
        self.level = level.rawValue
        dailyGoal = goal
        newPerDay = max(3, goal / 2)
        addLevelDeck(level)
        if let next = level.next { addLevelDeck(next) }
        onboardingDone = true
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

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
    /// Hazır konu destesiyse konu kimliği
    var topic: String? = nil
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

// MARK: - Konu desteleri

enum Topic: String, CaseIterable, Codable, Identifiable {
    case phrasal, idioms, travel, business, gaming

    var id: String { rawValue }

    var title: String {
        switch self {
        case .phrasal: return "Phrasal Verbs"
        case .idioms: return "Deyimler"
        case .travel: return "Seyahat"
        case .business: return "İş İngilizcesi"
        case .gaming: return "Oyun & İnternet"
        }
    }

    var emoji: String {
        switch self {
        case .phrasal: return "🧩"
        case .idioms: return "💬"
        case .travel: return "✈️"
        case .business: return "💼"
        case .gaming: return "🎮"
        }
    }

    var deckName: String { "\(emoji) \(title)" }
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

// MARK: - Günlük sayaçlar (görevler ve rozetler için)

struct DayStats: Codable {
    var reviews = 0
    var correct = 0
    var again = 0
    var hardCorrect = 0
    var newSeen = 0
    var typed = 0
    var quiz = 0
    var pron = 0
    var blank = 0
    var combo = 0
    var bestCombo = 0

    init() {}

    enum CodingKeys: String, CodingKey {
        case reviews, correct, again, hardCorrect, newSeen, typed, quiz, pron, blank, combo, bestCombo
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reviews = try c.decodeIfPresent(Int.self, forKey: .reviews) ?? 0
        correct = try c.decodeIfPresent(Int.self, forKey: .correct) ?? 0
        again = try c.decodeIfPresent(Int.self, forKey: .again) ?? 0
        hardCorrect = try c.decodeIfPresent(Int.self, forKey: .hardCorrect) ?? 0
        newSeen = try c.decodeIfPresent(Int.self, forKey: .newSeen) ?? 0
        typed = try c.decodeIfPresent(Int.self, forKey: .typed) ?? 0
        quiz = try c.decodeIfPresent(Int.self, forKey: .quiz) ?? 0
        pron = try c.decodeIfPresent(Int.self, forKey: .pron) ?? 0
        blank = try c.decodeIfPresent(Int.self, forKey: .blank) ?? 0
        combo = try c.decodeIfPresent(Int.self, forKey: .combo) ?? 0
        bestCombo = try c.decodeIfPresent(Int.self, forKey: .bestCombo) ?? 0
    }
}

enum PracticeKind: String {
    case quiz, blank, pron, exam
}

/// Kullanıcıya küçük bildirim (toast) olarak gösterilen olaylar
enum GameEvent: Equatable {
    case questDone(String, Int)
    case allQuestsDone(Int)
    case badge(String)
    case levelUp(Int)
    case streakRepaired(Int)

    var message: String {
        switch self {
        case .questDone(let title, let xp): return "✅ Görev tamamlandı: \(title)  +\(xp) XP"
        case .allQuestsDone(let xp): return "🎯 Bugünün tüm görevleri bitti!  +\(xp) XP"
        case .badge(let name): return "🏅 Yeni rozet: \(name)"
        case .levelUp(let level): return "⭐ Seviye atladın! Artık seviye \(level)"
        case .streakRepaired(let s): return "❤️‍🩹 Serin geri geldi: \(s) gün!"
        }
    }
}

// MARK: - Tekrar sonucu

struct ReviewOutcome {
    var goalJustMet = false
    var freezeEarned = false
    var streak = 0
    var events: [GameEvent] = []
}

// MARK: - Tüm uygulama verisi

struct AppData: Codable {
    static let currentWordBankVersion = 2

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
    var metDays: [String] = []
    var frozenDays: [String] = []
    var streakFreezes: Int = 0
    var freezeAwardedAt: Int = 0
    var bestStreak: Int = 0
    var lastStreakCheck: String? = nil
    var repairsDone: Int = 0

    // Oyunlaştırma
    var xp: Int = 0
    var dayStats: [String: DayStats] = [:]
    var questDay: String? = nil
    var questIDs: [String] = []
    var claimedQuests: [String] = []
    var badges: [String: Date] = [:]
    var examsPassed: Int = 0

    // Çalışma ve ses ayarları
    /// "en" = İngilizce→Türkçe, "tr" = Türkçe→İngilizce, "mix" = karışık
    var cardDirection: String = "en"
    /// "flip" = kart çevir, "type" = yazarak
    var studyStyle: String = "flip"
    var autoSpeak: Bool = false
    var slowSpeech: Bool = false
    /// "en-US" ya da "en-GB"
    var accent: String = "en-US"

    // Bakım
    var lastBackup: Date? = nil
    var wordBankVersion: Int = 1

    init(decks: [Deck], cards: [Card]) {
        self.decks = decks
        self.cards = cards
        self.wordBankVersion = AppData.currentWordBankVersion
    }

    enum CodingKeys: String, CodingKey {
        case decks, cards, dailyGoal, newPerDay, history, newHistory
        case widgetRevealedCardID, reminderEnabled, reminderHour, reminderMinute
        case onboardingDone, level
        case metDays, frozenDays, streakFreezes, freezeAwardedAt, bestStreak, lastStreakCheck, repairsDone
        case xp, dayStats, questDay, questIDs, claimedQuests, badges, examsPassed
        case cardDirection, studyStyle, autoSpeak, slowSpeech, accent
        case lastBackup, wordBankVersion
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
        repairsDone = try c.decodeIfPresent(Int.self, forKey: .repairsDone) ?? 0
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        dayStats = try c.decodeIfPresent([String: DayStats].self, forKey: .dayStats) ?? [:]
        questDay = try c.decodeIfPresent(String.self, forKey: .questDay)
        questIDs = try c.decodeIfPresent([String].self, forKey: .questIDs) ?? []
        claimedQuests = try c.decodeIfPresent([String].self, forKey: .claimedQuests) ?? []
        badges = try c.decodeIfPresent([String: Date].self, forKey: .badges) ?? [:]
        examsPassed = try c.decodeIfPresent(Int.self, forKey: .examsPassed) ?? 0
        cardDirection = try c.decodeIfPresent(String.self, forKey: .cardDirection) ?? "en"
        studyStyle = try c.decodeIfPresent(String.self, forKey: .studyStyle) ?? "flip"
        autoSpeak = try c.decodeIfPresent(Bool.self, forKey: .autoSpeak) ?? false
        slowSpeech = try c.decodeIfPresent(Bool.self, forKey: .slowSpeech) ?? false
        accent = try c.decodeIfPresent(String.self, forKey: .accent) ?? "en-US"
        lastBackup = try c.decodeIfPresent(Date.self, forKey: .lastBackup)
        wordBankVersion = try c.decodeIfPresent(Int.self, forKey: .wordBankVersion) ?? 1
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

    static func previousDay(_ date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date.addingTimeInterval(-86400)
    }

    // MARK: Kartlar

    func deck(id: UUID) -> Deck? {
        decks.first { $0.id == id }
    }

    var todayCount: Int { history[Self.dayKey()] ?? 0 }
    var todayStats: DayStats { dayStats[Self.dayKey()] ?? DayStats() }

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
    var seenCount: Int { cards.filter { !$0.isNew }.count }
    var totalReviews: Int { history.values.reduce(0, +) }

    /// En çok unutulan kartlar
    var hardCards: [Card] {
        cards.filter { $0.lapses > 0 || ($0.ease < 2.0 && !$0.isNew) }
            .sorted { ($0.lapses, -$0.ease) > ($1.lapses, -$1.ease) }
    }

    func total(_ metric: KeyPath<DayStats, Int>) -> Int {
        dayStats.values.reduce(0) { $0 + $1[keyPath: metric] }
    }

    func voice(for card: Card) -> String {
        let lang = deck(id: card.deckID)?.language ?? "en"
        if lang == "en" { return accent }
        return Languages.find(lang).voice
    }

    /// Karışık modda her kart için sabit ama değişken yön
    func isReversed(_ card: Card) -> Bool {
        switch cardDirection {
        case "tr": return true
        case "mix":
            var h: UInt64 = 5381
            for b in card.id.uuidString.utf8 { h = (h &* 33) &+ UInt64(b) }
            return (h &+ UInt64(card.reps + card.lapses)) % 2 == 1
        default: return false
        }
    }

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

    /// Dün kaçırıldıysa ve öncesinde en az 2 günlük seri varsa: bugün 2 kat çalışarak kurtarılabilir
    func repairableDay(now: Date = Date()) -> String? {
        let yesterday = Self.previousDay(now)
        let key = Self.dayKey(yesterday)
        guard !metDays.contains(key), !frozenDays.contains(key) else { return nil }
        guard streakCount(endingAt: Self.previousDay(yesterday)) >= 2 else { return nil }
        return key
    }

    var brokenStreakLength: Int {
        streakCount(endingAt: Self.previousDay(Self.previousDay(Date())))
    }

    var repairTarget: Int { max(dailyGoal, 1) * 2 }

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
    mutating func review(cardID: UUID, grade: Grade, typed: Bool = false, now: Date = Date()) -> ReviewOutcome {
        var outcome = ReviewOutcome()
        guard let i = cards.firstIndex(where: { $0.id == cardID }) else { return outcome }
        let xpBefore = xp
        let key = Self.dayKey(now)
        let wasNew = cards[i].isNew
        let wasHard = cards[i].lapses > 0
        let repairDay = repairableDay(now: now)

        if wasNew { newHistory[key, default: 0] += 1 }
        Scheduler.apply(grade, to: &cards[i], now: now)
        history[key, default: 0] += 1
        if widgetRevealedCardID == cardID { widgetRevealedCardID = nil }

        var ds = dayStats[key] ?? DayStats()
        ds.reviews += 1
        if wasNew { ds.newSeen += 1 }
        if grade == .again {
            ds.again += 1
            ds.combo = 0
        } else {
            ds.correct += 1
            ds.combo += 1
            ds.bestCombo = max(ds.bestCombo, ds.combo)
            if wasHard { ds.hardCorrect += 1 }
            if typed { ds.typed += 1 }
        }
        dayStats[key] = ds
        xp += grade == .again ? 2 : (grade == .hard ? 6 : 10)

        if history[key, default: 0] >= max(dailyGoal, 1) && !metDays.contains(key) {
            metDays.append(key)
            xp += 50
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

        // Seri kurtarma: dün kaçırıldıysa bugün 2 kat hedef
        if let day = repairDay, history[key, default: 0] >= repairTarget {
            frozenDays.append(day)
            repairsDone += 1
            let s = streakCount(endingAt: now)
            bestStreak = max(bestStreak, s)
            outcome.events.append(.streakRepaired(s))
        }

        outcome.events += afterActivity(xpBefore: xpBefore)
        return outcome
    }

    /// Alıştırma modlarından gelen cevaplar (aralıklı tekrar takvimini etkilemez)
    mutating func recordPractice(_ kind: PracticeKind, correct: Bool) -> [GameEvent] {
        let xpBefore = xp
        let key = Self.dayKey()
        var ds = dayStats[key] ?? DayStats()
        if correct {
            switch kind {
            case .quiz: ds.quiz += 1
            case .blank: ds.blank += 1
            case .pron: ds.pron += 1
            case .exam: break
            }
            ds.combo += 1
            ds.bestCombo = max(ds.bestCombo, ds.combo)
            xp += 5
        } else {
            ds.combo = 0
            xp += 1
        }
        dayStats[key] = ds
        return afterActivity(xpBefore: xpBefore)
    }

    // MARK: Görev, rozet, seviye kontrolü

    mutating func ensureQuests(now: Date = Date()) {
        let today = Self.dayKey(now)
        guard questDay != today else { return }
        questDay = today
        var pool = Quests.pool(goal: dailyGoal).map(\.id).filter { $0 != "reviews" }
        if !cards.contains(where: { $0.lapses > 0 }) { pool.removeAll { $0 == "hard" } }
        if !cards.contains(where: { $0.isNew }) { pool.removeAll { $0 == "new" } }
        var rng = SeededRandom(seed: today)
        questIDs = ["reviews"] + Array(pool.shuffled(using: &rng).prefix(2))
    }

    func questProgress(_ def: QuestDef) -> Int {
        min(todayStats[keyPath: def.metric], def.target)
    }

    func isQuestClaimed(_ id: String) -> Bool {
        claimedQuests.contains("\(questDay ?? "")|\(id)")
    }

    mutating func afterActivity(xpBefore: Int) -> [GameEvent] {
        var events: [GameEvent] = []
        ensureQuests()
        let day = questDay ?? Self.dayKey()
        let stats = todayStats
        let defs = Quests.pool(goal: dailyGoal)
        for id in questIDs {
            let claimKey = "\(day)|\(id)"
            guard !claimedQuests.contains(claimKey), let def = defs.first(where: { $0.id == id }) else { continue }
            if stats[keyPath: def.metric] >= def.target {
                claimedQuests.append(claimKey)
                xp += Quests.reward
                events.append(.questDone(def.title, Quests.reward))
            }
        }
        let allKey = "\(day)|all"
        if !questIDs.isEmpty, !claimedQuests.contains(allKey),
           questIDs.allSatisfy({ claimedQuests.contains("\(day)|\($0)") }) {
            claimedQuests.append(allKey)
            xp += Quests.bonus
            events.append(.allQuestsDone(Quests.bonus))
        }
        let before = XPLevel.level(for: xpBefore)
        let after = XPLevel.level(for: xp)
        if after > before { events.append(.levelUp(after)) }
        for badge in Badges.all where badges[badge.id] == nil && badge.check(self) {
            badges[badge.id] = Date()
            events.append(.badge("\(badge.emoji) \(badge.title)"))
        }
        return events
    }

    // MARK: Seviye sınavı

    func levelProgress(_ level: CEFR) -> (done: Int, total: Int) {
        guard let deck = decks.first(where: { $0.level == level.rawValue }) else { return (0, 0) }
        let deckCards = cards.filter { $0.deckID == deck.id }
        let done = deckCards.filter { $0.reps >= 2 || $0.interval >= 7 }.count
        return (done, deckCards.count)
    }

    var examReady: Bool {
        guard let current = currentLevel, current.next != nil else { return false }
        let p = levelProgress(current)
        return p.total > 0 && Double(p.done) / Double(p.total) >= 0.6
    }

    mutating func passLevelExam() -> [GameEvent] {
        let xpBefore = xp
        guard let current = currentLevel, let next = current.next else { return [] }
        level = next.rawValue
        addLevelDeck(next)
        if let after = next.next { addLevelDeck(after) }
        examsPassed += 1
        xp += 200
        return afterActivity(xpBefore: xpBefore)
    }

    // MARK: Hazır desteler

    @discardableResult
    private mutating func appendWords(_ words: [WordBank.Word], to deckID: UUID) -> Int {
        let existing = Set(cards.map { $0.front.lowercased() })
        let base = Date()
        var added = 0
        var seen = Set<String>()
        for (i, w) in words.enumerated() {
            let k = w.0.lowercased()
            if existing.contains(k) || seen.contains(k) { continue }
            seen.insert(k)
            cards.append(Card(front: w.0, back: w.1, example: w.2, deckID: deckID,
                              created: base.addingTimeInterval(Double(i))))
            added += 1
        }
        return added
    }

    /// Hazır seviye destesini ekler; zaten olan kelimeleri tekrar eklemez
    @discardableResult
    mutating func addLevelDeck(_ level: CEFR) -> Int {
        if decks.contains(where: { $0.level == level.rawValue }) { return 0 }
        let deck = Deck(name: level.deckName, language: "en", level: level.rawValue)
        decks.append(deck)
        return appendWords(WordBank.words(for: level), to: deck.id)
    }

    @discardableResult
    mutating func addTopicDeck(_ topic: Topic) -> Int {
        if decks.contains(where: { $0.topic == topic.rawValue }) { return 0 }
        let deck = Deck(name: topic.deckName, language: "en", topic: topic.rawValue)
        decks.append(deck)
        return appendWords(WordBank.words(for: topic), to: deck.id)
    }

    /// Yeni sürümde eklenen kelimeleri mevcut hazır destelere ekler
    mutating func syncWordBank() {
        guard wordBankVersion < Self.currentWordBankVersion else { return }
        for deck in decks {
            if let l = deck.level.flatMap({ CEFR(rawValue: $0) }) {
                appendWords(WordBank.words(for: l), to: deck.id)
            } else if let t = deck.topic.flatMap({ Topic(rawValue: $0) }) {
                appendWords(WordBank.words(for: t), to: deck.id)
            }
        }
        wordBankVersion = Self.currentWordBankVersion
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

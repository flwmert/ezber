import Foundation

// MARK: - Kart (aralıklı tekrar kaydı)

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
    var right: Int = 0
    var wrong: Int = 0
    var suspended: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, front, back, example, deckID, interval, ease, reps, lapses, due, created, lastReview
        case right, wrong, suspended
    }

    var isNew: Bool { lastReview == nil }

    /// 0...4 arası kelime gücü
    var strength: Int {
        if isNew { return 0 }
        if interval >= 21 { return 4 }
        if interval >= 7 { return 3 }
        if interval >= 3 { return 2 }
        return 1
    }

    var strengthName: String {
        switch strength {
        case 0: return "Yeni"
        case 1: return "Zayıf"
        case 2: return "Gelişiyor"
        case 3: return "İyi"
        default: return "Usta"
        }
    }
}

extension Card {
    // Eski sürümlerin kayıtları da açılabilsin diye (memberwise init korunur)
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        front = try c.decode(String.self, forKey: .front)
        back = try c.decode(String.self, forKey: .back)
        example = (try? c.decodeIfPresent(String.self, forKey: .example)) ?? ""
        deckID = try c.decode(UUID.self, forKey: .deckID)
        interval = (try? c.decodeIfPresent(Int.self, forKey: .interval)) ?? 0
        ease = (try? c.decodeIfPresent(Double.self, forKey: .ease)) ?? 2.5
        reps = (try? c.decodeIfPresent(Int.self, forKey: .reps)) ?? 0
        lapses = (try? c.decodeIfPresent(Int.self, forKey: .lapses)) ?? 0
        due = (try? c.decodeIfPresent(Date.self, forKey: .due)) ?? Date()
        created = (try? c.decodeIfPresent(Date.self, forKey: .created)) ?? Date()
        lastReview = try? c.decodeIfPresent(Date.self, forKey: .lastReview)
        right = (try? c.decodeIfPresent(Int.self, forKey: .right)) ?? 0
        wrong = (try? c.decodeIfPresent(Int.self, forKey: .wrong)) ?? 0
        suspended = (try? c.decodeIfPresent(Bool.self, forKey: .suspended)) ?? false
    }
}

// MARK: - Deste

struct Deck: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    /// Öğrenilen dilin kodu (en, de, fr...)
    var language: String = "en"
    /// Kurs seviyesinin destesi ise "A1"..."C2"
    var level: String? = nil
    /// Konu kursunun destesi ise kurs kimliği
    var topic: String? = nil

    var isCustom: Bool { level == nil && topic == nil }
}

// MARK: - Puan

enum Grade: Int, Codable, CaseIterable {
    case again = 0, hard = 1, good = 2, easy = 3
}

// MARK: - Seviyeler

enum CEFR: String, CaseIterable, Codable, Identifiable, Comparable {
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
        case .a1: return "Sıfırdan ya da çok az biliyorum"
        case .a2: return "Basit cümleleri anlıyorum"
        case .b1: return "Günlük konuşmaları idare ediyorum"
        case .b2: return "Dizi ve videoları büyük ölçüde anlıyorum"
        case .c1: return "Rahat konuşuyor, akıcı okuyorum"
        case .c2: return "Neredeyse ana dili gibi"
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

    var index: Int { CEFR.allCases.firstIndex(of: self) ?? 0 }

    var next: CEFR? {
        let i = index + 1
        return i < CEFR.allCases.count ? CEFR.allCases[i] : nil
    }

    var deckName: String { "\(rawValue) · \(title)" }

    static func < (a: CEFR, b: CEFR) -> Bool { a.index < b.index }
}

// MARK: - Diller (kişisel desteler için)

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

// MARK: - Günlük sayaçlar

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
    var lessons = 0
    var xp = 0
    var listen = 0
    var perfect = 0
    var seconds = 0

    enum CodingKeys: String, CodingKey {
        case reviews, correct, again, hardCorrect, newSeen, typed, quiz, pron, blank, combo, bestCombo
        case lessons, xp, listen, perfect, seconds
    }
}

extension DayStats {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v(_ k: CodingKeys) -> Int { (try? c.decodeIfPresent(Int.self, forKey: k)) ?? 0 }
        self.init()
        reviews = v(.reviews); correct = v(.correct); again = v(.again); hardCorrect = v(.hardCorrect)
        newSeen = v(.newSeen); typed = v(.typed); quiz = v(.quiz); pron = v(.pron); blank = v(.blank)
        combo = v(.combo); bestCombo = v(.bestCombo); lessons = v(.lessons); xp = v(.xp)
        listen = v(.listen); perfect = v(.perfect); seconds = v(.seconds)
    }
}

/// Kullanıcıya gösterilen olaylar (görev, rozet, seviye...)
enum GameEvent: Equatable {
    case questDone(String, Int)
    case allQuestsDone(Int)
    case badge(String)
    case levelUp(Int)
    case streakRepaired(Int)
    case milestone(Int, Int)

    var message: String {
        switch self {
        case .questDone(let title, let gems): return "✅ Görev tamam: \(title)  +\(gems) 💎"
        case .allQuestsDone(let gems): return "🎁 Günün tüm görevleri bitti!  +\(gems) 💎"
        case .badge(let name): return "🏅 Yeni rozet: \(name)"
        case .levelUp(let level): return "⭐ Seviye atladın! Artık seviye \(level)"
        case .streakRepaired(let s): return "❤️‍🩹 Serin geri geldi: \(s) gün!"
        case .milestone(let days, let gems): return "🔥 \(days) günlük seri ödülü  +\(gems) 💎"
        }
    }

    var icon: String {
        switch self {
        case .questDone: return "✅"
        case .allQuestsDone: return "🎁"
        case .badge: return "🏅"
        case .levelUp: return "⭐"
        case .streakRepaired: return "❤️‍🩹"
        case .milestone: return "🔥"
        }
    }
}

// MARK: - Tüm uygulama verisi

struct AppData: Codable {
    static let currentSchema = 2
    static let currentWordBankVersion = 2

    var decks: [Deck] = []
    var cards: [Card] = []
    var dailyGoal: Int = 10
    var newPerDay: Int = 10
    /// "yyyy-MM-dd" -> o gün cevaplanan tekrar sayısı
    var history: [String: Int] = [:]
    var newHistory: [String: Int] = [:]
    var widgetRevealedCardID: UUID? = nil
    var reminderEnabled: Bool = false
    var reminderHour: Int = 20
    var reminderMinute: Int = 0
    var onboardingDone: Bool = false
    var level: String? = nil

    // Seri: en az bir ders yapılan günler
    var metDays: [String] = []
    var frozenDays: [String] = []
    var streakFreezes: Int = 0
    var freezeAwardedAt: Int = 0
    var bestStreak: Int = 0
    var lastStreakCheck: String? = nil
    var repairsDone: Int = 0
    var milestonesClaimed: [Int] = []

    // Oyunlaştırma
    var xp: Int = 0
    var gems: Int = 0
    var dayStats: [String: DayStats] = [:]
    var questDay: String? = nil
    var questIDs: [String] = []
    var claimedQuests: [String] = []
    var badges: [String: Date] = [:]
    var examsPassed: Int = 0
    var flags: [String] = []
    var doubleXPUntil: Date? = nil

    // Kurs ilerlemesi: ders kimliği -> yıldız (0 = atlandı)
    var completedLessons: [String: Int] = [:]
    var selectedCourse: String = "main"
    var lessonsCompleted: Int = 0
    var perfectLessons: Int = 0
    var totalAnswers: Int = 0
    var correctAnswers: Int = 0
    var studySeconds: Int = 0
    var bestQuickScore: Int = 0

    // Profil
    var name: String = ""
    var motivation: String? = nil
    var joinDate: Date = Date()
    var dailyXPGoal: Int = 20

    // Görünüm ve ayarlar
    var themeID: String = "night"
    var ownedThemes: [String] = ["night", "day", "oled"]
    var accessory: String = "none"
    var ownedAccessories: [String] = ["none"]
    var soundEffects: Bool = true
    var haptics: Bool = true
    var speakExercises: Bool = true
    var listenExercises: Bool = true
    var speakPausedUntil: Date? = nil
    var autoSpeak: Bool = true
    var slowSpeech: Bool = false
    var naturalVoice: Bool = true
    var accent: String = "en-US"

    // Bakım
    var lastBackup: Date? = nil
    var wordBankVersion: Int = 1
    var schemaVersion: Int = 1
    var lastSeenVersion: String = ""
    var pendingFirstLesson: Bool = false

    init(decks: [Deck], cards: [Card]) {
        self.decks = decks
        self.cards = cards
        self.schemaVersion = AppData.currentSchema
        self.wordBankVersion = AppData.currentWordBankVersion
        self.joinDate = Date()
    }

    enum CodingKeys: String, CodingKey {
        case decks, cards, dailyGoal, newPerDay, history, newHistory, widgetRevealedCardID
        case reminderEnabled, reminderHour, reminderMinute, onboardingDone, level
        case metDays, frozenDays, streakFreezes, freezeAwardedAt, bestStreak, lastStreakCheck, repairsDone, milestonesClaimed
        case xp, gems, dayStats, questDay, questIDs, claimedQuests, badges, examsPassed, flags, doubleXPUntil
        case completedLessons, selectedCourse, lessonsCompleted, perfectLessons, totalAnswers, correctAnswers
        case studySeconds, bestQuickScore
        case name, motivation, joinDate, dailyXPGoal
        case themeID, ownedThemes, accessory, ownedAccessories, soundEffects, haptics, speakExercises
        case listenExercises, speakPausedUntil, autoSpeak, slowSpeech, naturalVoice, accent
        case lastBackup, wordBankVersion, schemaVersion, lastSeenVersion, pendingFirstLesson
    }

    // Her alan isteğe bağlı okunur: eski sürümlerin dosyaları sorunsuz açılır
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        decks = v(.decks, [])
        cards = v(.cards, [])
        dailyGoal = v(.dailyGoal, 10)
        newPerDay = v(.newPerDay, 10)
        history = v(.history, [:])
        newHistory = v(.newHistory, [:])
        widgetRevealedCardID = try? c.decodeIfPresent(UUID.self, forKey: .widgetRevealedCardID)
        reminderEnabled = v(.reminderEnabled, false)
        reminderHour = v(.reminderHour, 20)
        reminderMinute = v(.reminderMinute, 0)
        onboardingDone = v(.onboardingDone, false)
        level = try? c.decodeIfPresent(String.self, forKey: .level)
        frozenDays = v(.frozenDays, [])
        streakFreezes = v(.streakFreezes, 0)
        freezeAwardedAt = v(.freezeAwardedAt, 0)
        bestStreak = v(.bestStreak, 0)
        lastStreakCheck = try? c.decodeIfPresent(String.self, forKey: .lastStreakCheck)
        repairsDone = v(.repairsDone, 0)
        milestonesClaimed = v(.milestonesClaimed, [])
        xp = v(.xp, 0)
        gems = v(.gems, 0)
        dayStats = v(.dayStats, [:])
        questDay = try? c.decodeIfPresent(String.self, forKey: .questDay)
        questIDs = v(.questIDs, [])
        claimedQuests = v(.claimedQuests, [])
        badges = v(.badges, [:])
        examsPassed = v(.examsPassed, 0)
        flags = v(.flags, [])
        doubleXPUntil = try? c.decodeIfPresent(Date.self, forKey: .doubleXPUntil)
        completedLessons = v(.completedLessons, [:])
        selectedCourse = v(.selectedCourse, "main")
        lessonsCompleted = v(.lessonsCompleted, 0)
        perfectLessons = v(.perfectLessons, 0)
        totalAnswers = v(.totalAnswers, 0)
        correctAnswers = v(.correctAnswers, 0)
        studySeconds = v(.studySeconds, 0)
        bestQuickScore = v(.bestQuickScore, 0)
        name = v(.name, "")
        motivation = try? c.decodeIfPresent(String.self, forKey: .motivation)
        joinDate = v(.joinDate, Date())
        dailyXPGoal = v(.dailyXPGoal, 20)
        themeID = v(.themeID, "night")
        ownedThemes = v(.ownedThemes, ["night", "day", "oled"])
        accessory = v(.accessory, "none")
        ownedAccessories = v(.ownedAccessories, ["none"])
        soundEffects = v(.soundEffects, true)
        haptics = v(.haptics, true)
        speakExercises = v(.speakExercises, true)
        listenExercises = v(.listenExercises, true)
        speakPausedUntil = try? c.decodeIfPresent(Date.self, forKey: .speakPausedUntil)
        autoSpeak = v(.autoSpeak, true)
        slowSpeech = v(.slowSpeech, false)
        naturalVoice = v(.naturalVoice, true)
        accent = v(.accent, "en-US")
        lastBackup = try? c.decodeIfPresent(Date.self, forKey: .lastBackup)
        wordBankVersion = v(.wordBankVersion, 1)
        schemaVersion = v(.schemaVersion, 1)
        lastSeenVersion = v(.lastSeenVersion, "")
        pendingFirstLesson = v(.pendingFirstLesson, false)
        if let met = try? c.decodeIfPresent([String].self, forKey: .metDays) {
            metDays = met
        } else {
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

    static func dayKey(_ date: Date = Date()) -> String { keyFormatter.string(from: date) }
    static func date(fromKey key: String) -> Date? { keyFormatter.date(from: key) }
    static func previousDay(_ date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date.addingTimeInterval(-86400)
    }

    // MARK: Temel sorgular

    func deck(id: UUID) -> Deck? { decks.first { $0.id == id } }
    var customDecks: [Deck] { decks.filter { $0.isCustom } }
    var todayStats: DayStats { dayStats[Self.dayKey()] ?? DayStats() }
    var todayXP: Int { todayStats.xp }
    var goalProgress: Double { min(1, Double(todayXP) / Double(max(dailyXPGoal, 1))) }
    var goalMet: Bool { todayXP >= dailyXPGoal }
    var currentLevel: CEFR? { level.flatMap { CEFR(rawValue: $0) } }
    var seenCards: [Card] { cards.filter { !$0.isNew } }
    var learnedCount: Int { cards.reduce(0) { $0 + ($1.isNew ? 0 : 1) } }
    var masteredCount: Int { cards.reduce(0) { $0 + ($1.interval >= 21 ? 1 : 0) } }
    var accuracy: Double { totalAnswers == 0 ? 0 : Double(correctAnswers) / Double(totalAnswers) }
    var isDoubleXP: Bool { (doubleXPUntil ?? .distantPast) > Date() }
    var speakingAllowed: Bool { speakExercises && (speakPausedUntil ?? .distantPast) < Date() }
    var displayName: String { name.trimmingCharacters(in: .whitespaces) }

    func dueCards(now: Date = Date()) -> [Card] {
        cards.filter { !$0.isNew && !$0.suspended && $0.due <= now }.sorted { $0.due < $1.due }
    }

    var dueCount: Int {
        let now = Date()
        return cards.reduce(0) { $0 + ((!$1.isNew && !$1.suspended && $1.due <= now) ? 1 : 0) }
    }

    var hardCards: [Card] {
        cards.filter { !$0.isNew && !$0.suspended && ($0.lapses > 0 || $0.wrong > $0.right) }
            .sorted { ($0.lapses + $0.wrong) > ($1.lapses + $1.wrong) }
    }

    var nextReviewDate: Date? {
        let now = Date()
        return cards.filter { !$0.isNew && !$0.suspended && $0.due > now }.map(\.due).min()
    }

    func total(_ metric: KeyPath<DayStats, Int>) -> Int {
        dayStats.values.reduce(0) { $0 + $1[keyPath: metric] }
    }

    func voice(for card: Card) -> String {
        let lang = deck(id: card.deckID)?.language ?? "en"
        return lang == "en" ? accent : Languages.find(lang).voice
    }

    /// Son 7 gün (bugün dahil); weeksAgo = 1 bir önceki 7 gün
    func lastDays(_ count: Int = 7, weeksAgo: Int = 0, now: Date = Date()) -> [(date: Date, xp: Int)] {
        var result: [(date: Date, xp: Int)] = []
        for offset in stride(from: count - 1, through: 0, by: -1) {
            guard let d = Calendar.current.date(byAdding: .day, value: -(offset + weeksAgo * count), to: now) else { continue }
            result.append((d, dayStats[Self.dayKey(d)]?.xp ?? 0))
        }
        return result
    }

    // MARK: Seri

    var todayMet: Bool { metDays.contains(Self.dayKey()) }

    /// Verilen günden geriye kesintisiz seri (dondurulan günler bozmaz ama saymaz)
    func streakCount(endingAt date: Date) -> Int {
        let met = Set(metDays)
        let frozen = Set(frozenDays)
        var day = date
        var count = 0
        var guardCounter = 0
        while guardCounter < 5000 {
            guardCounter += 1
            let key = Self.dayKey(day)
            if met.contains(key) {
                count += 1
            } else if !frozen.contains(key) {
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

    /// Kaçırılan günlerde dondurucu varsa seriyi otomatik kurtarır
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
            if !metDays.contains(key) && !frozenDays.contains(key) && streakFreezes > 0
                && streakCount(endingAt: Self.previousDay(day)) > 0 {
                frozenDays.append(key)
                streakFreezes -= 1
            }
            guard let nextDay = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = nextDay
        }
        lastStreakCheck = Self.dayKey(yesterday)
    }

    /// Dün kaçırıldıysa ve öncesinde en az 2 günlük seri varsa: bugün kurtarılabilir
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

    @discardableResult
    mutating func repairStreak() -> Int {
        guard let day = repairableDay() else { return streak }
        frozenDays.append(day)
        repairsDone += 1
        bestStreak = max(bestStreak, streak)
        return streak
    }

    static let milestones = [3, 7, 14, 30, 50, 100, 200, 365]

    var nextMilestone: Int? { Self.milestones.first { $0 > streak } }

    func weekStatus(now: Date = Date()) -> [(date: Date, met: Bool, frozen: Bool)] {
        var result: [(date: Date, met: Bool, frozen: Bool)] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            guard let d = Calendar.current.date(byAdding: .day, value: -offset, to: now) else { continue }
            let key = Self.dayKey(d)
            result.append((d, metDays.contains(key), frozenDays.contains(key)))
        }
        return result
    }

    // MARK: Görevler, rozetler, seviye

    mutating func ensureQuests(now: Date = Date()) {
        let today = Self.dayKey(now)
        guard questDay != today else { return }
        questDay = today
        var pool = Quests.pool(goalXP: dailyXPGoal).map(\.id).filter { $0 != "xp" }
        if !speakExercises { pool.removeAll { $0 == "pron" } }
        if !listenExercises { pool.removeAll { $0 == "listen" } }
        if learnedCount < 10 { pool.removeAll { $0 == "reviews" || $0 == "quiz" } }
        var rng = SeededRandom(seed: today)
        questIDs = ["xp"] + Array(pool.shuffled(using: &rng).prefix(2))
    }

    func questProgress(_ def: QuestDef) -> Int { min(todayStats[keyPath: def.metric], def.target) }
    func isQuestClaimed(_ id: String) -> Bool { claimedQuests.contains("\(questDay ?? "")|\(id)") }

    /// Görev, seviye ve rozet kontrolleri; kazanılanları olay olarak döndürür
    mutating func afterActivity(xpBefore: Int) -> [GameEvent] {
        var events: [GameEvent] = []
        ensureQuests()
        let day = questDay ?? Self.dayKey()
        let stats = todayStats
        let defs = Quests.pool(goalXP: dailyXPGoal)
        for id in questIDs {
            let claimKey = "\(day)|\(id)"
            guard !claimedQuests.contains(claimKey), let def = defs.first(where: { $0.id == id }) else { continue }
            if stats[keyPath: def.metric] >= def.target {
                claimedQuests.append(claimKey)
                gems += Quests.gemReward
                xp += Quests.xpReward
                events.append(.questDone(def.title, Quests.gemReward))
            }
        }
        let allKey = "\(day)|all"
        if !questIDs.isEmpty, !claimedQuests.contains(allKey),
           questIDs.allSatisfy({ claimedQuests.contains("\(day)|\($0)") }) {
            claimedQuests.append(allKey)
            gems += Quests.chestReward
            events.append(.allQuestsDone(Quests.chestReward))
        }
        let before = XPLevel.level(for: xpBefore)
        let after = XPLevel.level(for: xp)
        if after > before {
            gems += 20
            events.append(.levelUp(after))
        }
        for badge in Badges.all where badges[badge.id] == nil && badge.check(self) {
            badges[badge.id] = Date()
            gems += 15
            events.append(.badge("\(badge.emoji) \(badge.title)"))
        }
        return events
    }

    // MARK: Widget'tan hızlı tekrar

    mutating func widgetReview(cardID: UUID, grade: Grade, now: Date = Date()) {
        guard let i = cards.firstIndex(where: { $0.id == cardID }) else { return }
        Scheduler.apply(grade, to: &cards[i], now: now)
        if grade == .again { cards[i].wrong += 1 } else { cards[i].right += 1 }
        let key = Self.dayKey(now)
        history[key, default: 0] += 1
        var ds = dayStats[key] ?? DayStats()
        ds.reviews += 1
        ds.xp += 2
        dayStats[key] = ds
        xp += 2
        if widgetRevealedCardID == cardID { widgetRevealedCardID = nil }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

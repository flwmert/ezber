import SwiftUI

// MARK: - Egzersiz ve ders planı

enum ExerciseKind: String {
    case intro, meaning, word, listen, match, type, sentence, speak
}

struct Exercise: Identifiable {
    let id = UUID()
    var kind: ExerciseKind
    var item: LessonItem
    var options: [String] = []
    var answer: Int = 0
    var pairs: [LessonItem] = []
    var tokens: [String] = []
    var bank: [String] = []
    var isRetry = false

    /// Doğru cevabın metni (geri bildirimde gösterilir)
    var correctText: String {
        switch kind {
        case .meaning: return item.tr
        case .sentence: return tokens.joined(separator: " ")
        default: return item.en
        }
    }
}

struct LessonPlan: Identifiable {
    let id = UUID()
    let mode: LessonMode
    let title: String
    let lessonID: String?
    let items: [LessonItem]
    let exercises: [Exercise]
    let baseXP: Int
    let pool: [LessonItem]
}

enum DrillKind: String, CaseIterable, Identifiable {
    case listening, speaking, writing, weak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .listening: return "Dinleme"
        case .speaking: return "Konuşma"
        case .writing: return "Yazma"
        case .weak: return "Zor kelimeler"
        }
    }

    var emoji: String {
        switch self {
        case .listening: return "🎧"
        case .speaking: return "🎤"
        case .writing: return "✍️"
        case .weak: return "💪"
        }
    }

    var subtitle: String {
        switch self {
        case .listening: return "Duyduğunu seç"
        case .speaking: return "Söyle, Kıvı dinlesin"
        case .writing: return "Hatasız yaz"
        case .weak: return "En çok unuttukların"
        }
    }
}

// MARK: - Ders oluşturucu

enum LessonBuilder {
    static func item(_ w: Word, voice: String) -> LessonItem {
        LessonItem(key: w.key, en: w.en, tr: w.tr, emoji: w.emoji, exEN: w.exEN, exTR: w.exTR,
                   voice: voice, cardID: nil, word: w)
    }

    static func item(card: Card, voice: String) -> LessonItem {
        let w = Catalog.wordIndex[card.front.lowercased()]
        let example = card.example.isEmpty ? (w?.exEN ?? "") : card.example
        let exTR = (w != nil && example == w?.exEN) ? (w?.exTR ?? "") : ""
        return LessonItem(key: card.id.uuidString, en: card.front, tr: card.back, emoji: w?.emoji ?? "",
                          exEN: example, exTR: exTR, voice: voice, cardID: card.id, word: w)
    }

    /// Yanlış şıklar için kelime havuzu
    static func makePool(_ items: [LessonItem], voice: String) -> [LessonItem] {
        var result = items
        var keys = Set(items.map { $0.en.lowercased() })
        var candidates: [Word] = []
        let levels = Set(items.compactMap { $0.word?.level })
        for l in levels { candidates += Catalog.words(level: l) }
        if candidates.isEmpty, let cid = items.first?.word?.courseID {
            candidates = Catalog.course(cid).units.flatMap { $0.words }
        }
        if candidates.isEmpty { candidates = Catalog.words(level: .a1) + Catalog.words(level: .a2) }
        for w in candidates.shuffled().prefix(40) where !keys.contains(w.key) {
            keys.insert(w.key)
            result.append(item(w, voice: voice))
        }
        return result
    }

    static func choice(_ correct: String, from candidates: [String], count: Int = 4) -> ([String], Int) {
        var seen: Set<String> = [correct.lowercased()]
        var others: [String] = []
        for c in candidates.shuffled() where !seen.contains(c.lowercased()) {
            seen.insert(c.lowercased())
            others.append(c)
            if others.count == count - 1 { break }
        }
        var options = [correct] + others
        options.shuffle()
        return (options, options.firstIndex(of: correct) ?? 0)
    }

    // MARK: Egzersiz üreticileri

    static func makeIntro(_ it: LessonItem) -> Exercise { Exercise(kind: .intro, item: it) }

    static func makeMeaning(_ it: LessonItem, pool: [LessonItem]) -> Exercise {
        let (o, a) = choice(it.tr, from: pool.map(\.tr))
        return Exercise(kind: .meaning, item: it, options: o, answer: a)
    }

    static func makeWord(_ it: LessonItem, pool: [LessonItem]) -> Exercise {
        let (o, a) = choice(it.en, from: pool.map(\.en))
        return Exercise(kind: .word, item: it, options: o, answer: a)
    }

    static func makeListen(_ it: LessonItem, pool: [LessonItem]) -> Exercise {
        let (o, a) = choice(it.en, from: pool.map(\.en))
        return Exercise(kind: .listen, item: it, options: o, answer: a)
    }

    static func makeMatch(_ items: [LessonItem]) -> Exercise? {
        // Aynı anlama sahip iki kelime eşleştirmede kafa karıştırmasın
        var seenTR = Set<String>()
        var seenEN = Set<String>()
        let unique = items.filter {
            seenTR.insert($0.tr.lowercased()).inserted && seenEN.insert($0.en.lowercased()).inserted
        }
        let pairs = Array(unique.prefix(5))
        guard pairs.count >= 3, let first = pairs.first else { return nil }
        return Exercise(kind: .match, item: first, pairs: pairs)
    }

    static func makeType(_ it: LessonItem) -> Exercise { Exercise(kind: .type, item: it) }

    static func makeSpeak(_ it: LessonItem) -> Exercise { Exercise(kind: .speak, item: it) }

    static func makeSentence(_ it: LessonItem, pool: [LessonItem]) -> Exercise? {
        let tokens = TextMatch.tokens(it.exEN)
        guard tokens.count >= 3, tokens.count <= 10 else { return nil }
        let lower = Set(tokens.map { $0.lowercased() })
        var extra: [String] = []
        for p in pool.shuffled() where p.key != it.key {
            if let t = TextMatch.tokens(p.exEN).shuffled().first(where: { tok in
                !lower.contains(tok.lowercased()) && !extra.contains(where: { $0.lowercased() == tok.lowercased() })
            }) {
                extra.append(t)
            }
            if extra.count >= 3 { break }
        }
        return Exercise(kind: .sentence, item: it, tokens: tokens, bank: (tokens + extra).shuffled())
    }

    /// Yanlış cevaplanan egzersizi dersin sonuna, karıştırılmış haliyle ekler
    static func retry(_ ex: Exercise, pool: [LessonItem]) -> Exercise {
        var copy: Exercise
        switch ex.kind {
        case .meaning: copy = makeMeaning(ex.item, pool: pool)
        case .word: copy = makeWord(ex.item, pool: pool)
        case .listen: copy = makeListen(ex.item, pool: pool)
        case .sentence:
            copy = Exercise(kind: .sentence, item: ex.item, tokens: ex.tokens, bank: ex.bank.shuffled())
        default:
            copy = Exercise(kind: ex.kind, item: ex.item, options: ex.options, answer: ex.answer,
                            pairs: ex.pairs, tokens: ex.tokens, bank: ex.bank)
        }
        copy.isRetry = true
        return copy
    }

    // MARK: Ders türleri

    static func learn(_ lesson: CourseLesson, course: Course, data: AppData) -> LessonPlan {
        let voice = data.accent
        let items = lesson.words.map { item($0, voice: voice) }
        let pool = makePool(items, voice: voice)
        let listen = data.listenExercises
        var ex: [Exercise] = []
        for (i, it) in items.enumerated() {
            ex.append(makeIntro(it))
            ex.append(i % 2 == 1 && listen ? makeListen(it, pool: pool) : makeMeaning(it, pool: pool))
            if i == 2, let m = makeMatch(Array(items.prefix(3))) { ex.append(m) }
        }
        for (i, it) in items.shuffled().enumerated() {
            switch i % 3 {
            case 0: ex.append(makeSentence(it, pool: pool) ?? makeWord(it, pool: pool))
            case 1: ex.append(makeType(it))
            default: ex.append(listen ? makeListen(it, pool: pool) : makeWord(it, pool: pool))
            }
        }
        if items.count >= 4, let m = makeMatch(items.shuffled()) { ex.append(m) }
        if data.speakingAllowed, let it = items.randomElement() { ex.append(makeSpeak(it)) }
        let unitTitle = course.unit(lesson.unitID)?.title ?? ""
        return LessonPlan(mode: .learn, title: "\(unitTitle) · Ders \(lesson.number)", lessonID: lesson.id,
                          items: items, exercises: ex, baseXP: 15, pool: pool)
    }

    /// Ünite testi ya da "buraya atla" testi: tanıtım yok, daha zor sorular
    static func test(words: [Word], title: String, lessonID: String, mode: LessonMode, data: AppData) -> LessonPlan {
        let voice = data.accent
        let chosen = mode == .skipTest ? Array(words.shuffled().prefix(10)) : words
        let items = chosen.map { item($0, voice: voice) }
        let pool = makePool(items, voice: voice)
        let listen = data.listenExercises
        var ex: [Exercise] = []
        for (i, it) in items.shuffled().enumerated() {
            switch i % 4 {
            case 0: ex.append(makeType(it))
            case 1: ex.append(makeSentence(it, pool: pool) ?? makeMeaning(it, pool: pool))
            case 2: ex.append(listen ? makeListen(it, pool: pool) : makeWord(it, pool: pool))
            default: ex.append(makeMeaning(it, pool: pool))
            }
            if i == 4, let m = makeMatch(Array(items.shuffled().prefix(5))) { ex.append(m) }
        }
        return LessonPlan(mode: mode, title: title, lessonID: lessonID, items: items, exercises: ex,
                          baseXP: mode == .skipTest ? 30 : 25, pool: pool)
    }

    /// Kartlardan karışık egzersiz (tekrar, kişisel deste, zor kelimeler)
    static func mixed(cards: [Card], mode: LessonMode, title: String, data: AppData, baseXP: Int) -> LessonPlan? {
        guard cards.count >= 2 else { return nil }
        let items = cards.map { item(card: $0, voice: data.voice(for: $0)) }
        var pool = makePool(items, voice: data.accent)
        if cards.contains(where: { data.deck(id: $0.deckID)?.isCustom == true }) {
            pool = items + data.cards.filter { c in cards.contains { $0.deckID == c.deckID } && !cards.contains(c) }
                .prefix(30).map { item(card: $0, voice: data.voice(for: $0)) }
        }
        let listen = data.listenExercises
        var ex: [Exercise] = []
        for (i, card) in cards.enumerated() {
            let it = items[i]
            if card.isNew { ex.append(makeIntro(it)) }
            switch card.strength {
            case 0, 1:
                ex.append(i % 2 == 0 || !listen ? makeMeaning(it, pool: pool) : makeListen(it, pool: pool))
            case 2:
                ex.append(i % 2 == 0 ? makeType(it) : (makeSentence(it, pool: pool) ?? makeWord(it, pool: pool)))
            default:
                ex.append(i % 3 == 0 ? (makeSentence(it, pool: pool) ?? makeType(it)) : makeType(it))
            }
            if i == 3, let m = makeMatch(Array(items.prefix(5))) { ex.append(m) }
        }
        if data.speakingAllowed, cards.count >= 5, let it = items.randomElement() { ex.append(makeSpeak(it)) }
        return LessonPlan(mode: mode, title: title, lessonID: nil, items: items, exercises: ex, baseXP: baseXP, pool: pool)
    }

    static func review(data: AppData) -> LessonPlan? {
        let due = Array(data.dueCards().prefix(12))
        return mixed(cards: due, mode: .review, title: "Tekrar zamanı", data: data, baseXP: 10 + min(10, due.count))
    }

    static func custom(deckID: UUID, data: AppData) -> LessonPlan? {
        let deckCards = data.cards.filter { $0.deckID == deckID && !$0.suspended }
        let due = deckCards.filter { !$0.isNew && $0.due <= Date() }.sorted { $0.due < $1.due }
        let fresh = deckCards.filter { $0.isNew }.sorted { $0.created < $1.created }
        var chosen = Array(due.prefix(8)) + Array(fresh.prefix(5))
        if chosen.count < 4 {
            let extra = deckCards.filter { c in !chosen.contains(c) }.shuffled()
            chosen += extra.prefix(8 - chosen.count)
        }
        let name = data.deck(id: deckID)?.name ?? "Destem"
        return mixed(cards: chosen, mode: .custom, title: name, data: data, baseXP: 10)
    }

    static func drill(_ kind: DrillKind, data: AppData) -> LessonPlan? {
        let source: [Card]
        switch kind {
        case .weak: source = Array(data.hardCards.prefix(10))
        default: source = Array(data.seenCards.filter { !$0.suspended }.shuffled().prefix(kind == .speaking ? 6 : 10))
        }
        guard source.count >= 4 else { return nil }
        let items = source.map { item(card: $0, voice: data.voice(for: $0)) }
        let pool = makePool(items, voice: data.accent)
        var ex: [Exercise] = []
        switch kind {
        case .listening: ex = items.map { makeListen($0, pool: pool) }
        case .speaking: ex = items.map { makeSpeak($0) }
        case .writing: ex = items.map { makeType($0) }
        case .weak:
            for (i, it) in items.enumerated() {
                ex.append(i % 2 == 0 ? makeType(it) : makeMeaning(it, pool: pool))
            }
            if let m = makeMatch(Array(items.prefix(5))) { ex.append(m) }
        }
        return LessonPlan(mode: kind == .weak ? .review : .practice, title: "\(kind.emoji) \(kind.title)",
                          lessonID: nil, items: items, exercises: ex, baseXP: 10, pool: pool)
    }
}

// MARK: - Ders oturumu (durum makinesi)

@MainActor
final class LessonSession: ObservableObject {
    enum Phase: Equatable { case answering, feedback, finished }

    let plan: LessonPlan
    let total: Int
    @Published private(set) var queue: [Exercise]
    @Published private(set) var index = 0
    @Published var phase: Phase = .answering
    @Published private(set) var lastCorrect = true
    @Published private(set) var lastTypo: String? = nil
    @Published private(set) var combo = 0
    @Published private(set) var done = 0
    @Published var comboBanner: Int? = nil

    private(set) var mistakes: [String: Int] = [:]
    private(set) var gradable = 0
    private(set) var firstTry = 0
    private(set) var listenOK = 0
    private(set) var speakOK = 0
    private(set) var typedOK = 0
    private(set) var bestCombo = 0
    private var speakDisabled = false
    private let started = Date()

    init(plan: LessonPlan) {
        self.plan = plan
        self.queue = plan.exercises
        self.total = plan.exercises.count
    }

    var current: Exercise? { index < queue.count ? queue[index] : nil }
    var progress: Double { total == 0 ? 1 : Double(done) / Double(total) }

    func report(correct: Bool, typoOf: String? = nil, showFeedback: Bool = true) {
        guard let ex = current, phase == .answering else { return }
        if ex.kind == .intro {
            done += 1
            next()
            return
        }
        if !ex.isRetry { gradable += 1 }
        lastCorrect = correct
        lastTypo = typoOf
        if correct {
            if !ex.isRetry { firstTry += 1 }
            done += 1
            combo += 1
            bestCombo = max(bestCombo, combo)
            switch ex.kind {
            case .listen: listenOK += 1
            case .speak: speakOK += 1
            case .type: typedOK += 1
            default: break
            }
            if [3, 5, 10, 15, 20, 30].contains(combo) { comboBanner = combo }
        } else {
            combo = 0
            if ex.kind != .match { mistakes[ex.item.key, default: 0] += 1 }
            if ex.kind == .match || ex.kind == .speak {
                done += 1
            } else {
                queue.append(LessonBuilder.retry(ex, pool: plan.pool))
            }
        }
        if showFeedback { phase = .feedback } else { next() }
    }

    func next() {
        var i = index + 1
        while i < queue.count, queue[i].kind == .speak, speakDisabled {
            done += 1
            i += 1
        }
        if i < queue.count {
            index = i
            phase = .answering
        } else {
            phase = .finished
        }
    }

    /// "Şu an konuşamıyorum": bu dersteki konuşma sorularını atla
    func skipSpeaking() {
        guard let ex = current, ex.kind == .speak else { return }
        speakDisabled = true
        done += 1
        next()
    }

    func outcome() -> LessonOutcome {
        let results = plan.items.map { ItemResult(item: $0, mistakes: mistakes[$0.key] ?? 0) }
        return LessonOutcome(mode: plan.mode, lessonID: plan.lessonID, results: results,
                             gradable: gradable, firstTry: firstTry,
                             seconds: Int(Date().timeIntervalSince(started)),
                             listen: listenOK, speak: speakOK, typed: typedOK, quiz: 0,
                             bestCombo: bestCombo, baseXP: plan.baseXP)
    }
}

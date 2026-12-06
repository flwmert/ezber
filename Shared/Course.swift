import Foundation

// MARK: - Kurs yapısı

struct Word: Hashable, Identifiable {
    let key: String
    let en: String
    let tr: String
    let emoji: String
    let exEN: String
    let exTR: String
    let level: CEFR?
    let courseID: String
    var id: String { key }
}

struct CourseLesson: Identifiable, Hashable {
    let id: String
    let unitID: String
    let number: Int
    let isTest: Bool
    let words: [Word]
}

struct CourseUnit: Identifiable {
    let id: String
    let index: Int
    let number: Int
    let title: String
    let emoji: String
    let level: CEFR?
    let words: [Word]
    let lessons: [CourseLesson]
}

struct Course: Identifiable {
    let id: String
    let title: String
    let emoji: String
    let subtitle: String
    let units: [CourseUnit]
    let lessons: [CourseLesson]
    var wordCount: Int { units.reduce(0) { $0 + $1.words.count } }
    func unit(_ id: String) -> CourseUnit? { units.first { $0.id == id } }
}

enum Catalog {
    static let courses: [Course] = build()
    static var main: Course { courses[0] }

    static func course(_ id: String) -> Course {
        courses.first { $0.id == id } ?? courses[0]
    }

    static let wordIndex: [String: Word] = {
        var d: [String: Word] = [:]
        for c in courses {
            for u in c.units {
                for w in u.words where d[w.key] == nil { d[w.key] = w }
            }
        }
        return d
    }()

    static func unit(_ id: String) -> (course: Course, unit: CourseUnit)? {
        for c in courses {
            if let u = c.unit(id) { return (c, u) }
        }
        return nil
    }

    static func words(level: CEFR) -> [Word] {
        main.units.filter { $0.level == level }.flatMap { $0.words }
    }

    /// Motivasyona göre önerilen konu kursu
    static func suggestedCourse(for motivation: String?) -> String? {
        switch motivation {
        case "travel": return "travel"
        case "career": return "business"
        case "games": return "gaming"
        case "series": return "idioms"
        case "self": return "phrasal"
        default: return nil
        }
    }

    private static func build() -> [Course] {
        var result = [parse(id: "main", title: "İngilizce", emoji: "🇬🇧",
                            subtitle: "A1'den C2'ye ana kurs", text: ContentData.main)]
        for t in ContentData.topics {
            result.append(parse(id: t.id, title: t.title, emoji: t.emoji, subtitle: t.subtitle, text: t.text))
        }
        return result
    }

    private static func parse(id: String, title: String, emoji: String, subtitle: String, text: String) -> Course {
        var units: [CourseUnit] = []
        var level: CEFR? = nil
        var header: (id: String, title: String, emoji: String, level: CEFR?)? = nil
        var words: [Word] = []

        func flush() {
            guard let h = header, !words.isEmpty else { return }
            let number = Int(h.id.split(separator: "-").last ?? "") ?? (units.count + 1)
            units.append(CourseUnit(id: h.id, index: units.count, number: number, title: h.title, emoji: h.emoji,
                                    level: h.level, words: words, lessons: makeLessons(unitID: h.id, words: words)))
        }

        for raw in text.split(separator: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map { String($0) }
            if line.hasPrefix("@") {
                flush()
                header = nil
                words = []
                level = CEFR(rawValue: String(parts[0].dropFirst()))
            } else if line.hasPrefix("#") {
                flush()
                words = []
                header = (String(parts[0].dropFirst()),
                          parts.count > 1 ? parts[1] : "",
                          parts.count > 2 ? parts[2] : "📘",
                          level)
            } else if parts.count >= 2 {
                let en = parts[0]
                words.append(Word(key: en.lowercased(), en: en, tr: parts[1],
                                  emoji: parts.count > 2 ? parts[2] : "",
                                  exEN: parts.count > 3 ? parts[3] : "",
                                  exTR: parts.count > 4 ? parts[4] : "",
                                  level: level, courseID: id))
            }
        }
        flush()
        return Course(id: id, title: title, emoji: emoji, subtitle: subtitle,
                      units: units, lessons: units.flatMap { $0.lessons })
    }

    /// Üniteyi 4-5 kelimelik derslere böler, sonuna ünite testi ekler
    private static func makeLessons(unitID: String, words: [Word]) -> [CourseLesson] {
        let n = words.count
        let count = max(1, Int((Double(n) / 5.0).rounded(.up)))
        var lessons: [CourseLesson] = []
        var start = 0
        for i in 0..<count {
            let size = n / count + (i < n % count ? 1 : 0)
            let slice = Array(words[start..<min(n, start + size)])
            start += size
            lessons.append(CourseLesson(id: "\(unitID)-L\(i + 1)", unitID: unitID, number: i + 1, isTest: false, words: slice))
        }
        lessons.append(CourseLesson(id: "\(unitID)-T", unitID: unitID, number: count + 1, isTest: true, words: words))
        return lessons
    }
}

// MARK: - Ders öğesi ve sonuçlar

/// Bir derste sorulan kelime (kurs kelimesi ya da kişisel deste kartı)
struct LessonItem: Identifiable, Hashable {
    let key: String
    let en: String
    let tr: String
    let emoji: String
    let exEN: String
    let exTR: String
    let voice: String
    let cardID: UUID?
    let word: Word?
    var id: String { key }
}

enum LessonMode: String {
    case learn, test, skipTest, review, practice, custom, quick
}

struct ItemResult {
    let item: LessonItem
    let mistakes: Int
}

struct LessonOutcome {
    var mode: LessonMode
    var lessonID: String?
    var results: [ItemResult]
    var gradable: Int
    var firstTry: Int
    var seconds: Int
    var listen: Int = 0
    var speak: Int = 0
    var typed: Int = 0
    var quiz: Int = 0
    var bestCombo: Int = 0
    var baseXP: Int

    var accuracy: Double { gradable == 0 ? 1 : Double(firstTry) / Double(gradable) }
}

struct LessonReward {
    var xp = 0
    var gems = 0
    var stars = 0
    var accuracy: Double = 1
    var seconds = 0
    var perfect = false
    var passed = true
    var streakBefore = 0
    var streakAfter = 0
    var streakExtended = false
    var goalReached = false
    var newWords = 0
    var events: [GameEvent] = []
}

// MARK: - Kurs ilerlemesi

extension AppData {
    func currentLesson(in course: Course) -> CourseLesson? {
        course.lessons.first { completedLessons[$0.id] == nil }
    }

    func isUnlocked(_ lesson: CourseLesson, in course: Course) -> Bool {
        completedLessons[lesson.id] != nil || currentLesson(in: course)?.id == lesson.id
    }

    func progress(of course: Course) -> Double {
        guard !course.lessons.isEmpty else { return 0 }
        let done = course.lessons.reduce(0) { $0 + (completedLessons[$1.id] != nil ? 1 : 0) }
        return Double(done) / Double(course.lessons.count)
    }

    func doneLessons(in unit: CourseUnit) -> Int {
        unit.lessons.reduce(0) { $0 + (completedLessons[$1.id] != nil ? 1 : 0) }
    }

    func isStarted(_ unit: CourseUnit) -> Bool { doneLessons(in: unit) > 0 }

    /// Bildiği kabul edilen kelimeler: çalışılmış kartlar + atlanan ünitelerdeki kelimeler
    func knownKeys() -> Set<String> {
        var keys = Set(cards.filter { !$0.isNew }.map { $0.front.lowercased() })
        for course in Catalog.courses {
            for lesson in course.lessons where !lesson.isTest && completedLessons[lesson.id] == 0 {
                for w in lesson.words { keys.insert(w.key) }
            }
        }
        return keys
    }

    mutating func skipUnits(through unitID: String, in course: Course) {
        for unit in course.units {
            for lesson in unit.lessons where completedLessons[lesson.id] == nil {
                completedLessons[lesson.id] = 0
            }
            if unit.id == unitID { break }
        }
    }

    mutating func skipLevels(below level: CEFR) {
        for unit in Catalog.main.units {
            guard let l = unit.level, l < level else { continue }
            for lesson in unit.lessons where completedLessons[lesson.id] == nil {
                completedLessons[lesson.id] = 0
            }
        }
    }

    /// Kurs kelimesinin kartının konacağı deste
    mutating func deckID(for word: Word) -> UUID {
        if word.courseID == "main", let lvl = word.level {
            if let d = decks.first(where: { $0.level == lvl.rawValue }) { return d.id }
            let d = Deck(name: lvl.deckName, language: "en", level: lvl.rawValue)
            decks.append(d)
            return d.id
        }
        if let d = decks.first(where: { $0.topic == word.courseID }) { return d.id }
        let d = Deck(name: Catalog.course(word.courseID).title, language: "en", topic: word.courseID)
        decks.append(d)
        return d.id
    }

    // MARK: Ders sonucu

    mutating func applyLesson(_ o: LessonOutcome, now: Date = Date()) -> LessonReward {
        var r = LessonReward()
        let xpBefore = xp
        let gemsBefore = gems
        let key = Self.dayKey(now)
        let hadLessonToday = metDays.contains(key)
        let goalBefore = (dayStats[key]?.xp ?? 0) >= dailyXPGoal
        let repairDay = repairableDay(now: now)

        r.streakBefore = streak
        r.accuracy = o.accuracy
        r.seconds = o.seconds
        r.perfect = o.gradable > 0 && o.firstTry == o.gradable
        r.stars = o.accuracy >= 0.95 ? 3 : (o.accuracy >= 0.75 ? 2 : 1)
        r.passed = o.mode != .skipTest || o.accuracy >= 0.8

        var ds = dayStats[key] ?? DayStats()

        // Aralıklı tekrar kayıtları
        let updatesSRS = o.mode == .learn || o.mode == .test || o.mode == .review || o.mode == .custom
        if updatesSRS {
            var index: [String: Int] = [:]
            for (i, c) in cards.enumerated() where index[c.front.lowercased()] == nil {
                index[c.front.lowercased()] = i
            }
            for res in o.results {
                var idx: Int? = nil
                if let id = res.item.cardID { idx = cards.firstIndex { $0.id == id } }
                if idx == nil, let i = index[res.item.en.lowercased()] { idx = i }
                if idx == nil, let w = res.item.word, o.mode == .learn || o.mode == .test {
                    let deck = deckID(for: w)
                    cards.append(Card(front: w.en, back: w.tr, example: w.exEN, deckID: deck))
                    idx = cards.count - 1
                    index[w.key] = idx
                }
                guard let i = idx else { continue }
                let grade: Grade = res.mistakes == 0 ? .good : (res.mistakes == 1 ? .hard : .again)
                let isNewCard = cards[i].isNew
                // Ders/test tekrarında hatasız cevap, takvimi gereksiz yere ileri atmasın
                if !isNewCard && (o.mode == .learn || o.mode == .test) && res.mistakes == 0 { continue }
                if isNewCard {
                    r.newWords += 1
                    ds.newSeen += 1
                    newHistory[key, default: 0] += 1
                }
                let wasLapsed = cards[i].lapses > 0
                Scheduler.apply(grade, to: &cards[i], now: now)
                if res.mistakes == 0 { cards[i].right += 1 } else { cards[i].wrong += res.mistakes }
                history[key, default: 0] += 1
                if o.mode == .review || o.mode == .custom { ds.reviews += 1 }
                if wasLapsed && grade != .again { ds.hardCorrect += 1 }
            }
        }

        // Ders tamamlama
        if let id = o.lessonID {
            switch o.mode {
            case .learn, .test:
                completedLessons[id] = max(completedLessons[id] ?? 0, r.stars)
            case .skipTest:
                if r.passed, let found = Catalog.unit(id) {
                    skipUnits(through: id, in: found.course)
                    examsPassed += 1
                }
            default:
                break
            }
        }

        // XP
        var gained = o.baseXP + (r.perfect && o.mode != .quick ? 5 : 0)
        if !r.passed { gained = max(5, o.baseXP / 3) }
        if isDoubleXP { gained *= 2 }
        xp += gained
        r.xp = gained

        ds.xp += gained
        ds.lessons += 1
        ds.listen += o.listen
        ds.pron += o.speak
        ds.typed += o.typed
        ds.quiz += o.quiz
        ds.correct += o.firstTry
        ds.again += max(0, o.gradable - o.firstTry)
        ds.bestCombo = max(ds.bestCombo, o.bestCombo)
        ds.seconds += o.seconds
        if r.perfect && o.mode != .quick {
            ds.perfect += 1
            perfectLessons += 1
        }
        dayStats[key] = ds

        lessonsCompleted += 1
        totalAnswers += o.gradable
        correctAnswers += o.firstTry
        studySeconds += o.seconds
        r.goalReached = !goalBefore && ds.xp >= dailyXPGoal

        // Elmas
        gems += 5 + (r.perfect ? 5 : 0) + (r.goalReached ? 10 : 0)

        // Seri
        if !hadLessonToday {
            metDays.append(key)
            r.streakExtended = true
        }
        if let day = repairDay, ds.lessons >= 3, !frozenDays.contains(day) {
            frozenDays.append(day)
            repairsDone += 1
            r.events.append(.streakRepaired(streakCount(endingAt: now)))
        }
        r.streakAfter = streak
        bestStreak = max(bestStreak, r.streakAfter)
        for m in Self.milestones where r.streakAfter >= m && !milestonesClaimed.contains(m) {
            milestonesClaimed.append(m)
            let bonus = m >= 100 ? 100 : (m >= 30 ? 50 : 20)
            gems += bonus
            r.events.append(.milestone(m, bonus))
        }

        // Saate bağlı rozet bayrakları
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 5, !flags.contains("night") { flags.append("night") }
        if (5..<8).contains(hour), !flags.contains("early") { flags.append("early") }

        r.events += afterActivity(xpBefore: xpBefore)
        r.gems = gems - gemsBefore
        return r
    }

    // MARK: Sürüm geçişi

    mutating func migrateIfNeeded() {
        if wordBankVersion < Self.currentWordBankVersion { wordBankVersion = Self.currentWordBankVersion }
        guard schemaVersion < Self.currentSchema else { return }

        // 1.x'teki hazır destelerin hiç görülmemiş kartları artık derslerle tanıtılıyor
        let prebuilt = Set(decks.filter { !$0.isCustom }.map(\.id))
        cards.removeAll { prebuilt.contains($0.deckID) && $0.isNew }
        let usedDecks = Set(cards.map(\.deckID))
        decks.removeAll { !$0.isCustom && !usedDecks.contains($0.id) }

        // Seviye testi sonucu: alt seviyeler atlanmış sayılır
        if let l = currentLevel { skipLevels(below: l) }

        // Bütün kelimeleri zaten çalışılmış dersler tamamlanmış sayılır
        let seen = Set(cards.filter { !$0.isNew }.map { $0.front.lowercased() })
        for course in Catalog.courses {
            for unit in course.units {
                var allLearnDone = true
                for lesson in unit.lessons where !lesson.isTest {
                    if completedLessons[lesson.id] == nil && lesson.words.allSatisfy({ seen.contains($0.key) }) {
                        completedLessons[lesson.id] = 1
                    }
                    if completedLessons[lesson.id] == nil { allLearnDone = false }
                }
                if allLearnDone, let test = unit.lessons.last, test.isTest, completedLessons[test.id] == nil,
                   unit.words.allSatisfy({ seen.contains($0.key) }) {
                    completedLessons[test.id] = 1
                }
            }
        }

        dailyXPGoal = 20
        if gems < 200 { gems = 200 }
        questDay = nil
        questIDs = []
        autoSpeak = true
        schemaVersion = Self.currentSchema
    }
}

import Foundation

// MARK: - XP seviyesi

enum XPLevel {
    /// Seviye n'ye ulaşmak için gereken toplam XP: 0, 100, 300, 600, 1000, ...
    static func threshold(_ level: Int) -> Int { 50 * level * (level - 1) }

    static func level(for xp: Int) -> Int {
        var l = 1
        while xp >= threshold(l + 1) { l += 1 }
        return l
    }

    /// (seviye, bu seviyede kazanılan, sonraki seviyeye gereken)
    static func progress(_ xp: Int) -> (level: Int, current: Int, needed: Int) {
        let l = level(for: xp)
        let start = threshold(l)
        let end = threshold(l + 1)
        return (l, xp - start, end - start)
    }
}

// MARK: - Günlük görevler

struct QuestDef {
    let id: String
    let emoji: String
    let title: String
    let target: Int
    let metric: KeyPath<DayStats, Int>
}

enum Quests {
    static let reward = 30
    static let bonus = 50

    static func pool(goal: Int) -> [QuestDef] {
        let reviewTarget = max(goal, 10)
        return [
            QuestDef(id: "reviews", emoji: "📚", title: "\(reviewTarget) kart çalış", target: reviewTarget, metric: \.reviews),
            QuestDef(id: "correct", emoji: "✅", title: "15 kartı doğru bil", target: 15, metric: \.correct),
            QuestDef(id: "hard", emoji: "💪", title: "3 zor kartı bil", target: 3, metric: \.hardCorrect),
            QuestDef(id: "new", emoji: "🌱", title: "5 yeni kelime öğren", target: 5, metric: \.newSeen),
            QuestDef(id: "quiz", emoji: "⚡", title: "Hızlı turda 8 doğru yap", target: 8, metric: \.quiz),
            QuestDef(id: "typed", emoji: "⌨️", title: "Yazarak 5 kelime bil", target: 5, metric: \.typed),
            QuestDef(id: "pron", emoji: "🎤", title: "5 kelimeyi doğru telaffuz et", target: 5, metric: \.pron),
            QuestDef(id: "blank", emoji: "✏️", title: "Boşluk doldurmada 6 doğru", target: 6, metric: \.blank),
            QuestDef(id: "combo", emoji: "🔗", title: "Arka arkaya 10 doğru", target: 10, metric: \.bestCombo),
        ]
    }
}

/// Aynı gün herkese aynı görevleri vermek için tarihe bağlı rastgele sayı üreteci
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: String) {
        var h: UInt64 = 1469598103934665603
        for b in seed.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        state = h
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// MARK: - Rozetler

struct BadgeDef {
    let id: String
    let emoji: String
    let title: String
    let detail: String
    let check: (AppData) -> Bool
}

enum Badges {
    static let all: [BadgeDef] = [
        BadgeDef(id: "first_review", emoji: "🐣", title: "İlk adım", detail: "İlk kartını çalış") { $0.totalReviews >= 1 },
        BadgeDef(id: "reviews_100", emoji: "💯", title: "Yüzlük", detail: "100 tekrar yap") { $0.totalReviews >= 100 },
        BadgeDef(id: "reviews_1000", emoji: "🏋️", title: "Bin tekrar", detail: "1000 tekrar yap") { $0.totalReviews >= 1000 },
        BadgeDef(id: "seen_50", emoji: "📚", title: "Kelime avcısı", detail: "50 farklı kelime çalış") { $0.seenCount >= 50 },
        BadgeDef(id: "seen_250", emoji: "🧠", title: "Kelime ustası", detail: "250 farklı kelime çalış") { $0.seenCount >= 250 },
        BadgeDef(id: "seen_1000", emoji: "🏛️", title: "Yaşayan sözlük", detail: "1000 farklı kelime çalış") { $0.seenCount >= 1000 },
        BadgeDef(id: "learned_25", emoji: "🎓", title: "Kalıcı hafıza", detail: "25 kelimeyi 3+ haftalık aralığa taşı") { $0.learnedCount >= 25 },
        BadgeDef(id: "streak_3", emoji: "🔥", title: "Isınma turu", detail: "3 günlük seri") { $0.bestStreak >= 3 },
        BadgeDef(id: "streak_7", emoji: "🔥", title: "Bir hafta", detail: "7 günlük seri") { $0.bestStreak >= 7 },
        BadgeDef(id: "streak_30", emoji: "🌋", title: "Bir ay", detail: "30 günlük seri") { $0.bestStreak >= 30 },
        BadgeDef(id: "streak_100", emoji: "☄️", title: "Efsane seri", detail: "100 günlük seri") { $0.bestStreak >= 100 },
        BadgeDef(id: "perfect_day", emoji: "✨", title: "Kusursuz gün", detail: "Hedefini hiç 'Bilemedim' demeden tamamla") { data in
            data.dayStats.values.contains { $0.reviews >= max(data.dailyGoal, 1) && $0.again == 0 }
        },
        BadgeDef(id: "xp_1000", emoji: "⭐", title: "Bin XP", detail: "1000 XP topla") { $0.xp >= 1000 },
        BadgeDef(id: "xp_10000", emoji: "🌟", title: "On bin XP", detail: "10.000 XP topla") { $0.xp >= 10000 },
        BadgeDef(id: "quests_10", emoji: "🎯", title: "Görev avcısı", detail: "10 günlük görev tamamla") { data in
            data.claimedQuests.filter { !$0.hasSuffix("|all") }.count >= 10
        },
        BadgeDef(id: "quiz_100", emoji: "⚡", title: "Şimşek", detail: "Hızlı turda toplam 100 doğru") { $0.total(\.quiz) >= 100 },
        BadgeDef(id: "pron_20", emoji: "🎤", title: "Bülbül", detail: "20 kelimeyi doğru telaffuz et") { $0.total(\.pron) >= 20 },
        BadgeDef(id: "typed_50", emoji: "⌨️", title: "Klavye ustası", detail: "Yazarak 50 kelime bil") { $0.total(\.typed) >= 50 },
        BadgeDef(id: "combo_25", emoji: "🔗", title: "Zincir", detail: "Arka arkaya 25 doğru") { data in
            data.dayStats.values.contains { $0.bestCombo >= 25 }
        },
        BadgeDef(id: "exam_1", emoji: "🎖️", title: "Seviye atladım", detail: "Seviye atlama sınavını geç") { $0.examsPassed >= 1 },
        BadgeDef(id: "freeze_1", emoji: "🧊", title: "Buz gibi", detail: "Seri dondurucu kazan") { $0.freezeAwardedAt > 0 },
        BadgeDef(id: "repair_1", emoji: "❤️‍🩹", title: "Küllerinden doğan", detail: "Bozulan serini geri getir") { $0.repairsDone >= 1 },
    ]
}

// MARK: - Metin karşılaştırma (yazarak cevap ve telaffuz için)

enum TextMatch {
    static func normalize(_ s: String) -> String {
        let lowered = s.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US"))
        let allowed = lowered.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) || $0 == " " || $0 == "'" ? Character($0) : " " }
        return String(allowed).split(separator: " ").joined(separator: " ")
    }

    static func distance(_ a: String, _ b: String) -> Int {
        let x = Array(a), y = Array(b)
        if x.isEmpty { return y.count }
        if y.isEmpty { return x.count }
        var prev = Array(0...y.count)
        var cur = [Int](repeating: 0, count: y.count + 1)
        for i in 1...x.count {
            cur[0] = i
            for j in 1...y.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1))
            }
            prev = cur
        }
        return prev[y.count]
    }

    enum Result { case exact, typo, wrong }

    /// Yazılan cevabı kontrol eder. Kartta "a, b" gibi birden çok anlam varsa herhangi biri kabul edilir.
    static func check(_ input: String, against answer: String) -> Result {
        let given = normalize(input)
        guard !given.isEmpty else { return .wrong }
        let options = answer.split(whereSeparator: { $0 == "," || $0 == "/" || $0 == ";" })
            .map { normalize(String($0).replacingOccurrences(of: "(", with: " ").replacingOccurrences(of: ")", with: " ")) }
            .filter { !$0.isEmpty }
        let candidates = options.isEmpty ? [normalize(answer)] : options
        if candidates.contains(given) { return .exact }
        for c in candidates where c.count >= 4 && distance(given, c) <= (c.count >= 8 ? 2 : 1) {
            return .typo
        }
        return .wrong
    }

    /// Söylenen cümlede hedef kelime geçiyor mu?
    static func spokenMatches(_ transcript: String, target: String) -> Bool {
        let t = normalize(transcript)
        let w = normalize(target)
        guard !t.isEmpty, !w.isEmpty else { return false }
        if t == w || t.contains(w) { return true }
        // Tek kelimede küçük tanıma farklarına tolerans
        return t.split(separator: " ").contains { word in
            w.count >= 5 && distance(String(word), w) <= 1
        }
    }
}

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

    static func progress(_ xp: Int) -> (level: Int, current: Int, needed: Int) {
        let l = level(for: xp)
        let start = threshold(l)
        return (l, xp - start, threshold(l + 1) - start)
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
    static let gemReward = 10
    static let xpReward = 10
    static let chestReward = 25

    static func pool(goalXP: Int) -> [QuestDef] {
        let xpTarget = max(goalXP, 10)
        return [
            QuestDef(id: "xp", emoji: "⚡", title: "\(xpTarget) XP kazan", target: xpTarget, metric: \.xp),
            QuestDef(id: "lessons", emoji: "📚", title: "3 ders bitir", target: 3, metric: \.lessons),
            QuestDef(id: "perfect", emoji: "✨", title: "Hatasız bir ders bitir", target: 1, metric: \.perfect),
            QuestDef(id: "listen", emoji: "🎧", title: "8 dinleme sorusunu bil", target: 8, metric: \.listen),
            QuestDef(id: "pron", emoji: "🎤", title: "3 kelimeyi doğru telaffuz et", target: 3, metric: \.pron),
            QuestDef(id: "typed", emoji: "⌨️", title: "Yazarak 6 kelime bil", target: 6, metric: \.typed),
            QuestDef(id: "reviews", emoji: "🔁", title: "10 kelime tekrar et", target: 10, metric: \.reviews),
            QuestDef(id: "combo", emoji: "🔗", title: "Arka arkaya 12 doğru yap", target: 12, metric: \.bestCombo),
            QuestDef(id: "new", emoji: "🌱", title: "8 yeni kelime öğren", target: 8, metric: \.newSeen),
            QuestDef(id: "quiz", emoji: "⏱️", title: "Hızlı turda 15 doğru yap", target: 15, metric: \.quiz),
        ]
    }
}

/// Aynı gün aynı görevleri vermek için tarihe bağlı rastgele sayı üreteci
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

struct BadgeDef: Identifiable {
    let id: String
    let emoji: String
    let title: String
    let detail: String
    let check: (AppData) -> Bool
}

enum Badges {
    static let all: [BadgeDef] = [
        BadgeDef(id: "first_lesson", emoji: "🐣", title: "İlk adım", detail: "İlk dersini bitir") { $0.lessonsCompleted >= 1 },
        BadgeDef(id: "lessons_10", emoji: "📘", title: "Çalışkan", detail: "10 ders bitir") { $0.lessonsCompleted >= 10 },
        BadgeDef(id: "lessons_50", emoji: "📚", title: "Kitap kurdu", detail: "50 ders bitir") { $0.lessonsCompleted >= 50 },
        BadgeDef(id: "lessons_200", emoji: "🏛️", title: "Akademisyen", detail: "200 ders bitir") { $0.lessonsCompleted >= 200 },
        BadgeDef(id: "perfect_1", emoji: "✨", title: "Kusursuz", detail: "Hiç hata yapmadan bir ders bitir") { $0.perfectLessons >= 1 },
        BadgeDef(id: "perfect_25", emoji: "💎", title: "Hatasız 25", detail: "25 dersi hatasız bitir") { $0.perfectLessons >= 25 },
        BadgeDef(id: "streak_3", emoji: "🔥", title: "Kıvılcım", detail: "3 günlük seri yap") { $0.bestStreak >= 3 },
        BadgeDef(id: "streak_7", emoji: "🔥", title: "Bir hafta", detail: "7 günlük seri yap") { $0.bestStreak >= 7 },
        BadgeDef(id: "streak_30", emoji: "🌋", title: "Bir ay", detail: "30 günlük seri yap") { $0.bestStreak >= 30 },
        BadgeDef(id: "streak_100", emoji: "☄️", title: "Yüz gün", detail: "100 günlük seri yap") { $0.bestStreak >= 100 },
        BadgeDef(id: "streak_365", emoji: "🌞", title: "Bir yıl", detail: "365 günlük seri yap") { $0.bestStreak >= 365 },
        BadgeDef(id: "words_50", emoji: "🌱", title: "Filiz", detail: "50 kelime öğren") { $0.learnedCount >= 50 },
        BadgeDef(id: "words_250", emoji: "🌳", title: "Ağaç", detail: "250 kelime öğren") { $0.learnedCount >= 250 },
        BadgeDef(id: "words_1000", emoji: "🌲", title: "Orman", detail: "1000 kelime öğren") { $0.learnedCount >= 1000 },
        BadgeDef(id: "mastered_50", emoji: "🎓", title: "Kalıcı hafıza", detail: "50 kelimeyi 'Usta' seviyesine getir") { $0.masteredCount >= 50 },
        BadgeDef(id: "xp_1000", emoji: "⭐", title: "Bin XP", detail: "Toplam 1.000 XP topla") { $0.xp >= 1000 },
        BadgeDef(id: "xp_10000", emoji: "🌟", title: "On bin XP", detail: "Toplam 10.000 XP topla") { $0.xp >= 10000 },
        BadgeDef(id: "quests_10", emoji: "🎯", title: "Görev avcısı", detail: "10 günlük görev tamamla") { data in
            data.claimedQuests.filter { !$0.hasSuffix("|all") }.count >= 10
        },
        BadgeDef(id: "listen_100", emoji: "🎧", title: "Keskin kulak", detail: "100 dinleme sorusunu bil") { $0.total(\.listen) >= 100 },
        BadgeDef(id: "speak_30", emoji: "🎤", title: "Bülbül", detail: "30 kelimeyi doğru telaffuz et") { $0.total(\.pron) >= 30 },
        BadgeDef(id: "typed_100", emoji: "⌨️", title: "Klavye ustası", detail: "Yazarak 100 kelime bil") { $0.total(\.typed) >= 100 },
        BadgeDef(id: "combo_25", emoji: "🔗", title: "Zincir", detail: "Arka arkaya 25 doğru yap") { data in
            data.dayStats.values.contains { $0.bestCombo >= 25 }
        },
        BadgeDef(id: "unit_1", emoji: "🏆", title: "İlk ünite", detail: "Bir ünite testini geç") { data in
            data.completedLessons.contains { $0.key.hasSuffix("-T") && $0.value > 0 }
        },
        BadgeDef(id: "unit_10", emoji: "🏅", title: "Ünite avcısı", detail: "10 ünite testini geç") { data in
            data.completedLessons.filter { $0.key.hasSuffix("-T") && $0.value > 0 }.count >= 10
        },
        BadgeDef(id: "jump", emoji: "⏩", title: "Hızlı yükseliş", detail: "Bir üniteyi atlama testiyle geç") { $0.examsPassed >= 1 },
        BadgeDef(id: "night", emoji: "🦉", title: "Gece kuşu", detail: "Gece yarısından sonra ders yap") { $0.flags.contains("night") },
        BadgeDef(id: "early", emoji: "🐦", title: "Erkenci", detail: "Sabah 8'den önce ders yap") { $0.flags.contains("early") },
        BadgeDef(id: "shopper", emoji: "🛍️", title: "Alışverişkolik", detail: "Mağazadan bir şey al") { $0.flags.contains("shopper") },
        BadgeDef(id: "stylist", emoji: "🎨", title: "Stil sahibi", detail: "Yeni bir tema aç") { $0.ownedThemes.count >= 4 },
        BadgeDef(id: "repair", emoji: "❤️‍🩹", title: "Küllerinden doğan", detail: "Bozulan serini geri getir") { $0.repairsDone >= 1 },
    ]
}

// MARK: - Metin karşılaştırma

enum TextMatch {
    static func normalize(_ s: String) -> String {
        let lowered = s.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US"))
        let mapped = lowered.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) || scalar == "'" ? Character(scalar) : " "
        }
        return String(mapped).split(separator: " ").joined(separator: " ")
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

    /// Yazılan cevabı kontrol eder; "a, b" gibi birden çok doğru cevap varsa hepsi kabul edilir.
    static func check(_ input: String, against answer: String) -> Result {
        let given = normalize(input)
        guard !given.isEmpty else { return .wrong }
        let options = answer
            .replacingOccurrences(of: "(", with: ",")
            .replacingOccurrences(of: ")", with: ",")
            .split(whereSeparator: { $0 == "," || $0 == "/" || $0 == ";" })
            .map { normalize(String($0)) }
            .filter { !$0.isEmpty }
        let candidates = options.isEmpty ? [normalize(answer)] : options + [normalize(answer)]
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
        if distance(t, w) <= max(1, w.count / 5) { return true }
        return t.split(separator: " ").contains { word in
            w.count >= 5 && distance(String(word), w) <= 1
        }
    }

    /// Cümle kurma alıştırması için kelimelere ayırır (noktalama atılır)
    static func tokens(_ sentence: String) -> [String] {
        let strip = CharacterSet.punctuationCharacters.subtracting(CharacterSet(charactersIn: "'’-"))
        return sentence.split(separator: " ")
            .map { String($0).trimmingCharacters(in: strip) }
            .filter { !$0.isEmpty }
    }
}

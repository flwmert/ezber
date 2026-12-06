import SwiftUI
import UIKit

// MARK: - Alıştırma sekmesi

struct PracticeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    QuestsCard(data: model.data)

                    if let level = model.data.currentLevel, level.next != nil {
                        examCard(level)
                    }

                    Text("Alıştırmalar")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text("Bunlar tekrar takvimini etkilemez; XP ve görev kazandırır.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        NavigationLink {
                            QuizRunnerView(kind: .quick)
                        } label: {
                            ModeTile(emoji: "⚡", title: "Hızlı tur", subtitle: "10 soru, soru başı 10 sn")
                        }
                        NavigationLink {
                            QuizRunnerView(kind: .blank)
                        } label: {
                            ModeTile(emoji: "✏️", title: "Boşluk doldurma", subtitle: "Cümledeki kelimeyi bul")
                        }
                        NavigationLink {
                            PronunciationView()
                        } label: {
                            ModeTile(emoji: "🎤", title: "Telaffuz", subtitle: "Söyle, telefon dinlesin")
                        }
                        NavigationLink {
                            HardWordsView()
                        } label: {
                            ModeTile(emoji: "💪", title: "Zor kelimeler", subtitle: "\(model.data.hardCards.count) kelime")
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Alıştırma")
        }
    }

    @ViewBuilder
    private func examCard(_ level: CEFR) -> some View {
        let p = model.data.levelProgress(level)
        let ratio = p.total > 0 ? Double(p.done) / Double(p.total) : 0
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🎖️ Seviye atlama sınavı")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("\(level.rawValue) → \(level.next?.rawValue ?? "")")
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.accent)
            }
            if model.data.examReady {
                Text("\(level.rawValue) kelimelerinin çoğunu öğrendin. Sınavı geçersen \(level.next?.deckName ?? "") seviyesine geçersin (+200 XP).")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
                NavigationLink {
                    QuizRunnerView(kind: .exam)
                } label: {
                    Text("Sınava gir")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.black)
                }
                .buttonStyle(.plain)
            } else {
                Text(p.total == 0
                     ? "Sınav, \(level.deckName) destesindeki kelimeleri öğrendikçe açılır."
                     : "\(level.rawValue) destesinin %60'ını öğrenince açılır. Şu an: %\(Int(ratio * 100))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                ProgressView(value: min(ratio / 0.6, 1))
                    .tint(Theme.accent)
            }
        }
        .padding(14)
        .background(Theme.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct ModeTile: View {
    let emoji: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(emoji).font(.largeTitle)
            Text(title).font(.headline).foregroundStyle(.white)
            Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Günlük görevler kartı

struct QuestsCard: View {
    let data: AppData

    var body: some View {
        let defs = Quests.pool(goal: data.dailyGoal)
        let today = data.questIDs.compactMap { id in defs.first { $0.id == id } }
        let allDone = !today.isEmpty && today.allSatisfy { data.isQuestClaimed($0.id) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🎯 Günlük görevler")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text(allDone ? "Hepsi tamam ✓" : "Hepsi: +\(Quests.bonus) XP bonus")
                    .font(.caption.bold())
                    .foregroundStyle(allDone ? Color.green : Theme.accent)
            }
            ForEach(today, id: \.id) { q in
                let done = data.isQuestClaimed(q.id)
                let progress = data.questProgress(q)
                HStack(spacing: 10) {
                    Text(q.emoji).font(.title3)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(q.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(done ? Color.white.opacity(0.5) : Color.white)
                                .strikethrough(done)
                            Spacer()
                            Text(done ? "✓" : "\(progress)/\(q.target)")
                                .font(.caption.bold())
                                .foregroundStyle(done ? Color.green : Color.white.opacity(0.7))
                        }
                        ProgressView(value: Double(progress), total: Double(q.target))
                            .tint(done ? Color.green : Theme.accent)
                    }
                }
            }
            Text("Her görev +\(Quests.reward) XP. Görevler her gün yenilenir.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(14)
        .background(Theme.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Soru motoru

struct QuizQuestion: Identifiable {
    let id = UUID()
    let prompt: String
    let hint: String?
    let options: [String]
    let answer: Int
    let speakText: String?
    let card: Card?
}

enum QuizKind {
    case quick, blank, hard, exam

    var title: String {
        switch self {
        case .quick: return "Hızlı tur"
        case .blank: return "Boşluk doldurma"
        case .hard: return "Zor kelimeler"
        case .exam: return "Seviye sınavı"
        }
    }

    var practiceKind: PracticeKind {
        switch self {
        case .quick, .hard: return .quiz
        case .blank: return .blank
        case .exam: return .exam
        }
    }

    var timed: Bool { self == .quick }
}

enum QuizBuilder {
    static let count = 10

    private static func options(correct: String, from pool: [String]) -> ([String], Int) {
        var others = Array(Set(pool.filter { $0.lowercased() != correct.lowercased() })).shuffled().prefix(3)
        if others.count < 3 {
            let fallback = WordBank.words(for: .a2).map { $0.1 }.filter { $0 != correct }.shuffled()
            others += fallback.prefix(3 - others.count)
        }
        var opts = [correct] + Array(others)
        opts.shuffle()
        return (opts, opts.firstIndex(of: correct) ?? 0)
    }

    /// Kelime → anlam (veya ters yönde) çoktan seçmeli sorular
    static func meaning(from cards: [Card]) -> [QuizQuestion] {
        guard !cards.isEmpty else { return [] }
        let picks = Array(cards.shuffled().prefix(count))
        let backs = cards.map(\.back)
        let fronts = cards.map(\.front)
        return picks.map { card in
            if Bool.random() {
                let (opts, ans) = options(correct: card.back, from: backs)
                return QuizQuestion(prompt: card.front, hint: "Anlamı ne?", options: opts, answer: ans, speakText: card.front, card: card)
            } else {
                let (opts, ans) = options(correct: card.front, from: fronts)
                return QuizQuestion(prompt: card.back, hint: "İngilizcesi ne?", options: opts, answer: ans, speakText: nil, card: card)
            }
        }
    }

    /// Örnek cümlede kelimeyi boş bırakır
    static func blanks(from cards: [Card]) -> [QuizQuestion] {
        let usable = cards.filter { blanked($0) != nil }
        guard !usable.isEmpty else { return [] }
        let fronts = cards.map(\.front)
        return Array(usable.shuffled().prefix(count)).compactMap { card in
            guard let sentence = blanked(card) else { return nil }
            let (opts, ans) = options(correct: card.front, from: fronts)
            return QuizQuestion(prompt: sentence, hint: "İpucu: \(card.back)", options: opts, answer: ans, speakText: card.example, card: card)
        }
    }

    static func blanked(_ card: Card) -> String? {
        guard !card.example.isEmpty else { return nil }
        let word = card.front
        guard let range = card.example.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) else { return nil }
        return card.example.replacingCharacters(in: range, with: "_____")
    }

    /// Mevcut seviyeden 6, sonraki seviyeden 4 soru
    static func exam(level: CEFR) -> [QuizQuestion] {
        func make(_ words: [WordBank.Word], _ n: Int) -> [QuizQuestion] {
            let meanings = words.map { $0.1 }
            return Array(words.shuffled().prefix(n)).map { w in
                let (opts, ans) = options(correct: w.1, from: meanings)
                return QuizQuestion(prompt: w.0, hint: "Anlamı ne?", options: opts, answer: ans, speakText: w.0, card: nil)
            }
        }
        var qs = make(WordBank.words(for: level), 6)
        if let next = level.next { qs += make(WordBank.words(for: next), 4) }
        return qs.shuffled()
    }
}

// MARK: - Soru ekranı

struct QuizRunnerView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let kind: QuizKind
    var cardsOverride: [Card]? = nil

    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var picked: Int? = nil
    @State private var correctCount = 0
    @State private var timeLeft = 10
    @State private var finished = false
    @State private var started = false
    @State private var timer: Timer? = nil

    var body: some View {
        VStack(spacing: 16) {
            if !started {
                ProgressView()
            } else if questions.isEmpty {
                emptyState
            } else if finished {
                resultView
            } else {
                questionView(questions[index])
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { setup(force: false) }
        .onDisappear { timer?.invalidate() }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("🤷").font(.system(size: 60))
            Text(kind == .blank
                 ? "Boşluk doldurma için örnek cümlesi olan kartlar gerekiyor. Hazır destelerden birini ekle."
                 : "Henüz yeterli kart yok. Önce Çalış sekmesinde birkaç kart çalış.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    private func questionView(_ q: QuizQuestion) -> some View {
        VStack(spacing: 16) {
            HStack {
                Text("\(index + 1)/\(questions.count)")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                if kind.timed {
                    Label("\(timeLeft)", systemImage: "timer")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(timeLeft <= 3 ? Color.red : Theme.accent)
                }
                Text("✓ \(correctCount)")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.green)
            }
            ProgressView(value: Double(index), total: Double(questions.count))
                .tint(Theme.accent)
            Spacer()
            if let hint = q.hint {
                Text(hint)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Text(q.prompt)
                .font(kind == .blank ? .title3.weight(.semibold) : .system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
            Spacer()
            ForEach(q.options.indices, id: \.self) { i in
                Button {
                    pick(i, q)
                } label: {
                    Text(q.options[i])
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 8)
                        .background(color(for: i, q), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(picked != nil)
            }
        }
    }

    private var resultView: some View {
        let total = questions.count
        let passed = correctCount >= 8
        return VStack(spacing: 16) {
            Spacer()
            if kind == .exam {
                Text(passed ? "🎖️" : "📖").font(.system(size: 80))
                Text(passed ? "Sınavı geçtin!" : "Bu sefer olmadı")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                Text(passed
                     ? "Yeni seviyen: \(model.data.currentLevel?.deckName ?? ""). Yeni deste eklendi."
                     : "Geçmek için 10 sorudan 8'i gerekiyor. Biraz daha çalışıp tekrar dene.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Text(correctCount == total ? "🏆" : "⚡").font(.system(size: 80))
                Text("\(correctCount)/\(total) doğru")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                Text("+\(correctCount * 5 + (total - correctCount)) XP kazandın")
                    .foregroundStyle(Theme.accent)
            }
            Spacer()
            if kind != .exam {
                BigButton(title: "Bir tur daha", filled: true) { setup(force: true) }
            }
            BigButton(title: "Kapat", filled: kind == .exam) { dismiss() }
        }
    }

    // MARK: Akış

    private func setup(force: Bool) {
        guard force || !started else { return }
        let data = model.data
        let seen = data.cards.filter { !$0.isNew }
        let source = cardsOverride ?? (seen.count >= 4 ? seen : data.cards)
        switch kind {
        case .quick, .hard: questions = QuizBuilder.meaning(from: source)
        case .blank: questions = QuizBuilder.blanks(from: seen.count >= 10 ? seen : data.cards)
        case .exam: questions = data.currentLevel.map { QuizBuilder.exam(level: $0) } ?? []
        }
        index = 0
        picked = nil
        correctCount = 0
        finished = false
        started = true
        startTimer()
    }

    private func startTimer() {
        timer?.invalidate()
        guard kind.timed, !questions.isEmpty else { return }
        timeLeft = 10
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tick() }
        }
    }

    private func tick() {
        guard !finished, picked == nil else { return }
        timeLeft -= 1
        if timeLeft <= 0, index < questions.count {
            pick(-1, questions[index])
        }
    }

    private func color(for i: Int, _ q: QuizQuestion) -> Color {
        guard let picked else { return Theme.card }
        if i == q.answer { return Theme.gradeColor(.good) }
        if i == picked { return Theme.gradeColor(.again) }
        return Theme.card.opacity(0.5)
    }

    private func pick(_ i: Int, _ q: QuizQuestion) {
        guard picked == nil else { return }
        picked = i
        let correct = i == q.answer
        if correct { correctCount += 1 }
        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
        if kind != .exam { model.recordPractice(kind.practiceKind, correct: correct) }
        if let text = q.speakText, let card = q.card, kind != .blank {
            model.speak(text, for: card)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (correct ? 0.7 : 1.3)) { advance() }
    }

    private func advance() {
        picked = nil
        if index + 1 < questions.count {
            index += 1
            timeLeft = 10
        } else {
            timer?.invalidate()
            finished = true
            if kind == .exam && correctCount >= 8 {
                model.passLevelExam()
            }
        }
    }
}

// MARK: - Zor kelimeler

struct HardWordsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let hard = model.data.hardCards
        return List {
            if hard.isEmpty {
                Text("Henüz zor kelimen yok. 'Bilemedim' dediğin kelimeler burada toplanır. 💪")
                    .foregroundStyle(.secondary)
            } else {
                Section {
                    NavigationLink {
                        QuizRunnerView(kind: .hard, cardsOverride: Array(hard.prefix(30)))
                    } label: {
                        Label("Bunlarla hızlı tur yap", systemImage: "bolt.fill")
                            .foregroundStyle(Theme.accent)
                    }
                    .disabled(hard.count < 4)
                } footer: {
                    if hard.count < 4 { Text("Tur için en az 4 zor kelime gerekiyor.") }
                }
                Section("En çok unuttukların") {
                    ForEach(hard) { card in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(card.front).font(.headline)
                                Text(card.back).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(card.lapses)× unutuldu")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.red.opacity(0.2), in: Capsule())
                                .foregroundStyle(Color.red)
                            Button {
                                model.speak(card.front, for: card)
                            } label: {
                                Image(systemName: "speaker.wave.2.fill")
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Zor kelimeler")
    }
}

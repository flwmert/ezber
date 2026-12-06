import SwiftUI
import UIKit

// MARK: - İlk açılış

struct OnboardingView: View {
    @EnvironmentObject var model: AppModel

    enum Step: Equatable {
        case welcome, choose, test
        case result(CEFR)
        case goal(CEFR)
    }

    struct GoalOption: Identifiable {
        let cards: Int
        let title: String
        let time: String
        var id: Int { cards }
    }

    private let goals: [GoalOption] = [
        GoalOption(cards: 5, title: "Rahat", time: "günde ~2 dk"),
        GoalOption(cards: 10, title: "Normal", time: "günde ~5 dk"),
        GoalOption(cards: 20, title: "Ciddi", time: "günde ~10 dk"),
        GoalOption(cards: 30, title: "Çılgın", time: "günde ~15 dk"),
    ]

    @State private var step: Step = .welcome
    @State private var goal = 10

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            Group {
                switch step {
                case .welcome:
                    welcome
                case .choose:
                    chooseLevel
                case .test:
                    PlacementTestView { level in go(.result(level)) }
                case .result(let level):
                    result(level)
                case .goal(let level):
                    goalPicker(level)
                }
            }
            .padding(24)
            .transition(.opacity)
        }
        .preferredColorScheme(.dark)
    }

    private func go(_ s: Step) {
        withAnimation(.easeInOut(duration: 0.25)) { step = s }
    }

    // Hoş geldin
    private var welcome: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("🔥").font(.system(size: 96))
            Text("Ezber'e hoş geldin")
                .font(.largeTitle.bold())
                .foregroundStyle(.white)
            Text("Her gün birkaç dakika çalış, serini büyüt, İngilizce kelimeleri kalıcı olarak öğren.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            BigButton(title: "Seviyemi test et (2 dk)", filled: true) { go(.test) }
            BigButton(title: "Seviyemi kendim seçeyim", filled: false) { go(.choose) }
        }
    }

    // Seviye seçimi
    private var chooseLevel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                go(.welcome)
            } label: {
                Label("Geri", systemImage: "chevron.left")
            }
            .foregroundStyle(Theme.accent)
            Text("İngilizce seviyen ne?")
                .font(.title.bold())
                .foregroundStyle(.white)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(CEFR.allCases) { level in
                        Button {
                            go(.goal(level))
                        } label: {
                            LevelRow(level: level)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // Test sonucu
    private func result(_ level: CEFR) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Text(level.emoji).font(.system(size: 84))
            Text("Seviyen")
                .foregroundStyle(.white.opacity(0.6))
            Text(level.deckName)
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.accent)
            Text(level.summary)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
            Text(level.next.map { "\(level.rawValue) kelimeleriyle başlayacaksın, ardından \($0.rawValue) gelecek." }
                 ?? "\(level.rawValue) kelimeleriyle başlayacaksın.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
            Spacer()
            BigButton(title: "Devam", filled: true) { go(.goal(level)) }
            BigButton(title: "Farklı seviye seç", filled: false) { go(.choose) }
        }
    }

    // Günlük hedef
    private func goalPicker(_ level: CEFR) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                go(.choose)
            } label: {
                Label("Geri", systemImage: "chevron.left")
            }
            .foregroundStyle(Theme.accent)
            Text("Günlük hedefin ne olsun?")
                .font(.title.bold())
                .foregroundStyle(.white)
            Text("Hedefini tamamladığın her gün serin 1 artar 🔥")
                .foregroundStyle(.white.opacity(0.7))
            ForEach(goals) { option in
                Button {
                    goal = option.cards
                } label: {
                    HStack {
                        Text(option.title).font(.headline)
                        Spacer()
                        Text("\(option.cards) kart · \(option.time)")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .padding()
                    .background(goal == option.cards ? Theme.accent.opacity(0.22) : Theme.card,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(goal == option.cards ? Theme.accent : Color.clear, lineWidth: 2)
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
            Spacer()
            BigButton(title: "Başla", filled: true) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                model.completeOnboarding(level: level, goal: goal)
            }
        }
    }
}

struct LevelRow: View {
    let level: CEFR

    var body: some View {
        HStack(spacing: 14) {
            Text(level.emoji).font(.title)
            VStack(alignment: .leading, spacing: 3) {
                Text(level.deckName).font(.headline).foregroundStyle(.white)
                Text(level.summary).font(.caption).foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.4))
        }
        .padding()
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BigButton: View {
    let title: String
    let filled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(filled ? Theme.accent : Color.white.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(filled ? Color.black : Color.white)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Seviye testi

struct PlacementTestView: View {
    let onFinish: (CEFR) -> Void

    static let perLevel = 4
    static let passMark = 3

    struct Question {
        let word: String
        let options: [String]
        let answer: Int
    }

    @State private var levelIndex = 0
    @State private var questions: [Question] = []
    @State private var qIndex = 0
    @State private var correct = 0
    @State private var picked: Int? = nil
    @State private var finished = false

    private var level: CEFR { CEFR.allCases[levelIndex] }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Seviye testi").font(.headline)
                Spacer()
                Text(level.rawValue)
                    .font(.headline)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.accent.opacity(0.2), in: Capsule())
                    .foregroundStyle(Theme.accent)
            }
            .foregroundStyle(.white)
            ProgressView(value: Double(levelIndex * Self.perLevel + qIndex),
                         total: Double(CEFR.allCases.count * Self.perLevel))
                .tint(Theme.accent)

            if qIndex < questions.count {
                let q = questions[qIndex]
                Spacer()
                Text("Bu kelimenin anlamı ne?")
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                Text(q.word)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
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
                Button {
                    pick(-1, q)
                } label: {
                    Text("Bilmiyorum")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .foregroundStyle(.white.opacity(0.6))
                .disabled(picked != nil)
            }
        }
        .onAppear {
            if questions.isEmpty { questions = Self.makeQuestions(for: level) }
        }
    }

    private func color(for i: Int, _ q: Question) -> Color {
        guard let picked else { return Theme.card }
        if i == q.answer { return Theme.gradeColor(.good) }
        if i == picked { return Theme.gradeColor(.again) }
        return Theme.card.opacity(0.5)
    }

    private func pick(_ i: Int, _ q: Question) {
        picked = i
        if i == q.answer {
            correct += 1
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { advance() }
    }

    private func advance() {
        guard !finished else { return }
        picked = nil
        let answered = qIndex + 1
        let wrong = answered - correct
        // Bu seviyeyi geçemeyeceği kesinleştiyse beklemeden bitir
        if wrong > Self.perLevel - Self.passMark {
            finish(level)
            return
        }
        if answered < questions.count {
            qIndex += 1
            return
        }
        // Seviye geçildi
        if let next = level.next {
            levelIndex += 1
            correct = 0
            qIndex = 0
            questions = Self.makeQuestions(for: next)
        } else {
            finish(.c2)
        }
    }

    private func finish(_ result: CEFR) {
        finished = true
        onFinish(result)
    }

    static func makeQuestions(for level: CEFR) -> [Question] {
        let words = WordBank.words(for: level)
        let picks = Array(words.shuffled().prefix(perLevel))
        return picks.map { w in
            let distractors = words.map { $0.1 }.filter { $0 != w.1 }.shuffled().prefix(3)
            var options = [w.1] + Array(distractors)
            options.shuffle()
            return Question(word: w.0, options: options, answer: options.firstIndex(of: w.1) ?? 0)
        }
    }
}

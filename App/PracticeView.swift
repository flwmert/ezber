import SwiftUI
import Combine

// MARK: - Antrenman sekmesi

struct PracticeView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var showQuick = false
    @State private var showShop = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    QuestsCard()
                    reviewCard
                    drills
                    quickCard
                }
                .padding(16)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Antrenman")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showShop = true } label: {
                        StatPill(icon: "💎", value: "\(model.data.gems)", color: theme.gem)
                    }
                    .buttonStyle(.plain)
                }
            }
            .toolbarBackground(theme.bgTop, for: .navigationBar)
            .navigationDestination(isPresented: $showShop) { ShopView() }
            .fullScreenCover(isPresented: $showQuick) {
                QuickRoundView().ezberEnvironment(model)
            }
        }
    }

    // MARK: Akıllı tekrar

    private var reviewCard: some View {
        let data = model.data
        let due = data.dueCount
        let seen = data.seenCards
        let counts = (1...4).map { s in seen.filter { $0.strength == s }.count }
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("🔁").font(.system(size: 36))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Akıllı tekrar")
                        .font(.rounded(.title3, .heavy))
                        .foregroundStyle(theme.text)
                    Text(due > 0 ? "\(due) kelimenin unutulmadan tekrar zamanı geldi."
                         : (seen.isEmpty ? "Ders yaptıkça kelimelerin burada tekrar sırasına girer."
                            : "Şu an tekrar edilecek kelime yok. Harika!"))
                        .font(.rounded(.subheadline, .medium))
                        .foregroundStyle(theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !seen.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    GeometryReader { geo in
                        HStack(spacing: 2) {
                            ForEach(0..<4, id: \.self) { i in
                                Rectangle()
                                    .fill(strengthColor(i + 1))
                                    .frame(width: max(0, geo.size.width * CGFloat(counts[i]) / CGFloat(max(seen.count, 1)) - 2))
                            }
                        }
                    }
                    .frame(height: 12)
                    .clipShape(Capsule())
                    HStack(spacing: 10) {
                        ForEach(0..<4, id: \.self) { i in
                            HStack(spacing: 4) {
                                Circle().fill(strengthColor(i + 1)).frame(width: 8, height: 8)
                                Text("\(["Zayıf", "Gelişiyor", "İyi", "Usta"][i]) \(counts[i])")
                                    .font(.rounded(.caption2, .semibold))
                                    .foregroundStyle(theme.textMuted)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            if due > 0 {
                ChunkyButton(title: "Tekrara başla", icon: "play.fill", kind: .info) { model.startReview() }
            } else if let next = data.nextReviewDate {
                Label("Sıradaki tekrar \(next.formatted(.relative(presentation: .named).locale(Locale(identifier: "tr_TR"))))",
                      systemImage: "clock")
                    .font(.rounded(.subheadline, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
        }
        .card(padding: 16)
    }

    private func strengthColor(_ s: Int) -> Color {
        switch s {
        case 1: return theme.flame
        case 2: return theme.gold
        case 3: return theme.info
        default: return theme.success
        }
    }

    // MARK: Hedefli antrenmanlar

    private var drills: some View {
        let data = model.data
        let seenCount = data.seenCards.filter { !$0.suspended }.count
        let kinds = DrillKind.allCases.filter { $0 != .speaking || data.speakExercises }
        return VStack(alignment: .leading, spacing: 10) {
            Text("Hedefli antrenman")
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(kinds) { kind in
                    let available = kind == .weak ? data.hardCards.count >= 4 : seenCount >= 4
                    Button {
                        model.startDrill(kind)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(kind.emoji).font(.system(size: 30))
                            Text(kind.title)
                                .font(.rounded(.headline, .heavy))
                                .foregroundStyle(theme.text)
                            Text(available ? kind.subtitle : lockedText(kind, data: data))
                                .font(.rounded(.caption, .semibold))
                                .foregroundStyle(theme.textMuted)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                        .card(padding: 14)
                        .opacity(available ? 1 : 0.55)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func lockedText(_ kind: DrillKind, data: AppData) -> String {
        if kind == .weak { return "Zorlandığın kelime yok 💪" }
        return "🔒 Önce 4 kelime öğren"
    }

    // MARK: Hızlı tur

    private var quickCard: some View {
        Button { showQuick = true } label: {
            HStack(spacing: 14) {
                Text("⏱️")
                    .font(.system(size: 34))
                    .frame(width: 60, height: 60)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.gold.opacity(0.18)))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Hızlı tur")
                        .font(.rounded(.title3, .heavy))
                        .foregroundStyle(theme.text)
                    Text("60 saniyede kaç kelime bilirsin?")
                        .font(.rounded(.subheadline, .medium))
                        .foregroundStyle(theme.textMuted)
                    if model.data.bestQuickScore > 0 {
                        Text("🏅 Rekorun: \(model.data.bestQuickScore)")
                            .font(.rounded(.caption, .heavy))
                            .foregroundStyle(theme.gold)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(theme.accent)
            }
            .card(padding: 14)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Günün görevleri

struct QuestsCard: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme

    var body: some View {
        let data = model.data
        let defs = Quests.pool(goalXP: data.dailyXPGoal)
        let quests = data.questIDs.compactMap { id in defs.first { $0.id == id } }
        let allDone = !quests.isEmpty && quests.allSatisfy { data.isQuestClaimed($0.id) }
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Günün görevleri")
                    .font(.rounded(.title3, .heavy))
                    .foregroundStyle(theme.text)
                Spacer()
                Label(timeLeft, systemImage: "hourglass")
                    .font(.rounded(.caption, .heavy))
                    .foregroundStyle(theme.flame)
            }
            ForEach(quests, id: \.id) { q in
                let progress = data.questProgress(q)
                let claimed = data.isQuestClaimed(q.id)
                HStack(spacing: 12) {
                    Text(q.emoji)
                        .font(.system(size: 26))
                        .frame(width: 40)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(q.title)
                            .font(.rounded(.subheadline, .heavy))
                            .foregroundStyle(theme.text)
                        ZStack {
                            ProgressBar(value: Double(progress) / Double(max(q.target, 1)),
                                        color: claimed ? theme.success : theme.gold,
                                        track: theme.locked, height: 16)
                            Text("\(progress) / \(q.target)")
                                .font(.rounded(.caption2, .heavy))
                                .foregroundStyle(theme.text.opacity(0.85))
                        }
                    }
                    Text(claimed ? "✅" : "💎")
                        .font(.system(size: 22))
                        .frame(width: 30)
                }
            }
            HStack(spacing: 10) {
                Text(allDone ? "🎉" : "🎁").font(.system(size: 24))
                Text(allDone ? "Bugünün tüm görevleri tamam!" : "Hepsini bitir: +\(Quests.chestReward) 💎 bonus")
                    .font(.rounded(.subheadline, .bold))
                    .foregroundStyle(allDone ? theme.success : theme.textMuted)
            }
            .padding(.top, 2)
        }
        .card(padding: 16)
    }

    private var timeLeft: String {
        let cal = Calendar.current
        let end = cal.startOfDay(for: Date()).addingTimeInterval(86400)
        let minutes = max(0, Int(end.timeIntervalSinceNow / 60))
        return minutes >= 60 ? "\(minutes / 60) sa" : "\(minutes) dk"
    }
}

// MARK: - Hızlı tur (60 saniye)

struct QuickRoundView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    private static let duration: Double = 60

    enum Phase { case countdown, playing, finished }

    @State private var phase: Phase = .countdown
    @State private var count = 3
    @State private var pool: [LessonItem] = []
    @State private var queue: [LessonItem] = []
    @State private var current: LessonItem? = nil
    @State private var options: [String] = []
    @State private var answer = 0
    @State private var picked: Int? = nil
    @State private var started = Date()
    @State private var remaining = QuickRoundView.duration
    @State private var correct = 0
    @State private var answered = 0
    @State private var combo = 0
    @State private var bestCombo = 0
    @State private var result: (outcome: LessonOutcome, reward: LessonReward)? = nil
    @State private var plan: LessonPlan? = nil
    private let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            switch phase {
            case .countdown:
                countdownView
            case .playing:
                playingView
            case .finished:
                if let result, let plan {
                    LessonCompleteView(plan: plan, outcome: result.outcome, reward: result.reward) { dismiss() }
                }
            }
        }
        .preferredColorScheme(theme.scheme)
        .onAppear { setup() }
        .onReceive(ticker) { _ in tick() }
    }

    private var countdownView: some View {
        VStack(spacing: 20) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 20, weight: .bold)).foregroundStyle(theme.textMuted)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            Spacer()
            MascotView(mood: .wow, accessory: model.accessory, size: 120)
            Text("Hazır ol!")
                .font(.rounded(.title, .heavy))
                .foregroundStyle(theme.text)
            Text("\(count)")
                .font(.system(size: 96, weight: .black, design: .rounded))
                .foregroundStyle(theme.accent)
                .contentTransition(.numericText(value: Double(count)))
            Text("Kelimenin Türkçesini olabildiğince hızlı seç.")
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
            Spacer()
        }
        .padding(.top, 10)
    }

    private var playingView: some View {
        VStack(spacing: 18) {
            HStack(spacing: 12) {
                Button { finish() } label: {
                    Image(systemName: "xmark").font(.system(size: 20, weight: .bold)).foregroundStyle(theme.textMuted)
                }
                ProgressBar(value: remaining / Self.duration,
                            color: remaining <= 10 ? theme.error : theme.gold,
                            track: theme.locked, height: 16)
                Text("\(Int(remaining.rounded(.up)))")
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(remaining <= 10 ? theme.error : theme.text)
                    .monospacedDigit()
                    .frame(width: 30)
            }
            HStack {
                Label("\(correct)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(theme.success)
                Spacer()
                if combo >= 3 {
                    Text("🔥 \(combo)").foregroundStyle(theme.flame)
                }
            }
            .font(.rounded(.title3, .heavy))
            Spacer(minLength: 0)
            if let item = current {
                VStack(spacing: 10) {
                    if !item.emoji.isEmpty { Text(item.emoji).font(.system(size: 54)) }
                    Text(item.en)
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .lineLimit(2)
                }
                .id(item.key + "\(answered)")
                .transition(.push(from: .trailing))
            }
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, text in
                    OptionRow(number: i + 1, text: text, state: optionState(i)) { choose(i) }
                        .disabled(picked != nil)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func optionState(_ i: Int) -> OptionState {
        guard let p = picked else { return .normal }
        if i == answer { return .correct }
        if i == p { return .wrong }
        return .dimmed
    }

    private func setup() {
        guard pool.isEmpty else { return }
        let data = model.data
        var items = data.seenCards.filter { !$0.suspended }.map { LessonBuilder.item(card: $0, voice: data.voice(for: $0)) }
        if items.count < 8 {
            let level = data.currentLevel ?? .a1
            items += Catalog.words(level: level).map { LessonBuilder.item($0, voice: data.accent) }
            if items.count < 8 { items += Catalog.words(level: .a1).map { LessonBuilder.item($0, voice: data.accent) } }
        }
        var seen = Set<String>()
        pool = items.filter { seen.insert($0.en.lowercased()).inserted }
        for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.8) {
                if i < 3 {
                    withAnimation { count = 3 - i }
                    model.cue(.tap)
                } else {
                    started = Date()
                    nextQuestion()
                    withAnimation(.easeOut(duration: 0.25)) { phase = .playing }
                    model.cue(.combo)
                }
            }
        }
    }

    private func nextQuestion() {
        guard !pool.isEmpty else {
            dismiss()
            return
        }
        if queue.isEmpty { queue = pool.shuffled() }
        let item = queue.removeFirst()
        let (o, a) = LessonBuilder.choice(item.tr, from: pool.map(\.tr))
        withAnimation(.easeOut(duration: 0.2)) {
            current = item
            options = o
            answer = a
            picked = nil
        }
    }

    private func choose(_ i: Int) {
        guard picked == nil, phase == .playing else { return }
        picked = i
        answered += 1
        if i == answer {
            correct += 1
            combo += 1
            bestCombo = max(bestCombo, combo)
            model.cue(combo > 0 && combo % 5 == 0 ? .combo : .correct)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { if phase == .playing { nextQuestion() } }
        } else {
            combo = 0
            model.cue(.wrong)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if phase == .playing { nextQuestion() } }
        }
    }

    private func tick() {
        guard phase == .playing else { return }
        remaining = max(0, Self.duration - Date().timeIntervalSince(started))
        if remaining <= 0 { finish() }
    }

    private func finish() {
        guard phase == .playing else { return }
        guard answered > 0 else {
            dismiss()
            return
        }
        let outcome = LessonOutcome(mode: .quick, lessonID: nil, results: [], gradable: answered, firstTry: correct,
                                    seconds: Int(min(Self.duration, Date().timeIntervalSince(started))),
                                    quiz: correct, bestCombo: bestCombo, baseXP: min(30, 5 + correct))
        let isRecord = correct > model.data.bestQuickScore
        let reward = model.finishLesson(outcome)
        plan = LessonPlan(mode: .quick, title: isRecord ? "Yeni rekor!" : "Hızlı tur", lessonID: nil,
                          items: [], exercises: [], baseXP: outcome.baseXP, pool: [])
        result = (outcome, reward)
        model.cue(.complete)
        withAnimation(.easeInOut(duration: 0.3)) { phase = .finished }
    }
}

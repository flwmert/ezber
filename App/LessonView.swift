import SwiftUI

// MARK: - Ders ekranı

struct LessonView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @StateObject private var session: LessonSession
    @State private var showQuit = false
    @State private var finished: Finished? = nil
    let onClose: () -> Void

    struct Finished {
        let outcome: LessonOutcome
        let reward: LessonReward
    }

    init(plan: LessonPlan, onClose: @escaping () -> Void) {
        _session = StateObject(wrappedValue: LessonSession(plan: plan))
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            if let finished {
                LessonCompleteView(plan: session.plan, outcome: finished.outcome, reward: finished.reward) {
                    onClose()
                }
                .transition(.opacity)
            } else {
                lesson
            }
        }
        .preferredColorScheme(theme.scheme)
        .onChange(of: session.phase) { _, phase in
            switch phase {
            case .feedback: feedbackCue()
            case .finished: finish()
            case .answering: break
            }
        }
        .alert("Dersten çıkılsın mı?", isPresented: $showQuit) {
            Button("Derse devam et", role: .cancel) {}
            Button("Çık", role: .destructive) { onClose() }
        } message: {
            Text("Şimdi çıkarsan bu dersteki ilerlemen kaydedilmez.")
        }
    }

    private var lesson: some View {
        VStack(spacing: 0) {
            header
            ZStack(alignment: .top) {
                if let ex = session.current {
                    ExerciseHost(exercise: ex, session: session)
                        .id(ex.id)
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                        .padding(.bottom, 12)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                }
                if let combo = session.comboBanner {
                    ComboBanner(count: combo)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .task(id: combo) {
                            try? await Task.sleep(nanoseconds: 1_700_000_000)
                            withAnimation(.easeOut(duration: 0.3)) { session.comboBanner = nil }
                        }
                        .zIndex(2)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .overlay(alignment: .bottom) {
            if session.phase == .feedback, let ex = session.current {
                FeedbackPanel(exercise: ex, correct: session.lastCorrect, typo: session.lastTypo) {
                    withAnimation(.easeInOut(duration: 0.3)) { session.next() }
                }
                .transition(.move(edge: .bottom))
            }
        }
        .animation(.easeOut(duration: 0.22), value: session.phase)
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: session.comboBanner)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Button {
                if session.done == 0 { onClose() } else { showQuit = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.textMuted)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Dersten çık")
            ProgressBar(value: session.progress,
                        color: session.combo >= 3 ? theme.flame : theme.success,
                        track: theme.locked, height: 16)
            if session.combo >= 3 {
                HStack(spacing: 2) {
                    Text("🔥").font(.system(size: 16))
                    Text("\(session.combo)")
                        .font(.rounded(.subheadline, .heavy))
                        .foregroundStyle(theme.flame)
                        .contentTransition(.numericText())
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: session.combo >= 3)
    }

    private func feedbackCue() {
        guard let ex = session.current else { return }
        model.cue(session.lastCorrect ? .correct : .wrong)
        if session.comboBanner != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { model.cue(.combo) }
        }
        if model.data.autoSpeak, [.meaning, .word, .type].contains(ex.kind) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                model.speak(ex.item.en, voice: ex.item.voice)
            }
        }
    }

    private func finish() {
        guard finished == nil else { return }
        let outcome = session.outcome()
        let reward = model.finishLesson(outcome)
        model.cue(reward.passed ? .complete : .wrong)
        withAnimation(.easeInOut(duration: 0.35)) {
            finished = Finished(outcome: outcome, reward: reward)
        }
    }
}

// MARK: - Egzersizi seçen ara görünüm

struct ExerciseHost: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let exercise: Exercise
    @ObservedObject var session: LessonSession

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if exercise.isRetry {
                Label("Önceki hatan", systemImage: "arrow.uturn.backward")
                    .font(.rounded(.footnote, .heavy))
                    .foregroundStyle(theme.flame)
            }
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        let locked = session.phase != .answering
        switch exercise.kind {
        case .intro:
            IntroExercise(ex: exercise) {
                withAnimation(.easeInOut(duration: 0.3)) { session.report(correct: true) }
            }
        case .meaning, .word, .listen:
            ChoiceExercise(ex: exercise, locked: locked) { session.report(correct: $0) }
        case .type:
            TypeExercise(ex: exercise, locked: locked) { ok, typo in session.report(correct: ok, typoOf: typo) }
        case .sentence:
            SentenceExercise(ex: exercise, locked: locked) { session.report(correct: $0) }
        case .match:
            MatchExercise(ex: exercise) { ok in
                if ok { model.cue(.correct) }
                withAnimation(.easeInOut(duration: 0.3)) { session.report(correct: ok, showFeedback: false) }
            }
        case .speak:
            SpeakExercise(ex: exercise, locked: locked,
                          onResult: { session.report(correct: $0) },
                          onSkip: {
                              model.pauseSpeaking()
                              withAnimation(.easeInOut(duration: 0.3)) { session.skipSpeaking() }
                          })
        }
    }
}

struct ComboBanner: View {
    @Environment(\.theme) private var theme
    let count: Int

    var body: some View {
        HStack(spacing: 8) {
            Text("🔥").font(.title2)
            VStack(alignment: .leading, spacing: 0) {
                Text("\(count) doğru üst üste!")
                    .font(.rounded(.headline, .heavy))
                Text(count >= 10 ? "Durdurulamıyorsun!" : "Böyle devam!")
                    .font(.rounded(.caption, .semibold))
                    .opacity(0.85)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Capsule().fill(LinearGradient(colors: [theme.flame, Color(hex: 0xFF5B1F)],
                                                   startPoint: .leading, endPoint: .trailing)))
        .shadow(color: theme.flame.opacity(0.5), radius: 12, y: 4)
        .padding(.top, 6)
    }
}

// MARK: - Ders sonu

struct LessonCompleteView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let plan: LessonPlan
    let outcome: LessonOutcome
    let reward: LessonReward
    let onDone: () -> Void
    @State private var page = 0

    enum Page { case summary, streak, goal, rewards }

    private var pages: [Page] {
        var p: [Page] = [.summary]
        if reward.streakExtended { p.append(.streak) }
        if reward.goalReached { p.append(.goal) }
        if !reward.events.isEmpty { p.append(.rewards) }
        return p
    }

    var body: some View {
        ZStack {
            if reward.passed && current == .summary {
                ConfettiView(colors: [theme.accent, theme.success, theme.info, theme.flame, theme.gold, Color(hex: 0xFF5FA2)])
                    .ignoresSafeArea()
            }
            Group { pageView }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
    }

    private var current: Page { pages[min(page, pages.count - 1)] }

    @ViewBuilder
    private var pageView: some View {
            switch current {
            case .summary:
                LessonSummaryPage(plan: plan, outcome: outcome, reward: reward, onContinue: advance)
                    .transition(.opacity)
            case .streak:
                StreakExtendedView(before: reward.streakBefore, after: reward.streakAfter, onContinue: advance)
                    .transition(.opacity)
            case .goal:
                GoalDoneView(onContinue: advance)
                    .transition(.opacity)
            case .rewards:
                RewardsPage(events: reward.events, onContinue: advance)
                    .transition(.opacity)
            }
    }

    private func advance() {
        if page + 1 < pages.count {
            withAnimation(.easeInOut(duration: 0.35)) { page += 1 }
        } else {
            onDone()
        }
    }
}

struct LessonSummaryPage: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let plan: LessonPlan
    let outcome: LessonOutcome
    let reward: LessonReward
    let onContinue: () -> Void
    @State private var starsShown = 0
    @State private var showMistakes = false
    @State private var appeared = false

    private var mistakes: [ItemResult] { outcome.results.filter { $0.mistakes > 0 } }
    private var showsStars: Bool { plan.mode == .learn || plan.mode == .test }

    var body: some View {
        ZStack {
            VStack(spacing: 16) {
                Spacer(minLength: 8)
                MascotView(mood: reward.passed ? (reward.perfect ? .wow : .cheer) : .sad,
                           accessory: model.accessory, size: 140)
                    .scaleEffect(appeared ? 1 : 0.4)
                    .opacity(appeared ? 1 : 0)
                Text(title)
                    .font(.rounded(.largeTitle, .heavy))
                    .foregroundStyle(reward.passed ? theme.gold : theme.text)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Text(subtitle)
                    .font(.rounded(.body, .semibold))
                    .foregroundStyle(theme.textMuted)
                    .multilineTextAlignment(.center)
                if showsStars && reward.passed {
                    HStack(spacing: 10) {
                        ForEach(1...3, id: \.self) { i in
                            Image(systemName: "star.fill")
                                .font(.system(size: i == 2 ? 46 : 38))
                                .foregroundStyle(i <= starsShown ? theme.gold : theme.locked)
                                .scaleEffect(i <= starsShown ? 1 : 0.8)
                                .offset(y: i == 2 ? -8 : 0)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(reward.stars) yıldız")
                }
                HStack(spacing: 10) {
                    StatBox(title: model.data.isDoubleXP ? "2x XP" : "TOPLAM XP", value: "+\(reward.xp)",
                            icon: "bolt.fill", color: theme.gold)
                    StatBox(title: accuracyTitle, value: "%\(Int((reward.accuracy * 100).rounded()))",
                            icon: "target", color: theme.success)
                    StatBox(title: "SÜRE", value: formatDuration(reward.seconds),
                            icon: "stopwatch.fill", color: theme.info)
                }
                if reward.gems > 0 {
                    Text("+\(reward.gems) 💎 kazandın")
                        .font(.rounded(.subheadline, .heavy))
                        .foregroundStyle(theme.gem)
                }
                if !mistakes.isEmpty { mistakesSection }
                Spacer(minLength: 8)
                ChunkyButton(title: "Devam et", kind: .accent) { onContinue() }
            }
        }
        .onAppear { animateIn() }
    }

    private var title: String {
        if plan.mode == .skipTest { return reward.passed ? "Atlama başarılı!" : "Bu sefer olmadı" }
        if plan.mode == .quick { return plan.title }
        if reward.perfect { return "Kusursuz!" }
        switch plan.mode {
        case .test: return "Ünite tamamlandı!"
        case .review: return "Tekrar tamamlandı!"
        case .practice: return "Antrenman bitti!"
        case .custom: return "Deste çalışıldı!"
        default: return "Ders tamamlandı!"
        }
    }

    private var subtitle: String {
        if plan.mode == .quick {
            return "60 saniyede \(outcome.quiz) doğru! Rekorun: \(model.data.bestQuickScore)"
        }
        if plan.mode == .skipTest {
            return reward.passed ? "Bu üniteleri zaten biliyorsun. Yeni seviyene hoş geldin!"
                : "Sorun değil! Kelimeleri derslerle öğrenip sonra tekrar deneyebilirsin."
        }
        if reward.perfect { return "Hiç hata yapmadın. Harikasın!" }
        if reward.accuracy >= 0.8 { return "Çok iyi gidiyorsun, aynen devam!" }
        if reward.accuracy >= 0.6 { return "Güzel! Hatalı kelimeler tekrar listene eklendi." }
        return "Hatalar öğrenmenin parçası. Bu kelimeler sana tekrar gelecek."
    }

    private var accuracyTitle: String {
        reward.accuracy >= 0.95 ? "MÜKEMMEL" : (reward.accuracy >= 0.8 ? "ÇOK İYİ" : "DOĞRULUK")
    }

    private var mistakesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { showMistakes.toggle() }
            } label: {
                HStack {
                    Text("Zorlandığın kelimeler (\(mistakes.count))")
                        .font(.rounded(.subheadline, .heavy))
                    Spacer()
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(showMistakes ? 180 : 0))
                }
                .foregroundStyle(theme.text)
            }
            if showMistakes {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(mistakes, id: \.item.key) { r in
                            HStack(spacing: 10) {
                                Button {
                                    model.speak(r.item.en, voice: r.item.voice)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill").foregroundStyle(theme.info)
                                }
                                Text(r.item.en).font(.rounded(.body, .bold)).foregroundStyle(theme.text)
                                Spacer()
                                Text(r.item.tr).font(.rounded(.subheadline)).foregroundStyle(theme.textMuted)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                    }
                }
                .frame(maxHeight: 150)
            }
        }
        .card(padding: 14)
    }

    private func animateIn() {
        withAnimation(.spring(response: 0.55, dampingFraction: 0.6)) { appeared = true }
        guard showsStars && reward.passed else { return }
        for i in 1...max(1, reward.stars) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35 + Double(i) * 0.28) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { starsShown = i }
                model.cue(.match)
            }
        }
    }
}

struct StatBox: View {
    @Environment(\.theme) private var theme
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.rounded(.caption2, .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(color)
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(value)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .font(.rounded(.title3, .heavy))
            .foregroundStyle(color)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(theme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(color, lineWidth: 2))
    }
}

struct RewardsPage: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let events: [GameEvent]
    let onContinue: () -> Void
    @State private var shown = 0

    var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 8)
            MascotView(mood: .wink, accessory: model.accessory, size: 110)
            Text("Ödüllerin!")
                .font(.rounded(.largeTitle, .heavy))
                .foregroundStyle(theme.text)
            VStack(spacing: 10) {
                ForEach(Array(events.enumerated()), id: \.offset) { i, e in
                    HStack(spacing: 12) {
                        Text(e.icon).font(.system(size: 28))
                        Text(String(e.message.drop(while: { $0 != " " }).dropFirst()))
                            .font(.rounded(.body, .bold))
                            .foregroundStyle(theme.text)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .card(padding: 14)
                    .opacity(i < shown ? 1 : 0)
                    .offset(y: i < shown ? 0 : 20)
                }
            }
            Spacer(minLength: 8)
            ChunkyButton(title: "Harika!", kind: .accent) { onContinue() }
        }
        .onAppear {
            for i in 0..<events.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2 + Double(i) * 0.25) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shown = i + 1 }
                    if case .levelUp = events[i] { model.cue(.levelUp) } else { model.cue(.match) }
                }
            }
        }
    }
}

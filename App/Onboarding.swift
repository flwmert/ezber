import SwiftUI
import UniformTypeIdentifiers

// MARK: - İlk açılış

struct OnboardingView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme

    enum Step: Int, CaseIterable {
        case welcome, name, motivation, goal, level, pickLevel, placement, result, reminder, ready
    }

    struct Choice: Identifiable {
        let id: String
        let emoji: String
        let title: String
        let detail: String
    }

    private static let motivations: [Choice] = [
        Choice(id: "travel", emoji: "✈️", title: "Seyahat", detail: "Yurt dışında rahat anlaşmak"),
        Choice(id: "career", emoji: "💼", title: "Kariyer", detail: "İş ve mülakatlar için"),
        Choice(id: "series", emoji: "🎬", title: "Dizi ve film", detail: "Altyazısız izlemek"),
        Choice(id: "games", emoji: "🎮", title: "Oyunlar", detail: "Oyunlarda ve sohbette"),
        Choice(id: "school", emoji: "🎓", title: "Okul ve sınav", detail: "YDS, IELTS, okul dersleri"),
        Choice(id: "self", emoji: "🧠", title: "Kendimi geliştirmek", detail: "Beynimi zinde tutmak"),
    ]

    private static let goals: [(xp: Int, title: String, detail: String)] = [
        (10, "Rahat", "Günde ~3 dakika"),
        (20, "Normal", "Günde ~7 dakika"),
        (30, "Ciddi", "Günde ~10 dakika"),
        (50, "Yoğun", "Günde ~15 dakika"),
    ]

    @State private var step: Step = .welcome
    @State private var forward = true
    @State private var name = ""
    @State private var motivation: String? = nil
    @State private var goal = 20
    @State private var level: CEFR = .a1
    @State private var reminderTime = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var importing = false
    @State private var restoreFailed = false
    @FocusState var nameFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if step != .welcome && step != .placement {
                topBar
            }
            ZStack {
                content
                    .id(step)
                    .transition(.asymmetric(
                        insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                        removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)))
            }
            .frame(maxHeight: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .data]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let raw = try? Data(contentsOf: url), model.restore(from: raw) {
                model.cue(.complete)
            } else {
                restoreFailed = true
            }
        }
        .alert("Yedek açılamadı", isPresented: $restoreFailed) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Seçtiğin dosya bir Ezber yedeği değil ya da bozuk.")
        }
    }

    // MARK: Üst çubuk

    private var topBar: some View {
        let steps: [Step] = [.name, .motivation, .goal, .level, .reminder, .ready]
        let index = steps.firstIndex(of: progressStep) ?? 0
        return HStack(spacing: 14) {
            Button(action: back) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.textMuted)
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Geri")
            ProgressBar(value: Double(index + 1) / Double(steps.count), color: theme.accent, track: theme.locked, height: 14)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var progressStep: Step {
        switch step {
        case .pickLevel, .placement, .result: return .level
        default: return step
        }
    }

    // MARK: Adımlar

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome: welcome
        case .name: nameStep
        case .motivation: motivationStep
        case .goal: goalStep
        case .level: levelStep
        case .pickLevel: pickLevelStep
        case .placement:
            PlacementTestView(mode: .onboarding({ result in
                level = result
                go(.result)
            }), onCancel: { go(.level, forward: false) })
        case .result: resultStep
        case .reminder: reminderStep
        case .ready: readyStep
        }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer()
            MascotView(mood: .cheer, accessory: .none, size: 170)
            Text("Merhaba! Ben Kıvı 👋")
                .font(.rounded(.largeTitle, .heavy))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)
            Text("Günde birkaç dakikayla İngilizce kelime hazineni büyütelim. Eğlenceli, kısa ve her gün biraz.")
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Spacer()
            ChunkyButton(title: "Başlayalım", kind: .accent) { go(.name) }
            Button("Yedeğim var, geri yükle") { importing = true }
                .font(.rounded(.subheadline, .bold))
                .foregroundStyle(theme.info)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private var nameStep: some View {
        StepLayout(mood: .happy, bubble: "Sana nasıl seslenmemi istersin?") {
            TextField("Adın ya da lakabın", text: $name)
                .font(.rounded(.title3, .bold))
                .foregroundStyle(theme.text)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($nameFocused)
                .onSubmit { go(.motivation) }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(nameFocused ? theme.info : theme.locked, lineWidth: 2))
        } footer: {
            ChunkyButton(title: name.trimmed.isEmpty ? "Atla" : "Devam", kind: name.trimmed.isEmpty ? .neutral : .accent) {
                go(.motivation)
            }
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { nameFocused = true } }
    }

    private var motivationStep: some View {
        StepLayout(mood: .think, bubble: name.trimmed.isEmpty ? "Neden İngilizce öğreniyorsun?" : "Memnun oldum \(name.trimmed)! Neden İngilizce öğreniyorsun?") {
            VStack(spacing: 10) {
                ForEach(Self.motivations) { m in
                    SelectRow(emoji: m.emoji, title: m.title, detail: m.detail, selected: motivation == m.id) {
                        motivation = m.id
                    }
                }
            }
        } footer: {
            ChunkyButton(title: "Devam", kind: .accent, enabled: motivation != nil) { go(.goal) }
        }
    }

    private var goalStep: some View {
        StepLayout(mood: .happy, bubble: "Günlük hedefin ne olsun? Sonra değiştirebilirsin.") {
            VStack(spacing: 10) {
                ForEach(Self.goals, id: \.xp) { g in
                    SelectRow(emoji: g.xp >= 50 ? "🔥" : (g.xp >= 30 ? "💪" : (g.xp >= 20 ? "🙂" : "😌")),
                              title: "\(g.title) · \(g.xp) XP", detail: g.detail, selected: goal == g.xp) {
                        goal = g.xp
                    }
                }
            }
        } footer: {
            ChunkyButton(title: "Devam", kind: .accent) { go(.level) }
        }
    }

    private var levelStep: some View {
        StepLayout(mood: .think, bubble: "İngilizcen ne durumda?") {
            VStack(spacing: 10) {
                SelectRow(emoji: "🌱", title: "Sıfırdan başlıyorum", detail: "En baştan, A1 seviyesinden", selected: false) {
                    level = .a1
                    go(.reminder)
                }
                SelectRow(emoji: "🧭", title: "Seviyemi bul", detail: "2 dakikalık kısa test", selected: false) {
                    go(.placement)
                }
                SelectRow(emoji: "📋", title: "Seviyemi biliyorum", detail: "A1–C2 arasından seç", selected: false) {
                    go(.pickLevel)
                }
            }
        } footer: {
            EmptyView()
        }
    }

    private var pickLevelStep: some View {
        StepLayout(mood: .happy, bubble: "Hangi seviyeden başlayalım? Önceki üniteler senin için açılır.") {
            VStack(spacing: 10) {
                ForEach(CEFR.allCases) { l in
                    SelectRow(emoji: l.emoji, title: "\(l.rawValue) · \(l.title)", detail: l.summary, selected: level == l) {
                        level = l
                    }
                }
            }
        } footer: {
            ChunkyButton(title: "Devam", kind: .accent) { go(.reminder) }
        }
    }

    private var resultStep: some View {
        VStack(spacing: 16) {
            Spacer()
            MascotView(mood: level >= .b1 ? .wow : .cheer, accessory: .none, size: 140)
            Text("Başlangıç seviyen")
                .font(.rounded(.title3, .bold))
                .foregroundStyle(theme.textMuted)
            Text("\(level.emoji) \(level.rawValue)")
                .font(.system(size: 64, weight: .black, design: .rounded))
                .foregroundStyle(theme.accent)
            Text(level.title)
                .font(.rounded(.title2, .heavy))
                .foregroundStyle(theme.text)
            Text(unlockedText)
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Spacer()
            ChunkyButton(title: "Harika, devam", kind: .accent) { go(.reminder) }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private var unlockedText: String {
        if level == .a1 { return "En baştan, sağlam temellerle başlıyoruz!" }
        let below = CEFR.allCases.filter { $0 < level }.map(\.rawValue).joined(separator: ", ")
        return "\(below) üniteleri senin için açıldı. İstersen onları da tekrar yapabilirsin."
    }

    private var reminderStep: some View {
        StepLayout(mood: .wink, bubble: "Her gün aynı saatte hatırlatayım mı? Alışkanlık böyle oluşur!") {
            VStack(spacing: 14) {
                DatePicker("Saat", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .card(padding: 8)
                Text("O gün dersini yaptıysan bildirim gelmez.")
                    .font(.rounded(.footnote, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
        } footer: {
            VStack(spacing: 8) {
                ChunkyButton(title: "Hatırlat", icon: "bell.fill", kind: .accent) {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
                    model.update {
                        $0.reminderHour = c.hour ?? 20
                        $0.reminderMinute = c.minute ?? 0
                    }
                    Task {
                        _ = await model.setReminder(enabled: true)
                        go(.ready)
                    }
                }
                Button("Şimdi değil") { go(.ready) }
                    .font(.rounded(.subheadline, .bold))
                    .foregroundStyle(theme.textMuted)
                    .padding(.vertical, 6)
            }
        }
    }

    private var readyStep: some View {
        VStack(spacing: 16) {
            Spacer()
            MascotView(mood: .cheer, accessory: .none, size: 160)
            Text(name.trimmed.isEmpty ? "Hazırsın!" : "Hazırsın, \(name.trimmed)!")
                .font(.rounded(.largeTitle, .heavy))
                .foregroundStyle(theme.text)
            VStack(spacing: 8) {
                Pill(text: "🎯 Günde \(goal) XP", color: theme.gold)
                Pill(text: "\(level.emoji) \(level.rawValue) seviyesinden başlıyorsun", color: theme.success)
                if let course = Catalog.suggestedCourse(for: motivation) {
                    Pill(text: "\(Catalog.course(course).emoji) Sana özel kurs: \(Catalog.course(course).title)", color: theme.info)
                }
            }
            Text("İlk dersin 3 dakika sürer. Yeni kelimeleri öğrenip hemen pratik yapacaksın.")
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Spacer()
            ChunkyButton(title: "İlk dersime başla", icon: "play.fill", kind: .accent) {
                model.completeOnboarding(name: name, motivation: motivation, goal: goal, level: level)
                model.cue(.complete)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { model.startNextLesson() }
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    // MARK: Gezinme

    private func go(_ s: Step, forward: Bool = true) {
        nameFocused = false
        self.forward = forward
        withAnimation(.easeInOut(duration: 0.3)) { step = s }
    }

    private func back() {
        let previous: Step
        switch step {
        case .name: previous = .welcome
        case .motivation: previous = .name
        case .goal: previous = .motivation
        case .level: previous = .goal
        case .pickLevel, .result: previous = .level
        case .reminder: previous = .level
        case .ready: previous = .reminder
        default: previous = .welcome
        }
        go(previous, forward: false)
    }
}

/// Maskot + konuşma balonu + içerik + alt buton düzeni
struct StepLayout<Content: View, Footer: View>: View {
    @EnvironmentObject var model: AppModel
    let mood: MascotMood
    let bubble: String
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .center, spacing: 14) {
                        MascotView(mood: mood, accessory: .none, size: 78)
                        SpeechBubble(text: bubble, font: .rounded(.headline, .bold))
                        Spacer(minLength: 0)
                    }
                    content
                }
                .padding(.top, 16)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            footer
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}

struct SelectRow: View {
    @Environment(\.theme) private var theme
    let emoji: String
    let title: String
    let detail: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Text(emoji).font(.system(size: 28)).frame(width: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.rounded(.headline, .heavy))
                        .foregroundStyle(theme.text)
                    Text(detail)
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(theme.info)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(selected ? theme.info.opacity(0.14) : theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(selected ? theme.info : theme.locked, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(selected ? theme.info.opacity(0.5) : theme.locked).offset(y: 4))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Seviye testi

struct PlacementTestView: View {
    enum Mode {
        case onboarding((CEFR) -> Void)
        case retake
    }

    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let mode: Mode
    var onCancel: (() -> Void)? = nil

    private static let perLevel = 4

    @State private var levelIndex = 0
    @State private var asked = 0
    @State private var correctInLevel = 0
    @State private var wrongInLevel = 0
    @State private var words: [Word] = []
    @State private var current: Word? = nil
    @State private var options: [String] = []
    @State private var answer = 0
    @State private var picked: Int? = nil
    @State private var result: CEFR? = nil
    @State private var totalAsked = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Button {
                    if let onCancel { onCancel() } else { dismiss() }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(theme.textMuted)
                        .frame(width: 36, height: 36)
                }
                ProgressBar(value: result != nil ? 1 : Double(levelIndex * Self.perLevel + asked) / Double(CEFR.allCases.count * Self.perLevel),
                            color: theme.info, track: theme.locked, height: 14)
            }
            if let result {
                resultView(result)
            } else if let word = current {
                question(word)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(theme.background.ignoresSafeArea())
        .onAppear { startLevel() }
    }

    private var level: CEFR { CEFR.allCases[min(levelIndex, CEFR.allCases.count - 1)] }

    private func question(_ word: Word) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Pill(text: "\(level.emoji) \(level.rawValue) soruları", color: theme.info)
            Text("Bu kelimenin anlamı ne?")
                .font(.rounded(.title2, .heavy))
                .foregroundStyle(theme.text)
            HStack(spacing: 12) {
                Text(word.en)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(theme.text)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                Spacer(minLength: 0)
                SpeakButton(text: word.en, voice: model.data.accent, size: 48)
            }
            .card(padding: 16)
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, text in
                    OptionRow(number: i + 1, text: text, state: state(i)) { choose(i) }
                        .disabled(picked != nil)
                }
            }
            Button {
                choose(-1)
            } label: {
                Text("Bilmiyorum")
                    .font(.rounded(.subheadline, .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .foregroundStyle(theme.textMuted)
            .disabled(picked != nil)
        }
        .id(word.key)
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
    }

    private func resultView(_ level: CEFR) -> some View {
        VStack(spacing: 16) {
            Spacer()
            MascotView(mood: level >= .b1 ? .wow : .cheer, accessory: model.accessory, size: 130)
            Text("Başlangıç seviyen")
                .font(.rounded(.title3, .bold))
                .foregroundStyle(theme.textMuted)
            Text("\(level.emoji) \(level.rawValue) · \(level.title)")
                .font(.rounded(.largeTitle, .heavy))
                .foregroundStyle(theme.accent)
                .multilineTextAlignment(.center)
            Text("\(totalAsked) soruya göre en uygun başlangıç noktası bu.")
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
            Spacer()
            ChunkyButton(title: "Bu seviyeden başla", kind: .accent) {
                model.setLevel(level)
                model.cue(.complete)
                dismiss()
            }
        }
    }

    private func state(_ i: Int) -> OptionState {
        guard let p = picked else { return .normal }
        if i == answer { return .correct }
        if i == p { return .wrong }
        return .dimmed
    }

    private func startLevel() {
        guard current == nil, result == nil else { return }
        words = Array(Catalog.words(level: level).shuffled().prefix(Self.perLevel + 2))
        asked = 0
        correctInLevel = 0
        wrongInLevel = 0
        nextQuestion()
    }

    private func nextQuestion() {
        guard !words.isEmpty else {
            finishLevel()
            return
        }
        let w = words.removeFirst()
        let pool = Catalog.words(level: level).map(\.tr)
        let (o, a) = LessonBuilder.choice(w.tr, from: pool)
        withAnimation(.easeInOut(duration: 0.25)) {
            current = w
            options = o
            answer = a
            picked = nil
        }
    }

    private func choose(_ i: Int) {
        guard picked == nil else { return }
        picked = i
        asked += 1
        totalAsked += 1
        if i == answer {
            correctInLevel += 1
            model.cue(.correct)
        } else {
            wrongInLevel += 1
            model.cue(.wrong)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            if wrongInLevel >= 2 || asked >= Self.perLevel {
                finishLevel()
            } else {
                nextQuestion()
            }
        }
    }

    private func finishLevel() {
        let passed = correctInLevel >= Self.perLevel - 1
        if passed && levelIndex < CEFR.allCases.count - 1 {
            levelIndex += 1
            current = nil
            startLevel()
        } else {
            let found = passed ? CEFR.c2 : level
            switch mode {
            case .onboarding(let done):
                done(found)
            case .retake:
                withAnimation(.easeInOut(duration: 0.3)) { result = found }
                model.cue(.complete)
            }
        }
    }
}

// MARK: - Yenilikler (1.x'ten gelenler için)

struct WhatsNewView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var name = ""

    private let features: [(String, String, String)] = [
        ("🗺️", "Öğrenme yolu", "A1'den C2'ye 58 ünite, kısa dersler ve ünite testleri"),
        ("🎮", "7 çeşit alıştırma", "Dinle, eşleştir, cümle kur, yaz, konuş ve daha fazlası"),
        ("📚", "Konu kursları", "Phrasal verbs, deyimler, seyahat, iş ve oyun İngilizcesi"),
        ("🔥", "Yeni seri sistemi", "Dondurucu, seri onarımı, takvim ve seri ödülleri"),
        ("💎", "Elmas ve mağaza", "8 tema ve Kıvı için aksesuarlar"),
        ("🎯", "Görevler ve rozetler", "Her gün yeni görevler, 30 rozet"),
        ("🔁", "Akıllı tekrar", "Unutmak üzere olduğun kelimeler tam zamanında"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                MascotView(mood: .cheer, accessory: .partyHat, size: 120)
                    .padding(.top, 24)
                Text("Ezber 2.0'a hoş geldin! 🎉")
                    .font(.rounded(.title, .heavy))
                    .foregroundStyle(theme.text)
                    .multilineTextAlignment(.center)
                Text("Uygulamayı baştan yaptık. Kelimelerin, serin ve XP'n korundu.")
                    .font(.rounded(.body, .semibold))
                    .foregroundStyle(theme.textMuted)
                    .multilineTextAlignment(.center)
                VStack(spacing: 10) {
                    ForEach(features, id: \.1) { f in
                        HStack(spacing: 14) {
                            Text(f.0).font(.system(size: 28)).frame(width: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.1).font(.rounded(.headline, .heavy)).foregroundStyle(theme.text)
                                Text(f.2).font(.rounded(.subheadline)).foregroundStyle(theme.textMuted)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
                .card(padding: 16)
                HStack(spacing: 10) {
                    Text("🎁").font(.system(size: 28))
                    Text("Hoş geldin hediyesi: hesabında en az 200 💎 var!")
                        .font(.rounded(.subheadline, .heavy))
                        .foregroundStyle(theme.gem)
                    Spacer(minLength: 0)
                }
                .card(padding: 14)
                LabeledField(title: "Sana nasıl seslenelim? (isteğe bağlı)", text: $name, autocap: true)
                ChunkyButton(title: "Hadi başlayalım!", kind: .accent) {
                    if !name.trimmed.isEmpty { model.update { $0.name = name.trimmed } }
                    model.markWhatsNewSeen()
                    model.cue(.complete)
                }
            }
            .padding(20)
        }
        .background(theme.background.ignoresSafeArea())
        .onAppear { name = model.data.name }
    }
}

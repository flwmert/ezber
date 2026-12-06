import SwiftUI

// MARK: - Ortak parçalar

extension LessonItem {
    /// Kelimenin dilinin Türkçe adı (İngilizce, Almanca…)
    var languageName: String { Languages.find(String(voice.prefix(2))).name }
}

struct ExerciseTitle: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        Text(text)
            .font(.rounded(.title2, .heavy))
            .foregroundStyle(theme.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct SpeakButton: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let text: String
    let voice: String
    var slow = false
    var size: CGFloat = 52

    var body: some View {
        Button {
            model.speak(text, voice: voice, slow: slow)
        } label: {
            Image(systemName: slow ? "tortoise.fill" : "speaker.wave.2.fill")
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).fill(theme.info))
                .background(
                    RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                        .fill(Color(hex: 0x1899D6))
                        .offset(y: 4)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(slow ? "Yavaş dinle" : "Dinle")
    }
}

enum OptionState { case normal, selected, correct, wrong, dimmed }

struct OptionRow: View {
    @Environment(\.theme) private var theme
    let number: Int
    let text: String
    let state: OptionState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text("\(number)")
                    .font(.rounded(.caption, .heavy))
                    .frame(width: 26, height: 26)
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(border, lineWidth: 2))
                    .foregroundStyle(border)
                Text(text)
                    .font(.rounded(.body, .semibold))
                    .foregroundStyle(theme.text)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(tint))
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(border, lineWidth: 2))
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(border.opacity(0.6))
                    .offset(y: 4)
            )
        }
        .buttonStyle(.plain)
        .opacity(state == .dimmed ? 0.45 : 1)
    }

    private var border: Color {
        switch state {
        case .selected: return theme.info
        case .correct: return theme.success
        case .wrong: return theme.error
        default: return theme.locked
        }
    }

    private var tint: Color {
        switch state {
        case .selected: return theme.info.opacity(0.15)
        case .correct: return theme.success.opacity(0.18)
        case .wrong: return theme.error.opacity(0.18)
        default: return .clear
        }
    }
}

// MARK: - Yeni kelime tanıtımı

struct IntroExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let ex: Exercise
    let onDone: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Yeni kelime", systemImage: "sparkles")
                    .font(.rounded(.subheadline, .heavy))
                    .foregroundStyle(theme.gold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.gold.opacity(0.15)))
                Spacer()
            }
            Spacer(minLength: 0)
            WordBadge(emoji: ex.item.emoji, text: ex.item.en, size: 112)
                .scaleEffect(appeared ? 1 : 0.5)
                .opacity(appeared ? 1 : 0)
            Text(ex.item.en)
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
            HStack(spacing: 14) {
                SpeakButton(text: ex.item.en, voice: ex.item.voice)
                SpeakButton(text: ex.item.en, voice: ex.item.voice, slow: true)
            }
            Text(ex.item.tr)
                .font(.rounded(.title2, .bold))
                .foregroundStyle(theme.accent)
                .multilineTextAlignment(.center)
            if !ex.item.exEN.isEmpty {
                exampleCard
            }
            Spacer(minLength: 0)
            ChunkyButton(title: "Devam et", kind: .accent) { onDone() }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appeared = true }
            if model.data.autoSpeak { model.speak(ex.item.en, voice: ex.item.voice) }
        }
    }

    private var exampleCard: some View {
        Button {
            model.speak(ex.item.exEN, voice: ex.item.voice)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.footnote)
                        .foregroundStyle(theme.info)
                        .padding(.top, 3)
                    Text(highlighted(ex.item.exEN, word: ex.item.en, color: theme.accent))
                        .font(.rounded(.body))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.leading)
                }
                if !ex.item.exTR.isEmpty {
                    Text(ex.item.exTR)
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                        .padding(.leading, 24)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 14)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Çoktan seçmeli (anlam, kelime, dinleme)

struct ChoiceExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let ex: Exercise
    let locked: Bool
    let onSubmit: (Bool) -> Void
    @State private var selected: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExerciseTitle(text: title)
            prompt
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                ForEach(Array(ex.options.enumerated()), id: \.offset) { i, option in
                    OptionRow(number: i + 1, text: option, state: state(i)) { select(i) }
                        .disabled(locked)
                }
            }
            Spacer(minLength: 0)
            ChunkyButton(title: "Kontrol et", kind: .success, enabled: selected != nil && !locked) {
                if let s = selected { onSubmit(s == ex.answer) }
            }
        }
        .onAppear {
            if ex.kind == .listen {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    model.speak(ex.item.en, voice: ex.item.voice)
                }
            }
        }
    }

    private var title: String {
        switch ex.kind {
        case .meaning: return "Bu kelimenin anlamı ne?"
        case .listen: return "Duyduğun kelimeyi seç"
        default: return "\(ex.item.languageName) karşılığı hangisi?"
        }
    }

    @ViewBuilder
    private var prompt: some View {
        if ex.kind == .listen {
            HStack(spacing: 18) {
                Spacer()
                SpeakButton(text: ex.item.en, voice: ex.item.voice, size: 96)
                SpeakButton(text: ex.item.en, voice: ex.item.voice, slow: true, size: 64)
                Spacer()
            }
            .padding(.vertical, 8)
        } else {
            HStack(spacing: 12) {
                MascotView(mood: .think, accessory: model.accessory, size: 66)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        if ex.kind == .word && !ex.item.emoji.isEmpty {
                            Text(ex.item.emoji).font(.title)
                        }
                        Text(ex.kind == .meaning ? ex.item.en : ex.item.tr)
                            .font(.rounded(.title, .heavy))
                            .foregroundStyle(theme.text)
                            .minimumScaleFactor(0.5)
                            .lineLimit(2)
                    }
                    if ex.kind == .meaning {
                        Button {
                            model.speak(ex.item.en, voice: ex.item.voice)
                        } label: {
                            Label("Dinle", systemImage: "speaker.wave.2.fill")
                                .font(.rounded(.subheadline, .bold))
                        }
                        .foregroundStyle(theme.info)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.surfaceHigh))
            }
        }
    }

    private func state(_ i: Int) -> OptionState {
        if locked {
            if i == ex.answer { return .correct }
            if i == selected { return .wrong }
            return .dimmed
        }
        return selected == i ? .selected : .normal
    }

    private func select(_ i: Int) {
        selected = i
        Haptics.tap()
        if ex.kind == .word || ex.kind == .listen {
            model.speak(ex.options[i], voice: ex.item.voice)
        }
    }
}

// MARK: - Yazarak cevap

struct TypeExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let ex: Exercise
    let locked: Bool
    let onSubmit: (Bool, String?) -> Void
    @State private var input = ""
    @State private var hint = false
    @FocusState var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExerciseTitle(text: "\(ex.item.languageName) karşılığını yaz")
            HStack(spacing: 14) {
                WordBadge(emoji: ex.item.emoji, text: ex.item.tr, size: 60)
                VStack(alignment: .leading, spacing: 6) {
                    Text(ex.item.tr)
                        .font(.rounded(.title2, .heavy))
                        .foregroundStyle(theme.text)
                        .minimumScaleFactor(0.6)
                    Text(pattern)
                        .font(.system(.headline, design: .monospaced).weight(.bold))
                        .foregroundStyle(theme.textMuted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                }
                Spacer(minLength: 0)
            }
            .card(padding: 14)
            TextField("\(ex.item.languageName) yaz…", text: $input)
                .font(.rounded(.title3, .semibold))
                .foregroundStyle(theme.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($focused)
                .onSubmit { check() }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(focused ? theme.info : theme.locked, lineWidth: 2))
                .disabled(locked)
            if !hint && !locked {
                Button {
                    hint = true
                    Haptics.tap()
                } label: {
                    Label("İpucu: ilk harfi göster", systemImage: "lightbulb.fill")
                        .font(.rounded(.subheadline, .bold))
                }
                .foregroundStyle(theme.gold)
            }
            Spacer(minLength: 0)
            ChunkyButton(title: "Kontrol et", kind: .success, enabled: !input.trimmed.isEmpty && !locked) { check() }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { focused = true }
        }
    }

    private var pattern: String {
        var parts: [String] = []
        for (i, c) in Array(ex.item.en).enumerated() {
            if c == " " {
                parts.append(" ")
            } else if i == 0 && hint {
                parts.append(String(c))
            } else if c == "-" || c == "'" || c == "," {
                parts.append(String(c))
            } else {
                parts.append("_")
            }
        }
        return parts.joined(separator: " ")
    }

    private func check() {
        guard !locked, !input.trimmed.isEmpty else { return }
        focused = false
        switch TextMatch.check(input, against: ex.item.en) {
        case .exact: onSubmit(true, nil)
        case .typo: onSubmit(true, ex.item.en)
        case .wrong: onSubmit(false, nil)
        }
    }
}

// MARK: - Cümle kurma

struct TileView: View {
    @Environment(\.theme) private var theme
    let text: String
    let used: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.rounded(.body, .semibold))
                .foregroundStyle(used ? Color.clear : theme.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(used ? theme.locked : theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(used ? Color.clear : theme.locked, lineWidth: 2))
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(used ? Color.clear : theme.locked)
                        .offset(y: 3)
                )
        }
        .buttonStyle(.plain)
    }
}

struct SentenceExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let ex: Exercise
    let locked: Bool
    let onSubmit: (Bool) -> Void
    @State private var picked: [Int] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExerciseTitle(text: ex.item.exTR.isEmpty ? "Duyduğun cümleyi kur" : "Bu cümleyi \(ex.item.languageName) kur")
            HStack(alignment: .center, spacing: 12) {
                MascotView(mood: .happy, accessory: model.accessory, size: 62)
                if ex.item.exTR.isEmpty {
                    Button {
                        model.speak(ex.item.exEN, voice: ex.item.voice)
                    } label: {
                        SpeechBubble(text: "🔊 Tekrar dinle")
                    }
                    .buttonStyle(.plain)
                    SpeakButton(text: ex.item.exEN, voice: ex.item.voice, slow: true, size: 44)
                } else {
                    SpeechBubble(text: ex.item.exTR)
                }
                Spacer(minLength: 0)
            }
            answerArea
            Spacer(minLength: 0)
            FlowLayout(spacing: 8) {
                ForEach(Array(ex.bank.enumerated()), id: \.offset) { i, word in
                    TileView(text: word, used: picked.contains(i)) { add(i) }
                        .disabled(picked.contains(i) || locked)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            ChunkyButton(title: "Kontrol et", kind: .success, enabled: !picked.isEmpty && !locked) { check() }
        }
        .onAppear {
            if ex.item.exTR.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    model.speak(ex.item.exEN, voice: ex.item.voice)
                }
            }
        }
    }

    private var answerArea: some View {
        FlowLayout(spacing: 8) {
            ForEach(picked, id: \.self) { i in
                TileView(text: ex.bank[i], used: false) { remove(i) }
                    .disabled(locked)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .padding(.vertical, 4)
        .background(alignment: .top) {
            VStack(spacing: 50) {
                Rectangle().fill(theme.locked).frame(height: 2)
                Rectangle().fill(theme.locked).frame(height: 2)
            }
            .padding(.top, 50)
        }
    }

    private func add(_ i: Int) {
        guard !locked else { return }
        Haptics.tap()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { picked.append(i) }
    }

    private func remove(_ i: Int) {
        guard !locked else { return }
        Haptics.tap()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { picked.removeAll { $0 == i } }
    }

    private func check() {
        let built = TextMatch.normalize(picked.map { ex.bank[$0] }.joined(separator: " "))
        let target = TextMatch.normalize(ex.tokens.joined(separator: " "))
        onSubmit(built == target)
        model.speak(ex.item.exEN, voice: ex.item.voice)
    }
}

// MARK: - Eşleştirme

struct MatchTile: View {
    @Environment(\.theme) private var theme
    let text: String
    let state: OptionState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.rounded(.body, .semibold))
                .foregroundStyle(state == .dimmed ? theme.success : theme.text)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
                .frame(maxWidth: .infinity, minHeight: 56)
                .padding(.horizontal, 8)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(border, lineWidth: 2))
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(state == .dimmed ? Color.clear : border.opacity(0.6))
                        .offset(y: 4)
                )
        }
        .buttonStyle(.plain)
        .opacity(state == .dimmed ? 0.5 : 1)
        .modifier(ShakeEffect(animatableData: state == .wrong ? 1 : 0))
        .animation(.default, value: state == .wrong)
        .disabled(state == .dimmed)
    }

    private var border: Color {
        switch state {
        case .selected: return theme.info
        case .wrong: return theme.error
        case .dimmed, .correct: return theme.success
        case .normal: return theme.locked
        }
    }

    private var fill: Color {
        switch state {
        case .selected: return theme.info.opacity(0.15)
        case .wrong: return theme.error.opacity(0.15)
        case .dimmed, .correct: return theme.success.opacity(0.12)
        case .normal: return theme.surface
        }
    }
}

struct MatchExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let ex: Exercise
    let onDone: (Bool) -> Void
    @State private var left: [LessonItem] = []
    @State private var right: [LessonItem] = []
    @State private var selLeft: String? = nil
    @State private var selRight: String? = nil
    @State private var matched: Set<String> = []
    @State private var wrong: Set<String> = []
    @State private var mistakes = 0
    @State private var finished = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExerciseTitle(text: "Eşleştir")
            Text("Her kelimeyi anlamıyla eşleştir.")
                .font(.rounded(.subheadline))
                .foregroundStyle(theme.textMuted)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 12) {
                    ForEach(left) { it in
                        MatchTile(text: it.en, state: tileState("L", it.key)) { tapLeft(it) }
                    }
                }
                VStack(spacing: 12) {
                    ForEach(right) { it in
                        MatchTile(text: it.tr, state: tileState("R", it.key)) { tapRight(it) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .onAppear {
            if left.isEmpty {
                left = ex.pairs.shuffled()
                right = ex.pairs.shuffled()
            }
        }
    }

    private func tileState(_ side: String, _ key: String) -> OptionState {
        if matched.contains(key) { return .dimmed }
        if wrong.contains(side + key) { return .wrong }
        if (side == "L" ? selLeft : selRight) == key { return .selected }
        return .normal
    }

    private func tapLeft(_ it: LessonItem) {
        guard !matched.contains(it.key), !finished, wrong.isEmpty else { return }
        model.speak(it.en, voice: it.voice)
        selLeft = it.key
        evaluate()
    }

    private func tapRight(_ it: LessonItem) {
        guard !matched.contains(it.key), !finished, wrong.isEmpty else { return }
        Haptics.tap()
        selRight = it.key
        evaluate()
    }

    private func evaluate() {
        guard let l = selLeft, let r = selRight else { return }
        if l == r {
            withAnimation(.easeOut(duration: 0.25)) { _ = matched.insert(l) }
            model.cue(.match)
            selLeft = nil
            selRight = nil
            if matched.count == ex.pairs.count {
                finished = true
                let ok = mistakes <= 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onDone(ok) }
            }
        } else {
            mistakes += 1
            wrong = ["L" + l, "R" + r]
            model.cue(.wrong)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                wrong = []
                selLeft = nil
                selRight = nil
            }
        }
    }
}

// MARK: - Konuşma

struct SpeakExercise: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @StateObject private var listener = SpeechListener()
    let ex: Exercise
    let locked: Bool
    let onResult: (Bool) -> Void
    let onSkip: () -> Void
    @State private var attempts = 0
    @State private var retryHint = false
    @State private var resolved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ExerciseTitle(text: "Bu kelimeyi sesli söyle")
            HStack(spacing: 14) {
                WordBadge(emoji: ex.item.emoji, text: ex.item.en, size: 60)
                VStack(alignment: .leading, spacing: 4) {
                    Text(ex.item.en)
                        .font(.rounded(.title, .heavy))
                        .foregroundStyle(theme.text)
                        .minimumScaleFactor(0.5)
                    Text(ex.item.tr)
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                }
                Spacer(minLength: 0)
                SpeakButton(text: ex.item.en, voice: ex.item.voice, size: 48)
            }
            .card(padding: 14)
            Text(status)
                .font(.rounded(.headline, .semibold))
                .foregroundStyle(retryHint ? theme.flame : theme.textMuted)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            HStack {
                Spacer()
                micButton
                Spacer()
            }
            Spacer(minLength: 0)
            Button {
                listener.stop()
                onSkip()
            } label: {
                Text(listener.authorized == false ? "Bu soruyu geç" : "Şu an konuşamıyorum")
                    .font(.rounded(.subheadline, .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .foregroundStyle(theme.textMuted)
            .disabled(locked)
        }
        .task {
            if listener.authorized == nil { await listener.requestAuthorization() }
        }
        .onChange(of: listener.transcript) { _, text in
            // Kelime duyulur duyulmaz kabul et (beklemeden)
            if listener.isRecording, !resolved, TextMatch.spokenMatches(text, target: ex.item.en) {
                resolved = true
                listener.stop()
                onResult(true)
            }
        }
        .onChange(of: listener.isRecording) { _, recording in
            if !recording && !listener.transcript.isEmpty && !locked && !resolved { evaluate() }
        }
        .onDisappear { listener.stop() }
    }

    private var status: String {
        if listener.authorized == false {
            return "Mikrofon izni yok. Ayarlar → Ezber'den açabilir ya da bu soruyu geçebilirsin."
        }
        if listener.unavailable {
            return "Ses tanıma şu an kullanılamıyor. Bu soruyu geçebilirsin."
        }
        if listener.isRecording {
            return listener.transcript.isEmpty ? "Dinliyorum…" : "“\(listener.transcript)”"
        }
        if retryHint {
            return "Tam anlaşılmadı: “\(listener.transcript)”. Bir kez daha dene!"
        }
        return "Mikrofona dokun ve kelimeyi söyle"
    }

    private var micButton: some View {
        Button {
            if listener.isRecording {
                listener.stop()
            } else {
                Speaker.shared.stop()
                retryHint = false
                listener.start(locale: ex.item.voice)
            }
        } label: {
            ZStack {
                Circle()
                    .fill(listener.isRecording ? theme.error.opacity(0.25) : theme.info.opacity(0.18))
                    .frame(width: 132, height: 132)
                    .scaleEffect(listener.isRecording ? 1.08 : 1)
                    .animation(listener.isRecording ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true) : .default,
                               value: listener.isRecording)
                Circle()
                    .fill(listener.isRecording ? theme.error : theme.info)
                    .frame(width: 96, height: 96)
                Image(systemName: listener.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .disabled(listener.authorized == false || locked)
        .accessibilityLabel(listener.isRecording ? "Kaydı durdur" : "Konuşmaya başla")
    }

    private func evaluate() {
        let ok = TextMatch.spokenMatches(listener.transcript, target: ex.item.en)
        attempts += 1
        if ok {
            resolved = true
            onResult(true)
        } else if attempts >= 2 {
            resolved = true
            onResult(false)
        } else {
            retryHint = true
            model.cue(.wrong)
        }
    }
}

// MARK: - Geri bildirim paneli

struct FeedbackPanel: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let exercise: Exercise
    let correct: Bool
    let typo: String?
    let onContinue: () -> Void

    private static let praises = ["Harika!", "Süper!", "Mükemmel!", "Aynen öyle!", "Bravo!", "Çok iyi!", "Tam isabet!", "Muhteşem!"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.title)
                Text(title)
                    .font(.rounded(.title2, .heavy))
                Spacer()
                Button {
                    model.speak(exercise.kind == .sentence ? exercise.item.exEN : exercise.item.en,
                                voice: exercise.item.voice)
                } label: {
                    Image(systemName: "speaker.wave.2.fill").font(.title3)
                }
                .accessibilityLabel("Doğru cevabı dinle")
            }
            .foregroundStyle(color)
            if let typo {
                Text("Küçük bir yazım hatası. Doğrusu: \(typo)")
                    .font(.rounded(.subheadline, .semibold))
                    .foregroundStyle(color)
            }
            if !correct {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Doğru cevap:")
                        .font(.rounded(.subheadline, .heavy))
                    Text(exercise.correctText)
                        .font(.rounded(.body, .semibold))
                }
                .foregroundStyle(color)
            }
            Text("\(exercise.item.en) = \(exercise.item.tr)")
                .font(.rounded(.footnote, .semibold))
                .foregroundStyle(theme.textMuted)
            ChunkyButton(title: "Devam et", kind: correct ? .success : .danger) { onContinue() }
                .padding(.top, 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 10)
        .background(alignment: .top) {
            ZStack {
                theme.surface
                color.opacity(0.16)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private var color: Color { correct ? theme.success : theme.error }

    private var title: String {
        guard correct else { return "Olmadı!" }
        let i = Int(UInt(bitPattern: exercise.id.hashValue) % UInt(Self.praises.count))
        let name = model.data.displayName
        if !name.isEmpty && i % 3 == 0 {
            return "\(Self.praises[i].dropLast()), \(name)!"
        }
        return Self.praises[i]
    }
}

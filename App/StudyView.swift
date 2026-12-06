import SwiftUI
import UIKit

struct StudyView: View {
    @EnvironmentObject var model: AppModel
    @State private var revealed = false
    @State private var deckFilter: UUID? = nil
    @State private var celebration: ReviewOutcome? = nil

    private var queue: [Card] { model.data.studyQueue(deckID: deckFilter) }
    private var typingMode: Bool { model.data.studyStyle == "type" }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                StreakHeader(data: model.data)
                if model.data.repairableDay() != nil {
                    RepairBanner(data: model.data)
                }
                if let card = queue.first {
                    if typingMode {
                        TypingCardView(card: card, deckName: deckName(card)) { grade, correct in
                            answer(card, grade, typed: correct)
                        }
                        .id(card.id)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                    } else {
                        let reversed = model.data.isReversed(card)
                        FlashCardView(card: card, revealed: revealed, reversed: reversed, deckName: deckName(card))
                            .id(card.id)
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                    removal: .move(edge: .leading).combined(with: .opacity)))
                            .onTapGesture { flip(card) }
                            .task(id: card.id) {
                                if model.data.autoSpeak && !reversed { model.speak(card.front, for: card) }
                            }
                        speakButtons(card, reversed: reversed)
                        Spacer(minLength: 0)
                        controls(card)
                    }
                } else {
                    doneView
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Çalış")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { modeMenu }
                ToolbarItem(placement: .topBarTrailing) { deckMenu }
            }
            .onChange(of: deckFilter) { _, _ in revealed = false }
            .overlay {
                if let c = celebration {
                    CelebrationView(streak: c.streak, freezeEarned: c.freezeEarned) {
                        withAnimation { celebration = nil }
                    }
                    .transition(.opacity)
                }
            }
        }
    }

    private func deckName(_ card: Card) -> String {
        model.data.deck(id: card.deckID)?.name ?? ""
    }

    // MARK: Menüler

    private var modeMenu: some View {
        Menu {
            Picker("Çalışma şekli", selection: Binding(
                get: { model.data.studyStyle },
                set: { v in model.update { $0.studyStyle = v }; revealed = false })) {
                Label("Kart çevir", systemImage: "rectangle.on.rectangle.angled").tag("flip")
                Label("Yazarak", systemImage: "keyboard").tag("type")
            }
            if !typingMode {
                Picker("Kart yönü", selection: Binding(
                    get: { model.data.cardDirection },
                    set: { v in model.update { $0.cardDirection = v }; revealed = false })) {
                    Text("İngilizce → Türkçe").tag("en")
                    Text("Türkçe → İngilizce").tag("tr")
                    Text("Karışık").tag("mix")
                }
            }
        } label: {
            Image(systemName: typingMode ? "keyboard" : "arrow.left.arrow.right.circle")
        }
    }

    private var deckMenu: some View {
        Menu {
            Picker("Deste", selection: $deckFilter) {
                Text("Tüm desteler").tag(UUID?.none)
                ForEach(model.data.decks) { deck in
                    Text(deck.name).tag(Optional(deck.id))
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
    }

    // MARK: Parçalar

    private func speakButtons(_ card: Card, reversed: Bool) -> some View {
        HStack(spacing: 24) {
            if !reversed || revealed {
                Button {
                    model.speak(card.front, for: card)
                } label: {
                    Label("Dinle", systemImage: "speaker.wave.2.fill")
                }
            }
            if revealed && !card.example.isEmpty {
                Button {
                    model.speak(card.example, for: card)
                } label: {
                    Label("Cümleyi dinle", systemImage: "text.bubble.fill")
                }
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.accent)
        .frame(minHeight: 22)
    }

    @ViewBuilder
    private func controls(_ card: Card) -> some View {
        if revealed {
            HStack(spacing: 8) {
                ForEach(Grade.allCases, id: \.self) { grade in
                    Button {
                        answer(card, grade)
                    } label: {
                        VStack(spacing: 3) {
                            Text(grade.title)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(Scheduler.label(for: card, grade: grade))
                                .font(.caption2)
                                .opacity(0.85)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.gradeColor(grade),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            Button {
                flip(card)
            } label: {
                Text("Göster")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.black)
            }
            .buttonStyle(.plain)
        }
    }

    private var doneView: some View {
        VStack(spacing: 14) {
            Spacer()
            Text(model.data.todayMet ? "🔥" : "🎉").font(.system(size: 64))
            Text("Bugünlük bu kadar!")
                .font(.title2.bold())
                .foregroundStyle(.white)
            if let next = model.data.nextReviewDate {
                Text("Sıradaki tekrar \(next.formatted(.relative(presentation: .named)))")
                    .foregroundStyle(.white.opacity(0.7))
            }
            if !model.data.todayMet {
                Text("Hedefini tamamlamak için Desteler'den yeni deste ekleyebilir ya da Profil'den günlük yeni kelime sayısını artırabilirsin.")
                    .font(.footnote)
                    .foregroundStyle(Theme.accent)
            }
            Text("Alıştırma sekmesinde hızlı tur, boşluk doldurma ve telaffuz seni bekliyor.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.5))
            Spacer()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    // MARK: Eylemler

    private func flip(_ card: Card) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            revealed.toggle()
        }
        if revealed && model.data.autoSpeak && model.data.isReversed(card) {
            model.speak(card.front, for: card)
        }
    }

    private func answer(_ card: Card, _ grade: Grade, typed: Bool = false) {
        UIImpactFeedbackGenerator(style: grade == .again ? .heavy : .light).impactOccurred()
        revealed = false
        var outcome = ReviewOutcome()
        withAnimation(.easeInOut(duration: 0.3)) {
            outcome = model.review(cardID: card.id, grade: grade, typed: typed)
        }
        let result = outcome
        if result.goalJustMet {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.easeOut) { celebration = result }
            }
        }
    }
}

// MARK: - Seri kurtarma şeridi

struct RepairBanner: View {
    let data: AppData

    var body: some View {
        let target = data.repairTarget
        let done = min(data.todayCount, target)
        return VStack(alignment: .leading, spacing: 6) {
            Text("💔 \(data.brokenStreakLength) günlük serin dün bozuldu")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
            Text("Bugün \(target) kart çalışırsan serin geri gelir! (\(done)/\(target))")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
            ProgressView(value: Double(done), total: Double(target))
                .tint(.pink)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.pink.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Dönen kart

struct FlashCardView: View {
    let card: Card
    let revealed: Bool
    var reversed: Bool = false
    let deckName: String

    var body: some View {
        ZStack {
            frontFace
                .opacity(revealed ? 0 : 1)
            backFace
                .opacity(revealed ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 290)
        .rotation3DEffect(.degrees(revealed ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
    }

    private func face<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 12) {
            content()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Theme.card)
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
        )
        .overlay(alignment: .top) {
            Text(deckName.uppercased())
                .font(.caption2.weight(.bold))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.4))
                .padding(.top, 16)
        }
    }

    private var frontFace: some View {
        face {
            Text(reversed ? card.back : card.front)
                .font(.system(size: reversed ? 32 : 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
            Text(card.isNew ? "YENİ KELİME" : (reversed ? "İngilizcesi ne?" : "Anlamını hatırlıyor musun?"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(card.isNew ? Theme.accent : .white.opacity(0.5))
        }
    }

    private var backFace: some View {
        face {
            Text(reversed ? card.back : card.front)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
            Text(reversed ? card.front : card.back)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.accent)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
            if !card.example.isEmpty {
                Text(card.example)
                    .font(.body.italic())
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
        }
    }
}

// MARK: - Yazarak cevap

struct TypingCardView: View {
    @EnvironmentObject var model: AppModel
    let card: Card
    let deckName: String
    let onDone: (Grade, Bool) -> Void

    @State private var input = ""
    @State private var result: TextMatch.Result? = nil
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 10) {
                Text(deckName.uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.4))
                Text(card.back)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                Text("İngilizcesini yaz")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
                if let result {
                    resultView(result)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: 200)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))

            TextField("Cevabın…", text: $input)
                .font(.title3)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focused)
                .submitLabel(.done)
                .onSubmit { check() }
                .padding(14)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .disabled(result != nil)

            Spacer(minLength: 0)

            if let result {
                HStack(spacing: 8) {
                    if result != .exact {
                        Button {
                            onDone(.good, true)
                        } label: {
                            Text("Aslında doğruydu")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        switch result {
                        case .exact: onDone(.good, true)
                        case .typo: onDone(.hard, true)
                        case .wrong: onDone(.again, false)
                        }
                    } label: {
                        Text("Devam")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.black)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 8) {
                    Button {
                        result = .wrong
                        focused = false
                        model.speak(card.front, for: card)
                    } label: {
                        Text("Bilmiyorum")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    Button {
                        check()
                    } label: {
                        Text("Kontrol et")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.black)
                    }
                    .buttonStyle(.plain)
                    .disabled(input.trimmed.isEmpty)
                }
            }
        }
        .onAppear { focused = true }
    }

    @ViewBuilder
    private func resultView(_ r: TextMatch.Result) -> some View {
        VStack(spacing: 6) {
            switch r {
            case .exact:
                Label("Doğru!", systemImage: "checkmark.circle.fill").foregroundStyle(Theme.gradeColor(.good))
            case .typo:
                Label("Küçük bir yazım hatası", systemImage: "exclamationmark.circle.fill").foregroundStyle(Theme.gradeColor(.hard))
            case .wrong:
                Label("Doğrusu:", systemImage: "xmark.circle.fill").foregroundStyle(Theme.gradeColor(.again))
            }
            Text(card.front)
                .font(.title2.bold())
                .foregroundStyle(Theme.accent)
            if !card.example.isEmpty {
                Text(card.example)
                    .font(.footnote.italic())
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
        }
        .font(.headline)
        .padding(.top, 4)
    }

    private func check() {
        guard result == nil, !input.trimmed.isEmpty else { return }
        let r = TextMatch.check(input, against: card.front)
        withAnimation { result = r }
        focused = false
        UINotificationFeedbackGenerator().notificationOccurred(r == .wrong ? .error : .success)
        model.speak(card.front, for: card)
    }
}

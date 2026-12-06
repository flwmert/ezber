import SwiftUI
import UIKit

struct StudyView: View {
    @EnvironmentObject var model: AppModel
    @State private var revealed = false
    @State private var deckFilter: UUID? = nil
    @State private var celebration: ReviewOutcome? = nil

    private var queue: [Card] { model.data.studyQueue(deckID: deckFilter) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                StreakHeader(data: model.data)
                if let card = queue.first {
                    FlashCardView(card: card,
                                  revealed: revealed,
                                  deckName: model.data.deck(id: card.deckID)?.name ?? "")
                        .id(card.id)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)))
                        .onTapGesture { flip() }
                    speakButtons(card)
                    Spacer(minLength: 0)
                    controls(card)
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
                ToolbarItem(placement: .topBarTrailing) {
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

    // MARK: Parçalar

    private func speakButtons(_ card: Card) -> some View {
        let voice = Languages.find(model.data.deck(id: card.deckID)?.language ?? "en").voice
        return HStack(spacing: 24) {
            Button {
                Speaker.shared.speak(card.front, language: voice)
            } label: {
                Label("Dinle", systemImage: "speaker.wave.2.fill")
            }
            if revealed && !card.example.isEmpty {
                Button {
                    Speaker.shared.speak(card.example, language: voice)
                } label: {
                    Label("Cümleyi dinle", systemImage: "text.bubble.fill")
                }
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.accent)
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
                flip()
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
                Text("Hedefini tamamlamak için Desteler'den yeni seviye destesi ekleyebilir ya da günlük yeni kelime sayısını artırabilirsin.")
                    .font(.footnote)
                    .foregroundStyle(Theme.accent)
            }
            Text("Yeni kelime eklemek için Desteler sekmesine geç.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.5))
            Spacer()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    // MARK: Eylemler

    private func flip() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            revealed.toggle()
        }
    }

    private func answer(_ card: Card, _ grade: Grade) {
        UIImpactFeedbackGenerator(style: grade == .again ? .heavy : .light).impactOccurred()
        revealed = false
        var outcome = ReviewOutcome()
        withAnimation(.easeInOut(duration: 0.3)) {
            outcome = model.review(cardID: card.id, grade: grade)
        }
        let result = outcome
        if result.goalJustMet {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.easeOut) { celebration = result }
            }
        }
    }
}

// MARK: - Dönen kart

struct FlashCardView: View {
    let card: Card
    let revealed: Bool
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
        .frame(height: 300)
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
            Text(card.front)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
            Text(card.isNew ? "YENİ KELİME" : "Anlamını hatırlıyor musun?")
                .font(.caption.weight(.semibold))
                .foregroundStyle(card.isNew ? Theme.accent : .white.opacity(0.5))
        }
    }

    private var backFace: some View {
        face {
            Text(card.front)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
            Text(card.back)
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

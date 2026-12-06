import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Veri

struct CardEntry: TimelineEntry {
    let date: Date
    let card: Card?
    let revealed: Bool
    let dueCount: Int
    let todayCount: Int
    let goal: Int
    let shared: Bool
    var streak: Int = 0
    var todayMet: Bool = false
    var hasCards: Bool = true
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(date: Date(),
                  card: Card(front: "abandon", back: "terk etmek",
                             example: "They had to abandon the car.", deckID: UUID()),
                  revealed: false, dueCount: 12, todayCount: 8, goal: 20, shared: true,
                  streak: 7, todayMet: false, hasCards: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (CardEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CardEntry>) -> Void) {
        let data = Store.load()
        let entry = makeEntry(data)
        var next = Date().addingTimeInterval(30 * 60)
        if let review = data.nextReviewDate, review < next {
            next = review.addingTimeInterval(5)
        }
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry(_ preloaded: AppData? = nil) -> CardEntry {
        let data = preloaded ?? Store.load()
        let queue = data.studyQueue()
        let card = queue.first
        return CardEntry(date: Date(),
                         card: card,
                         revealed: card != nil && data.widgetRevealedCardID == card?.id,
                         dueCount: queue.count,
                         todayCount: data.todayCount,
                         goal: data.dailyGoal,
                         shared: Store.isShared,
                         streak: data.streak,
                         todayMet: data.todayMet,
                         hasCards: !data.cards.isEmpty)
    }
}

// MARK: - Görünüm

struct PillLabel: View {
    let text: String
    let color: Color
    var textColor: Color = .white

    var body: some View {
        Text(text)
            .font(.caption.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(color, in: Capsule())
            .foregroundStyle(textColor)
    }
}

struct EzberWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CardEntry

    var body: some View {
        content
            .containerBackground(for: .widget) {
                if isAccessory {
                    Color.clear
                } else {
                    Theme.background
                }
            }
    }

    private var isAccessory: Bool {
        family == .accessoryRectangular || family == .accessoryInline || family == .accessoryCircular
    }

    @ViewBuilder
    private var content: some View {
        if !entry.shared || !entry.hasCards {
            notShared
        } else if let card = entry.card {
            switch family {
            case .accessoryInline:
                Text("🔥\(entry.streak) · \(card.front)")
            case .accessoryRectangular:
                rectangular(card)
            case .systemMedium:
                medium(card)
            default:
                small(card)
            }
        } else {
            done
        }
    }

    // Küçük (ana ekran + StandBy)
    private func small(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            header
            Spacer(minLength: 0)
            Text(card.front)
                .font(.system(.title3, design: .rounded).bold())
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
            if entry.revealed {
                Text(card.back)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: Grade.again.rawValue)) {
                        PillLabel(text: "✕", color: Theme.gradeColor(.again))
                    }
                    .buttonStyle(.plain)
                    Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: Grade.good.rawValue)) {
                        PillLabel(text: "✓", color: Theme.gradeColor(.good))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Spacer(minLength: 0)
                Button(intent: RevealCardIntent(cardID: card.id.uuidString)) {
                    PillLabel(text: "Göster", color: Theme.accent, textColor: .black)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // Orta boy
    private func medium(_ card: Card) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                header
                Spacer(minLength: 0)
                Text(card.front)
                    .font(.system(.title2, design: .rounded).bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if entry.revealed {
                    Text(card.back)
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if !card.example.isEmpty {
                        Text(card.example)
                            .font(.caption.italic())
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                    }
                } else {
                    Text(card.isNew ? "Yeni kelime" : "Anlamını hatırlıyor musun?")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 6) {
                if entry.revealed {
                    ForEach(Grade.allCases, id: \.self) { g in
                        Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: g.rawValue)) {
                            PillLabel(text: g.shortTitle, color: Theme.gradeColor(g))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Spacer(minLength: 0)
                    Button(intent: RevealCardIntent(cardID: card.id.uuidString)) {
                        PillLabel(text: "Göster", color: Theme.accent, textColor: .black)
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
            }
            .frame(width: 84)
        }
    }

    // Kilit ekranı
    private func rectangular(_ card: Card) -> some View {
        Button(intent: RevealCardIntent(cardID: card.id.uuidString)) {
            VStack(alignment: .leading, spacing: 1) {
                Text(card.front)
                    .font(.headline)
                    .widgetAccentable()
                    .lineLimit(1)
                Text(entry.revealed ? card.back : "Anlamı için dokun")
                    .font(.caption)
                    .lineLimit(1)
                Text("🔥\(entry.streak) · \(entry.dueCount) kart sırada")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("🔥")
                .font(.caption)
                .grayscale(entry.todayMet ? 0 : 1)
            Text("\(entry.streak)")
                .font(.caption.bold())
                .foregroundStyle(entry.todayMet ? Color.orange : Color.white.opacity(0.6))
            Spacer()
            Text("\(min(entry.todayCount, entry.goal))/\(entry.goal)")
                .font(.caption2.bold())
                .foregroundStyle(entry.todayMet ? Color.green : Theme.accent)
        }
    }

    private var done: some View {
        VStack(spacing: 4) {
            if isAccessory {
                Text("🔥\(entry.streak) · Bugünlük bitti")
                    .font(.caption)
            } else {
                Text(entry.todayMet ? "🔥" : "🎉").font(.title)
                Text(entry.todayMet ? "\(entry.streak) günlük seri!" : "Bugünlük bitti")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("\(entry.todayCount) kart çalıştın")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
    }

    private var notShared: some View {
        VStack(spacing: 4) {
            Text("Ezber")
                .font(.headline)
                .foregroundStyle(isAccessory ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.white))
            Text("Kartları görmek için uygulamayı aç")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(isAccessory ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.white.opacity(0.7)))
        }
    }
}

// MARK: - Widget tanımı

struct EzberWidget: Widget {
    let kind = "EzberWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            EzberWidgetView(entry: entry)
        }
        .configurationDisplayName("Ezber Kartları")
        .description("Uygulamayı açmadan kelime çalış.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct EzberWidgetBundle: WidgetBundle {
    var body: some Widget {
        EzberWidget()
    }
}

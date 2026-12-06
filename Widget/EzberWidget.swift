import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Veri

struct EzberEntry: TimelineEntry {
    let date: Date
    let theme: AppTheme
    let accessory: MascotAccessory
    let shared: Bool
    let onboarded: Bool
    let card: Card?
    let cardEmoji: String
    let revealed: Bool
    let dueCount: Int
    let streak: Int
    let todayMet: Bool
    let todayXP: Int
    let goal: Int
    let week: [(met: Bool, frozen: Bool, letter: String)]
    let questsDone: Int
    let questsTotal: Int
    let wordOfDay: Word?

    var goalProgress: Double { min(1, Double(todayXP) / Double(max(goal, 1))) }
    var atRisk: Bool { !todayMet && streak > 0 }

    static func make(_ data: AppData, now: Date = Date()) -> EzberEntry {
        let card = data.dueCards(now: now).first
        let letters = ["Pz", "Pt", "Sa", "Ça", "Pe", "Cu", "Ct"]
        let week = data.weekStatus(now: now).map { day in
            (met: day.met, frozen: day.frozen,
             letter: letters[(Calendar.current.component(.weekday, from: day.date) - 1) % 7])
        }
        let defs = Quests.pool(goalXP: data.dailyXPGoal)
        let today = AppData.dayKey(now)
        let questIDs = data.questDay == today ? data.questIDs : []
        let done = questIDs.filter { id in
            guard let def = defs.first(where: { $0.id == id }) else { return false }
            return data.todayStats[keyPath: def.metric] >= def.target
        }.count
        return EzberEntry(date: now,
                          theme: AppTheme.find(data.themeID),
                          accessory: MascotAccessory(rawValue: data.accessory) ?? .none,
                          shared: Store.isShared,
                          onboarded: data.onboardingDone,
                          card: card,
                          cardEmoji: card.flatMap { Catalog.wordIndex[$0.front.lowercased()]?.emoji } ?? "",
                          revealed: card != nil && data.widgetRevealedCardID == card?.id,
                          dueCount: data.dueCount,
                          streak: data.streak,
                          todayMet: data.todayMet,
                          todayXP: data.todayXP,
                          goal: data.dailyXPGoal,
                          week: week,
                          questsDone: done,
                          questsTotal: max(questIDs.count, 3),
                          wordOfDay: wordOfDay(data, now: now))
    }

    /// Tekrar yokken gösterilen "günün kelimesi" (kullanıcının seviyesinden, her gün aynı)
    static func wordOfDay(_ data: AppData, now: Date) -> Word? {
        let course = Catalog.main
        let level = data.currentLesson(in: course).flatMap { course.unit($0.unitID)?.level } ?? data.currentLevel ?? .a1
        let words = Catalog.words(level: level).filter { !$0.exEN.isEmpty }
        guard !words.isEmpty else { return nil }
        var rng = SeededRandom(seed: "wotd-" + AppData.dayKey(now))
        return words[Int(rng.next() % UInt64(words.count))]
    }

    static var sample: EzberEntry {
        EzberEntry(date: Date(), theme: .night, accessory: .none, shared: true, onboarded: true,
                   card: Card(front: "breathtaking", back: "nefes kesici", example: "The view was breathtaking.", deckID: UUID()),
                   cardEmoji: "🏔️", revealed: false, dueCount: 12, streak: 12, todayMet: false, todayXP: 15, goal: 20,
                   week: [(true, false, "Pt"), (true, false, "Sa"), (false, true, "Ça"), (true, false, "Pe"),
                          (true, false, "Cu"), (true, false, "Ct"), (false, false, "Pz")],
                   questsDone: 1, questsTotal: 3,
                   wordOfDay: Word(key: "journey", en: "journey", tr: "yolculuk", emoji: "🧳",
                                   exEN: "It was a long journey.", exTR: "Uzun bir yolculuktu.", level: .a2, courseID: "main"))
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> EzberEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (EzberEntry) -> Void) {
        completion(context.isPreview ? .sample : EzberEntry.make(Store.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EzberEntry>) -> Void) {
        let data = Store.load()
        let now = Date()
        let entry = EzberEntry.make(data, now: now)
        var next = now.addingTimeInterval(30 * 60)
        if let review = data.nextReviewDate, review < next { next = review.addingTimeInterval(5) }
        let tomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86400 + 60)
        if tomorrow < next { next = tomorrow }
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Ortak parçalar

struct WidgetPill: View {
    let text: String
    let fill: Color
    var ink: Color = .white

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(fill, in: Capsule())
            .foregroundStyle(ink)
    }
}

struct WidgetStreakBadge: View {
    let entry: EzberEntry

    var body: some View {
        HStack(spacing: 3) {
            Text("🔥")
                .font(.system(size: 13))
                .grayscale(entry.todayMet ? 0 : 1)
            Text("\(entry.streak)")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(entry.todayMet ? entry.theme.flame : entry.theme.textMuted)
        }
    }
}

private func gradeTitle(_ g: Grade) -> String {
    switch g {
    case .again: return "Unuttum"
    case .hard: return "Zor"
    case .good: return "Bildim"
    case .easy: return "Kolay"
    }
}

private func gradeColor(_ g: Grade, theme: AppTheme) -> Color {
    switch g {
    case .again: return theme.error
    case .hard: return theme.flame
    case .good: return theme.success
    case .easy: return theme.info
    }
}

// MARK: - Tekrar widget'ı

struct ReviewWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: EzberEntry

    private var t: AppTheme { entry.theme }
    private var isAccessory: Bool {
        family == .accessoryRectangular || family == .accessoryInline || family == .accessoryCircular
    }

    var body: some View {
        content
            .containerBackground(for: .widget) {
                if isAccessory { Color.clear } else { t.background }
            }
            .widgetURL(URL(string: entry.card == nil ? "ezber://lesson" : "ezber://review"))
    }

    @ViewBuilder
    private var content: some View {
        if !entry.shared || !entry.onboarded {
            OpenAppView(entry: entry, accessory: isAccessory)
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
            switch family {
            case .accessoryInline:
                Text(verbatim: "🔥\(entry.streak) · " + inlineWord)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text("Günün kelimesi").font(.caption2).foregroundStyle(.secondary)
                    Text(entry.wordOfDay?.en ?? "Ezber").font(.headline).widgetAccentable().lineLimit(1)
                    Text(entry.wordOfDay?.tr ?? "Bugünlük tekrar yok").font(.caption).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                WordOfDayView(entry: entry, medium: family == .systemMedium)
            }
        }
    }

    private var inlineWord: String {
        guard let w = entry.wordOfDay else { return "Tekrar yok" }
        return w.en + " = " + w.tr
    }

    private func small(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                WidgetStreakBadge(entry: entry)
                Spacer()
                Text("\(entry.dueCount) tekrar")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(t.info)
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                if !entry.cardEmoji.isEmpty { Text(entry.cardEmoji).font(.system(size: 20)) }
                Text(card.front)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(t.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
            }
            if entry.revealed {
                Text(card.back)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(t.accent)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: Grade.again.rawValue)) {
                        WidgetPill(text: "✕", fill: t.error)
                    }
                    .buttonStyle(.plain)
                    Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: Grade.good.rawValue)) {
                        WidgetPill(text: "✓", fill: t.success)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Text("Anlamını hatırlıyor musun?")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(t.textMuted)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Button(intent: RevealCardIntent(cardID: card.id.uuidString)) {
                    WidgetPill(text: "Göster", fill: t.accent, ink: t.onAccent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func medium(_ card: Card) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    WidgetStreakBadge(entry: entry)
                    Text("· \(entry.dueCount) tekrar sırada")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(t.textMuted)
                }
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    if !entry.cardEmoji.isEmpty { Text(entry.cardEmoji).font(.system(size: 24)) }
                    Text(card.front)
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(t.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                if entry.revealed {
                    Text(card.back)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(t.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if !card.example.isEmpty {
                        Text(card.example)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .italic()
                            .foregroundStyle(t.textMuted)
                            .lineLimit(2)
                    }
                } else {
                    Text("Anlamını hatırlıyor musun? Önce düşün, sonra bak.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(t.textMuted)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 6) {
                if entry.revealed {
                    ForEach(Grade.allCases, id: \.self) { g in
                        Button(intent: GradeCardIntent(cardID: card.id.uuidString, grade: g.rawValue)) {
                            WidgetPill(text: gradeTitle(g), fill: gradeColor(g, theme: t))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Spacer(minLength: 0)
                    Button(intent: RevealCardIntent(cardID: card.id.uuidString)) {
                        WidgetPill(text: "Göster", fill: t.accent, ink: t.onAccent)
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
            }
            .frame(width: 86)
        }
    }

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
                Text("🔥\(entry.streak) · \(entry.dueCount) tekrar")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}

struct WordOfDayView: View {
    let entry: EzberEntry
    let medium: Bool

    var body: some View {
        let t = entry.theme
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                WidgetStreakBadge(entry: entry)
                Spacer()
                Text("Günün kelimesi")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(t.gold)
            }
            Spacer(minLength: 0)
            if let w = entry.wordOfDay {
                HStack(spacing: 6) {
                    if !w.emoji.isEmpty { Text(w.emoji).font(.system(size: medium ? 26 : 20)) }
                    Text(w.en)
                        .font(.system(size: medium ? 26 : 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(t.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                Text(w.tr)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(t.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if medium {
                    Text(w.exEN)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .italic()
                        .foregroundStyle(t.textMuted)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            Text(entry.todayMet ? "✅ Bugünkü dersin tamam" : "Tekrar yok · Yeni ders seni bekliyor")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(entry.todayMet ? t.success : t.flame)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct OpenAppView: View {
    let entry: EzberEntry
    let accessory: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text("Ezber")
                .font(.headline)
                .foregroundStyle(accessory ? AnyShapeStyle(.primary) : AnyShapeStyle(entry.theme.text))
            Text(entry.onboarded || !entry.shared ? "Kelimeleri görmek için uygulamayı bir kez aç" : "Başlamak için uygulamayı aç")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(accessory ? AnyShapeStyle(.secondary) : AnyShapeStyle(entry.theme.textMuted))
        }
    }
}

// MARK: - Seri widget'ı

struct StreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: EzberEntry

    private var t: AppTheme { entry.theme }

    var body: some View {
        content
            .containerBackground(for: .widget) {
                switch family {
                case .accessoryCircular, .accessoryRectangular, .accessoryInline: Color.clear
                default: t.background
                }
            }
            .widgetURL(URL(string: entry.todayMet ? "ezber://streak" : "ezber://lesson"))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            Text("🔥 \(entry.streak) · \(min(entry.todayXP, entry.goal))/\(entry.goal) XP")
        case .accessoryCircular:
            Gauge(value: entry.goalProgress) {
                Text("🔥")
            } currentValueLabel: {
                Text("\(entry.streak)")
            }
            .gaugeStyle(.accessoryCircular)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("🔥 \(entry.streak) günlük seri")
                    .font(.headline)
                    .widgetAccentable()
                Gauge(value: entry.goalProgress) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                Text(entry.todayMet ? "Bugün tamam ✓" : "\(min(entry.todayXP, entry.goal))/\(entry.goal) XP · ders bekliyor")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .systemMedium:
            HStack(spacing: 14) {
                flame
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        ForEach(Array(entry.week.enumerated()), id: \.offset) { i, day in
                            VStack(spacing: 3) {
                                Text(day.letter)
                                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                                    .foregroundStyle(i == entry.week.count - 1 ? t.text : t.textMuted)
                                Circle()
                                    .fill(day.met ? t.flame : (day.frozen ? t.info : t.locked))
                                    .frame(width: 18, height: 18)
                                    .overlay {
                                        if day.met {
                                            Image(systemName: "flame.fill").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                                        }
                                    }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    goalBar
                    HStack(spacing: 10) {
                        Label("\(entry.questsDone)/\(entry.questsTotal) görev", systemImage: "target")
                        if entry.dueCount > 0 {
                            Label("\(entry.dueCount) tekrar", systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(t.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
            }
        default:
            VStack(spacing: 4) {
                flame
                goalBar
            }
        }
    }

    private var flame: some View {
        VStack(spacing: 0) {
            MascotView(mood: entry.todayMet ? .cheer : (entry.streak > 0 ? .sad : .sleepy),
                       accessory: entry.accessory, size: family == .systemMedium ? 64 : 52, animated: false)
            Text("\(entry.streak)")
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(entry.todayMet ? t.flame : t.textMuted)
                .minimumScaleFactor(0.6)
            Text(entry.atRisk ? "Seri tehlikede!" : "günlük seri")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(entry.atRisk ? t.flame : t.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var goalBar: some View {
        VStack(alignment: .leading, spacing: 3) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(t.locked)
                    Capsule().fill(entry.todayXP >= entry.goal ? t.success : t.gold)
                        .frame(width: max(8, geo.size.width * entry.goalProgress))
                }
            }
            .frame(height: 8)
            Text("\(min(entry.todayXP, entry.goal))/\(entry.goal) XP")
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(t.textMuted)
        }
    }
}

// MARK: - Widget tanımları

struct EzberWidget: Widget {
    let kind = "EzberWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            ReviewWidgetView(entry: entry)
        }
        .configurationDisplayName("Kelime tekrarı")
        .description("Uygulamayı açmadan kelime tekrar et. Tekrar yoksa günün kelimesi.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct EzberStreakWidget: Widget {
    let kind = "EzberStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            StreakWidgetView(entry: entry)
        }
        .configurationDisplayName("Seri ve hedef")
        .description("Serin, günlük hedefin ve görevlerin bir bakışta.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct EzberWidgetBundle: WidgetBundle {
    var body: some Widget {
        EzberWidget()
        EzberStreakWidget()
    }
}

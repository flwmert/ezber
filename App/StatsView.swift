import SwiftUI
import Charts

// MARK: - Profil sekmesi

struct ProfileView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var openedBadge: BadgeDef? = nil
    @State private var showSettings = false
    @State private var showShop = false

    struct DayXP: Identifiable {
        let date: Date
        let xp: Int
        var id: Date { date }
    }

    var body: some View {
        let data = model.data
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header(data)
                    statsGrid(data)
                    weekChart(data)
                    levelsCard(data)
                    badgesCard(data)
                    shopLink
                }
                .padding(16)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle(data.displayName.isEmpty ? "Profil" : data.displayName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel("Ayarlar")
                }
            }
            .navigationDestination(isPresented: $showSettings) { SettingsView() }
            .navigationDestination(isPresented: $showShop) { ShopView() }
            .alert(item: $openedBadge) { badge in
                Alert(title: Text(badge.emoji + " " + badge.title),
                      message: Text(badgeMessage(badge, earned: data.badges[badge.id])),
                      dismissButton: .default(Text("Tamam")))
            }
        }
    }

    private func badgeMessage(_ badge: BadgeDef, earned: Date?) -> String {
        guard let earned else { return badge.detail + "\n\nHenüz kazanılmadı." }
        return badge.detail + "\n\nKazanıldı: " + earned.formatted(date: .long, time: .omitted)
    }

    // MARK: Üst kart

    private func header(_ data: AppData) -> some View {
        let lvl = XPLevel.progress(data.xp)
        return VStack(spacing: 12) {
            HStack(spacing: 16) {
                MascotView(mood: .happy, accessory: model.accessory, size: 86)
                VStack(alignment: .leading, spacing: 6) {
                    Text(data.displayName.isEmpty ? "Ezberci" : data.displayName)
                        .font(.rounded(.title2, .heavy))
                        .foregroundStyle(theme.text)
                    Text("Katılım: \(data.joinDate.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "tr_TR"))))")
                        .font(.rounded(.caption, .semibold))
                        .foregroundStyle(theme.textMuted)
                    HStack(spacing: 6) {
                        if let level = data.currentLevel {
                            Pill(text: "\(level.emoji) \(level.rawValue)", color: theme.success)
                        }
                        Pill(text: "⭐ Seviye \(lvl.level)", color: theme.gold)
                    }
                }
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 6) {
                ProgressBar(value: Double(lvl.current) / Double(max(lvl.needed, 1)), color: theme.gold, track: theme.locked, height: 12)
                Text("Seviye \(lvl.level + 1) için \(lvl.needed - lvl.current) XP kaldı")
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
        }
        .card(padding: 16)
    }

    // MARK: İstatistikler

    private func statsGrid(_ data: AppData) -> some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return LazyVGrid(columns: columns, spacing: 10) {
            StatTile(emoji: "🔥", value: "\(data.streak)", label: "Günlük seri", color: theme.flame)
            StatTile(emoji: "⚡", value: "\(data.xp)", label: "Toplam XP", color: theme.gold)
            StatTile(emoji: "🧠", value: "\(data.learnedCount)", label: "Öğrenilen kelime", color: theme.info)
            StatTile(emoji: "🎓", value: "\(data.masteredCount)", label: "Usta kelime", color: theme.success)
            StatTile(emoji: "🎯", value: data.totalAnswers == 0 ? "–" : "%\(Int((data.accuracy * 100).rounded()))",
                     label: "Doğruluk", color: theme.accent)
            StatTile(emoji: "⏱️", value: studyTime(data.studySeconds), label: "Çalışma süresi", color: theme.gem)
            StatTile(emoji: "📚", value: "\(data.lessonsCompleted)", label: "Bitirilen ders", color: theme.info)
            StatTile(emoji: "🏆", value: "\(data.bestStreak)", label: "En uzun seri", color: theme.flame)
        }
    }

    private func studyTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes) dk" }
        return "\(minutes / 60) sa \(minutes % 60) dk"
    }

    // MARK: Haftalık grafik

    private func weekChart(_ data: AppData) -> some View {
        let days = data.lastDays(7).map { DayXP(date: $0.date, xp: $0.xp) }
        let thisWeek = days.reduce(0) { $0 + $1.xp }
        let lastWeek = data.lastDays(7, weeksAgo: 1).reduce(0) { $0 + $1.xp }
        let diff = thisWeek - lastWeek
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Son 7 gün")
                    .font(.rounded(.title3, .heavy))
                    .foregroundStyle(theme.text)
                Spacer()
                Text("\(thisWeek) XP")
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(theme.gold)
            }
            Chart {
                ForEach(days) { day in
                    BarMark(x: .value("Gün", day.date, unit: .day),
                            y: .value("XP", day.xp))
                        .foregroundStyle(Calendar.current.isDateInToday(day.date) ? theme.accent : theme.accent.opacity(0.55))
                        .cornerRadius(6)
                }
                RuleMark(y: .value("Hedef", data.dailyXPGoal))
                    .foregroundStyle(theme.success.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow).locale(Locale(identifier: "tr_TR")))
                        .foregroundStyle(theme.textMuted)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine().foregroundStyle(theme.locked)
                    AxisValueLabel().foregroundStyle(theme.textMuted)
                }
            }
            .frame(height: 170)
            if lastWeek > 0 || thisWeek > 0 {
                Text(diff >= 0 ? "Geçen haftadan \(diff) XP fazla 📈" : "Geçen haftanın \(-diff) XP gerisindesin. Yetiş! 💪")
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(diff >= 0 ? theme.success : theme.textMuted)
            }
        }
        .card(padding: 16)
    }

    // MARK: Seviyeler

    private func levelsCard(_ data: AppData) -> some View {
        let main = Catalog.main
        return VStack(alignment: .leading, spacing: 12) {
            Text("İngilizce seviyelerin")
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
            ForEach(CEFR.allCases) { level in
                let lessons = main.units.filter { $0.level == level }.flatMap(\.lessons)
                let done = lessons.filter { data.completedLessons[$0.id] != nil }.count
                let progress = lessons.isEmpty ? 0 : Double(done) / Double(lessons.count)
                HStack(spacing: 10) {
                    Text(level.emoji).font(.system(size: 20)).frame(width: 28)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(level.rawValue) · \(level.title)")
                                .font(.rounded(.subheadline, .heavy))
                                .foregroundStyle(theme.text)
                            Spacer()
                            Text(verbatim: progress >= 1 ? "✅" : "%\(Int((progress * 100).rounded()))")
                                .font(.rounded(.caption, .heavy))
                                .foregroundStyle(progress >= 1 ? theme.success : theme.textMuted)
                        }
                        ProgressBar(value: progress, color: progress >= 1 ? theme.success : theme.info, track: theme.locked, height: 8)
                    }
                }
            }
        }
        .card(padding: 16)
    }

    // MARK: Rozetler

    private func badgesCard(_ data: AppData) -> some View {
        let earned = Badges.all.filter { data.badges[$0.id] != nil }.count
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Rozetler")
                    .font(.rounded(.title3, .heavy))
                    .foregroundStyle(theme.text)
                Spacer()
                Text("\(earned)/\(Badges.all.count)")
                    .font(.rounded(.subheadline, .heavy))
                    .foregroundStyle(theme.gold)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Badges.all) { badge in
                    let has = data.badges[badge.id] != nil
                    Button { openedBadge = badge } label: {
                        VStack(spacing: 4) {
                            Text(badge.emoji)
                                .font(.system(size: 30))
                                .frame(width: 58, height: 58)
                                .background(Circle().fill(has ? theme.gold.opacity(0.2) : theme.locked))
                                .overlay(Circle().stroke(has ? theme.gold : Color.clear, lineWidth: 2))
                                .grayscale(has ? 0 : 1)
                                .opacity(has ? 1 : 0.45)
                            Text(badge.title)
                                .font(.rounded(.caption2, .bold))
                                .foregroundStyle(has ? theme.text : theme.textMuted)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card(padding: 16)
    }

    private var shopLink: some View {
        Button { showShop = true } label: {
            HStack(spacing: 12) {
                Text("🛍️").font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mağaza")
                        .font(.rounded(.headline, .heavy))
                        .foregroundStyle(theme.text)
                    Text("Temalar, Kıvı'ya aksesuar, seri dondurucu")
                        .font(.rounded(.caption, .semibold))
                        .foregroundStyle(theme.textMuted)
                }
                Spacer()
                StatPill(icon: "💎", value: "\(model.data.gems)", color: theme.gem)
            }
            .card(padding: 14)
        }
        .buttonStyle(.plain)
    }
}

struct Pill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.rounded(.caption, .heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.16)))
    }
}

struct StatTile: View {
    @Environment(\.theme) private var theme
    let emoji: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Text(emoji).font(.system(size: 26))
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.rounded(.title3, .heavy))
                    .foregroundStyle(theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(label)
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .card(padding: 12)
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: 28).padding(.leading, 1)
        }
    }
}

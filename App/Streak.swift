import SwiftUI

// MARK: - Seri ayrıntıları

struct StreakSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var monthOffset = 0

    var body: some View {
        let data = model.data
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header(data)
                    if data.repairableDay() != nil { repairCard(data) }
                    WeekStrip(days: data.weekStatus())
                        .card(padding: 14)
                    calendarCard(data)
                    HStack(spacing: 10) {
                        MiniStat(emoji: "🏆", value: "\(data.bestStreak)", label: "En uzun seri")
                        MiniStat(emoji: "📅", value: "\(data.metDays.count)", label: "Ders yapılan gün")
                        MiniStat(emoji: "🧊", value: "\(data.streakFreezes)/\(AppModel.maxFreezes)", label: "Dondurucu")
                    }
                    if let next = data.nextMilestone { milestoneCard(data, next: next) }
                    freezeCard(data)
                    if data.streak > 0 {
                        ShareStreakButton(streak: data.streak)
                    }
                }
                .padding(16)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Serin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }

    private func header(_ data: AppData) -> some View {
        VStack(spacing: 6) {
            MascotView(mood: data.todayMet ? .cheer : (data.streak > 0 ? .think : .sleepy),
                       accessory: model.accessory, size: 120)
            Text("\(data.streak)")
                .font(.system(size: 64, weight: .black, design: .rounded))
                .foregroundStyle(data.todayMet ? theme.flame : theme.textMuted)
                .contentTransition(.numericText())
            Text("günlük seri")
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
            Text(statusText(data))
                .font(.rounded(.subheadline, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .padding(.top, 6)
    }

    private func statusText(_ data: AppData) -> String {
        if data.todayMet { return "Bugünkü dersini yaptın, serin güvende! Yarın görüşürüz 🔥" }
        if data.streak > 0 { return "Serini korumak için bugün en az bir ders bitir." }
        return "Bugün bir ders bitir ve yeni bir seri başlat!"
    }

    private func repairCard(_ data: AppData) -> some View {
        let lessons = data.todayStats.lessons
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("💔").font(.system(size: 30))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(data.brokenStreakLength) günlük serin bozuldu")
                        .font(.rounded(.headline, .heavy))
                        .foregroundStyle(theme.text)
                    Text("Dün ders yapılmadı. Ama hâlâ kurtarabilirsin!")
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                }
            }
            HStack(spacing: 8) {
                Text("Ücretsiz: bugün 3 ders bitir")
                    .font(.rounded(.subheadline, .bold))
                    .foregroundStyle(theme.text)
                Spacer()
                Text("\(min(lessons, 3))/3")
                    .font(.rounded(.subheadline, .heavy))
                    .foregroundStyle(theme.flame)
            }
            ProgressBar(value: Double(min(lessons, 3)) / 3, color: theme.flame, track: theme.locked, height: 10)
            ChunkyButton(title: "💎 \(AppModel.repairPrice) ile hemen onar", kind: .accent,
                         enabled: data.gems >= AppModel.repairPrice) {
                model.repairStreakWithGems()
                if model.data.repairableDay() == nil { dismiss() }
            }
            if data.gems < AppModel.repairPrice {
                Text("Yeterli elmasın yok (\(data.gems) 💎). 3 ders yaparak ücretsiz kurtarabilirsin.")
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
        }
        .card(padding: 16)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.error.opacity(0.6), lineWidth: 2))
    }

    private func calendarCard(_ data: AppData) -> some View {
        let cal = Calendar.current
        let month = cal.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
        let earliest = min(data.joinDate, data.metDays.compactMap { AppData.date(fromKey: $0) }.min() ?? Date())
        let canGoBack = cal.compare(month, to: earliest, toGranularity: .month) == .orderedDescending
        return VStack(spacing: 12) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { monthOffset -= 1 }
                } label: {
                    Image(systemName: "chevron.left").font(.headline)
                }
                .disabled(!canGoBack)
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "tr_TR"))).capitalized)
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(theme.text)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { monthOffset += 1 }
                } label: {
                    Image(systemName: "chevron.right").font(.headline)
                }
                .disabled(monthOffset >= 0)
            }
            .foregroundStyle(theme.accent)
            StreakCalendar(month: month, met: Set(data.metDays), frozen: Set(data.frozenDays))
        }
        .card(padding: 16)
    }

    private func milestoneCard(_ data: AppData, next: Int) -> some View {
        let previous = AppData.milestones.last { $0 <= data.streak } ?? 0
        let progress = Double(data.streak - previous) / Double(max(next - previous, 1))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("🎁 Sıradaki ödül: \(next) gün")
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(theme.text)
                Spacer()
                Text("+\(next >= 100 ? 100 : (next >= 30 ? 50 : 20)) 💎")
                    .font(.rounded(.subheadline, .heavy))
                    .foregroundStyle(theme.gem)
            }
            ProgressBar(value: progress, color: theme.flame, track: theme.locked, height: 12)
            Text("\(next - data.streak) gün kaldı")
                .font(.rounded(.caption, .semibold))
                .foregroundStyle(theme.textMuted)
        }
        .card(padding: 16)
    }

    private func freezeCard(_ data: AppData) -> some View {
        HStack(spacing: 12) {
            Text("🧊").font(.system(size: 34))
            VStack(alignment: .leading, spacing: 3) {
                Text("Seri dondurucu")
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(theme.text)
                Text("Bir gün ders yapamazsan serini otomatik korur.")
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
            Spacer(minLength: 0)
            Button {
                model.buyFreeze()
            } label: {
                Text(data.streakFreezes >= AppModel.maxFreezes ? "Dolu" : "💎 \(AppModel.freezePrice)")
                    .font(.rounded(.subheadline, .heavy))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(theme.info.opacity(0.18)))
                    .foregroundStyle(theme.info)
            }
            .buttonStyle(.plain)
            .disabled(data.streakFreezes >= AppModel.maxFreezes)
        }
        .card(padding: 14)
    }
}

struct MiniStat: View {
    @Environment(\.theme) private var theme
    let emoji: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(emoji).font(.system(size: 22))
            Text(value)
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.rounded(.caption2, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}

/// Bu haftanın 7 günü: alev, buz ya da boş
struct WeekStrip: View {
    @Environment(\.theme) private var theme
    let days: [(date: Date, met: Bool, frozen: Bool)]

    private static let names = ["Pz", "Pt", "Sa", "Ça", "Pe", "Cu", "Ct"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { i, day in
                let isToday = i == days.count - 1
                VStack(spacing: 6) {
                    Text(Self.names[(Calendar.current.component(.weekday, from: day.date) - 1) % 7])
                        .font(.rounded(.caption, .heavy))
                        .foregroundStyle(isToday ? theme.text : theme.textMuted)
                    ZStack {
                        Circle()
                            .fill(day.met ? theme.flame : (day.frozen ? theme.info.opacity(0.85) : theme.locked))
                            .frame(width: 34, height: 34)
                        if day.met {
                            Image(systemName: "flame.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        } else if day.frozen {
                            Text("🧊").font(.system(size: 15))
                        }
                    }
                    .overlay(Circle().stroke(isToday ? theme.text.opacity(0.6) : Color.clear, lineWidth: 2).frame(width: 40, height: 40))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bu hafta \(days.filter { $0.met }.count) gün ders yapıldı")
    }
}

struct StreakCalendar: View {
    @Environment(\.theme) private var theme
    let month: Date
    let met: Set<String>
    let frozen: Set<String>

    private static let headers = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]

    var body: some View {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month
        let count = cal.range(of: .day, in: .month, for: start)?.count ?? 30
        let offset = (cal.component(.weekday, from: start) + 5) % 7
        let todayKey = AppData.dayKey()
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Self.headers, id: \.self) { h in
                Text(h)
                    .font(.rounded(.caption2, .heavy))
                    .foregroundStyle(theme.textMuted)
            }
            ForEach(0..<offset, id: \.self) { i in
                Color.clear.frame(height: 32)
            }
            ForEach(1...count, id: \.self) { day in
                let date = cal.date(byAdding: .day, value: day - 1, to: start) ?? start
                let key = AppData.dayKey(date)
                let isMet = met.contains(key)
                let isFrozen = frozen.contains(key)
                ZStack {
                    Circle()
                        .fill(isMet ? theme.flame : (isFrozen ? theme.info.opacity(0.8) : Color.clear))
                    Text("\(day)")
                        .font(.rounded(.footnote, isMet || key == todayKey ? .heavy : .medium))
                        .foregroundStyle(isMet || isFrozen ? Color.white : (date > Date() ? theme.textMuted.opacity(0.5) : theme.text))
                }
                .frame(height: 32)
                .overlay(Circle().stroke(key == todayKey ? theme.accent : Color.clear, lineWidth: 2))
            }
        }
    }
}

// MARK: - Ders sonu: seri arttı

struct StreakExtendedView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let before: Int
    let after: Int
    let onContinue: () -> Void
    @State private var shown = 0
    @State private var pop = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 10)
            MascotView(mood: .cheer, accessory: model.accessory, size: 150)
                .scaleEffect(pop ? 1 : 0.6)
            Text("\(shown)")
                .font(.system(size: 92, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD43B), theme.flame], startPoint: .top, endPoint: .bottom))
                .contentTransition(.numericText(value: Double(shown)))
            Text(after == 1 ? "Serin başladı!" : "günlük seri!")
                .font(.rounded(.title, .heavy))
                .foregroundStyle(theme.flame)
            WeekStrip(days: model.data.weekStatus())
                .card(padding: 14)
                .padding(.top, 6)
            Text(message)
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
            Spacer(minLength: 10)
            if after >= 3 {
                ShareStreakButton(streak: after)
            }
            ChunkyButton(title: "Devam et", kind: .accent) { onContinue() }
        }
        .onAppear {
            shown = before
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { pop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { shown = after }
                model.cue(.levelUp)
            }
        }
    }

    private var message: String {
        if after == 1 { return "Her gün bir ders yap, serin büyüsün. Yarın 2. gün!" }
        if let next = AppData.milestones.first(where: { $0 > after }) {
            let left = next - after
            return left == 1 ? "Yarın \(next) günlük ödülü kazanıyorsun! 🎁" : "\(next) günlük ödüle \(left) gün kaldı. Yarın görüşürüz!"
        }
        return "Efsanesin! Bu seri gerçek bir alışkanlık oldu."
    }
}

// MARK: - Ders sonu: günlük hedef

struct GoalDoneView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let onContinue: () -> Void
    @State private var progress = 0.0

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 10)
            ZStack {
                RingView(progress: progress, color: theme.success, track: theme.locked, lineWidth: 18)
                    .frame(width: 170, height: 170)
                Text("🎯").font(.system(size: 64))
            }
            Text("Günlük hedef tamam!")
                .font(.rounded(.largeTitle, .heavy))
                .foregroundStyle(theme.success)
                .multilineTextAlignment(.center)
            Text("Bugün \(model.data.dailyXPGoal) XP hedefini tutturdun.")
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.textMuted)
            Text("+10 💎")
                .font(.rounded(.title2, .heavy))
                .foregroundStyle(theme.gem)
            Spacer(minLength: 10)
            ChunkyButton(title: "Devam et", kind: .accent) { onContinue() }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.0).delay(0.2)) { progress = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { model.cue(.complete) }
        }
    }
}

// MARK: - Paylaşım kartı

struct ShareCardView: View {
    let theme: AppTheme
    let streak: Int
    let words: Int
    let xp: Int
    let name: String
    let accessory: MascotAccessory

    var body: some View {
        VStack(spacing: 14) {
            Text("EZBER")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .kerning(4)
                .foregroundStyle(theme.accent)
            MascotView(mood: .cheer, accessory: accessory, size: 130, animated: false)
            Text("\(streak)")
                .font(.system(size: 80, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD43B), Color(hex: 0xFF9600)], startPoint: .top, endPoint: .bottom))
            Text(name.isEmpty ? "günlük seri! 🔥" : "\(name), \(streak) gündür her gün İngilizce çalışıyor! 🔥")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)
            HStack(spacing: 22) {
                VStack(spacing: 2) {
                    Text("\(words)").font(.system(size: 22, weight: .heavy, design: .rounded))
                    Text("kelime").font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.7)
                }
                VStack(spacing: 2) {
                    Text("\(xp)").font(.system(size: 22, weight: .heavy, design: .rounded))
                    Text("XP").font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.7)
                }
            }
            .foregroundStyle(theme.text)
        }
        .padding(28)
        .frame(width: 360, height: 520)
        .background(theme.background)
    }
}

struct ShareStreakButton: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let streak: Int
    @State private var image: Image? = nil

    var body: some View {
        Group {
            if let image {
                ShareLink(item: image,
                          message: Text("Ezber'de \(streak) günlük serim var! 🔥"),
                          preview: SharePreview("\(streak) günlük seri", image: image)) {
                    Label("Serini paylaş", systemImage: "square.and.arrow.up")
                        .font(.rounded(.headline, .bold))
                        .foregroundStyle(theme.info)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
            }
        }
        .onAppear { render() }
    }

    private func render() {
        let card = ShareCardView(theme: model.theme, streak: streak, words: model.data.learnedCount,
                                 xp: model.data.xp, name: model.data.displayName, accessory: model.accessory)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let ui = renderer.uiImage { image = Image(uiImage: ui) }
    }
}

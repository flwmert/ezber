import SwiftUI
import Charts
import UIKit

struct StatsView: View {
    @EnvironmentObject var model: AppModel
    @State private var reminderDenied = false
    @State private var versionTaps = 0
    @State private var showDiagnostics = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private struct DayCount: Identifiable {
        let id: String
        let label: String
        let count: Int
    }

    private var last7: [DayCount] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "EEE"
        var result: [DayCount] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { continue }
            let key = AppData.dayKey(d)
            result.append(DayCount(id: key, label: f.string(from: d), count: model.data.history[key] ?? 0))
        }
        return result
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            StatTile(title: "Seri", value: "\(model.data.streak) gün",
                                     icon: "flame.fill", color: .orange)
                            StatTile(title: "En uzun seri", value: "\(max(model.data.bestStreak, model.data.streak)) gün",
                                     icon: "trophy.fill", color: .yellow)
                        }
                        HStack(spacing: 12) {
                            StatTile(title: "Seri dondurucu", value: "\(model.data.streakFreezes)/2",
                                     icon: "snowflake", color: .cyan)
                            StatTile(title: "Bugün", value: "\(model.data.todayCount)/\(model.data.dailyGoal)",
                                     icon: "checkmark.circle.fill", color: .green)
                        }
                        HStack(spacing: 12) {
                            StatTile(title: "Toplam kart", value: "\(model.data.cards.count)",
                                     icon: "rectangle.stack.fill", color: Theme.accent)
                            StatTile(title: "Öğrenildi (3+ hafta)", value: "\(model.data.learnedCount)",
                                     icon: "graduationcap.fill", color: .blue)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                Section("Son 7 gün") {
                    Chart(last7) { day in
                        BarMark(x: .value("Gün", day.label), y: .value("Kart", day.count))
                            .foregroundStyle(Theme.accent.gradient)
                            .cornerRadius(6)
                    }
                    .frame(height: 160)
                    .padding(.vertical, 8)
                }

                Section {
                    HStack {
                        Text("İngilizce seviyem")
                        Spacer()
                        Text(model.data.currentLevel.map { "\($0.emoji) \($0.deckName)" } ?? "Seçilmedi")
                            .foregroundStyle(.secondary)
                    }
                    Button("Seviye testini tekrar yap") {
                        model.restartOnboarding()
                    }
                } header: {
                    Text("Seviye")
                } footer: {
                    Text("Seri dondurucu: hedefini 7 gün üst üste tamamladıkça 1 tane kazanırsın (en fazla 2). Bir gün kaçırırsan otomatik kullanılır ve serin bozulmaz.")
                }

                Section("Hedefler") {
                    Stepper("Günlük hedef: \(model.data.dailyGoal) kart",
                            value: Binding(get: { model.data.dailyGoal },
                                           set: { model.data.dailyGoal = $0; model.persist() }),
                            in: 5...300, step: 5)
                    Stepper("Günde yeni kelime: \(model.data.newPerDay)",
                            value: Binding(get: { model.data.newPerDay },
                                           set: { model.data.newPerDay = $0; model.persist() }),
                            in: 0...100)
                }

                Section {
                    Toggle("Her gün hatırlat", isOn: Binding(
                        get: { model.data.reminderEnabled },
                        set: { on in setReminder(on) }))
                    if model.data.reminderEnabled {
                        DatePicker("Saat", selection: reminderTime, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Hatırlatma")
                } footer: {
                    if reminderDenied {
                        Text("Bildirim izni verilmedi. Ayarlar → Ezber → Bildirimler'den açabilirsin.")
                    }
                }

                if showDiagnostics {
                    Section("Geliştirici") {
                        Label(Store.isShared ? "Widget bağlantısı çalışıyor" : "Widget veri paylaşımı kapalı",
                              systemImage: Store.isShared ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(Store.isShared ? Color.green : Color.orange)
                        Text(Store.diagnosticsText)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Button {
                            UIPasteboard.general.string = Store.diagnosticsText
                        } label: {
                            Label("Raporu kopyala", systemImage: "doc.on.doc")
                        }
                    }
                }

                // Gizli geliştirici menüsü: sürüm yazısına 5 kez dokun
                Text("Ezber \(appVersion)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        versionTaps += 1
                        if versionTaps >= 5 {
                            versionTaps = 0
                            withAnimation { showDiagnostics.toggle() }
                        }
                    }
                    .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("İstatistik")
        }
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(from: DateComponents(hour: model.data.reminderHour,
                                                           minute: model.data.reminderMinute)) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                model.data.reminderHour = c.hour ?? 20
                model.data.reminderMinute = c.minute ?? 0
                model.persist()
                setReminder(true)
            })
    }

    private func setReminder(_ on: Bool) {
        model.data.reminderEnabled = on
        model.persist()
        guard on else {
            Reminder.cancel()
            return
        }
        let hour = model.data.reminderHour
        let minute = model.data.reminderMinute
        Task { @MainActor in
            let ok = await Reminder.schedule(hour: hour, minute: minute)
            if !ok {
                model.data.reminderEnabled = false
                model.persist()
                reminderDenied = true
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

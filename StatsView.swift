import SwiftUI
import Charts
import UIKit
import UniformTypeIdentifiers

/// Yedek dosyası (JSON)
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Profil sekmesi: XP, rozetler, istatistikler ve ayarlar
struct StatsView: View {
    @EnvironmentObject var model: AppModel
    @State private var reminderDenied = false
    @State private var versionTaps = 0
    @State private var showDiagnostics = false
    @State private var exporting = false
    @State private var exportDoc: BackupDocument? = nil
    @State private var importing = false
    @State private var pendingRestore: Data? = nil
    @State private var restoreMessage: String? = nil
    @State private var selectedBadge: BadgeDef? = nil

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
                Section { xpHeader }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())

                Section { tiles }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())

                Section {
                    badgesGrid
                } header: {
                    Text("Rozetler (\(model.data.badges.count)/\(Badges.all.count))")
                }

                Section("Son 7 gün") {
                    Chart(last7) { day in
                        BarMark(x: .value("Gün", day.label), y: .value("Kart", day.count))
                            .foregroundStyle(Theme.accent.gradient)
                            .cornerRadius(6)
                    }
                    .frame(height: 150)
                    .padding(.vertical, 8)
                }

                levelSection
                goalsSection
                soundSection
                reminderSection
                backupSection

                if showDiagnostics { diagnosticsSection }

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
            .navigationTitle("Profil")
            .fileExporter(isPresented: $exporting, document: exportDoc, contentType: .json,
                          defaultFilename: "Ezber-Yedek-\(AppData.dayKey())") { result in
                if case .success = result {
                    model.markBackedUp()
                    restoreMessage = "Yedek kaydedildi ✓"
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                if let raw = try? Data(contentsOf: url) {
                    pendingRestore = raw
                } else {
                    restoreMessage = "Dosya okunamadı."
                }
            }
            .alert("Yedek geri yüklensin mi?",
                   isPresented: Binding(get: { pendingRestore != nil }, set: { if !$0 { pendingRestore = nil } })) {
                Button("Geri yükle", role: .destructive) {
                    if let raw = pendingRestore {
                        restoreMessage = model.restore(from: raw)
                            ? "Yedek geri yüklendi ✓"
                            : "Bu dosya bir Ezber yedeği değil."
                    }
                    pendingRestore = nil
                }
                Button("Vazgeç", role: .cancel) { pendingRestore = nil }
            } message: {
                Text("Telefondaki mevcut kartların ve ilerlemen yedekteki verilerle değiştirilecek.")
            }
            .alert(restoreMessage ?? "",
                   isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {
                Button("Tamam") {}
            }
            .sheet(item: Binding(get: { selectedBadge.map { BadgeBox(def: $0) } },
                                 set: { selectedBadge = $0?.def })) { box in
                badgeDetail(box.def)
                    .presentationDetents([.height(260)])
            }
        }
    }

    // MARK: XP

    private var xpHeader: some View {
        let p = XPLevel.progress(model.data.xp)
        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(p.current) / CGFloat(max(p.needed, 1)))
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(p.level)")
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("SEVİYE")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 6) {
                Text("\(model.data.xp) XP")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("Sonraki seviyeye \(p.needed - p.current) XP")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                Text("Bugün: \(model.data.todayStats.correct) doğru · en uzun zincir \(model.data.todayStats.bestCombo)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var tiles: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StatTile(title: "Seri", value: "\(model.data.streak) gün", icon: "flame.fill", color: .orange)
                StatTile(title: "En uzun seri", value: "\(max(model.data.bestStreak, model.data.streak)) gün",
                         icon: "trophy.fill", color: .yellow)
            }
            HStack(spacing: 12) {
                StatTile(title: "Seri dondurucu", value: "\(model.data.streakFreezes)/2", icon: "snowflake", color: .cyan)
                StatTile(title: "Bugün", value: "\(model.data.todayCount)/\(model.data.dailyGoal)",
                         icon: "checkmark.circle.fill", color: .green)
            }
            HStack(spacing: 12) {
                StatTile(title: "Çalışılan kelime", value: "\(model.data.seenCount)",
                         icon: "rectangle.stack.fill", color: Theme.accent)
                StatTile(title: "Öğrenildi (3+ hafta)", value: "\(model.data.learnedCount)",
                         icon: "graduationcap.fill", color: .blue)
            }
        }
    }

    // MARK: Rozetler

    struct BadgeBox: Identifiable {
        let def: BadgeDef
        var id: String { def.id }
    }

    private var badgesGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 12) {
            ForEach(Badges.all, id: \.id) { badge in
                let unlocked = model.data.badges[badge.id] != nil
                VStack(spacing: 4) {
                    Text(badge.emoji)
                        .font(.system(size: 30))
                        .grayscale(unlocked ? 0 : 1)
                        .opacity(unlocked ? 1 : 0.3)
                    Text(badge.title)
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(unlocked ? Color.white : Color.white.opacity(0.4))
                }
                .frame(maxWidth: .infinity, minHeight: 64)
                .contentShape(Rectangle())
                .onTapGesture { selectedBadge = badge }
            }
        }
        .padding(.vertical, 6)
    }

    private func badgeDetail(_ badge: BadgeDef) -> some View {
        let date = model.data.badges[badge.id]
        return VStack(spacing: 10) {
            Text(badge.emoji)
                .font(.system(size: 64))
                .grayscale(date == nil ? 1 : 0)
            Text(badge.title).font(.title2.bold())
            Text(badge.detail).foregroundStyle(.secondary)
            if let date {
                Text("Kazanıldı: \(date.formatted(date: .long, time: .omitted))")
                    .font(.footnote)
                    .foregroundStyle(Color.green)
            } else {
                Text("Henüz kazanılmadı")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding()
    }

    // MARK: Ayarlar

    private var levelSection: some View {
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
            Text("Seri dondurucu: hedefini 7 gün üst üste tamamladıkça 1 tane kazanırsın (en fazla 2). Bir gün kaçırırsan otomatik kullanılır. Dondurucun yoksa ertesi gün 2 kat çalışarak serini kurtarabilirsin.")
        }
    }

    private var goalsSection: some View {
        Section("Hedefler") {
            Stepper("Günlük hedef: \(model.data.dailyGoal) kart",
                    value: Binding(get: { model.data.dailyGoal },
                                   set: { v in model.update { $0.dailyGoal = v }; model.refreshReminders() }),
                    in: 5...300, step: 5)
            Stepper("Günde yeni kelime: \(model.data.newPerDay)",
                    value: Binding(get: { model.data.newPerDay },
                                   set: { v in model.update { $0.newPerDay = v } }),
                    in: 0...100)
        }
    }

    private var soundSection: some View {
        Section {
            Toggle("Kelimeyi otomatik oku", isOn: Binding(
                get: { model.data.autoSpeak },
                set: { v in model.update { $0.autoSpeak = v } }))
            Toggle("Yavaş okuma", isOn: Binding(
                get: { model.data.slowSpeech },
                set: { v in model.update { $0.slowSpeech = v } }))
            Picker("İngilizce aksan", selection: Binding(
                get: { model.data.accent },
                set: { v in model.update { $0.accent = v } })) {
                Text("🇺🇸 Amerikan").tag("en-US")
                Text("🇬🇧 İngiliz").tag("en-GB")
            }
            Button {
                Speaker.shared.speak("Hello! This is how I sound.", language: model.data.accent, slow: model.data.slowSpeech)
            } label: {
                Label("Sesi dene", systemImage: "speaker.wave.2.fill")
            }
        } header: {
            Text("Ses")
        } footer: {
            Text("Daha doğal sesler için: iPhone Ayarlar → Erişilebilirlik → Seslendirilen İçerik → Sesler → İngilizce'den 'Gelişmiş' ses indirebilirsin.")
        }
    }

    private var reminderSection: some View {
        Section {
            Toggle("Akıllı hatırlatma", isOn: Binding(
                get: { model.data.reminderEnabled },
                set: { on in
                    Task {
                        let ok = await model.setReminder(enabled: on)
                        if on && !ok { reminderDenied = true }
                    }
                }))
            if model.data.reminderEnabled {
                DatePicker("Saat", selection: reminderTime, displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Hatırlatma")
        } footer: {
            Text(reminderDenied
                 ? "Bildirim izni verilmedi. Ayarlar → Ezber → Bildirimler'den açabilirsin."
                 : "Bildirim sadece o gün hedefini tamamlamadıysan gelir. Hedefi bitirdiysen rahatsız etmez.")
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
                model.update {
                    $0.reminderHour = c.hour ?? 20
                    $0.reminderMinute = c.minute ?? 0
                }
                model.refreshReminders()
            })
    }

    private var backupSection: some View {
        Section {
            Button {
                if let raw = model.backupData() {
                    exportDoc = BackupDocument(data: raw)
                    exporting = true
                }
            } label: {
                Label("Yedeği Dosyalar'a kaydet", systemImage: "square.and.arrow.up")
            }
            Button {
                importing = true
            } label: {
                Label("Yedekten geri yükle", systemImage: "square.and.arrow.down")
            }
        } header: {
            Text("Yedekleme")
        } footer: {
            if let last = model.data.lastBackup {
                Text("Son yedek: \(last.formatted(.relative(presentation: .named))). Yedeği iCloud Drive'a kaydedersen uygulamayı silsen bile kartların kaybolmaz.")
            } else {
                Text("Henüz yedek almadın. Uygulamayı yeniden kurman gerekirse kartların ve serin kaybolmasın diye ara sıra yedek al (iCloud Drive önerilir).")
            }
        }
    }

    private var diagnosticsSection: some View {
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

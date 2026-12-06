import SwiftUI
import UniformTypeIdentifiers
import UIKit

// MARK: - Ayarlar

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var name = ""
    @State private var backupURL: URL? = nil
    @State private var importing = false
    @State private var restoreMessage: String? = nil
    @State private var confirmReset = false
    @State private var versionTaps = 0
    @State private var showDiagnostics = false
    @State private var reminderError = false

    private static let goals: [(xp: Int, title: String)] = [(10, "Rahat"), (20, "Normal"), (30, "Ciddi"), (50, "Yoğun")]
    private static let accents: [(code: String, title: String)] = [("en-US", "🇺🇸 Amerikan"), ("en-GB", "🇬🇧 İngiliz"), ("en-AU", "🇦🇺 Avustralya")]

    var body: some View {
        Form {
            Section("Profil") {
                HStack {
                    Text("Adın")
                    TextField("İsteğe bağlı", text: $name)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit { model.update { $0.name = name.trimmed } }
                }
                Picker("Günlük hedef", selection: model.binding(\.dailyXPGoal)) {
                    ForEach(Self.goals, id: \.xp) { g in
                        Text("\(g.title) · \(g.xp) XP").tag(g.xp)
                    }
                }
                Button {
                    model.showPlacement = true
                } label: {
                    Label("Seviyemi yeniden belirle", systemImage: "chart.bar.fill")
                }
            }
            .listRowBackground(theme.surface)

            Section {
                Toggle("Konuşma soruları", isOn: model.binding(\.speakExercises))
                if let until = model.data.speakPausedUntil, until > Date() {
                    Button("Konuşma sorularını şimdi aç") { model.update { $0.speakPausedUntil = nil } }
                }
                Toggle("Dinleme soruları", isOn: model.binding(\.listenExercises))
                Toggle("Kelimeleri otomatik seslendir", isOn: model.binding(\.autoSpeak))
                Toggle("Doğal insan sesi", isOn: model.binding(\.naturalVoice))
                Toggle("Daha yavaş konuşma", isOn: model.binding(\.slowSpeech))
                Picker("Aksan", selection: model.binding(\.accent)) {
                    ForEach(Self.accents, id: \.code) { a in Text(a.title).tag(a.code) }
                }
                Button {
                    model.speak("Hello! Let's learn some English today.", voice: model.data.accent)
                } label: {
                    Label("Sesi dene", systemImage: "speaker.wave.2.fill")
                }
            } header: {
                Text("Dersler")
            } footer: {
                Text(voiceFooter)
            }
            .listRowBackground(theme.surface)

            Section("Ses ve titreşim") {
                Toggle("Ses efektleri", isOn: model.binding(\.soundEffects))
                Toggle("Titreşim", isOn: model.binding(\.haptics))
            }
            .listRowBackground(theme.surface)

            Section {
                Toggle("Günlük hatırlatma", isOn: Binding(
                    get: { model.data.reminderEnabled },
                    set: { on in
                        Task {
                            let ok = await model.setReminder(enabled: on)
                            if !ok && on { reminderError = true }
                        }
                    }))
                if model.data.reminderEnabled {
                    DatePicker("Saat", selection: Binding(get: { reminderDate }, set: { model.setReminderTime($0) }),
                               displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Hatırlatma")
            } footer: {
                Text("O gün ders yaptıysan bildirim gelmez. Serin tehlikedeyse Kıvı seni uyarır.")
            }
            .listRowBackground(theme.surface)

            Section {
                if let backupURL {
                    ShareLink(item: backupURL) {
                        Label("Yedek dosyasını kaydet / gönder", systemImage: "square.and.arrow.up")
                    }
                } else {
                    Button {
                        backupURL = model.backupFileURL()
                    } label: {
                        Label("Yedek oluştur", systemImage: "externaldrive.fill.badge.plus")
                    }
                }
                Button {
                    importing = true
                } label: {
                    Label("Yedekten geri yükle", systemImage: "arrow.down.doc.fill")
                }
                if let message = restoreMessage {
                    Text(message).font(.footnote).foregroundStyle(theme.textMuted)
                }
            } header: {
                Text("Yedekleme")
            } footer: {
                Text(backupFooter)
            }
            .listRowBackground(theme.surface)

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Widget nasıl eklenir?").font(.rounded(.subheadline, .heavy))
                    Text("Ana ekranda boş bir yere basılı tut → sol üstteki “Düzenle” → “Widget ekle” → Ezber. Widget'tan kelimeleri uygulamayı açmadan tekrar edebilirsin.")
                        .font(.footnote)
                        .foregroundStyle(theme.textMuted)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Widget")
            }
            .listRowBackground(theme.surface)

            Section {
                Button(role: .destructive) {
                    confirmReset = true
                } label: {
                    Label("Tüm ilerlemeyi sıfırla", systemImage: "trash")
                }
            } footer: {
                VStack(spacing: 4) {
                    Text("Ezber \(AppModel.version) · Kıvı ile her gün biraz İngilizce 🔥")
                        .onTapGesture {
                            versionTaps += 1
                            if versionTaps >= 5 {
                                versionTaps = 0
                                showDiagnostics = true
                            }
                        }
                    if showDiagnostics {
                        Text("Doğal ses kaydı: \(VoiceBank.fileCount)")
                            .font(.system(.caption2, design: .monospaced))
                        Text(Store.diagnosticsText)
                            .font(.system(.caption2, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            }
            .listRowBackground(theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { name = model.data.name }
        .onDisappear {
            if name.trimmed != model.data.name { model.update { $0.name = name.trimmed } }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .data]) { result in
            switch result {
            case .success(let url):
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                if let raw = try? Data(contentsOf: url), model.restore(from: raw) {
                    restoreMessage = "✅ Yedek geri yüklendi."
                    name = model.data.name
                    model.cue(.complete)
                } else {
                    restoreMessage = "❌ Bu dosya bir Ezber yedeği değil ya da bozuk."
                    model.cue(.wrong)
                }
            case .failure:
                restoreMessage = "❌ Dosya açılamadı."
            }
        }
        .alert("Her şey silinsin mi?", isPresented: $confirmReset) {
            Button("Sıfırla", role: .destructive) { model.resetAllProgress() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Serin, XP'n, elmasların, kelimelerin ve destelerin silinir. Önce yedek almanı öneririz. Bu işlem geri alınamaz.")
        }
        .alert("Bildirim izni verilmedi", isPresented: $reminderError) {
            Button("Ayarları aç") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Hatırlatma için iPhone Ayarlar → Ezber → Bildirimler'den izin vermelisin.")
        }
    }

    private var voiceFooter: String {
        guard model.data.naturalVoice else {
            return "Doğal ses kapalı: kelimeleri iPhone'un sesi okur."
        }
        guard VoiceBank.available(for: model.data.accent) else {
            return "Doğal insan sesi şimdilik Amerikan aksanında var; bu aksanda iPhone'un sesi kullanılır."
        }
        return "Kurstaki kelime ve cümleleri gerçek insan sesi okur; yavaş düğmesi gerçekten yavaş okutur. "
            + "Kendi eklediğin kartları iPhone'un sesi okur. Daha doğal olması için iPhone Ayarlar → "
            + "Erişilebilirlik → Okunan İçerik → Sesler → İngilizce'den “Gelişmiş” bir ses indirebilirsin."
    }

    private var backupFooter: String {
        guard let last = model.data.lastBackup else {
            return "Uygulamayı silmeden önce yedek alırsan ilerlemen kaybolmaz."
        }
        return "Son yedek: " + last.formatted(date: .abbreviated, time: .shortened)
    }

    private var reminderDate: Date {
        var c = DateComponents()
        c.hour = model.data.reminderHour
        c.minute = model.data.reminderMinute
        return Calendar.current.date(from: c) ?? Date()
    }
}

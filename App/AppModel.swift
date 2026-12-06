import SwiftUI
import WidgetKit

enum AppTab: Hashable { case learn, practice, words, profile }

struct ToastItem: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

/// Uygulamanın tek veri kaynağı. Her değişiklik diske ve widget'a yazılır.
@MainActor
final class AppModel: ObservableObject {
    static let version = "2.0"
    static let freezePrice = 200
    static let maxFreezes = 2
    static let doubleXPPrice = 100
    static let repairPrice = 350

    @Published var data: AppData
    @Published var activePlan: LessonPlan? = nil
    @Published var toasts: [ToastItem] = []
    @Published var tab: AppTab = .learn
    @Published var showStreak = false
    @Published var showWhatsNew = false
    @Published var showPlacement = false
    private var repairPromptShown = false

    init() {
        var d = Store.load()
        Self.prepare(&d)
        data = d
        syncServices()
        Store.save(d)
        showWhatsNew = d.onboardingDone && d.lastSeenVersion != Self.version
    }

    private static func prepare(_ d: inout AppData) {
        d.migrateIfNeeded()
        d.applyStreakFreezes()
        d.ensureQuests()
    }

    // MARK: Görünüm

    var theme: AppTheme { AppTheme.find(data.themeID) }
    var accessory: MascotAccessory { MascotAccessory(rawValue: data.accessory) ?? .none }
    var course: Course { Catalog.course(data.selectedCourse) }

    // MARK: Kaydetme ve yaşam döngüsü

    func persist() {
        syncServices()
        Store.save(data)
    }

    private func syncServices() {
        SoundFX.enabled = data.soundEffects
        Haptics.enabled = data.haptics
        Speaker.relaxed = data.slowSpeech
        Speaker.natural = data.naturalVoice
    }

    func update(_ change: (inout AppData) -> Void) {
        change(&data)
        persist()
    }

    /// Ayar ekranları için doğrudan bağlama
    func binding<T>(_ keyPath: WritableKeyPath<AppData, T>) -> Binding<T> {
        Binding(get: { self.data[keyPath: keyPath] },
                set: { value in self.update { $0[keyPath: keyPath] = value } })
    }

    /// Uygulama öne gelince: widget'ın yaptığı değişiklikleri al, günü yenile
    func didBecomeActive() {
        if activePlan == nil, let fresh = Store.loadExisting() {
            data = fresh
        }
        var d = data
        Self.prepare(&d)
        data = d
        persist()
        refreshReminders()
        if data.onboardingDone, !showWhatsNew, !repairPromptShown, data.repairableDay() != nil, activePlan == nil {
            repairPromptShown = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.showStreak = true }
        }
    }

    func didEnterBackground() {
        persist()
        refreshReminders()
    }

    func refreshReminders() {
        let snapshot = data
        Task { await Reminder.reschedule(for: snapshot) }
    }

    /// Widget'tan gelen bağlantılar: ezber://review, ezber://lesson, ezber://streak
    func handle(_ url: URL) {
        guard url.scheme == "ezber", data.onboardingDone, activePlan == nil else { return }
        switch url.host {
        case "review":
            tab = .practice
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if self.data.dueCount > 0 { self.startReview() }
            }
        case "lesson":
            tab = .learn
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.startNextLesson() }
        case "streak":
            tab = .learn
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.showStreak = true }
        default:
            break
        }
    }

    // MARK: Bildirim balonları

    func toast(_ text: String) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            toasts.append(ToastItem(text: text))
        }
    }

    func popToast(_ id: UUID) {
        withAnimation(.easeInOut(duration: 0.3)) {
            toasts.removeAll { $0.id == id }
        }
    }

    // MARK: Ses ve titreşim

    func cue(_ kind: SoundFX.Kind) {
        SoundFX.shared.play(kind)
        switch kind {
        case .correct, .complete, .levelUp, .purchase: Haptics.success()
        case .wrong: Haptics.error()
        case .combo, .match: Haptics.tap()
        case .tap: break
        }
    }

    func speak(_ text: String, voice: String, slow: Bool = false) {
        guard !text.isEmpty else { return }
        Speaker.shared.speak(text, language: voice, slow: slow)
    }

    func speak(card: Card) {
        speak(card.front, voice: data.voice(for: card))
    }

    func pauseSpeaking() {
        data.speakPausedUntil = Date().addingTimeInterval(3600)
        persist()
    }

    // MARK: Dersler

    func start(_ plan: LessonPlan?, emptyMessage: String = "Bunun için henüz yeterli kelime yok. Önce birkaç ders yap!") {
        guard let plan, !plan.exercises.isEmpty else {
            cue(.wrong)
            toast(emptyMessage)
            return
        }
        Speaker.shared.stop()
        activePlan = plan
    }

    func startLesson(_ lesson: CourseLesson, course: Course) {
        if lesson.isTest {
            let title = (course.unit(lesson.unitID)?.title ?? "Ünite") + " · Ünite testi"
            start(LessonBuilder.test(words: lesson.words, title: title, lessonID: lesson.id, mode: .test, data: data))
        } else {
            start(LessonBuilder.learn(lesson, course: course, data: data))
        }
    }

    func startNextLesson() {
        let c = course
        if let lesson = data.currentLesson(in: c) {
            startLesson(lesson, course: c)
        } else {
            toast("🎉 Bu kursu bitirdin! Başka bir kurs seçebilirsin.")
        }
    }

    /// "Buraya atla": şimdiki üniteden hedef üniteye kadar olan kelimelerden test
    func startSkip(to unit: CourseUnit, course: Course) {
        let from = data.currentLesson(in: course).flatMap { course.unit($0.unitID)?.index } ?? 0
        let words = course.units.filter { $0.index >= from && $0.index <= unit.index }.flatMap(\.words)
        start(LessonBuilder.test(words: words, title: "\(unit.title) · Atlama testi", lessonID: unit.id,
                                 mode: .skipTest, data: data))
    }

    func startReview() {
        start(LessonBuilder.review(data: data), emptyMessage: "Şu an tekrar zamanı gelen kelime yok. Harika! 🎉")
    }

    func startDrill(_ kind: DrillKind) {
        let message = kind == .weak
            ? "Zorlandığın kelime yok. Böyle devam! 💪"
            : "Antrenman için en az 4 kelime öğrenmiş olmalısın."
        start(LessonBuilder.drill(kind, data: data), emptyMessage: message)
    }

    func startCustom(deckID: UUID) {
        start(LessonBuilder.custom(deckID: deckID, data: data), emptyMessage: "Çalışmak için desteye en az 2 kelime ekle.")
    }

    @discardableResult
    func finishLesson(_ outcome: LessonOutcome) -> LessonReward {
        let reward = data.applyLesson(outcome)
        if outcome.mode == .quick { data.bestQuickScore = max(data.bestQuickScore, outcome.quiz) }
        data.pendingFirstLesson = false
        persist()
        refreshReminders()
        return reward
    }

    func closeLesson() {
        activePlan = nil
        Speaker.shared.stop()
    }

    // MARK: Kurs ve seviye

    func selectCourse(_ id: String) {
        update { $0.selectedCourse = id }
        cue(.tap)
    }

    func setLevel(_ level: CEFR) {
        update {
            $0.level = level.rawValue
            $0.skipLevels(below: level)
        }
    }

    func completeOnboarding(name: String, motivation: String?, goal: Int, level: CEFR) {
        update {
            $0.name = name.trimmed
            $0.motivation = motivation
            $0.dailyXPGoal = goal
            $0.level = level.rawValue
            $0.skipLevels(below: level)
            $0.selectedCourse = "main"
            $0.onboardingDone = true
            $0.pendingFirstLesson = true
            $0.lastSeenVersion = Self.version
            $0.joinDate = Date()
            $0.ensureQuests()
            if $0.gems < 100 { $0.gems = 100 }
        }
    }

    func markWhatsNewSeen() {
        update { $0.lastSeenVersion = Self.version }
        showWhatsNew = false
    }

    // MARK: Mağaza

    private func spend(_ amount: Int) -> Bool {
        guard data.gems >= amount else {
            cue(.wrong)
            toast("Yeterli 💎 yok. Ders yaparak elmas kazanabilirsin!")
            return false
        }
        data.gems -= amount
        if !data.flags.contains("shopper") { data.flags.append("shopper") }
        return true
    }

    private func afterPurchase(_ message: String) {
        let events = data.afterActivity(xpBefore: data.xp)
        persist()
        cue(.purchase)
        toast(message)
        for e in events { toast(e.message) }
    }

    func buyFreeze() {
        guard data.streakFreezes < Self.maxFreezes else {
            toast("En fazla \(Self.maxFreezes) seri dondurucu taşıyabilirsin.")
            return
        }
        guard spend(Self.freezePrice) else { return }
        data.streakFreezes += 1
        afterPurchase("🧊 Seri dondurucu takıldı! Bir gün kaçırırsan serin korunur.")
    }

    func buyDoubleXP() {
        guard spend(Self.doubleXPPrice) else { return }
        let base = max(Date(), data.doubleXPUntil ?? .distantPast)
        data.doubleXPUntil = base.addingTimeInterval(15 * 60)
        afterPurchase("⚡ 15 dakika boyunca 2 kat XP!")
    }

    func repairStreakWithGems() {
        guard data.repairableDay() != nil else { return }
        guard spend(Self.repairPrice) else { return }
        let restored = data.repairStreak()
        afterPurchase("❤️‍🩹 Serin geri geldi: \(restored) gün!")
    }

    func chooseTheme(_ theme: AppTheme) {
        if data.ownedThemes.contains(theme.id) {
            update { $0.themeID = theme.id }
            cue(.tap)
            return
        }
        guard spend(theme.price) else { return }
        data.ownedThemes.append(theme.id)
        data.themeID = theme.id
        afterPurchase("🎨 \(theme.name) teması açıldı!")
    }

    func chooseAccessory(_ item: MascotAccessory) {
        if data.ownedAccessories.contains(item.rawValue) {
            update { $0.accessory = item.rawValue }
            cue(.tap)
            return
        }
        guard spend(item.price) else { return }
        data.ownedAccessories.append(item.rawValue)
        data.accessory = item.rawValue
        afterPurchase("✨ Kıvı'ya \(item.title.lowercased()) aldın!")
    }

    // MARK: Hatırlatma

    func setReminder(enabled: Bool) async -> Bool {
        if enabled {
            let granted = await Reminder.requestPermission()
            data.reminderEnabled = granted
        } else {
            data.reminderEnabled = false
        }
        persist()
        await Reminder.reschedule(for: data)
        return data.reminderEnabled == enabled
    }

    func setReminderTime(_ date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        update {
            $0.reminderHour = c.hour ?? 20
            $0.reminderMinute = c.minute ?? 0
        }
        refreshReminders()
    }

    // MARK: Yedekleme

    func backupData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(data)
    }

    func backupFileURL() -> URL? {
        guard let raw = backupData() else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Ezber-yedek-\(AppData.dayKey()).json")
        do {
            try raw.write(to: url, options: .atomic)
            update { $0.lastBackup = Date() }
            return url
        } catch {
            return nil
        }
    }

    /// Yedek dosyasını okur; başarılıysa mevcut verinin yerine koyar
    func restore(from raw: Data) -> Bool {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var restored: AppData
        if let d = try? decoder.decode(AppData.self, from: raw) {
            restored = d
        } else if let d = try? JSONDecoder().decode(AppData.self, from: raw) {
            restored = d
        } else {
            return false
        }
        restored.onboardingDone = true
        restored.lastSeenVersion = Self.version
        Self.prepare(&restored)
        data = restored
        persist()
        refreshReminders()
        return true
    }

    func resetAllProgress() {
        var fresh = AppData(decks: [], cards: [])
        fresh.lastSeenVersion = Self.version
        data = fresh
        persist()
        refreshReminders()
        tab = .learn
    }

    // MARK: Kartlar ve desteler

    @discardableResult
    func addDeck(name: String, language: String) -> UUID {
        let deck = Deck(name: name.trimmed.isEmpty ? "Destem" : name.trimmed, language: language)
        update { $0.decks.append(deck) }
        return deck.id
    }

    func renameDeck(_ id: UUID, to name: String) {
        guard !name.trimmed.isEmpty else { return }
        update { d in
            if let i = d.decks.firstIndex(where: { $0.id == id }) { d.decks[i].name = name.trimmed }
        }
    }

    func deleteDeck(_ id: UUID) {
        update { d in
            d.decks.removeAll { $0.id == id }
            d.cards.removeAll { $0.deckID == id }
        }
    }

    func addCard(_ card: Card) {
        update { $0.cards.append(card) }
    }

    func updateCard(_ card: Card) {
        update { d in
            if let i = d.cards.firstIndex(where: { $0.id == card.id }) { d.cards[i] = card }
        }
    }

    func deleteCard(_ id: UUID) {
        update { $0.cards.removeAll { $0.id == id } }
    }

    func toggleSuspend(_ id: UUID) {
        update { d in
            if let i = d.cards.firstIndex(where: { $0.id == id }) { d.cards[i].suspended.toggle() }
        }
    }

    /// Kartı "yeni" haline döndürür (baştan öğren)
    func resetCard(_ id: UUID) {
        update { d in
            guard let i = d.cards.firstIndex(where: { $0.id == id }) else { return }
            d.cards[i].interval = 0
            d.cards[i].ease = 2.5
            d.cards[i].reps = 0
            d.cards[i].lapses = 0
            d.cards[i].due = Date()
            d.cards[i].lastReview = nil
            d.cards[i].right = 0
            d.cards[i].wrong = 0
        }
    }

    /// Her satır: kelime - anlamı - örnek cümle  (ayraç olarak tab, " - ", ";", "=" veya ":" olabilir)
    func importLines(_ text: String, deckID: UUID) -> Int {
        var added = 0
        let base = Date()
        var existing = Set(data.cards.filter { $0.deckID == deckID }.map { $0.front.lowercased() })
        var newCards: [Card] = []
        for (i, raw) in text.components(separatedBy: .newlines).enumerated() {
            let line = raw.trimmed
            if line.isEmpty { continue }
            let separators = ["\t", " - ", " – ", ";", "=", ":", ","]
            guard let sep = separators.first(where: { line.contains($0) }) else { continue }
            let parts = line.components(separatedBy: sep).map { $0.trimmed }
            guard parts.count >= 2, !parts[0].isEmpty, !parts[1].isEmpty else { continue }
            guard !existing.contains(parts[0].lowercased()) else { continue }
            existing.insert(parts[0].lowercased())
            let example = parts.count > 2 ? parts[2...].joined(separator: sep.trimmed.isEmpty ? " " : sep) : ""
            newCards.append(Card(front: parts[0], back: parts[1], example: example, deckID: deckID,
                                 created: base.addingTimeInterval(Double(i))))
            added += 1
        }
        if added > 0 { update { $0.cards += newCards } }
        return added
    }
}

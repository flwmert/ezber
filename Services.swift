import AVFoundation
import UserNotifications

/// Kelimeyi iPhone'un kendi sesiyle okur (internetsiz)
@MainActor
final class Speaker {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()

    func speak(_ text: String, language: String, slow: Bool = false) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
        utterance.rate = slow ? 0.32 : 0.47
        synth.speak(utterance)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
    }
}

/// Akıllı hatırlatma: bildirim sadece o gün hedef tamamlanmadıysa gelir.
/// Önümüzdeki 7 gün için tek tek bildirim kurulur; hedef tamamlanınca o günün bildirimi silinir.
enum Reminder {
    static let prefix = "ezber.day."

    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(prefix) || $0 == "ezber.daily" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    static func cancelToday() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [prefix + AppData.dayKey()])
    }

    /// Ayarlar ve bugünkü duruma göre bildirimleri baştan kurar
    static func reschedule(for data: AppData) async {
        await cancelAll()
        guard data.reminderEnabled else { return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let cal = Calendar.current
        let now = Date()
        let streak = data.streak
        let remaining = max(0, data.dailyGoal - data.todayCount)
        let repairable = data.repairableDay(now: now) != nil

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = data.reminderHour
            comps.minute = data.reminderMinute
            guard let fireDate = cal.date(from: comps), fireDate > now else { continue }
            if offset == 0 && data.todayMet { continue }

            let content = UNMutableNotificationContent()
            content.sound = .default
            if offset == 0 {
                if repairable {
                    content.title = "💔 Serini geri getirmek için son şans!"
                    content.body = "Bugün \(data.repairTarget) kart çalışırsan \(data.brokenStreakLength) günlük serin geri gelir."
                } else if streak > 0 {
                    content.title = "🔥 \(streak) günlük serin tehlikede!"
                    content.body = "Hedefine \(remaining) kart kaldı. 3 dakikanı ayır."
                } else {
                    content.title = "Ezber vakti 📚"
                    content.body = "Bugünkü \(data.dailyGoal) kartın seni bekliyor."
                }
            } else {
                content.title = "🔥 Serini kaybetme!"
                content.body = "Bugünkü \(data.dailyGoal) kartın seni bekliyor."
            }

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: prefix + AppData.dayKey(day), content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}

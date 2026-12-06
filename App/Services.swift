import AVFoundation
import UIKit
import UserNotifications

// MARK: - Seslendirme

/// Kelimeleri iPhone'daki en kaliteli sesle okur (internetsiz)
@MainActor
final class Speaker {
    static let shared = Speaker()
    /// Ayarlardaki "Daha yavaş konuşma" seçeneği
    static var relaxed = false
    private let synth = AVSpeechSynthesizer()
    private var voices: [String: AVSpeechSynthesisVoice] = [:]

    private func voice(for language: String) -> AVSpeechSynthesisVoice? {
        if let cached = voices[language] { return cached }
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == language && $0.quality != .default }
        let picked = candidates.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: language)
        if let picked { voices[language] = picked }
        return picked
    }

    func speak(_ text: String, language: String, slow: Bool = false) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice(for: language)
        utterance.rate = slow ? 0.3 : (Self.relaxed ? 0.4 : 0.47)
        synth.speak(utterance)
    }

    func stop() { synth.stopSpeaking(at: .immediate) }
}

// MARK: - Ses efektleri (kodla üretilen tonlar, dosya gerekmez)

@MainActor
final class SoundFX {
    static let shared = SoundFX()
    static var enabled = true

    enum Kind: CaseIterable { case correct, wrong, tap, complete, levelUp, combo, match, purchase }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var buffers: [Kind: AVAudioPCMBuffer] = [:]

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        buffers[.correct] = Self.tone([(784, 0.08), (1175, 0.24)], format: format)
        buffers[.wrong] = Self.tone([(311, 0.11), (233, 0.26)], format: format, gain: 0.2, harmonic: 0.55)
        buffers[.tap] = Self.tone([(1400, 0.035)], format: format, gain: 0.1)
        buffers[.complete] = Self.tone([(523, 0.1), (659, 0.1), (784, 0.1), (1047, 0.4)], format: format)
        buffers[.levelUp] = Self.tone([(659, 0.08), (784, 0.08), (988, 0.08), (1319, 0.45)], format: format)
        buffers[.combo] = Self.tone([(988, 0.06), (1319, 0.06), (1568, 0.2)], format: format, gain: 0.16)
        buffers[.match] = Self.tone([(1047, 0.06), (1397, 0.12)], format: format, gain: 0.14)
        buffers[.purchase] = Self.tone([(1319, 0.06), (1760, 0.06), (2093, 0.25)], format: format, gain: 0.16)
    }

    func play(_ kind: Kind) {
        guard Self.enabled, let buffer = buffers[kind] else { return }
        let session = AVAudioSession.sharedInstance()
        if session.category != .playback && session.category != .playAndRecord {
            try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        }
        try? session.setActive(true)
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()
    }

    private static func tone(_ notes: [(Double, Double)], format: AVAudioFormat,
                             gain: Float = 0.2, harmonic: Double = 0.25) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let total = notes.reduce(0.0) { $0 + $1.1 }
        let frames = AVAudioFrameCount(total * rate)
        guard frames > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        var index = 0
        for (freq, duration) in notes {
            let count = Int(duration * rate)
            for i in 0..<count where index < Int(frames) {
                let t = Double(i) / rate
                let attack = min(1.0, t / 0.006)
                let release = exp(-4.0 * t / duration)
                let sample = sin(2 * .pi * freq * t) + harmonic * sin(4 * .pi * freq * t)
                channel[index] = Float(sample * attack * release) * gain
                index += 1
            }
        }
        return buffer
    }
}

// MARK: - Titreşim

@MainActor
enum Haptics {
    static var enabled = true
    static func success() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func error() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.error) } }
    static func tap() { if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func heavy() { if enabled { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() } }
}

// MARK: - Akıllı hatırlatma

/// Bildirim yalnızca o gün ders yapılmadıysa gelir; 7 gün için tek tek kurulur.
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

    static func reschedule(for data: AppData) async {
        await cancelAll()
        guard data.reminderEnabled else { return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let cal = Calendar.current
        let now = Date()
        let name = data.displayName
        let hey = name.isEmpty ? "" : "\(name), "
        let streak = data.streak
        let repairable = data.repairableDay(now: now) != nil
        let goalLeft = max(0, data.dailyXPGoal - data.todayXP)

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = data.reminderHour
            comps.minute = data.reminderMinute
            guard let fire = cal.date(from: comps), fire > now else { continue }
            if offset == 0 && data.todayMet { continue }

            let content = UNMutableNotificationContent()
            content.sound = .default
            if offset == 0 && repairable {
                content.title = "💔 Serini kurtarmak için son şans!"
                content.body = "Bugün 3 ders yaparsan \(data.brokenStreakLength) günlük serin geri gelir."
            } else if offset == 0 && streak > 0 {
                content.title = "🔥 \(hey)\(streak) günlük serin tehlikede!"
                content.body = "Tek bir ders serini kurtarır. Sadece 3 dakika."
            } else {
                let variants: [(String, String)] = [
                    ("Kıvı seni bekliyor 🥺", "\(hey)bugünkü dersin hazır. Hadi bir tane yapalım!"),
                    ("⏰ Ders vakti!", "Günlük hedefine \(offset == 0 ? goalLeft : data.dailyXPGoal) XP kaldı."),
                    ("🌱 Bugün bir kelime daha", "Küçük adımlar büyük kelime hazinesi yapar."),
                    ("🔥 Serini büyüt!", "3 dakikalık bir ders, yarınki seni gururlandırır."),
                    ("🎯 Görevlerin hazır", "Bugünkü görevleri bitir, 💎 topla."),
                ]
                let pick = variants[(cal.ordinality(of: .day, in: .year, for: day) ?? offset) % variants.count]
                content.title = pick.0
                content.body = pick.1
            }
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prefix + AppData.dayKey(day), content: content, trigger: trigger))
        }
    }
}

import AVFoundation
import UIKit
import UserNotifications

// MARK: - Seslendirme

/// Kelime ve cümleleri okur: önce gömülü doğal insan sesi, yoksa iPhone'un en iyi sesi.
@MainActor
final class Speaker {
    static let shared = Speaker()
    /// Ayarlardaki "Daha yavaş konuşma" seçeneği
    static var relaxed = false
    /// Ayarlardaki "Doğal insan sesi" seçeneği
    static var natural = true

    private let synth = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var renderer: AVSpeechSynthesizer?
    private var renderID = 0
    private var request = 0
    /// Bu cihazda dosyaya yazma bir kez takıldıysa yavaş okumayı doğrudan yap
    private var renderUnreliable = false
    private var voices: [String: AVSpeechSynthesisVoice] = [:]

    private init() {}

    private func voice(for language: String) -> AVSpeechSynthesisVoice? {
        if let cached = voices[language] { return cached }
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == language && $0.quality != .default }
        let picked = candidates.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: language)
        if let picked { voices[language] = picked }
        return picked
    }

    func speak(_ text: String, language: String, slow: Bool = false) {
        stop()
        prepareSession()
        if Self.natural, playRecording(text, language: language, slow: slow) { return }
        if (slow || Self.relaxed) && !renderUnreliable {
            renderThenPlay(text, language: language, rate: slow ? 0.62 : 0.85)
        } else {
            let liveRate: Float? = slow ? 0.3 : (Self.relaxed ? 0.4 : nil)
            speakLive(text, language: language, rate: liveRate)
        }
    }

    func stop() {
        request += 1
        player?.stop()
        player = nil
        synth.stopSpeaking(at: .immediate)
        renderer?.stopSpeaking(at: .immediate)
        renderer = nil
    }

    private func prepareSession() {
        let session = AVAudioSession.sharedInstance()
        // Telaffuz alıştırmasında mikrofon açıkken oturuma dokunma, kayıt kesilmesin
        if session.category != .playAndRecord {
            try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try? session.setActive(true)
    }

    // MARK: Gömülü kayıtlar

    /// Yavaş kayıt yoksa normal kaydı perdesini koruyarak yavaşlatır
    private func playRecording(_ text: String, language: String, slow: Bool) -> Bool {
        if slow, let url = VoiceBank.url(for: text, language: language, slow: true) {
            return play(url, rate: 1)
        }
        guard let url = VoiceBank.url(for: text, language: language, slow: false) else { return false }
        return play(url, rate: slow ? 0.7 : (Self.relaxed ? 0.85 : 1))
    }

    private func play(_ url: URL, rate: Float) -> Bool {
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return false }
        player.enableRate = rate != 1
        player.rate = rate
        player.prepareToPlay()
        guard player.play() else { return false }
        self.player = player
        return true
    }

    // MARK: iPhone sesi

    private func speakLive(_ text: String, language: String, rate: Float? = nil) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice(for: language)
        utterance.rate = rate ?? AVSpeechUtteranceDefaultSpeechRate * 0.94
        synth.speak(utterance)
    }

    /// iOS bazı seslerde hız ayarını yok sayıyor. Bu yüzden yavaş okuma için ses önce dosyaya
    /// yazılır, sonra perdesi korunarak yavaşlatılıp çalınır; dosya önbellekte kalır.
    private func renderThenPlay(_ text: String, language: String, rate: Float) {
        let systemVoice = voice(for: language)
        let target = Self.cacheURL(text: text, language: language, voice: systemVoice?.identifier ?? "")
        if FileManager.default.fileExists(atPath: target.path) {
            if play(target, rate: rate) { return }
            try? FileManager.default.removeItem(at: target)
        }
        renderID += 1
        let id = renderID
        let ticket = request
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = systemVoice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        let part = target.deletingPathExtension().appendingPathExtension("part.caf")
        try? FileManager.default.removeItem(at: part)
        let renderer = AVSpeechSynthesizer()
        self.renderer = renderer
        Self.render(utterance, with: renderer, to: part) { ok in
            Task { @MainActor in
                Speaker.shared.finishRender(id: id, ticket: ticket, ok: ok, part: part, target: target,
                                            text: text, language: language, rate: rate)
            }
        }
        // Güvenlik ağı: 3 sn'de bitmezse doğrudan oku
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard self.renderID == id, self.request == ticket, self.renderer != nil else { return }
            self.renderer?.stopSpeaking(at: .immediate)
            self.renderer = nil
            self.renderID += 1
            self.renderUnreliable = true
            self.speakLive(text, language: language, rate: rate < 0.8 ? 0.3 : 0.4)
        }
    }

    private func finishRender(id: Int, ticket: Int, ok: Bool, part: URL, target: URL,
                              text: String, language: String, rate: Float) {
        // Bu arada başka bir şey çalındıysa ya da süre dolduysa yarım dosyayı saklama
        guard id == renderID, ticket == request else {
            try? FileManager.default.removeItem(at: part)
            return
        }
        renderer = nil
        guard ok else {
            try? FileManager.default.removeItem(at: part)
            speakLive(text, language: language)
            return
        }
        try? FileManager.default.removeItem(at: target)
        try? FileManager.default.moveItem(at: part, to: target)
        if !play(target, rate: rate) { speakLive(text, language: language) }
    }

    /// Sesi dosyaya yazar. Geri çağrılar arka planda gelir; boş parça bitişi bildirir.
    private nonisolated static func render(_ utterance: AVSpeechUtterance, with synthesizer: AVSpeechSynthesizer,
                                           to url: URL, done: @escaping @Sendable (Bool) -> Void) {
        let writer = SpeechFileWriter(url: url)
        synthesizer.write(utterance, toBufferCallback: { buffer in
            guard let pcm = buffer as? AVAudioPCMBuffer else { return }
            if pcm.frameLength > 0 {
                writer.append(pcm)
            } else if let ok = writer.finish() {
                done(ok)
            }
        })
    }

    private static func cacheURL(text: String, language: String, voice: String) -> URL {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Speech", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(VoiceBank.key(language + "|" + voice + "|" + text) + ".caf")
    }
}

/// AVSpeechSynthesizer.write'tan gelen parçaları sırayla bir CAF dosyasına yazar.
final class SpeechFileWriter: @unchecked Sendable {
    private let url: URL
    private let lock = NSLock()
    private var file: AVAudioFile?
    private var frames: AVAudioFramePosition = 0
    private var failed = false
    private var finished = false

    init(url: URL) { self.url = url }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        guard !failed, !finished else { return }
        do {
            if file == nil {
                file = try AVAudioFile(forWriting: url,
                                       settings: buffer.format.settings,
                                       commonFormat: buffer.format.commonFormat,
                                       interleaved: buffer.format.isInterleaved)
            }
            try file?.write(from: buffer)
            frames += AVAudioFramePosition(buffer.frameLength)
        } catch {
            failed = true
        }
    }

    /// Dosyayı kapatır: ses yazıldıysa true. Yalnızca ilk çağrıda değer döner.
    func finish() -> Bool? {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return nil }
        finished = true
        file = nil
        return !failed && frames > 0
    }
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

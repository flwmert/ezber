import SwiftUI
import Speech
import AVFoundation
import UIKit

/// Mikrofondan konuşmayı dinleyip yazıya döker (mümkünse internetsiz)
@MainActor
final class SpeechListener: ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var authorized: Bool? = nil

    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var stopWork: DispatchWorkItem?

    func requestAuthorization() async {
        let speech: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0) }
        }
        let mic = await AVAudioApplication.requestRecordPermission()
        authorized = speech == .authorized && mic
    }

    func start(locale: String) {
        stop()
        transcript = ""
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale))
        guard let recognizer, recognizer.isAvailable else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
            request = req

            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                req.append(buffer)
            }
            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true

            task = recognizer.recognitionTask(with: req) { [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let isFinal = result?.isFinal ?? false
                Task { @MainActor in
                    guard let self else { return }
                    if let text { self.transcript = text }
                    if error != nil || isFinal { self.stop() }
                }
            }

            // En fazla 4 saniye dinle
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor in self?.stop() }
            }
            stopWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
        } catch {
            stop()
        }
    }

    func stop() {
        stopWork?.cancel()
        stopWork = nil
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        request = nil
        isRecording = false
    }
}

/// Telaffuz alıştırması: kelimeyi söyle, telefon doğru duyup duymadığını kontrol etsin
struct PronunciationView: View {
    @EnvironmentObject var model: AppModel
    @StateObject private var listener = SpeechListener()

    @State private var cards: [Card] = []
    @State private var index = 0
    @State private var result: Bool? = nil
    @State private var correctCount = 0
    @State private var attempts = 0

    var body: some View {
        VStack(spacing: 18) {
            if listener.authorized == false {
                permissionView
            } else if cards.isEmpty {
                Text("Telaffuz için kart bulunamadı. Önce bir deste ekle.")
                    .foregroundStyle(.white.opacity(0.8))
            } else if index >= cards.count {
                finishedView
            } else {
                practiceView(cards[index])
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Telaffuz")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if listener.authorized == nil { await listener.requestAuthorization() }
            if cards.isEmpty { loadCards() }
        }
        .onChange(of: listener.isRecording) { _, recording in
            if !recording && result == nil && !listener.transcript.isEmpty, index < cards.count {
                evaluate(cards[index])
            }
        }
        .onDisappear { listener.stop() }
    }

    private var permissionView: some View {
        VStack(spacing: 12) {
            Text("🎤").font(.system(size: 60))
            Text("Mikrofon ve konuşma tanıma izni gerekiyor.")
                .foregroundStyle(.white)
            Text("Ayarlar → Ezber'den Mikrofon ve Konuşma Tanıma'yı aç.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
            Button("Ayarları aç") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .foregroundStyle(Theme.accent)
        }
        .multilineTextAlignment(.center)
    }

    private func practiceView(_ card: Card) -> some View {
        VStack(spacing: 18) {
            HStack {
                Text("\(index + 1)/\(cards.count)")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text("✓ \(correctCount)")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.green)
            }
            Spacer()
            Text(card.front)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
            Text(card.back)
                .foregroundStyle(.white.opacity(0.6))
            Button {
                model.speak(card.front, for: card)
            } label: {
                Label("Önce dinle", systemImage: "speaker.wave.2.fill")
            }
            .foregroundStyle(Theme.accent)

            if let result {
                VStack(spacing: 6) {
                    Text(result ? "✅ Harika telaffuz!" : "❌ Tam anlaşılmadı")
                        .font(.headline)
                        .foregroundStyle(result ? Color.green : Color.red)
                    Text("Duyulan: \"\(listener.transcript.isEmpty ? "—" : listener.transcript)\"")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                }
            } else if listener.isRecording {
                Text(listener.transcript.isEmpty ? "Dinliyorum…" : listener.transcript)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
            }
            Spacer()

            if result == nil {
                Button {
                    if listener.isRecording {
                        listener.stop()
                    } else {
                        Speaker.shared.stop()
                        listener.start(locale: model.data.voice(for: card))
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(listener.isRecording ? Color.red : Theme.accent)
                            .frame(width: 88, height: 88)
                        Image(systemName: listener.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(.black)
                    }
                }
                .buttonStyle(.plain)
                Text(listener.isRecording ? "Konuş… (bitince otomatik durur)" : "Mikrofona dokun ve kelimeyi söyle")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                HStack(spacing: 10) {
                    if result == false {
                        BigButton(title: "Tekrar dene", filled: false) {
                            self.result = nil
                            listener.transcript = ""
                        }
                    }
                    BigButton(title: "Sonraki", filled: true) { next() }
                }
            }
        }
    }

    private var finishedView: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("🎤").font(.system(size: 80))
            Text("\(correctCount)/\(cards.count) doğru telaffuz")
                .font(.largeTitle.bold())
                .foregroundStyle(.white)
            Spacer()
            BigButton(title: "Bir tur daha", filled: true) { loadCards() }
        }
    }

    private func loadCards() {
        let seen = model.data.cards.filter { !$0.isNew }
        let source = seen.count >= 5 ? seen : model.data.cards
        cards = Array(source.shuffled().prefix(10))
        index = 0
        correctCount = 0
        result = nil
        attempts = 0
        listener.transcript = ""
    }

    private func evaluate(_ card: Card) {
        let ok = TextMatch.spokenMatches(listener.transcript, target: card.front)
        result = ok
        attempts += 1
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
        if ok {
            correctCount += 1
            model.recordPractice(.pron, correct: true)
        } else if attempts >= 2 {
            model.recordPractice(.pron, correct: false)
        }
    }

    private func next() {
        index += 1
        result = nil
        attempts = 0
        listener.transcript = ""
    }
}

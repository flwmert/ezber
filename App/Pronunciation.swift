import SwiftUI
import Speech
import AVFoundation

/// Mikrofondan konuşmayı dinleyip yazıya döker (mümkünse internetsiz)
@MainActor
final class SpeechListener: ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var authorized: Bool? = nil
    @Published var unavailable = false

    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var stopWork: DispatchWorkItem?
    private var session = 0

    func requestAuthorization() async {
        let speech: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0) }
        }
        let mic = await AVAudioApplication.requestRecordPermission()
        authorized = speech == .authorized && mic
    }

    /// En fazla `seconds` saniye dinler; kelime erken tanınırsa dışarıdan stop() çağrılabilir.
    func start(locale: String, seconds: Double = 5) {
        stop()
        task?.cancel()
        task = nil
        session += 1
        let current = session
        transcript = ""
        unavailable = false
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale)) ?? SFSpeechRecognizer()
        guard let recognizer, recognizer.isAvailable else {
            unavailable = true
            return
        }
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try audio.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
            request = req

            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0 else {
                unavailable = true
                return
            }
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
                    guard let self, self.session == current else { return }
                    if let text, !text.isEmpty { self.transcript = text }
                    if error != nil || isFinal { self.stop() }
                }
            }

            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor in
                    guard let self, self.session == current else { return }
                    self.stop()
                }
            }
            stopWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
        } catch {
            stop()
            unavailable = true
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
        if isRecording {
            isRecording = false
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        }
    }
}

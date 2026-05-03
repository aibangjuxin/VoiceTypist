import Foundation
import Speech
import AVFoundation
import AppKit

/// Manages speech recognition using SFSpeechRecognizer for macOS
@MainActor
class SpeechRecognitionManager: ObservableObject {

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let textInserter: TextInserter

    @Published var isListening: Bool = false {
        didSet {
            // Notify observers when listening state changes
            NotificationCenter.default.post(
                name: NSNotification.Name("SpeechRecognitionStateChanged"),
                object: nil,
                userInfo: ["isListening": isListening]
            )
        }
    }
    @Published var statusMessage: String = "Ready"

    init(textInserter: TextInserter) {
        self.textInserter = textInserter
        setupRecognizer()
    }

    private func setupRecognizer() {
        // Create speech recognizer for current locale
        let sr = SFSpeechRecognizer(locale: Locale.current)
        
        if let sr = sr, sr.isAvailable {
            recognizer = sr
            print("✅ SFSpeechRecognizer available for locale: \(Locale.current.identifier)")
        } else {
            // Try default locale
            let defaultSR = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
            if let defaultSR = defaultSR, defaultSR.isAvailable {
                recognizer = defaultSR
                print("⚠️ Using default locale en-US")
            } else {
                statusMessage = "Speech recognizer not available"
                print("❌ SFSpeechRecognizer not available")
            }
        }
    }

    /// Start listening and transcribing audio from the microphone
    func startListening() async {
        guard !isListening else { return }

        guard let recognizer = recognizer, recognizer.isAvailable else {
            statusMessage = "Speech recognizer not available"
            return
        }

        // Cancel any existing task
        recognitionTask?.cancel()
        recognitionTask = nil

        isListening = true
        statusMessage = "Listening..."

        do {
            // Create recognition request for on-device recognition
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            guard let recognitionRequest = recognitionRequest else {
                statusMessage = "Failed to create recognition request"
                isListening = false
                return
            }

            // Configure for on-device recognition if available (macOS 26+)
            if #available(macOS 26.0, *) {
                recognitionRequest.requiresOnDeviceRecognition = true
            }

            recognitionRequest.shouldReportPartialResults = true

            // Get input node
            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)

            // Install tap on input node
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
            }

            // Start the audio engine
            audioEngine.prepare()
            try audioEngine.start()

            print("🎤 Started listening...")

            // Start recognition
            recognitionTask = recognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
                Task { @MainActor in
                    if let result = result {
                        let text = result.bestTranscription.formattedString
                        if !text.isEmpty {
                            print("📝 Transcribed: \(text)")

                            // Only insert final results
                            if result.isFinal {
                                self?.statusMessage = "Done: \(text.prefix(30))..."
                                self?.textInserter.insertText(text)
                                self?.stopListening()
                            }
                        }
                    }

                    if let error = error {
                        print("❌ Recognition error: \(error)")
                        self?.statusMessage = "Error: \(error.localizedDescription)"
                        self?.stopListening()
                    }
                }
            }

        } catch {
            print("❌ Failed to start listening: \(error)")
            statusMessage = "Error: \(error.localizedDescription)"
            isListening = false
        }
    }

    /// Stop listening
    func stopListening() {
        guard isListening else { return }

        isListening = false
        statusMessage = "Stopped"

        // Stop audio engine
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)

        // End recognition request
        recognitionRequest?.endAudio()
        recognitionRequest = nil

        // Cancel task
        recognitionTask?.cancel()
        recognitionTask = nil

        print("🛑 Stopped listening")
    }
}

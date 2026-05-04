import Foundation
import Speech
import AVFoundation
import AppKit

@preconcurrency import AVFAudio

@MainActor
class SpeechRecognitionManager: ObservableObject {

    private var transcriber: SpeechTranscriber?
    private var analyzer: SpeechAnalyzer?
    private var audioEngine: AVAudioEngine?
    private var inputContinuation: AsyncStream<AnalyzerInput>.Continuation?
    private var audioFormat: AVAudioFormat?
    private let textInserter: TextInserter

    @Published var isListening: Bool = false
    @Published var statusMessage: String = "Ready"

    init(textInserter: TextInserter) {
        self.textInserter = textInserter
        print("✅ SpeechRecognitionManager 初始化")
    }

    private func setupTranscriber() async {
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        guard authStatus == .authorized else {
            print("⚠️ 语音识别权限未授权，状态: \(authStatus.rawValue)")
            statusMessage = "Speech recognition not authorized"
            return
        }

        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else {
            print("⚠️ 不支持当前语言: \(Locale.current.identifier)")
            if let fallback = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_US")) {
                print("📍 使用回退语言: en_US")
                transcriber = SpeechTranscriber(locale: fallback, preset: .transcription)
            }
            return
        }

        transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
        print("✅ SpeechTranscriber available for locale: \(locale.identifier)")

        do {
            if let installationRequest = try await AssetInventory.assetInstallationRequest(supporting: [transcriber!]) {
                print("📥 正在下载语音模型...")
                try await installationRequest.downloadAndInstall()
                print("✅ 语音模型下载完成")
            }
        } catch {
            print("⚠️ 语音模型下载失败: \(error)")
        }
    }

    /// Starts listening for speech input.
    /// Uses Task.detached to run audio setup in a non-isolated context, avoiding
    /// Swift concurrency isolation checks that crash AVFAudio's RealtimeMessenger
    /// when the audio tap fires on the audio render thread.
    func startListening() async {
        guard !isListening else { return }

        let micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        if micStatus != .authorized {
            print("❌ 麦克风权限未授予，状态: \(micStatus.rawValue)")
            statusMessage = "Microphone access required"

            if micStatus == .notDetermined {
                print("🔍 请求麦克风权限...")
                let granted = await AVCaptureDevice.requestAccess(for: .audio)
                if !granted {
                    print("❌ 用户拒绝了麦克风权限")
                    return
                }
                print("✅ 麦克风权限已授予")
            } else {
                return
            }
        }

        if transcriber == nil {
            print("🔧 首次使用，初始化 SpeechTranscriber...")
            await setupTranscriber()
        }

        guard let transcriber = transcriber else {
            statusMessage = "Speech transcriber not available"
            print("❌ SpeechTranscriber 不可用")
            return
        }

        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            print("❌ 无法获取音频格式")
            statusMessage = "Audio format not available"
            return
        }
        audioFormat = format

        print("🎙️ 音频格式: sampleRate=\(format.sampleRate), channels=\(format.channelCount)")

        isListening = true
        statusMessage = "Listening..."

        // Run audio setup in a detached task to avoid Swift concurrency isolation
        // checks that crash AVFAudio's RealtimeMessenger when the audio tap fires.
        // The audio render thread is not @MainActor, but if installTap was called
        // from @MainActor context, AVFAudio's internal checks can fail.
        let textInserterRef = textInserter

        Task.detached { [weak self] in
            guard let self = self else { return }

            // All state accesses below happen on a nonisolated context
            // We capture only Sendable value types from the MainActor-isolated self
            let localTranscriber = await MainActor.run { self.transcriber }
            let localFormat = await MainActor.run { self.audioFormat }
            guard let transcriber = localTranscriber, let audioFormat = localFormat else { return }

            do {
                let (inputSequence, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)

                // Capture continuation in a way that's safe for multi-threaded access
                let captureContinuation = continuation
                let captureFormat = audioFormat

                let analyzer = SpeechAnalyzer(modules: [transcriber])
                let audioEngine = AVAudioEngine()

                let inputNode = audioEngine.inputNode
                let recordingFormat = inputNode.outputFormat(forBus: 0)

                let captureQueue = DispatchQueue(label: "com.voicetypist.audioCapture", qos: .userInitiated)

                // Nonisolated tap callback - only captures value types
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                    captureQueue.async {
                        if let pcmBuffer = Self.convertFormat(buffer: buffer, targetFormat: captureFormat) {
                            let input = AnalyzerInput(buffer: pcmBuffer)
                            captureContinuation.yield(input)
                        }
                    }
                }

                audioEngine.prepare()
                // Retry up to 2 times if device is busy (Error 35)
                var lastError: Error?
                for attempt in 0..<3 {
                    do {
                        try audioEngine.start()
                        break
                    } catch let error as NSError where error.domain == "com.apple.coreaudio.avfaudio" && error.code == 35 {
                        lastError = error
                        if attempt < 2 {
                            print("⚠️ Audio device busy, retrying (attempt \(attempt + 2))...")
                            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
                        }
                    } catch {
                        lastError = error
                        break
                    }
                }
                if !audioEngine.isRunning {
                    print("❌ Failed to start audio engine: \(lastError?.localizedDescription ?? "unknown")")
                    await MainActor.run {
                        self.isListening = false
                        self.statusMessage = "Audio device busy"
                    }
                    return
                }
                print("🎤 音频引擎已启动，开始录音...")

                // Results task - runs detached but dispatches text insertion to main actor
                Task.detached { [textInserterRef] in
                    do {
                        for try await result in transcriber.results {
                            let text = String(result.text.characters)
                            if !text.isEmpty {
                                print("📝 Transcribed: \(text)")
                                await MainActor.run {
                                    textInserterRef.insertText(text)
                                }
                            }
                        }
                    } catch {
                        print("❌ Recognition error: \(error)")
                    }
                }

                _ = try await analyzer.analyzeSequence(inputSequence)

            } catch {
                print("❌ Failed audio setup: \(error)")
                await MainActor.run {
                    self.isListening = false
                    self.statusMessage = "Error: \(error.localizedDescription)"
                }
            }
        }
    }

    private static nonisolated func convertFormat(buffer: AVAudioPCMBuffer, targetFormat: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let converter = AVAudioConverter(from: buffer.format, to: targetFormat) else {
            return nil
        }

        let frameCount = AVAudioFrameCount(Double(buffer.frameLength) * targetFormat.sampleRate / buffer.format.sampleRate)
        guard let pcmBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: frameCount) else {
            return nil
        }

        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }

        converter.convert(to: pcmBuffer, error: &error, withInputFrom: inputBlock)
        if error != nil {
            return nil
        }

        pcmBuffer.frameLength = frameCount
        return pcmBuffer
    }

    nonisolated func stopListening() {
        Task { @MainActor [weak self] in
            self?.performStopListening()
        }
    }

    @MainActor
    private func performStopListening() {
        guard isListening else { return }

        isListening = false
        statusMessage = "Stopped"

        if let audioEngine = audioEngine {
            if audioEngine.isRunning {
                audioEngine.stop()
            }
            if audioEngine.inputNode.numberOfInputs > 0 {
                audioEngine.inputNode.removeTap(onBus: 0)
            }
        }
        audioEngine = nil

        inputContinuation?.finish()
        inputContinuation = nil

        analyzer = nil
        transcriber = nil
        audioFormat = nil

        print("🛑 Stopped listening")
    }
}

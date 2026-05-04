import Foundation
import Speech
import AVFoundation
import AppKit

/// Manages speech recognition using SFSpeechRecognizer for macOS
class SpeechRecognitionManager: ObservableObject {

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let textInserter: TextInserter

    @Published var isListening: Bool = false {
        didSet {
            // Notify observers when listening state changes
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: NSNotification.Name("SpeechRecognitionStateChanged"),
                    object: nil,
                    userInfo: ["isListening": self.isListening]
                )
            }
        }
    }
    @Published var statusMessage: String = "Ready"

    init(textInserter: TextInserter) {
        self.textInserter = textInserter
        // 延迟初始化 recognizer，等待权限授予
        print("✅ SpeechRecognitionManager 初始化（recognizer 将在需要时创建）")
    }

    private func setupRecognizer() {
        // 检查权限状态
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        guard authStatus == .authorized else {
            print("⚠️ 语音识别权限未授予，状态: \(authStatus.rawValue)")
            statusMessage = "Speech recognition not authorized"
            return
        }
        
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
    @MainActor
    func startListening() async {
        guard !isListening else { return }

        // 检查麦克风权限
        let micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        if micStatus != .authorized {
            print("❌ 麦克风权限未授予，状态: \(micStatus.rawValue)")
            statusMessage = "Microphone access required"
            
            // 如果权限未确定，请求权限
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

        // 如果 recognizer 还没有初始化，现在初始化它
        if recognizer == nil {
            print("🔧 首次使用，初始化 SFSpeechRecognizer...")
            setupRecognizer()
        }
        
        guard let recognizer = recognizer, recognizer.isAvailable else {
            statusMessage = "Speech recognizer not available"
            print("❌ SFSpeechRecognizer 不可用")
            return
        }

        // Cancel any existing task
        recognitionTask?.cancel()
        recognitionTask = nil

        isListening = true
        statusMessage = "Listening..."

        do {
            // Create recognition request for on-device recognition
            let recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            self.recognitionRequest = recognitionRequest

            // Configure for on-device recognition if available (macOS 26+)
            if #available(macOS 26.0, *) {
                recognitionRequest.requiresOnDeviceRecognition = true
            }

            recognitionRequest.shouldReportPartialResults = true

            // 重置音频引擎（如果之前有使用过）
            if audioEngine.isRunning {
                audioEngine.stop()
                print("🔄 停止旧的音频引擎")
            }
            
            // 移除旧的 tap（如果存在）
            let inputNode = audioEngine.inputNode
            if inputNode.numberOfInputs > 0 {
                inputNode.removeTap(onBus: 0)
                print("🔄 移除旧的 tap")
            }

            // Get recording format
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            
            print("🎙️ 音频格式: sampleRate=\(recordingFormat.sampleRate), channels=\(recordingFormat.channelCount)")

            // Install tap on input node
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
            }
            
            print("✅ Tap 已安装")

            // Prepare and start the audio engine
            audioEngine.prepare()
            print("✅ 音频引擎已准备")
            
            try audioEngine.start()
            print("🎤 音频引擎已启动，开始录音...")

            // Start recognition
            recognitionTask = recognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
                guard let self = self else { return }
                
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    if !text.isEmpty {
                        print("📝 Transcribed: \(text)")

                        // Only insert final results
                        if result.isFinal {
                            self.statusMessage = "Done: \(text.prefix(30))..."
                            self.textInserter.insertText(text)
                            self.stopListening()
                        }
                    }
                }

                if let error = error {
                    print("❌ Recognition error: \(error)")
                    self.statusMessage = "Error: \(error.localizedDescription)"
                    self.stopListening()
                }
            }

        } catch {
            print("❌ Failed to start listening: \(error)")
            print("   错误详情: \(error.localizedDescription)")
            if let nsError = error as NSError? {
                print("   Domain: \(nsError.domain), Code: \(nsError.code)")
                if let failedCall = nsError.userInfo["failed call"] as? String {
                    print("   Failed call: \(failedCall)")
                }
            }
            statusMessage = "Error: \(error.localizedDescription)"
            isListening = false
            
            // 清理
            audioEngine.inputNode.removeTap(onBus: 0)
        }
    }

    /// Stop listening
    @MainActor
    func stopListening() {
        guard isListening else { return }

        isListening = false
        statusMessage = "Stopped"

        // Stop audio engine
        if audioEngine.isRunning {
            audioEngine.stop()
        }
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

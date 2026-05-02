import AppKit
import HotKey
import UserNotifications

/// Manages global hotkey registration using HotKey library
class HotkeyManager: @unchecked Sendable {

    private var hotKey: HotKey?
    private weak var speechManager: SpeechRecognitionManager?
    private var isListening: Bool = false
    private let lock = NSLock()

    init() {
        // Default initializer for the @unchecked Sendable class
    }

    convenience init(speechManager: SpeechRecognitionManager) {
        self.init()
        self.speechManager = speechManager
        setupHotKey()
        setupNotifications()
    }

    private func setupHotKey() {
        // Option + Z as the global hotkey
        hotKey = HotKey(key: .z, modifiers: [.option])

        hotKey?.keyDownHandler = { [weak self] in
            self?.handleHotkeyPressed()
        }

        print("✅ Global hotkey registered: ⌥ + Z")
    }

    private func setupNotifications() {
        // Request notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("❌ Notification permission error: \(error)")
            } else {
                print(granted ? "✅ Notifications enabled" : "⚠️ Notifications not enabled")
            }
        }
    }

    private func handleHotkeyPressed() {
        lock.lock()
        let currentlyListening = isListening
        isListening = !currentlyListening
        lock.unlock()

        guard let speechManager = speechManager else { return }

        Task { @MainActor in
            if currentlyListening {
                // Stop listening
                speechManager.stopListening()
                showNotification(title: "VoiceTypist", body: "Stopped listening")
            } else {
                // Start listening
                await speechManager.startListening()
                showNotification(title: "VoiceTypist", body: "Listening... speak now")
            }
        }
    }

    private func showNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = nil

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Notification error: \(error)")
            }
        }
    }

    deinit {
        hotKey = nil
    }
}

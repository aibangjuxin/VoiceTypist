import AppKit
import Speech

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var hotKeyManager: HotkeyManager!
    private var speechManager: SpeechRecognitionManager!
    private var textInserter: TextInserter!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize components
        textInserter = TextInserter()
        speechManager = SpeechRecognitionManager(textInserter: textInserter)
        hotKeyManager = HotkeyManager(speechManager: speechManager)

        // Setup status bar item
        setupStatusItem()

        // Check permissions
        checkPermissions()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "waveform.circle.fill", accessibilityDescription: "VoiceTypist")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "VoiceTypist", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())

        let hotkeyItem = NSMenuItem(title: "Hotkey: ⌥ + Z", action: nil, keyEquivalent: "")
        hotkeyItem.isEnabled = false
        menu.addItem(hotkeyItem)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Check Permissions...", action: #selector(checkPermissionsAction), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    @objc private func checkPermissionsAction() {
        checkPermissions()
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func checkPermissions() {
        // Check microphone permission
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            print("✅ Microphone access authorized")
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                print(granted ? "✅ Microphone access granted" : "❌ Microphone access denied")
            }
        case .denied, .restricted:
            showPermissionAlert(title: "Microphone Access Required",
                              message: "Please enable microphone access in System Settings > Privacy & Security > Microphone.")
        @unknown default:
            break
        }

        // Check speech recognition permission
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            print("✅ Speech recognition authorized")
        case .notDetermined:
            SFSpeechRecognizer.requestAuthorization { status in
                print(status == .authorized ? "✅ Speech recognition authorized" : "❌ Speech recognition denied")
            }
        case .denied, .restricted:
            showPermissionAlert(title: "Speech Recognition Required",
                              message: "Please enable speech recognition in System Settings > Privacy & Security > Speech & Dictation.")
        @unknown default:
            break
        }
    }

    private func showPermissionAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")

        if alert.runModal() == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

import AppKit
import Speech

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var hotKeyManager: HotkeyManager!
    private var speechManager: SpeechRecognitionManager!
    private var textInserter: TextInserter!
    private var hotkeyMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize components
        textInserter = TextInserter()
        speechManager = SpeechRecognitionManager(textInserter: textInserter)
        hotKeyManager = HotkeyManager(speechManager: speechManager)

        // Setup status bar item
        setupStatusItem()

        // Listen for speech manager state changes
        setupObservers()

        // Setup hotkey change callback
        hotKeyManager.onConfigChanged = { [weak self] config in
            self?.updateHotkeyDisplay(config)
        }

        // Check permissions
        checkPermissions()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "waveform.circle", accessibilityDescription: "VoiceTypist")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "VoiceTypist", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())

        hotkeyMenuItem = NSMenuItem(title: "Hotkey: \(hotKeyManager.currentConfig.displayName) (Long Press)", action: nil, keyEquivalent: "")
        hotkeyMenuItem.isEnabled = false
        menu.addItem(hotkeyMenuItem)

        menu.addItem(NSMenuItem(title: "Change Hotkey...", action: #selector(changeHotkey), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Check Permissions...", action: #selector(checkPermissionsAction), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    private func setupObservers() {
        // Observe speech manager's isListening property
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("SpeechRecognitionStateChanged"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let isListening = notification.userInfo?["isListening"] as? Bool ?? false
            Task { @MainActor in
                self?.updateStatusIcon(isListening: isListening)
            }
        }
    }

    private func updateStatusIcon(isListening: Bool) {
        if let button = statusItem.button {
            let iconName = isListening ? "waveform.circle.fill" : "waveform.circle"
            button.image = NSImage(systemSymbolName: iconName, accessibilityDescription: "VoiceTypist")
            button.image?.isTemplate = true
        }
    }

    private func updateHotkeyDisplay(_ config: HotkeyConfig) {
        hotkeyMenuItem.title = "Hotkey: \(config.displayName) (Long Press)"
    }

    @objc private func changeHotkey() {
        let alert = NSAlert()
        alert.messageText = "Change Hotkey"
        alert.informativeText = "Select a hotkey for voice input. You need to long-press the key to activate."
        alert.alertStyle = .informational

        // Add preset options
        alert.addButton(withTitle: "Right ⌘ (Default)")
        alert.addButton(withTitle: "Left ⌘")
        alert.addButton(withTitle: "Right ⌥")
        alert.addButton(withTitle: "Left ⌥")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()

        let newConfig: HotkeyConfig?
        switch response {
        case .alertFirstButtonReturn:
            newConfig = HotkeyConfig(keyCode: 0x36, modifiers: 0, displayName: "Right ⌘")
        case .alertSecondButtonReturn:
            newConfig = HotkeyConfig(keyCode: 0x37, modifiers: 0, displayName: "Left ⌘")
        case .alertThirdButtonReturn:
            newConfig = HotkeyConfig(keyCode: 0x3D, modifiers: 0, displayName: "Right ⌥")
        case NSApplication.ModalResponse(rawValue: 1003):
            newConfig = HotkeyConfig(keyCode: 0x3A, modifiers: 0, displayName: "Left ⌥")
        default:
            return // Cancel
        }

        if let config = newConfig {
            hotKeyManager.updateHotkey(config)
            updateHotkeyDisplay(config)
        }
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

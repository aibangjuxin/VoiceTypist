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
        print("🚀 应用启动中...")
        
        // Initialize components
        textInserter = TextInserter()
        print("✅ TextInserter 初始化完成")
        
        speechManager = SpeechRecognitionManager(textInserter: textInserter)
        print("✅ SpeechRecognitionManager 初始化完成")
        
        hotKeyManager = HotkeyManager(speechManager: speechManager)
        print("✅ HotkeyManager 初始化完成")

        // Setup status bar item
        setupStatusItem()
        print("✅ 状态栏设置完成")

        // Listen for speech manager state changes
        setupObservers()
        print("✅ 观察者设置完成")

        // Setup hotkey change callback
        hotKeyManager.onConfigChanged = { [weak self] config in
            self?.updateHotkeyDisplay(config)
        }
        print("✅ 热键回调设置完成")

        // Check permissions - 延迟执行以避免启动时崩溃
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            print("🔍 延迟检查权限...")
            self?.checkPermissions()
        }
        
        print("🎉 应用启动完成！")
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
        print("🔍 开始检查权限...")
        
        // Check microphone permission
        print("🔍 检查麦克风权限...")
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            print("✅ Microphone access authorized")
        case .notDetermined:
            print("⚠️ Microphone permission not determined, requesting...")
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                print(granted ? "✅ Microphone access granted" : "❌ Microphone access denied")
            }
        case .denied, .restricted:
            print("❌ Microphone access denied or restricted")
            showPermissionAlert(title: "Microphone Access Required",
                              message: "Please enable microphone access in System Settings > Privacy & Security > Microphone.")
        @unknown default:
            print("⚠️ Unknown microphone permission status")
            break
        }

        // Check speech recognition permission
        print("🔍 检查语音识别权限...")
        let speechStatus = SFSpeechRecognizer.authorizationStatus()
        print("🔍 语音识别状态: \(speechStatus.rawValue)")
        
        switch speechStatus {
        case .authorized:
            print("✅ Speech recognition authorized")
        case .notDetermined:
            print("⚠️ Speech recognition not determined, requesting...")
            SFSpeechRecognizer.requestAuthorization { status in
                print("🔍 语音识别授权回调: \(status.rawValue)")
                print(status == .authorized ? "✅ Speech recognition authorized" : "❌ Speech recognition denied")
            }
        case .denied, .restricted:
            print("❌ Speech recognition denied or restricted")
            showPermissionAlert(title: "Speech Recognition Required",
                              message: "Please enable speech recognition in System Settings > Privacy & Security > Speech & Dictation.")
        @unknown default:
            print("⚠️ Unknown speech recognition status")
            break
        }
        
        print("🔍 权限检查完成")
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

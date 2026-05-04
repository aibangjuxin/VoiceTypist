import AppKit
import Carbon
import UserNotifications

/// Hotkey configuration
struct HotkeyConfig: Codable, Equatable {
    var keyCode: UInt16
    var modifiers: UInt32
    var displayName: String
    
    static let defaultConfig = HotkeyConfig(
        keyCode: UInt16(kVK_RightCommand),
        modifiers: 0, // No modifiers for single key press
        displayName: "Right ⌘"
    )
    
    static let userDefaultsKey = "VoiceTypistHotkeyConfig"
}

/// Manages global hotkey registration with long-press detection
@MainActor
class HotkeyManager {
    
    private nonisolated(unsafe) var speechManager: SpeechRecognitionManager?
    private var eventMonitor: Any?
    private var keyPressTimer: Timer?
    private var isKeyCurrentlyPressed = false
    private var hasStartedListening = false
    
    private(set) var currentConfig: HotkeyConfig
    var onConfigChanged: ((HotkeyConfig) -> Void)?
    
    nonisolated init() {
        // Load saved config or use default
        if let data = UserDefaults.standard.data(forKey: HotkeyConfig.userDefaultsKey),
           let config = try? JSONDecoder().decode(HotkeyConfig.self, from: data) {
            self.currentConfig = config
        } else {
            self.currentConfig = HotkeyConfig.defaultConfig
        }
    }
    
    convenience init(speechManager: SpeechRecognitionManager) {
        self.init()
        self.speechManager = speechManager
        setupHotKey()
        setupNotifications()
    }
    
    private func setupHotKey() {
        // Remove existing monitor
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
        
        // Monitor for key down and key up events globally
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp]) { [weak self] event in
            Task { @MainActor in
                self?.handleKeyEvent(event)
            }
        }
        
        // Also monitor local events (when app is focused)
        NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp]) { [weak self] event in
            Task { @MainActor in
                self?.handleKeyEvent(event)
            }
            return event
        }
        
        print("✅ Global hotkey registered: \(currentConfig.displayName)")
    }
    
    private func setupNotifications() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
                    if let error = error {
                        print("❌ Notification permission error: \(error)")
                    } else {
                        print(granted ? "✅ Notifications enabled" : "⚠️ Notifications not enabled")
                    }
                }
            } else if settings.authorizationStatus == .authorized {
                print("✅ Notifications already authorized")
            } else {
                print("⚠️ Notifications not authorized, status: \(settings.authorizationStatus.rawValue)")
            }
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        // For modifier keys, we need to check the actual key code from the event
        // because NSEvent.ModifierFlags doesn't distinguish between left and right
        
        let isTargetKey: Bool
        
        if event.type == .flagsChanged {
            // For modifier keys, check if the device-independent flags changed
            // and if any command/option key is involved
            // We can't reliably detect which specific modifier key from flagsChanged events
            // So we'll accept any command/option key press if that's what we're configured for
            if currentConfig.keyCode == UInt16(kVK_RightCommand) || currentConfig.keyCode == UInt16(kVK_Command) {
                isTargetKey = event.modifierFlags.contains(.command)
            } else if currentConfig.keyCode == UInt16(kVK_RightOption) || currentConfig.keyCode == UInt16(kVK_Option) {
                isTargetKey = event.modifierFlags.contains(.option)
            } else {
                isTargetKey = false
            }
        } else {
            // For regular keys
            isTargetKey = (event.keyCode == currentConfig.keyCode &&
                          UInt32(event.modifierFlags.rawValue) & currentConfig.modifiers == currentConfig.modifiers)
        }
        
        if !isTargetKey {
            return
        }
        
        // Determine if key is pressed or released
        let isPressed: Bool
        if event.type == .flagsChanged {
            isPressed = event.modifierFlags.contains(modifierFlagForKeyCode(currentConfig.keyCode))
        } else {
            isPressed = (event.type == .keyDown)
        }
        
        if isPressed && !isKeyCurrentlyPressed {
            // Key just pressed
            print("🔵 检测到按键按下")
            handleKeyDown()
        } else if !isPressed && isKeyCurrentlyPressed {
            // Key just released
            print("🔴 检测到按键释放")
            handleKeyUp()
        }
    }
    
    private func checkModifierKey(_ event: NSEvent) -> Bool {
        // Check for right Command key specifically
        if currentConfig.keyCode == UInt16(kVK_RightCommand) {
            return event.modifierFlags.contains(.command)
        }
        
        // Check for other modifier keys
        let flag = modifierFlagForKeyCode(currentConfig.keyCode)
        return event.modifierFlags.contains(flag)
    }
    
    private func modifierFlagForKeyCode(_ keyCode: UInt16) -> NSEvent.ModifierFlags {
        switch Int(keyCode) {
        case kVK_RightCommand, kVK_Command:
            return .command
        case kVK_RightOption, kVK_Option:
            return .option
        case kVK_RightControl, kVK_Control:
            return .control
        case kVK_RightShift, kVK_Shift:
            return .shift
        default:
            return []
        }
    }
    
    private func handleKeyDown() {
        print("⬇️ handleKeyDown 被调用")
        isKeyCurrentlyPressed = true
        hasStartedListening = false
        
        // Start timer for long press (300ms threshold)
        keyPressTimer?.invalidate()
        keyPressTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.handleLongPress()
            }
        }
        print("⏱️ 长按计时器已启动 (300ms)")
    }
    
    private func handleKeyUp() {
        print("⬆️ handleKeyUp 被调用")
        isKeyCurrentlyPressed = false
        keyPressTimer?.invalidate()
        keyPressTimer = nil
        
        // Stop listening when key is released
        if hasStartedListening {
            Task { @MainActor in
                print("🛑 停止录音")
                self.speechManager?.stopListening()
                self.showNotification(title: "VoiceTypist", body: "Stopped listening")
            }
            hasStartedListening = false
        }
    }
    
    private func handleLongPress() {
        print("🎯 handleLongPress 被调用")
        guard isKeyCurrentlyPressed, !hasStartedListening else {
            print("⚠️ 条件不满足: isKeyCurrentlyPressed=\(isKeyCurrentlyPressed), hasStartedListening=\(hasStartedListening)")
            return
        }
        
        hasStartedListening = true
        print("🎤 开始录音...")

        Task { @MainActor [speechManager] in
            await speechManager?.startListening()
            self.showNotification(title: "VoiceTypist", body: "Listening... speak now")
        }
    }
    
    func updateHotkey(_ config: HotkeyConfig) {
        currentConfig = config
        
        // Save to UserDefaults
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: HotkeyConfig.userDefaultsKey)
        }
        
        // Re-setup hotkey
        setupHotKey()
        
        // Notify delegate
        onConfigChanged?(config)
        
        print("✅ Hotkey updated to: \(config.displayName)")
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
    
    func cleanup() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        keyPressTimer?.invalidate()
        keyPressTimer = nil
    }
}

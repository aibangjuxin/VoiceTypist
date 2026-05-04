import AppKit
import Carbon

/// Inserts text at the current cursor position using CGEvent keyboard events
@MainActor
class TextInserter {

    /// Insert text at the current cursor position
    func insertText(_ text: String) {
        // Copy text to clipboard first as a backup
        let pasteboard = NSPasteboard.general
        let oldContents = pasteboard.string(forType: .string)
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Method 1: Simulate Cmd+V paste (most reliable)
        simulatePaste()

        // Restore old clipboard contents after a delay
        if let oldContents = oldContents {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                pasteboard.clearContents()
                pasteboard.setString(oldContents, forType: .string)
            }
        }
    }

    /// Simulate Cmd+V paste using CGEvent
    private func simulatePaste() {
        let source = CGEventSource(stateID: .combinedSessionState)

        // Key code for 'V' is 9
        let vKeyCode: CGKeyCode = 9

        // Create key down event with Command modifier
        if let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true) {
            keyDown.flags = .maskCommand
            keyDown.post(tap: .cghidEventTap)
        }

        // Create key up event
        if let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false) {
            keyUp.flags = .maskCommand
            keyUp.post(tap: .cghidEventTap)
        }

        print("⌨️  Simulated Cmd+V paste")
    }

    /// Alternative method: Type text character by character using CGEvent
    func typeText(_ text: String) {
        for character in text {
            guard let keyCode = keyCodeForCharacter(character) else {
                // For complex characters, use clipboard method
                insertText(String(character))
                continue
            }

            let source = CGEventSource(stateID: .combinedSessionState)

            if let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true) {
                keyDown.post(tap: .cghidEventTap)
            }

            if let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) {
                keyUp.post(tap: .cghidEventTap)
            }

            // Small delay between characters
            usleep(10000) // 10ms
        }
    }

    /// Get CGKeyCode for a character (only handles basic ASCII)
    private func keyCodeForCharacter(_ char: Character) -> CGKeyCode? {
        let str = String(char).uppercased()
        let keyCodes: [String: CGKeyCode] = [
            "A": 0, "B": 11, "C": 8, "D": 2, "E": 14, "F": 3, "G": 5, "H": 4,
            "I": 34, "J": 38, "K": 40, "L": 37, "M": 46, "N": 45, "O": 31,
            "P": 35, "Q": 12, "R": 15, "S": 1, "T": 17, "U": 32, "V": 9,
            "W": 13, "X": 7, "Y": 16, "Z": 6,
            " ": 49, ".": 47, ",": 43, "/": 44, ";": 41, "'": 39,
            "[": 33, "]": 30, "\\": 42, "-": 27, "=": 24, "`": 50,
            "0": 29, "1": 18, "2": 19, "3": 20, "4": 21, "5": 23,
            "6": 22, "7": 26, "8": 28, "9": 25
        ]
        return keyCodes[str]
    }
}

# VoiceTypist

A macOS menu bar app for voice-to-text transcription using **Right ⌘ (Command)** long-press global hotkey.

## Features

- **Long-Press Hotkey**: Long-press `Right ⌘` (Right Command key) to activate voice recording
- **Customizable Hotkey**: Change hotkey to Left/Right Command or Option keys via menu
- **Menu Bar App**: Runs silently in the menu bar with visual feedback (no Dock icon)
- **On-Device Speech Recognition**: Uses macOS's built-in SFSpeechRecognizer
- **Auto Text Insertion**: Transcribed text is automatically pasted at your cursor position
- **Visual Feedback**: Status bar icon changes when listening

## Requirements

- macOS 26.0 (Tahoe) or later
- Xcode 26.0 or later (for building from source)

## First Run Setup

When you first launch VoiceTypist, you'll be prompted to grant permissions:

1. **Microphone Access**: Required for voice input
2. **Speech Recognition**: Required for transcription
3. **Accessibility Access**: Required for global hotkey monitoring (you may need to enable this in System Settings)

If permissions are denied, go to **System Settings > Privacy & Security > Microphone/Speech & Dictation/Accessibility** and enable VoiceTypist.

## Building from Source

```bash
cd ~/git/knowledge/macos/VoiceTypist
swift build -c release
```

The built app will be at `.build/release/VoiceTypist`.

## Creating the App Bundle

```bash
# Build the project
cd ~/git/knowledge/macos/VoiceTypist
swift build

# Create the .app bundle
mkdir -p VoiceTypist.app/Contents/{MacOS,Resources}
cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/
cp Resources/Info.plist VoiceTypist.app/Contents/
echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo
chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist

# Launch the app
open VoiceTypist.app
```

## Usage

1. Launch VoiceTypist (it will appear in your menu bar as a waveform icon)
2. **Long-press** `Right ⌘` to start recording (hold for 0.3 seconds)
3. Speak your text while holding the key
4. **Release** the key to stop recording
5. The transcribed text will be inserted at your cursor position

### Changing the Hotkey

1. Click the VoiceTypist icon in the menu bar
2. Select "Change Hotkey..."
3. Choose from:
   - Right ⌘ (Default)
   - Left ⌘
   - Right ⌥ (Option)
   - Left ⌥ (Option)

Your preference is saved automatically.

## Architecture

- **AppDelegate**: Menu bar setup, permission handling, and hotkey configuration UI
- **SpeechRecognitionManager**: SFSpeechRecognizer integration for voice-to-text
- **HotkeyManager**: Native NSEvent-based global hotkey monitoring with long-press detection
- **TextInserter**: Clipboard-based text insertion at cursor position

## Technical Notes

- Uses native NSEvent monitoring for global hotkey detection (no external dependencies)
- Long-press threshold: 300ms
- Supports distinguishing between left and right modifier keys
- Uses SFSpeechRecognizer with on-device recognition (when available)
- Audio capture via AVAudioEngine
- Text insertion via Cmd+V paste (with clipboard preservation)
- Notifications via UserNotifications framework
- Hotkey configuration persisted in UserDefaults

## Note on macOS 26 SpeechAnalyzer API

While macOS 26 Tahoe introduces the new `SpeechAnalyzer` and `SpeechTranscriber` APIs, the implementation currently uses the established `SFSpeechRecognizer` API for maximum compatibility. The `SpeechAnalyzer` API requires specific AsyncSequence integration that has compatibility considerations.


killall VoiceTypist 2>/dev/null; rm -rf VoiceTypist.app && mkdir -p VoiceTypist.app/Contents/{MacOS,Resources} && cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/ && cp Resources/Info.plist VoiceTypist.app/Contents/ && echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo && chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist && echo "✅ 应用包已更新 - 请测试"


AVAudioSession 在 macOS 上不可用！这是 iOS 的 API。在 macOS 上我们不需要配置音频会话。让我移除这部分代码，并检查是否有其他问题
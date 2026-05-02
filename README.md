# VoiceTypist

A macOS menu bar app for voice-to-text transcription using **⌥ + Z** global hotkey.

## Features

- **Global Hotkey**: Press `⌥ + Z` (Option + Z) to toggle voice recording
- **Menu Bar App**: Runs silently in the menu bar (no Dock icon)
- **On-Device Speech Recognition**: Uses macOS's built-in SFSpeechRecognizer
- **Auto Text Insertion**: Transcribed text is automatically pasted at your cursor position

## Requirements

- macOS 26.0 (Tahoe) or later
- Xcode 26.0 or later (for building from source)

## First Run Setup

When you first launch VoiceTypist, you'll be prompted to grant permissions:

1. **Microphone Access**: Required for voice input
2. **Speech Recognition**: Required for transcription

If permissions are denied, go to **System Settings > Privacy & Security > Microphone/Speech & Dictation** and enable VoiceTypist.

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
```

## Usage

1. Launch VoiceTypist (it will appear in your menu bar as a waveform icon)
2. Press `⌥ + Z` to start recording
3. Speak your text
4. Press `⌥ + Z` again to stop (or wait for silence to auto-stop)
5. The transcribed text will be inserted at your cursor position

## Architecture

- **AppDelegate**: Menu bar setup and permission handling
- **SpeechRecognitionManager**: SFSpeechRecognizer integration for voice-to-text
- **HotkeyManager**: Global hotkey registration using HotKey library
- **TextInserter**: Clipboard-based text insertion at cursor position

## Technical Notes

- Uses SFSpeechRecognizer with on-device recognition (when available)
- Audio capture via AVAudioEngine
- Text insertion via Cmd+V paste (with clipboard preservation)
- Notifications via UserNotifications framework

## Note on macOS 26 SpeechAnalyzer API

While macOS 26 Tahoe introduces the new `SpeechAnalyzer` and `SpeechTranscriber` APIs, the implementation currently uses the established `SFSpeechRecognizer` API for maximum compatibility. The `SpeechAnalyzer` API requires specific AsyncSequence integration that has compatibility considerations.

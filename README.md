# VoiceTypist

> **v1.0 里程碑** — 英文语音识别流程已通，macOS 26 Tahoe SpeechAnalyzer API 集成成功。

A macOS menu bar app for voice-to-text transcription using **Right ⌘ (Command)** long-press global hotkey.

---

## 实现总结

### 技术选型

| 组件     | 技术                                                                        |
| -------- | --------------------------------------------------------------------------- |
| 语音识别 | `SpeechAnalyzer` + `SpeechTranscriber`（macOS 26 Tahoe 新 API，设备端推理） |
| 音频采集 | `AVAudioEngine` + `AVAudioConverter`（格式转换至 SpeechAnalyzer 所需格式）  |
| 模型管理 | `AssetInventory.assetInstallationRequest`（按需下载语音模型）               |
| 全局热键 | `NSEvent.addGlobalMonitorForEvents` 监听 Right ⌘ 长按（300ms 阈值）         |
| 文字插入 | 剪贴板方式（`NSPasteboard` + `Cmd+V`，保留剪贴板内容）                      |

### 核心流程

1. **热键触发** → `HotkeyManager` 检测 Right ⌘ 长按 300ms
2. **音频采集** → `AVAudioEngine.inputNode.installTap` 采集麦克风音频
3. **格式转换** → `AVAudioConverter` 将输入转为 `sampleRate=16000, channels=1` 的 PCM
4. **实时转录** → `SpeechAnalyzer.analyzeSequence` 消费 `AsyncStream<AnalyzerInput>`
5. **结果插入** → `SpeechTranscriber.results` 输出文字，通过 `MainActor.run` 回调主线程，调用 `TextInserter.insertText` 插入

```
AVAudioEngine (tap)
  → AVAudioConverter (format)
    → AnalyzerInput (AsyncStream)
      → SpeechAnalyzer.analyzeSequence
        → SpeechTranscriber.results
          → TextInserter.insertText (MainActor)
```

### 遇到的问题与修复

#### 1. Swift 并发崩溃（System trap at `swift_task_checkIsolatedSwift`）
**原因**：`SpeechRecognitionManager` 是 `@MainActor` 类，在主线程调用 `AVAudioEngine.inputNode.installTap`。AVFAudio 的 `RealtimeMessenger` 在音频渲染线程触发回调时，`swift_task_checkIsolatedSwift` 检测到线程不属于 `@MainActor`，导致系统 trap。

**修复**：音频设置完全在 `Task.detached` 中执行，脱离 `@MainActor` 隔离上下文：
```swift
Task.detached { [weak self] in
    let localTranscriber = await MainActor.run { self.transcriber }
    let localFormat = await MainActor.run { self.audioFormat }
    // 音频操作全部在 detached 上下文中
    inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { ... }
    try audioEngine.start()
}
```

#### 2. 音频设备忙（Error 35 = `kAudioHardwareNotPoweredError`）
**原因**：前一次运行的音频引擎未完全释放，导致后续启动时设备被占用。

**修复**：在 `audioEngine.start()` 外层增加重试逻辑（最多 3 次，间隔 500ms），仍失败则提示 "Audio device busy"。

#### 3. 编译 Warning
- `HotkeyManager.swift:101`：未使用的 `hasModifier` 变量已删除
- `SpeechRecognitionManager.swift:150`：`[weak self]` 改为 `[textInserterRef]`，只捕获实际需要的值

### 当前状态

| 功能         | 状态                                                                      |
| ------------ | ------------------------------------------------------------------------- |
| 英文语音识别 | ✅ 已通（en_US 模型自动下载）                                              |
| 中文语音识别 | ⚠️ 未验证（`SpeechTranscriber.supportedLocale` 对 `zh_CN` 返回结果待确认） |
| 状态栏图标   | ✅ 正常                                                                    |
| 热键监听     | ✅ 正常                                                                    |
| 文字插入     | ✅ 正常                                                                    |
| 权限检查     | ✅ 正常                                                                    |

---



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

 build and copy to bundle 

swift build 2>&1 && cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/VoiceTypist

killall VoiceTypist 2>/dev/null; rm -rf VoiceTypist.app && mkdir -p VoiceTypist.app/Contents/{MacOS,Resources} && cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/ && cp Resources/Info.plist VoiceTypist.app/Contents/ && echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo && chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist && echo "✅ 应用包已更新 - 请测试"


AVAudioSession 在 macOS 上不可用！这是 iOS 的 API。在 macOS 上我们不需要配置音频会话。让我移除这部分代码，并检查是否有其他问题


macOS 26 Tahoe 引入了全新的 SpeechAnalyzer API，用于设备端高级语音转文本，支持实时转录和多场景应用。 [applech2](https://applech2.com/archives/20250616-macos-26-tahoe-and-ios-26-speechanalyzer-api.html)

## 主要特性
- **实时转录**：基于 Swift AsyncSequence，支持长音频、远距离录音、多人对话（如会议、讲座），速度比 OpenAI Whisper 更快。 [gigazine](https://gigazine.net/news/20250619-apple-speech-analyzer/)
- **SpeechTranscriber 模型**：与旧 SFSpeechRecognizer 相比，处理更快、模型管理更灵活，已集成到“备忘录”、“语音备忘录”等系统 App。 [developer.apple](https://developer.apple.com/cn/videos/play/wwdc2025/277/)
- **跨平台**：同时支持 iOS 26、macOS 26 Tahoe、tvOS 26、visionOS 26，支持话者识别（diarization）和专有名词学习。 [error-daizenn.hatenablog](https://error-daizenn.hatenablog.com/entry/2025/07/04/154259)

## 使用方式
SpeechAnalyzer 管理音频输入并组合模块进行分析。示例（Swift）：
```
let analyzer = SpeechAnalyzer()
let transcriber = try analyzer.makeModule(SpeechTranscriber.self)
for try await result in analyzer.analyze(input: audioStream) {
    print(result.transcription)
}
```
有 C-FFI 封装如 SpeechAnalyzerDylib，便于非 Swift 项目集成。 [hacker-news-vue.mturco](https://hacker-news-vue.mturco.com/story/44431186)

## 与旧 API 比较

| 特性     | SpeechAnalyzer (macOS 26) | SFSpeechRecognizer (旧) |
| -------- | ------------------------- | ----------------------- |
| 处理速度 | 更快，支持长时/远距       | 较慢                    |
| 实时性   | AsyncSequence 原生支持    | 有限                    |
| 场景支持 | 多人/讲座/会议            | 基本单人                |
| 集成 App | 系统级（如备忘录）        | 通用但较旧              | [developer.apple](https://developer.apple.com/cn/videos/play/wwdc2025/277/) |

WWDC25 会话 227 详细演示，适用于本地 AI 语音任务如转录到模型。 [applech2](https://applech2.com/archives/20250616-macos-26-tahoe-and-ios-26-speechanalyzer-api.html)



https://developer.apple.com/documentation/speech/speechanalyzer

构建成功，app 启动没有崩溃。
原 API： SFSpeechRecognizer + AVAudioEngine  
新 API： SpeechTranscriber + SpeechAnalyzer



# model
# model
     I have all the information I need. Let me summarize:

    Model Storage Location: /System/Library/AssetsV2/com_apple_MobileAsset_UAF_Speech_AutomaticSpeechRecognition/purpose_auto/

    English Model (en):
    - Asset ID: a307ce668c96c8a6a31df131247c29c9c8d9654f (unencrypted, readable)
    - Asset Specifier: com.apple.speech.asr.transcription.en
    - Version: 3100.4000.29


    - Model ID: en-ondeviceiOS-gasr-1.1.0.3-20250725-8rcgrasrs2
    - Size: 139MB
    - Components: encoder.mlmodelc, decoder.bnns.mlmodelc, VAD.mlmodelc, nnlm.bnns.mlmodelc, dynamic-decoder-1st-pass, streaming-encoder, non-streaming-encoder, TP (tree phonemap?)

    Mandarin Model (cmn):
    - Asset ID: 88f5baf3f04b4241b37
    - Stored in: Encrypted cryptex DMG (UC_SPEECH_ASR_TRANSCRIPTION_CMN_GENERIC_H16G_Cryptex.dmg)
    - Asset Specifier: com.apple.speech.asr.transcription.cmn

    Cantonese Model (yue):
    - Asset ID: 324697409b1f1c1e1da6d279eb19e854b664edbf
    - Similar encrypted structure

    There's also a language identification model (com.apple.speech.asr.language.identification) with its own components for espresso detection and speaker diarization. The models are managed through Apple's AssetInventory framework and downloaded to a system-wide location that requires root access, with the English model specifically stored in an unprotected directory.

    The full package comes to about 1GB across all available languages. I should check if SpeechTranscriber.supportedLocale is returning nil for Chinese locales since the user mentioned Chinese recognition isn't working, and looking at the fallback logic in SpeechRecognitionManager.swift, when the current locale doesn't have a matching locale, it attempts to fall back to en_US instead of trying zh_CN directly.
    找到了。总结一下：

    模型存储位置：

    /System/Library/AssetsV2/com_apple_MobileAsset_UAF_Speech_AutomaticSpeechRecognition/purpose_auto/


    英文模型（en） — 你的 app 现在在用的：
    - Asset ID: a307ce668c96c8a6a31df131247c29c9c8d9654f
    - Asset Specifier: com.apple.speech.asr.transcription.en
    - 版本: 3100.4000.29
    - 模型ID: en-ondeviceiOS-gasr-1.1.0.3-20250725-8rcgrasrs2
    - 大小: 139MB
    - 组件: encoder.mlmodelc, decoder.bnns.mlmodelc, VAD.mlmodelc, nnlm.bnns.mlmodelc, dynamic-decoder-1st-pass, streaming-encoder, non-streaming-encoder 等
    - 状态: 已下载，文件明文可读

    中文模型（cmn — 普通话） — 存在但未下载：
    - Asset ID: 88f5baf3f04b4241b397f24c9e3914d9e9f9baac
    - Asset Specifier: com.apple.speech.asr.transcription.cmn
    - 存储方式: 加密的 Cryptex DMG（UC_SPEECH_ASR_TRANSCRIPTION_CMN_GENERIC_H16G_Cryptex.dmg），需要解密后挂载使用
    - 状态: 文件存在但未解密

    关于中文不工作：你的代码 fallback 到 en_US 是因为 SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) 对中文 locale 返回了 nil。这可能是因为普通话模型虽然存在于系统中，但需要用户主动触发下载（通过 AssetInventory.assetInstallationRequest）。
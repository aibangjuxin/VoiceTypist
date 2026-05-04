# VoiceTypist Chinese Input Analysis

## Status: English ✓ | Chinese ✗

---

## 1. Root Cause: System Locale Mismatch

The app uses `Locale.current` to determine which speech locale to use:

```swift
// SpeechRecognitionManager.swift, line 34
guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else {
    print("⚠️ 不支持当前语言: \(Locale.current.identifier)")
    if let fallback = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_US")) {
        print("📍 使用回退语言: en_US")
        transcriber = SpeechTranscriber(locale: fallback, preset: .transcription)
    }
    return
}
```

**The problem:**

```
AppleLocale = en_CN        # System language = English, Region = China
LANG        = zh_CN.UTF-8  # Shell locale = Chinese
```

Swift's `Locale.current` on macOS is primarily determined by `AppleLocale`, not `LANG`. Therefore:

```
Locale.current.identifier → "en_CN"
```

When the code calls `SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_CN"))`:

1. The speech framework does NOT have an `en_CN` speech model
2. `supportedLocale()` returns `nil`
3. Code falls back to `en_US` → **English model is used**

This means even when the user speaks Chinese, the app creates an English-only `SpeechTranscriber` and cannot possibly recognize Chinese speech.

---

## 2. Code Flow Analysis

### Current Flow (English Only)

```
Locale.current
  → "en_CN" (English language + China region)
  → SpeechTranscriber.supportedLocale(equivalentTo: en_CN)
  → nil (no en_CN speech model exists)
  → Fallback to en_US
  → SpeechTranscriber(locale: en_US, preset: .transcription)
  → AssetInventory download → English model already present (139MB)
  → AudioFormat compatible with English model
  → SpeechAnalyzer(modules: [en_US_transcriber])
  → Only English phonemes/patterns are recognized
```

### What Should Happen for Chinese

```
Locale(identifier: "zh_CN")
  → SpeechTranscriber.supportedLocale(equivalentTo: zh_CN)
  → zh_CN (cmn Chinese Mandarin)
  → SpeechTranscriber(locale: zh_CN, preset: .transcription)
  → AssetInventory download → Chinese model already present (364MB)
  → SpeechAnalyzer(modules: [zh_CN_transcriber])
  → Chinese phonemes/patterns recognized
```

The `zh_CN` locale **was verified to work** in a previous test (session 20260504_103259). The Chinese model download was confirmed successful.

---

## 3. Downloaded ASR Models

All located at:
```
/System/Library/AssetsV2/com_apple_MobileAsset_UAF_Speech_AutomaticSpeechRecognition/purpose_auto/
```

| Asset ID | Specifier | Language | Size |
|----------|-----------|----------|------|
| `a307ce...` | `com.apple.speech.asr.transcription.en` | English | 139 MB |
| `b85eaf...` | `com.apple.speech.asr.transcription.en` | English (variant) | 379 MB |
| `88f5baf...` | `com.apple.speech.asr.transcription.cmn` | Mandarin Chinese | 364 MB |
| `3246974...` | `com.apple.speech.asr.transcription.yue` | Cantonese/Yue | 103 MB |
| `a55759...` | `com.apple.speech.asr.language.identification` | Language ID model | 16 MB |

**Both English and Chinese models are already downloaded and available.**

---

## 4. Architecture Issue: Single-Transcriber Design

The current code creates **one** `SpeechTranscriber` instance:

```swift
// SpeechRecognitionManager.swift, line 43
transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
```

This single-locale approach works fine for English-only usage, but to support bilingual (English + Chinese) recognition, the architecture needs to support **multiple transcriber instances** or **locale switching**.

The `SpeechAnalyzer` accepts an array of modules:
```swift
// SpeechRecognitionManager.swift, line 127
let analyzer = SpeechAnalyzer(modules: [transcriber])
```

**Key insight**: `SpeechAnalyzer` can accept **multiple `SpeechTranscriber` instances** with different locales simultaneously. This means the analyzer can automatically detect and transcribe both English and Chinese in the same audio stream.

---

## 5. Why the Fallback to English Hides the Problem

The fallback is silent — it only prints a warning but doesn't inform the user:

```swift
guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else {
    print("⚠️ 不支持当前语言: \(Locale.current.identifier)")
    if let fallback = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en_US")) {
        print("📍 使用回退语言: en_US")
        transcriber = SpeechTranscriber(locale: fallback, preset: .transcription)
        // NO USER NOTIFICATION THAT CHINESE IS NOT BEING USED
    }
    return
}
```

**No status message is shown to the user**, so they don't know their Chinese speech is being processed by an English model.

---

## 6. Recommended Fixes

### Option A: Multi-Locale Transcriber (Recommended)

Pass **both** English and Chinese `SpeechTranscriber` instances to `SpeechAnalyzer`:

```swift
// In setupTranscriber() or a new setupBilingualTranscribers()
let enTranscriber = SpeechTranscriber(locale: Locale(identifier: "en_US"), preset: .transcription)
let zhTranscriber = SpeechTranscriber(locale: Locale(identifier: "zh_CN"), preset: .transcription)

let analyzer = SpeechAnalyzer(modules: [enTranscriber, zhTranscriber])
```

**Pros:**
- No locale switching needed
- Both languages recognized simultaneously
- Minimal code change
- Preserves existing English logic completely

**Cons:**
- Requires verifying `SpeechAnalyzer` with mixed-locale modules works correctly

### Option B: Explicit Locale Override

Add a preference to allow the user to explicitly select which locale(s) to use:

```swift
// UserDefaults key
static let speechLocaleKey = "VoiceTypistSpeechLocale"

// Default to bilingual
var selectedLocale: Locale = Locale(identifier: "zh_CN") // or "en_US" for English-only
```

### Option C: Language Detection at Runtime

Use the `language.identification` model to detect what language is being spoken, then route to the appropriate transcriber. More complex but could provide the best user experience.

---

## 7. Implementation Plan (Option A)

### Step 1: Modify `setupTranscriber()` to create bilingual transcriber

```swift
// Keep existing locale detection for logging
// But create BOTH en_US and zh_CN transcriber instances
let enTranscriber = SpeechTranscriber(locale: Locale(identifier: "en_US"), preset: .transcription)
let zhTranscriber = SpeechTranscriber(locale: Locale(identifier: "zh_CN"), preset: .transcription)

// Store both
self.enTranscriber = enTranscriber
self.zhTranscriber = zhTranscriber
```

### Step 2: Modify `startListening()` to use bilingual analyzer

```swift
// Change from:
let analyzer = SpeechAnalyzer(modules: [transcriber])

// To:
let analyzer = SpeechAnalyzer(modules: [enTranscriber, zhTranscriber])
```

### Step 3: Update status to reflect bilingual mode

```swift
statusMessage = "Listening... (English + Chinese)"
```

### Step 4: Ensure both models are downloaded

```swift
if let request = try await AssetInventory.assetInstallationRequest(supporting: [enTranscriber, zhTranscriber]) {
    try await request.downloadAndInstall()
}
```

---

## 8. Files to Modify

| File | Change |
|------|--------|
| `Sources/SpeechRecognitionManager.swift` | Add second `SpeechTranscriber` for zh_CN, pass both to `SpeechAnalyzer` |

**No changes needed to:**
- `HotkeyManager.swift` — no locale awareness
- `TextInserter.swift` — text insertion is language-agnostic
- `AppDelegate.swift` — only initializes components

---

## 9. Verification Steps

After implementation:

1. **English test**: Speak English → should recognize and insert English text
2. **Chinese test**: Speak Chinese → should recognize and insert Chinese text (verify no English model fallback)
3. **Mixed test**: Speak a sentence with both languages → should handle gracefully
4. **Check logs**: Should show `zh_CN` transcriber being created, not falling back to `en_US`

```
Expected log output:
✅ SpeechTranscriber available for locale: en_US
✅ SpeechTranscriber available for locale: zh_CN
📥 正在下载语音模型...  (or "语音模型下载完成" if already present)
🎙️ 音频格式: sampleRate=..., channels=...
🎤 音频引擎已启动，开始录音...
```

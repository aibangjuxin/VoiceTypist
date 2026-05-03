# VoiceTypist 更新说明

## 主要改进

### 1. 长按触发机制 ✨
- **之前**: 按一次切换开始/停止录音（⌥ + Z）
- **现在**: 长按键位触发录音，释放键位停止录音
- **长按阈值**: 300毫秒
- **优势**: 更自然的交互方式，类似对讲机的使用体验

### 2. 右侧Command键作为默认热键 ⌨️
- **默认热键**: 右侧 ⌘ (Command) 键
- **支持区分**: 可以区分左右两侧的修饰键
- **可用选项**:
  - Right ⌘ (默认)
  - Left ⌘
  - Right ⌥ (Option)
  - Left ⌥ (Option)

### 3. 热键配置功能 ⚙️
- 点击菜单栏图标 → "Change Hotkey..."
- 从预设选项中选择你喜欢的热键
- 配置自动保存到 UserDefaults
- 重启应用后配置保持不变

### 4. 状态栏视觉反馈 👁️
- **空闲状态**: 空心波形图标 (waveform.circle)
- **录音状态**: 实心波形图标 (waveform.circle.fill)
- 实时反映应用状态

### 5. 移除外部依赖 🎯
- **之前**: 依赖 HotKey 第三方库
- **现在**: 使用原生 NSEvent API
- **优势**: 
  - 更好的控制和灵活性
  - 支持长按检测
  - 可以区分左右修饰键
  - 减少依赖，提高稳定性

## 技术实现细节

### 热键检测机制
```swift
// 使用 NSEvent 全局监听
NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp])

// 支持的事件类型:
- .flagsChanged: 修饰键状态变化（Command, Option等）
- .keyDown: 按键按下
- .keyUp: 按键释放
```

### 长按检测
```swift
// 按键按下时启动定时器
Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
    // 300ms后触发长按事件
    self.handleLongPress()
}

// 按键释放时取消定时器并停止录音
```

### 配置持久化
```swift
struct HotkeyConfig: Codable {
    var keyCode: UInt16      // 键码
    var modifiers: UInt32    // 修饰键
    var displayName: String  // 显示名称
}

// 保存到 UserDefaults
UserDefaults.standard.set(encodedData, forKey: "VoiceTypistHotkeyConfig")
```

## 使用说明

### 基本使用
1. 启动应用（会出现在菜单栏）
2. 长按右侧 ⌘ 键（按住0.3秒以上）
3. 开始说话
4. 释放键位停止录音
5. 文本自动插入到光标位置

### 更改热键
1. 点击菜单栏的波形图标
2. 选择 "Change Hotkey..."
3. 从对话框中选择新的热键
4. 配置立即生效

### 权限要求
应用需要以下权限：
- **麦克风访问**: 用于录音
- **语音识别**: 用于转录
- **辅助功能**: 用于全局热键监听和文本插入

首次运行时会自动请求这些权限。

## 已知问题和注意事项

### 辅助功能权限
- macOS 可能需要手动授予辅助功能权限
- 路径: 系统设置 > 隐私与安全性 > 辅助功能
- 将 VoiceTypist 添加到允许列表

### 热键冲突
- 如果其他应用也使用相同的热键，可能会冲突
- 建议选择不常用的热键组合
- 可以通过菜单随时更改

### 语音识别
- 使用 macOS 内置的 SFSpeechRecognizer
- 支持设备端识别（macOS 26+）
- 识别质量取决于系统语言设置和麦克风质量

## 构建说明

### 从源码构建
```bash
# 清理旧的构建
rm -rf .build

# 构建应用
swift build -c release

# 创建应用包
mkdir -p VoiceTypist.app/Contents/{MacOS,Resources}
cp .build/release/VoiceTypist VoiceTypist.app/Contents/MacOS/
cp Resources/Info.plist VoiceTypist.app/Contents/
echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo
chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist
```

### 运行应用
```bash
open VoiceTypist.app
```

## 架构改进

### 之前的架构
```
AppDelegate
    ├── HotkeyManager (使用 HotKey 库)
    │   └── 切换模式（按一次开始，再按一次停止）
    ├── SpeechRecognitionManager
    └── TextInserter
```

### 现在的架构
```
AppDelegate
    ├── HotkeyManager (原生 NSEvent)
    │   ├── 长按检测（Timer）
    │   ├── 左右键区分
    │   └── 配置持久化
    ├── SpeechRecognitionManager
    │   └── 状态通知（NotificationCenter）
    └── TextInserter
```

## 未来改进方向

### 可能的增强功能
1. **自定义长按阈值**: 允许用户调整触发时间
2. **音频反馈**: 开始/停止录音时播放提示音
3. **历史记录**: 保存最近的转录结果
4. **多语言支持**: 快速切换识别语言
5. **快捷短语**: 预设常用短语
6. **macOS 26 新API**: 迁移到 SpeechAnalyzer/SpeechTranscriber

### 性能优化
1. 减少内存占用
2. 优化音频处理流程
3. 改进文本插入机制

## 反馈和贡献

如果遇到问题或有改进建议，欢迎反馈！

# VoiceTypist 项目结构

## 📁 目录结构

```
VoiceTypist/
├── Sources/                          # 源代码目录
│   ├── AppDelegate.swift            # 应用委托，菜单栏UI和权限管理
│   ├── HotkeyManager.swift          # 热键管理，长按检测，配置持久化
│   ├── SpeechRecognitionManager.swift # 语音识别管理
│   ├── TextInserter.swift           # 文本插入功能
│   └── main.swift                   # 应用入口
│
├── Resources/                        # 资源文件
│   ├── Info.plist                   # 应用配置文件
│   └── VoiceTypist.entitlements     # 权限配置
│
├── VoiceTypist.app/                 # 构建的应用包（生成）
│   └── Contents/
│       ├── MacOS/
│       │   └── VoiceTypist          # 可执行文件
│       ├── Resources/
│       ├── Info.plist
│       └── PkgInfo
│
├── .build/                          # Swift 构建目录（生成）
│
├── Package.swift                    # Swift Package Manager 配置
├── Package.resolved                 # 依赖锁定文件
│
├── README.md                        # 项目说明文档
├── CHANGES.md                       # 详细更新说明
├── QUICKSTART.md                    # 快速开始指南
├── SUMMARY.md                       # 优化总结
├── PROJECT_STRUCTURE.md             # 本文档
│
├── build_and_run.sh                 # 构建和运行脚本
└── test_app.sh                      # 测试脚本
```

## 📄 核心文件说明

### Sources/AppDelegate.swift
**职责**: 应用生命周期管理和UI

**主要功能**:
- 初始化应用组件
- 创建和管理菜单栏图标
- 提供热键配置UI
- 处理权限请求
- 监听语音识别状态变化
- 更新状态栏图标

### Sources/HotkeyManager.swift
**职责**: 全局热键管理和长按检测

**主要功能**:
- 监听全局键盘事件
- 检测长按（300ms阈值）
- 区分左右修饰键
- 配置持久化
- 触发语音识别

**支持的热键**:
- Right ⌘ (0x36) - 默认
- Left ⌘ (0x37)
- Right ⌥ (0x3D)
- Left ⌥ (0x3A)

### Sources/SpeechRecognitionManager.swift
**职责**: 语音识别和转录

**主要功能**:
- 管理 SFSpeechRecognizer
- 音频输入处理
- 实时转录
- 状态通知

### Sources/TextInserter.swift
**职责**: 文本插入到光标位置

**主要功能**:
- 剪贴板操作
- 模拟 Cmd+V 粘贴
- 保存和恢复剪贴板内容

### Sources/main.swift
**职责**: 应用入口

## 🔄 数据流

### 启动流程
```
main.swift → AppDelegate → 初始化组件 → 设置UI → 检查权限
```

### 录音流程
```
用户长按热键 → HotkeyManager → Timer(300ms) → SpeechRecognitionManager → 状态通知 → 更新图标
```

### 停止流程
```
用户释放热键 → 停止录音 → 状态通知 → 更新图标 → 插入文本
```

## 🔐 权限要求

1. **麦克风访问** - 录音
2. **语音识别** - 转录
3. **辅助功能** - 全局热键监听和文本插入

## 🛠️ 构建系统

### Swift Package Manager
```bash
swift build              # 构建（调试）
swift build -c release   # 构建（发布）
```

### 应用包创建
```bash
mkdir -p VoiceTypist.app/Contents/{MacOS,Resources}
cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/
cp Resources/Info.plist VoiceTypist.app/Contents/
echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo
chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist
```

## 📊 代码统计

- Swift 源文件: 5
- 配置文件: 2
- 文档文件: 6
- 脚本文件: 2
- 总代码行数: ~675 行

## 🎯 设计原则

1. **单一职责** - 每个类专注一个功能
2. **依赖注入** - 通过构造函数传递依赖
3. **弱引用** - 避免循环引用
4. **观察者模式** - 解耦组件通信
5. **配置持久化** - 用户设置自动保存
6. **原生优先** - 使用系统API而非第三方库

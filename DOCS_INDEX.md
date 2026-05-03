# VoiceTypist 文档索引

## 📚 文档列表

### 🚀 快速开始
- **[QUICKSTART.md](QUICKSTART.md)** - 5分钟快速上手指南
  - 构建步骤
  - 权限设置
  - 基本使用
  - 故障排除

### 📖 主要文档
- **[README.md](README.md)** - 项目主文档
  - 功能介绍
  - 系统要求
  - 构建说明
  - 使用方法
  - 架构说明

### 📝 详细说明
- **[CHANGES.md](CHANGES.md)** - 详细更新说明
  - 主要改进
  - 技术实现细节
  - 使用说明
  - 已知问题
  - 未来改进方向

- **[SUMMARY.md](SUMMARY.md)** - 优化总结
  - 已完成的改进
  - 改进对比表
  - 架构变化
  - 关键代码片段
  - 文件变化列表

- **[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)** - 项目结构
  - 目录结构
  - 核心文件说明
  - 数据流图
  - 组件通信
  - 设计原则

### 🔧 工具脚本
- **[build_and_run.sh](build_and_run.sh)** - 构建和运行脚本
  - 自动清理
  - 构建项目
  - 创建应用包
  - 验证和运行

- **[test_app.sh](test_app.sh)** - 测试脚本
  - 验证应用包
  - 显示应用信息
  - 测试清单

## 📋 文档使用指南

### 如果你是新用户
1. 先看 **QUICKSTART.md** 快速上手
2. 遇到问题查看 **QUICKSTART.md** 的故障排除部分
3. 想了解更多功能看 **README.md**

### 如果你想了解改进内容
1. 看 **SUMMARY.md** 了解改进概览
2. 看 **CHANGES.md** 了解详细技术实现
3. 看 **README.md** 了解新功能使用方法

### 如果你想参与开发
1. 看 **PROJECT_STRUCTURE.md** 了解项目结构
2. 看 **CHANGES.md** 了解技术细节
3. 看源代码注释了解具体实现

### 如果你想构建应用
1. 运行 **build_and_run.sh** 自动构建
2. 或者按照 **QUICKSTART.md** 手动构建
3. 使用 **test_app.sh** 验证构建结果

## 🎯 快速链接

### 常见任务

#### 构建应用
```bash
./build_and_run.sh
```

#### 手动构建
```bash
swift build
mkdir -p VoiceTypist.app/Contents/{MacOS,Resources}
cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/
cp Resources/Info.plist VoiceTypist.app/Contents/
echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo
chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist
```

#### 运行应用
```bash
open VoiceTypist.app
```

#### 测试应用
```bash
./test_app.sh
```

## 📊 文档统计

- 总文档数: 7
- 总字数: ~15,000+
- 代码示例: 50+
- 图表/流程图: 10+

## 🔍 快速查找

### 功能相关
- **如何使用**: README.md, QUICKSTART.md
- **功能列表**: README.md, CHANGES.md
- **热键配置**: README.md, QUICKSTART.md, CHANGES.md

### 技术相关
- **架构设计**: README.md, PROJECT_STRUCTURE.md
- **代码实现**: CHANGES.md, SUMMARY.md
- **数据流**: PROJECT_STRUCTURE.md, SUMMARY.md

### 问题解决
- **故障排除**: QUICKSTART.md
- **已知问题**: CHANGES.md
- **权限设置**: QUICKSTART.md, README.md

### 开发相关
- **项目结构**: PROJECT_STRUCTURE.md
- **构建系统**: README.md, QUICKSTART.md
- **设计原则**: PROJECT_STRUCTURE.md, SUMMARY.md

## 💡 文档改进建议

如果你发现文档有以下问题，欢迎反馈：
- 内容不清楚或有歧义
- 缺少重要信息
- 示例代码有错误
- 需要更多图表说明
- 需要视频教程

## 📅 文档更新

- **创建日期**: 2026-05-03
- **最后更新**: 2026-05-03
- **版本**: 1.0
- **适用系统**: macOS 26.0 (Tahoe)
- **Swift 版本**: 6.1

## 🎓 学习路径

### 初级用户
```
QUICKSTART.md → README.md → 开始使用
```

### 中级用户
```
README.md → CHANGES.md → 深入了解功能
```

### 高级用户/开发者
```
PROJECT_STRUCTURE.md → SUMMARY.md → CHANGES.md → 源代码
```

## 📞 获取帮助

1. 查看相关文档
2. 运行测试脚本诊断问题
3. 查看系统日志
4. 检查权限设置

---

**提示**: 建议按照学习路径顺序阅读文档，这样可以更好地理解项目。

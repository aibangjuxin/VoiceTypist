#!/bin/bash

echo "🚀 启动 VoiceTypist 并显示日志..."
echo "=================================="
echo ""
echo "请按右侧 ⌘ 键测试..."
echo ""

# 停止旧实例
killall VoiceTypist 2>/dev/null
sleep 1

# 运行应用并显示输出
/Users/lex/git/VoiceTypist/VoiceTypist.app/Contents/MacOS/VoiceTypist

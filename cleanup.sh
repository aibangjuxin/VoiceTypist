#!/bin/bash

echo "🧹 清理 VoiceTypist 进程和图标"
echo "=============================="
echo ""

# 查找所有 VoiceTypist 进程
echo "查找 VoiceTypist 进程..."
PIDS=$(ps aux | grep -i voicetypist | grep -v grep | awk '{print $2}')

if [ -z "$PIDS" ]; then
    echo "✅ 没有找到运行中的 VoiceTypist 进程"
else
    echo "找到以下进程："
    ps aux | grep -i voicetypist | grep -v grep
    echo ""
    
    for PID in $PIDS; do
        echo "终止进程 $PID..."
        kill -9 $PID 2>/dev/null
        if [ $? -eq 0 ]; then
            echo "✅ 进程 $PID 已终止"
        else
            echo "⚠️  无法终止进程 $PID"
        fi
    done
fi

echo ""
echo "等待系统清理菜单栏图标..."
sleep 2

# 检查是否还有残留进程
REMAINING=$(ps aux | grep -i voicetypist | grep -v grep | wc -l)
if [ $REMAINING -eq 0 ]; then
    echo "✅ 所有 VoiceTypist 进程已清理"
    echo "✅ 菜单栏图标应该已消失"
else
    echo "⚠️  还有 $REMAINING 个进程残留"
    echo ""
    echo "尝试强制终止..."
    killall -9 VoiceTypist 2>/dev/null
    sleep 1
    
    FINAL=$(ps aux | grep -i voicetypist | grep -v grep | wc -l)
    if [ $FINAL -eq 0 ]; then
        echo "✅ 强制清理成功"
    else
        echo "❌ 仍有进程残留，可能需要重启 Mac"
    fi
fi

echo ""
echo "🔍 当前状态："
ps aux | grep -i voicetypist | grep -v grep || echo "  无 VoiceTypist 进程运行"

echo ""
echo "💡 提示："
echo "  如果菜单栏图标还在，请："
echo "  1. 等待几秒钟让系统刷新"
echo "  2. 点击菜单栏其他图标触发刷新"
echo "  3. 如果还不消失，重启 Mac"

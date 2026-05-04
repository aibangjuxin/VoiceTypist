#!/bin/bash

echo "🔥 强制清理 VoiceTypist"
echo "======================"
echo ""

# 方法1: 使用 pkill
echo "方法1: 使用 pkill..."
pkill -9 -f VoiceTypist
sleep 1

# 方法2: 使用 killall
echo "方法2: 使用 killall..."
killall -9 VoiceTypist 2>/dev/null
sleep 1

# 方法3: 找到所有进程并逐个终止
echo "方法3: 逐个终止..."
for PID in $(ps aux | grep -i voicetypist | grep -v grep | awk '{print $2}'); do
    echo "  终止 PID: $PID"
    kill -9 $PID 2>/dev/null
    kill -KILL $PID 2>/dev/null
done

sleep 2

# 检查结果
REMAINING=$(ps aux | grep -i voicetypist | grep -v grep | wc -l | tr -d ' ')

echo ""
if [ "$REMAINING" = "0" ]; then
    echo "✅ 清理成功！所有进程已终止"
    echo "✅ 菜单栏图标应该会在几秒内消失"
else
    echo "⚠️  还有 $REMAINING 个进程残留："
    ps aux | grep -i voicetypist | grep -v grep
    echo ""
    echo "💡 这些进程可能处于僵尸状态"
    echo "   建议："
    echo "   1. 重启终端"
    echo "   2. 注销后重新登录"
    echo "   3. 重启 Mac"
fi

echo ""
echo "🔄 刷新菜单栏的方法："
echo "   1. 按 Option + 拖动图标到菜单栏外"
echo "   2. 点击其他菜单栏图标"
echo "   3. 等待 5-10 秒"

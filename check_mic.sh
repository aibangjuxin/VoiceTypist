#!/bin/bash

echo "🎤 检查麦克风使用情况"
echo "===================="
echo ""

# 检查哪些进程正在访问音频设备
echo "正在使用音频设备的进程："
lsof 2>/dev/null | grep -i "coreaudio\|audio" | grep -v "grep" | head -10

echo ""
echo "系统音频设备："
system_profiler SPAudioDataType 2>/dev/null | grep -A 5 "Input"


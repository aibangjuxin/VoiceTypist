#!/bin/bash

# VoiceTypist 权限检查脚本

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

APP_PATH="/Users/lex/git/VoiceTypist/VoiceTypist.app"

echo -e "${BLUE}🔍 VoiceTypist 权限检查${NC}"
echo "========================================"
echo ""

# 1. 检查应用是否存在
echo -n "检查应用文件... "
if [ -d "$APP_PATH" ]; then
    echo -e "${GREEN}✓ 存在${NC}"
else
    echo -e "${RED}✗ 不存在${NC}"
    echo "应用路径: $APP_PATH"
    exit 1
fi

# 2. 检查可执行文件
echo -n "检查可执行文件... "
if [ -x "$APP_PATH/Contents/MacOS/VoiceTypist" ]; then
    echo -e "${GREEN}✓ 正常${NC}"
else
    echo -e "${RED}✗ 不可执行${NC}"
    exit 1
fi

# 3. 检查 Info.plist
echo -n "检查 Info.plist... "
if [ -f "$APP_PATH/Contents/Info.plist" ]; then
    BUNDLE_ID=$(defaults read "$APP_PATH/Contents/Info.plist" CFBundleIdentifier 2>/dev/null)
    if [ -n "$BUNDLE_ID" ]; then
        echo -e "${GREEN}✓ 正常 ($BUNDLE_ID)${NC}"
    else
        echo -e "${YELLOW}⚠ 可能有问题${NC}"
    fi
else
    echo -e "${RED}✗ 不存在${NC}"
    exit 1
fi

echo ""

# 4. 检查应用是否运行
echo -n "检查应用进程... "
if ps aux | grep -v grep | grep -q "VoiceTypist.app/Contents/MacOS/VoiceTypist"; then
    echo -e "${GREEN}✓ 正在运行${NC}"
    ps aux | grep VoiceTypist | grep -v grep | awk '{print "   PID: " $2 ", 状态: " $8}'
else
    echo -e "${YELLOW}⚠ 未运行${NC}"
    echo ""
    read -p "是否启动应用? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "启动应用..."
        open "$APP_PATH"
        sleep 2
        if ps aux | grep -v grep | grep -q VoiceTypist; then
            echo -e "${GREEN}✓ 启动成功${NC}"
        else
            echo -e "${RED}✗ 启动失败${NC}"
            echo "请查看日志: log show --predicate 'process == \"VoiceTypist\"' --last 2m"
        fi
    fi
fi

echo ""
echo "========================================"
echo -e "${BLUE}📋 权限设置指南${NC}"
echo "========================================"
echo ""

echo -e "${YELLOW}需要设置的权限：${NC}"
echo ""

echo "1. ${GREEN}麦克风权限${NC} (自动请求)"
echo "   路径: 系统设置 > 隐私与安全性 > 麦克风"
echo ""

echo "2. ${GREEN}语音识别权限${NC} (自动请求)"
echo "   路径: 系统设置 > 隐私与安全性 > 语音识别"
echo ""

echo "3. ${RED}辅助功能权限${NC} (必须手动设置！)"
echo "   路径: 系统设置 > 隐私与安全性 > 辅助功能"
echo ""
echo "   ${YELLOW}详细步骤：${NC}"
echo "   a. 点击左下角锁图标 🔒 解锁"
echo "   b. 点击 '+' 按钮"
echo "   c. 按 ⌘+Shift+G，输入: /Users/lex/git/VoiceTypist"
echo "   d. 选择 VoiceTypist.app"
echo "   e. 确保开关打开 ✅"
echo ""

read -p "是否打开辅助功能设置? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "打开辅助功能设置..."
    open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    echo ""
    echo -e "${YELLOW}请在打开的窗口中按照上述步骤添加 VoiceTypist.app${NC}"
    echo ""
    read -p "添加完成后按回车继续..."
    
    # 重启应用
    echo ""
    echo "重启应用以使权限生效..."
    killall VoiceTypist 2>/dev/null
    sleep 1
    open "$APP_PATH"
    sleep 2
    
    if ps aux | grep -v grep | grep -q VoiceTypist; then
        echo -e "${GREEN}✓ 应用已重启${NC}"
    else
        echo -e "${RED}✗ 应用重启失败${NC}"
    fi
fi

echo ""
echo "========================================"
echo -e "${BLUE}🧪 测试说明${NC}"
echo "========================================"
echo ""
echo "1. 检查菜单栏右上角是否有波形图标 🌊"
echo "2. 打开备忘录或任何文本编辑器"
echo "3. 长按右侧 ⌘ 键 (0.3秒以上)"
echo "4. 图标应该变成实心 ●"
echo "5. 说话: '你好，这是测试'"
echo "6. 松开键位"
echo "7. 文本应该自动插入"
echo ""

echo -e "${YELLOW}💡 提示：${NC}"
echo "• 如果热键不工作，确保已添加辅助功能权限"
echo "• 添加权限后必须重启应用"
echo "• 有时需要重启 Mac 才能完全生效"
echo ""

echo -e "${GREEN}✨ 完成！${NC}"

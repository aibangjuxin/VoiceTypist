#!/bin/bash

# VoiceTypist 一键权限设置脚本

set -e

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

APP_PATH="/Users/lex/git/VoiceTypist/VoiceTypist.app"

clear
echo -e "${BLUE}"
echo "╔════════════════════════════════════════╗"
echo "║   VoiceTypist 权限设置向导            ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

# 步骤1：检查应用
echo -e "${YELLOW}[1/5]${NC} 检查应用文件..."
if [ ! -d "$APP_PATH" ]; then
    echo -e "${RED}✗ 应用不存在: $APP_PATH${NC}"
    exit 1
fi
echo -e "${GREEN}✓ 应用文件正常${NC}"
echo ""

# 步骤2：清理扩展属性
echo -e "${YELLOW}[2/5]${NC} 清理扩展属性..."
xattr -cr "$APP_PATH" 2>/dev/null || true
echo -e "${GREEN}✓ 清理完成${NC}"
echo ""

# 步骤3：停止运行的实例
echo -e "${YELLOW}[3/5]${NC} 停止运行的实例..."
killall VoiceTypist 2>/dev/null || true
sleep 1
echo -e "${GREEN}✓ 已停止${NC}"
echo ""

# 步骤4：打开辅助功能设置
echo -e "${YELLOW}[4/5]${NC} 打开辅助功能设置..."
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}请在打开的设置窗口中执行以下操作：${NC}"
echo ""
echo "  1. 点击左下角 🔒 锁图标（输入密码解锁）"
echo "  2. 点击 '+' 按钮"
echo "  3. 按 ⌘+Shift+G，输入："
echo -e "     ${GREEN}/Users/lex/git/VoiceTypist${NC}"
echo "  4. 选择 VoiceTypist.app"
echo "  5. 点击'打开'"
echo "  6. 确保开关是 ✅ 打开状态"
echo "  7. 点击 🔒 锁图标锁定设置"
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# 打开设置
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

# 等待用户完成
echo ""
read -p "完成上述步骤后，按回车继续..."
echo ""

# 步骤5：启动应用
echo -e "${YELLOW}[5/5]${NC} 启动应用..."
open "$APP_PATH"
sleep 3

# 检查是否运行
if ps aux | grep -v grep | grep -q "VoiceTypist.app/Contents/MacOS/VoiceTypist"; then
    echo -e "${GREEN}✓ 应用已启动${NC}"
    echo ""
    
    # 显示进程信息
    echo -e "${BLUE}进程信息：${NC}"
    ps aux | grep VoiceTypist | grep -v grep | awk '{print "  PID: " $2 ", 状态: " $8}'
else
    echo -e "${RED}✗ 应用启动失败${NC}"
    echo ""
    echo "请查看日志："
    echo "  log show --predicate 'process == \"VoiceTypist\"' --last 2m"
    exit 1
fi

echo ""
echo -e "${GREEN}"
echo "╔════════════════════════════════════════╗"
echo "║          设置完成！                    ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

echo -e "${BLUE}🧪 测试步骤：${NC}"
echo ""
echo "  1. 检查菜单栏右上角是否有波形图标 🌊"
echo "  2. 打开'备忘录'应用"
echo "  3. 长按右侧 ⌘ 键（0.3秒以上）"
echo "  4. 图标应该变成实心 ●"
echo "  5. 说话：'你好，这是测试'"
echo "  6. 松开键位"
echo "  7. 文本应该自动插入"
echo ""

echo -e "${YELLOW}💡 提示：${NC}"
echo "  • 如果热键不工作，请重启 Mac"
echo "  • 确保在辅助功能列表中看到 VoiceTypist"
echo "  • 查看详细文档：快速设置辅助功能.md"
echo ""

echo -e "${GREEN}✨ 祝使用愉快！${NC}"
echo ""

#!/bin/bash

set -e  # Exit on error

echo "🔨 VoiceTypist - Build and Run Script"
echo "======================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Step 1: Clean
echo "🧹 Cleaning old build..."
rm -rf .build VoiceTypist.app
echo -e "${GREEN}✓ Clean complete${NC}"
echo ""

# Step 2: Build
echo "🔨 Building VoiceTypist..."
if swift build; then
    echo -e "${GREEN}✓ Build successful${NC}"
else
    echo -e "${RED}✗ Build failed${NC}"
    exit 1
fi
echo ""

# Step 3: Create app bundle
echo "📦 Creating app bundle..."
mkdir -p VoiceTypist.app/Contents/{MacOS,Resources}
cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/
cp Resources/Info.plist VoiceTypist.app/Contents/
echo -n "APPL????" > VoiceTypist.app/Contents/PkgInfo
chmod +x VoiceTypist.app/Contents/MacOS/VoiceTypist
echo -e "${GREEN}✓ App bundle created${NC}"
echo ""

# Step 4: Verify
echo "🔍 Verifying app bundle..."
if [ -x "VoiceTypist.app/Contents/MacOS/VoiceTypist" ]; then
    echo -e "${GREEN}✓ Executable is ready${NC}"
else
    echo -e "${RED}✗ Executable not found or not executable${NC}"
    exit 1
fi

if [ -f "VoiceTypist.app/Contents/Info.plist" ]; then
    echo -e "${GREEN}✓ Info.plist exists${NC}"
else
    echo -e "${RED}✗ Info.plist not found${NC}"
    exit 1
fi
echo ""

# Step 5: Show info
echo "📋 App Information:"
echo "-------------------"
echo "Bundle ID: $(defaults read "$(pwd)/VoiceTypist.app/Contents/Info.plist" CFBundleIdentifier 2>/dev/null || echo 'Not set')"
echo "LSUIElement: $(defaults read "$(pwd)/VoiceTypist.app/Contents/Info.plist" LSUIElement 2>/dev/null || echo 'Not set')"
echo ""

# Step 6: Permissions reminder
echo -e "${YELLOW}⚠️  Important: Required Permissions${NC}"
echo "-----------------------------------"
echo "Before running, ensure you have granted:"
echo "  1. Microphone Access"
echo "  2. Speech Recognition"
echo "  3. Accessibility (for global hotkey)"
echo ""
echo "Go to: System Settings > Privacy & Security"
echo ""

# Step 7: Ask to run
read -p "Do you want to run the app now? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🚀 Launching VoiceTypist..."
    open VoiceTypist.app
    echo ""
    echo -e "${GREEN}✓ App launched!${NC}"
    echo ""
    echo "📝 Usage:"
    echo "  1. Look for the waveform icon in your menu bar"
    echo "  2. Long-press Right ⌘ key (0.3 seconds)"
    echo "  3. Speak your text"
    echo "  4. Release the key to stop"
    echo "  5. Text will be inserted at cursor position"
    echo ""
    echo "💡 Tip: Click the menu bar icon to change hotkey"
    echo ""
else
    echo ""
    echo "To run later, use:"
    echo "  open VoiceTypist.app"
    echo ""
fi

echo -e "${GREEN}✨ All done!${NC}"

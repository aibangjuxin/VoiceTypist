#!/bin/bash

echo "🚀 Testing VoiceTypist Application"
echo "=================================="
echo ""

# Check if app bundle exists
if [ ! -d "VoiceTypist.app" ]; then
    echo "❌ VoiceTypist.app not found!"
    exit 1
fi

echo "✅ App bundle exists"

# Check executable
if [ ! -x "VoiceTypist.app/Contents/MacOS/VoiceTypist" ]; then
    echo "❌ Executable not found or not executable!"
    exit 1
fi

echo "✅ Executable is ready"

# Check Info.plist
if [ ! -f "VoiceTypist.app/Contents/Info.plist" ]; then
    echo "❌ Info.plist not found!"
    exit 1
fi

echo "✅ Info.plist exists"

echo ""
echo "📋 App Information:"
echo "-------------------"
echo "Bundle ID: $(defaults read "$(pwd)/VoiceTypist.app/Contents/Info.plist" CFBundleIdentifier 2>/dev/null || echo 'Not set')"
echo "LSUIElement: $(defaults read "$(pwd)/VoiceTypist.app/Contents/Info.plist" LSUIElement 2>/dev/null || echo 'Not set')"

echo ""
echo "🎯 To run the app:"
echo "   open VoiceTypist.app"
echo ""
echo "📝 Features to test:"
echo "   1. App should appear in menu bar (not Dock)"
echo "   2. Long-press Right ⌘ key to start recording"
echo "   3. Release to stop and insert text"
echo "   4. Click menu bar icon to change hotkey"
echo "   5. Icon should change when listening"
echo ""
echo "⚠️  Note: You may need to grant Accessibility permissions"
echo "   Go to: System Settings > Privacy & Security > Accessibility"
echo ""

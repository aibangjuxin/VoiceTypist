#!/bin/bash
set -e

cd /Users/lex/git/VoiceTypist

echo "🧹 Cleaning old build artifacts..."
rm -rf .build
rm -rf VoiceTypist.app

echo "🔨 Building VoiceTypist..."
swift build

echo "📦 Creating app bundle..."
mkdir -p VoiceTypist.app/Contents/MacOS
cp .build/debug/VoiceTypist VoiceTypist.app/Contents/MacOS/VoiceTypist
cp Resources/Info.plist VoiceTypist.app/Contents/Info.plist
cp Resources/VoiceTypist.entitlements VoiceTypist.app/Contents/VoiceTypist.entitlements

echo "✅ Build complete! Starting app..."
./run_with_log.sh
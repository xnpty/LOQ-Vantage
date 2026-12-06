#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build"
APP="$BUILD/LOQ Vantage.app"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
RES="$CONTENTS/Resources"

rm -rf "$BUILD"
mkdir -p "$MACOS" "$RES"

echo "[1/3] Generating Tahoe Liquid Glass AppIcon.icns..."
swift "$ROOT/Resources/make_icon.swift" "$RES/AppIcon.icns"

echo "[2/3] Compiling LOQ Vantage (Release -O, x86_64 native macOS Tahoe)..."
swiftc \
    -O \
    -target x86_64-apple-macosx15.0 \
    -framework AppKit \
    -framework SwiftUI \
    -framework IOKit \
    -framework CoreGraphics \
    -framework Metal \
    -framework Combine \
    "$ROOT/Sources/HardwareBridge.swift" \
    "$ROOT/Sources/Localization.swift" \
    "$ROOT/Sources/TelemetryStore.swift" \
    "$ROOT/Sources/LOQVantageUI.swift" \
    "$ROOT/Sources/LOQVantageApp.swift" \
    -o "$MACOS/LOQVantage"

cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"

echo "[3/3] Ad-hoc signing LOQ Vantage.app..."
codesign --force --deep --sign - "$APP"
codesign --verify --strict "$APP"

if [[ "${1:-}" == "--install" ]]; then
    rm -rf "/Applications/LOQ Vantage.app"
    cp -R "$APP" "/Applications/LOQ Vantage.app"
    echo "Installed: /Applications/LOQ Vantage.app"
else
    echo "Built: $APP"
fi

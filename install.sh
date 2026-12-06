#!/bin/zsh
set -euo pipefail

REPO="xnpty/LOQ-Vantage"
APP_NAME="LOQ Vantage.app"
DEST="/Applications/$APP_NAME"

if [[ "${1:-}" == "--uninstall" ]]; then
    echo "==> Removing $APP_NAME..."
    killall LOQVantage 2>/dev/null || true
    if [[ -w "/Applications" || ! -e "$DEST" ]]; then
        rm -rf "$DEST"
    else
        sudo rm -rf "$DEST"
    fi
    echo "✓ Uninstalled $APP_NAME"
    exit 0
fi

TMP_DIR="$(mktemp -d)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

echo "==> Finding latest LOQ Vantage release from github.com/$REPO..."
ZIP_URL="$(
    curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
        | grep -Eo 'https://github\.com/[^"]+/releases/download/[^"]+/LOQ-Vantage-[^"]+-macOS\.zip' \
        | head -n 1 || true
)"

if [[ -z "$ZIP_URL" ]]; then
    ZIP_URL="https://github.com/$REPO/releases/latest/download/LOQ-Vantage-v1.1.0-macOS.zip"
fi

echo "==> Downloading $(basename "$ZIP_URL")..."
curl -fL --progress-bar "$ZIP_URL" -o "$TMP_DIR/LOQ-Vantage.zip"

echo "==> Extracting $APP_NAME..."
ditto -x -k "$TMP_DIR/LOQ-Vantage.zip" "$TMP_DIR/extract"

APP_SRC="$(find "$TMP_DIR/extract" -maxdepth 2 -name "$APP_NAME" -type d | head -n 1)"
if [[ -z "$APP_SRC" ]]; then
    echo "Error: $APP_NAME not found in downloaded archive." >&2
    exit 1
fi

echo "==> Installing to $DEST..."
killall LOQVantage 2>/dev/null || true
if [[ -w "/Applications" ]]; then
    rm -rf "$DEST"
    cp -R "$APP_SRC" "$DEST"
    xattr -cr "$DEST" 2>/dev/null || true
else
    sudo rm -rf "$DEST"
    sudo cp -R "$APP_SRC" "$DEST"
    sudo xattr -cr "$DEST" 2>/dev/null || true
fi

touch "$DEST" 2>/dev/null || true
echo "✓ Installed $DEST"
echo "==> Launching LOQ Vantage..."
open "$DEST"

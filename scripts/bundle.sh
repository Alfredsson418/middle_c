#!/usr/bin/env bash
# Wraps the SwiftPM executable into build/MiddleC.app.
# Usage: scripts/bundle.sh [debug|release] [bundle-id]
set -euo pipefail

CONFIG="${1:-debug}"
BUNDLE_ID="${2:-com.middlec.app}"
APP_NAME="MiddleC"
VERSION="0.1.0"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
APP="$ROOT/build/$APP_NAME.app"
ICON="$ROOT/build/AppIcon.icns"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"

# The icon is cached, as rendering it takes a few seconds, and drawn again when its script changes.
if [[ ! -f "$ICON" || "$ROOT/scripts/make-icon.swift" -nt "$ICON" ]]; then
    echo "Generating icon…"
    ICONSET="$ROOT/build/AppIcon.iconset"
    rm -rf "$ICONSET"
    mkdir -p "$ICONSET"
    swift "$ROOT/scripts/make-icon.swift" "$ICONSET"
    iconutil -c icns "$ICONSET" -o "$ICON"
    rm -rf "$ICONSET"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
sed -e "s|__BUNDLE_ID__|$BUNDLE_ID|" \
    -e "s|__VERSION__|$VERSION|" \
    -e "s|__BUILD__|$BUILD_NUMBER|" \
    "$ROOT/Resources/Info.plist.template" > "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"

# Ad-hoc signature: enough for local use, and keeps macOS from treating every rebuild as a new app.
codesign --force --sign - "$APP" 2>/dev/null

echo "Bundled $APP ($CONFIG, $BUNDLE_ID)"

#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
DEST_APP_DIR="${DEST_APP_DIR:-$HOME/Applications}"
DEST_BIN_DIR="${DEST_BIN_DIR:-$HOME/.local/bin}"

"$ROOT_DIR/Scripts/build.sh" "$BUILD_DIR"

echo "==> Installing OpenHere.app to $DEST_APP_DIR..."
mkdir -p "$DEST_APP_DIR" "$DEST_BIN_DIR"
pkill -f "OpenHereExtension.appex" 2>/dev/null || true
pkill -x "OpenHere" 2>/dev/null || true
rm -rf "$DEST_APP_DIR/OpenHere.app"
cp -R "$BUILD_DIR/OpenHere.app" "$DEST_APP_DIR/OpenHere.app"

echo "==> Installing openhere CLI to $DEST_BIN_DIR/openhere..."
cp "$BUILD_DIR/bin/openhere" "$DEST_BIN_DIR/openhere"
chmod +x "$DEST_BIN_DIR/openhere"

echo "==> Registering & enabling Finder extension..."
"$DEST_BIN_DIR/openhere" enable "$DEST_APP_DIR/OpenHere.app"
"$DEST_BIN_DIR/openhere" doctor || true

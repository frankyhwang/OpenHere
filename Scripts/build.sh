#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${1:-$ROOT_DIR/build}"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
PLATFORM_PATH="$(xcrun --sdk macosx --show-sdk-platform-path 2>/dev/null || true)"
DEV_DIR="$(xcode-select -p 2>/dev/null || true)"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macos13.0"

PLUGIN_FLAGS=()
for dir in \
  "${PLATFORM_PATH:+$PLATFORM_PATH/Developer/usr/lib/swift/host/plugins}" \
  "${DEV_DIR:+$DEV_DIR/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins}" \
  "${DEV_DIR:+$DEV_DIR/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins}" \
  "${DEV_DIR:+$DEV_DIR/usr/lib/swift/host/plugins}"; do
  if [ -n "$dir" ] && [ -d "$dir" ]; then
    PLUGIN_FLAGS+=(-plugin-path "$dir")
  fi
done

echo "==> Building OpenHere ($TARGET) into $OUT_DIR"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/obj" "$OUT_DIR/bin"

APP_DIR="$OUT_DIR/OpenHere.app"
APP_CONTENTS="$APP_DIR/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
EXT_DIR="$APP_CONTENTS/PlugIns/OpenHereExtension.appex"
EXT_CONTENTS="$EXT_DIR/Contents"
EXT_MACOS="$EXT_CONTENTS/MacOS"
EXT_RESOURCES="$EXT_CONTENTS/Resources"

mkdir -p "$APP_MACOS" "$APP_RESOURCES" "$EXT_MACOS" "$EXT_RESOURCES"

CORE_SOURCES=(
  "$ROOT_DIR/Sources/OpenHereCore/Models.swift"
  "$ROOT_DIR/Sources/OpenHereCore/L10n.swift"
  "$ROOT_DIR/Sources/OpenHereCore/EnvironmentResolver.swift"
  "$ROOT_DIR/Sources/OpenHereCore/BuiltinRegistry.swift"
  "$ROOT_DIR/Sources/OpenHereCore/LauncherIconResolver.swift"
  "$ROOT_DIR/Sources/OpenHereCore/ConfigStore.swift"
  "$ROOT_DIR/Sources/OpenHereCore/LaunchCommandBuilder.swift"
  "$ROOT_DIR/Sources/OpenHereCore/URLProtocol.swift"
  "$ROOT_DIR/Sources/OpenHereCore/FinderBridge.swift"
  "$ROOT_DIR/Sources/OpenHereCore/LaunchAgentManager.swift"
)

echo "  -> Compiling OpenHereCore static library..."
swiftc -O \
  -target "$TARGET" \
  -sdk "$SDK_PATH" \
  -parse-as-library \
  -emit-module -emit-module-path "$OUT_DIR/obj/OpenHereCore.swiftmodule" \
  -module-name OpenHereCore \
  -emit-library -static \
  -o "$OUT_DIR/obj/libOpenHereCore.a" \
  "${CORE_SOURCES[@]}"

echo "  -> Compiling OpenHere.app..."
swiftc -O \
  -target "$TARGET" \
  -sdk "$SDK_PATH" \
  ${PLUGIN_FLAGS[@]+"${PLUGIN_FLAGS[@]}"} \
  -I "$OUT_DIR/obj" \
  -L "$OUT_DIR/obj" \
  -lOpenHereCore \
  -parse-as-library \
  -framework AppKit -framework SwiftUI -framework Carbon -framework ServiceManagement \
  -o "$APP_MACOS/OpenHere" \
  "$ROOT_DIR/Sources/OpenHereApp/LauncherExecutor.swift" \
  "$ROOT_DIR/Sources/OpenHereApp/NewFileSheet.swift" \
  "$ROOT_DIR/Sources/OpenHereApp/SettingsView.swift" \
  "$ROOT_DIR/Sources/OpenHereApp/AppDelegate.swift"

echo "  -> Compiling OpenHereExtension.appex..."
swiftc -O \
  -target "$TARGET" \
  -sdk "$SDK_PATH" \
  -I "$OUT_DIR/obj" \
  -L "$OUT_DIR/obj" \
  -lOpenHereCore \
  -application-extension \
  -parse-as-library \
  -framework AppKit -framework FinderSync -framework ServiceManagement \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -o "$EXT_MACOS/OpenHereExtension" \
  "$ROOT_DIR/Sources/OpenHereExtension/FinderSync.swift"

echo "  -> Compiling openhere CLI..."
swiftc -O \
  -target "$TARGET" \
  -sdk "$SDK_PATH" \
  -I "$OUT_DIR/obj" \
  -L "$OUT_DIR/obj" \
  -lOpenHereCore \
  -framework AppKit -framework ServiceManagement \
  -o "$OUT_DIR/bin/openhere" \
  "$ROOT_DIR/Sources/OpenHereCLI/main.swift"

echo "  -> Copying Info.plist & generating AppIcon.icns..."
cp "$ROOT_DIR/Resources/App-Info.plist" "$APP_CONTENTS/Info.plist"
cp "$ROOT_DIR/Resources/Extension-Info.plist" "$EXT_CONTENTS/Info.plist"

ICONSET="$OUT_DIR/obj/AppIcon.iconset"
swift "$ROOT_DIR/Scripts/generate_icon.swift" "$ICONSET" "$EXT_RESOURCES"
iconutil -c icns "$ICONSET" -o "$APP_RESOURCES/AppIcon.icns"
cp "$APP_RESOURCES/AppIcon.icns" "$EXT_RESOURCES/AppIcon.icns"
cp "$EXT_RESOURCES/MenuBarIcon.png" "$APP_RESOURCES/MenuBarIcon.png"
cp "$EXT_RESOURCES/MenuBarIcon@2x.png" "$APP_RESOURCES/MenuBarIcon@2x.png"
if [ -d "$ROOT_DIR/Resources/AgentIcons" ]; then
  cp "$ROOT_DIR/Resources/AgentIcons/"*.png "$APP_RESOURCES/"
  cp "$ROOT_DIR/Resources/AgentIcons/"*.png "$EXT_RESOURCES/"
fi

echo "  -> Code signing (ad-hoc with FinderSync entitlements)..."
codesign --force --sign - \
  --entitlements "$ROOT_DIR/Resources/Extension.entitlements" \
  --identifier "dev.openhere.app.extension" \
  "$EXT_DIR"

codesign --force --sign - \
  --identifier "dev.openhere.app" \
  "$APP_DIR"

codesign --force --sign - \
  "$OUT_DIR/bin/openhere"

echo "==> Build complete:"
echo "    App: $APP_DIR"
echo "    CLI: $OUT_DIR/bin/openhere"

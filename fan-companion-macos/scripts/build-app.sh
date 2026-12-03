#!/bin/bash
set -euo pipefail
FAN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAN_CONFIG="${1:-release}"
FAN_TARGET="${2:-native}"
FAN_SIGN_IDENTITY="${FAN_SIGN_IDENTITY:--}"
case "$FAN_CONFIG" in debug|release) ;; *) echo 'Usage: build-app.sh [debug|release] [native|universal]' >&2; exit 2;; esac
case "$FAN_TARGET" in native|universal) ;; *) echo 'Target must be native or universal' >&2; exit 2;; esac
cd "$FAN_ROOT"
for FAN_SKIN in cream silver pixel felt; do
  FAN_ASSET_DIR="$FAN_ROOT/Assets"
  if [[ "$FAN_SKIN" != cream ]]; then FAN_ASSET_DIR="$FAN_ASSET_DIR/skins/$FAN_SKIN"; fi
  for FAN_LAYER in fan-housing fan-rotor face-relaxed face-focused face-busy; do
    if [[ ! -s "$FAN_ASSET_DIR/$FAN_LAYER.png" ]]; then
      printf 'Missing skin asset: %s/%s.png\n' "$FAN_ASSET_DIR" "$FAN_LAYER" >&2
      exit 1
    fi
  done
done
if [[ "$FAN_TARGET" == universal ]]; then
  FAN_SDK="$(xcrun --sdk macosx --show-sdk-path)"
  for FAN_ARCH in x86_64 arm64; do
    swift build -c "$FAN_CONFIG" --product FanCompanion --triple "$FAN_ARCH-apple-macosx13.0" --sdk "$FAN_SDK"
  done
  FAN_INTEL_BIN="$(swift build -c "$FAN_CONFIG" --triple x86_64-apple-macosx13.0 --sdk "$FAN_SDK" --show-bin-path)"
  FAN_ARM_BIN="$(swift build -c "$FAN_CONFIG" --triple arm64-apple-macosx13.0 --sdk "$FAN_SDK" --show-bin-path)"
  mkdir -p "$FAN_ROOT/build/universal-bin"
  lipo -create "$FAN_INTEL_BIN/FanCompanion" "$FAN_ARM_BIN/FanCompanion" -output "$FAN_ROOT/build/universal-bin/FanCompanion"
  FAN_EXECUTABLE="$FAN_ROOT/build/universal-bin/FanCompanion"
else
  swift build -c "$FAN_CONFIG" --product FanCompanion
  FAN_NATIVE_BIN="$(swift build -c "$FAN_CONFIG" --show-bin-path)"
  FAN_EXECUTABLE="$FAN_NATIVE_BIN/FanCompanion"
fi
swift build -c "$FAN_CONFIG" --product FanMetricsProbe
FAN_BIN_DIR="$(swift build -c "$FAN_CONFIG" --show-bin-path)"
FAN_APP="$FAN_ROOT/build/奶油风扇精灵.app"
mkdir -p "$FAN_APP/Contents/MacOS" "$FAN_APP/Contents/Resources/Assets"
install -m 755 "$FAN_EXECUTABLE" "$FAN_APP/Contents/MacOS/FanCompanion"
cp -R "$FAN_ROOT/Assets/." "$FAN_APP/Contents/Resources/Assets/"
cat > "$FAN_APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.whaler.CreamFanCompanion</string>
  <key>CFBundleName</key><string>奶油风扇精灵</string>
  <key>CFBundleDisplayName</key><string>奶油风扇精灵</string>
  <key>CFBundleExecutable</key><string>FanCompanion</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.2.1</string>
  <key>CFBundleVersion</key><string>3</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticTermination</key><false/>
  <key>NSHumanReadableCopyright</key><string>Fan Companion contributors · 2026</string>
</dict></plist>
PLIST
FAN_ICONSET="$FAN_ROOT/build/AppIcon.iconset"
mkdir -p "$FAN_ICONSET"
for FAN_SIZE in 16 32 128 256 512; do
  sips -z "$FAN_SIZE" "$FAN_SIZE" "$FAN_ROOT/Assets/face-relaxed.png" --out "$FAN_ICONSET/icon_${FAN_SIZE}x${FAN_SIZE}.png" >/dev/null
  FAN_DOUBLE=$((FAN_SIZE * 2))
  sips -z "$FAN_DOUBLE" "$FAN_DOUBLE" "$FAN_ROOT/Assets/face-relaxed.png" --out "$FAN_ICONSET/icon_${FAN_SIZE}x${FAN_SIZE}@2x.png" >/dev/null
done
iconutil -c icns "$FAN_ICONSET" -o "$FAN_APP/Contents/Resources/AppIcon.icns"
plutil -lint "$FAN_APP/Contents/Info.plist"
if [[ "$FAN_SIGN_IDENTITY" == - ]]; then
  codesign --force --sign - "$FAN_APP"
else
  codesign --force --options runtime --timestamp --sign "$FAN_SIGN_IDENTITY" "$FAN_APP"
fi
codesign --verify --strict "$FAN_APP"
if [[ "$FAN_TARGET" == universal ]]; then
  lipo "$FAN_APP/Contents/MacOS/FanCompanion" -verify_arch x86_64 arm64
fi
printf '\nBuilt: %s\nProbe: %s/FanMetricsProbe\n' "$FAN_APP" "$FAN_BIN_DIR"

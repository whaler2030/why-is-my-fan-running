#!/bin/bash
set -euo pipefail
FAN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAN_TAG="${1:-v0.2.1-beta.1}"
if [[ ! "$FAN_TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.-]+)?$ ]]; then
  echo 'Usage: package-dmg.sh [vVERSION[-PRERELEASE]]' >&2
  exit 2
fi
bash "$FAN_ROOT/scripts/build-app.sh" release universal
FAN_APP="$FAN_ROOT/build/奶油风扇精灵.app"
FAN_APP_VERSION="$(plutil -extract CFBundleShortVersionString raw "$FAN_APP/Contents/Info.plist")"
FAN_TAG_VERSION="${FAN_TAG#v}"
if [[ "${FAN_TAG_VERSION%%-*}" != "$FAN_APP_VERSION" ]]; then
  echo 'Release tag does not match the app bundle version' >&2
  exit 2
fi
FAN_DIST="$FAN_ROOT/dist"
FAN_NAME="FanCompanion-$FAN_TAG_VERSION-universal.dmg"
FAN_STAGE="$(mktemp -d "${TMPDIR:-/tmp}/fan-companion-dmg.XXXXXX")"
trap 'rm -rf "$FAN_STAGE"' EXIT
mkdir -p "$FAN_DIST"
ditto "$FAN_APP" "$FAN_STAGE/奶油风扇精灵.app"
ln -s /Applications "$FAN_STAGE/Applications"
sed "s/版本号/$FAN_TAG_VERSION/g" "$FAN_ROOT/../docs/INSTALL.txt" > "$FAN_STAGE/安装说明.txt"
cp "$FAN_ROOT/../LICENSE" "$FAN_STAGE/LICENSE.txt"
hdiutil create -ov -format UDZO -volname "Fan Companion $FAN_TAG_VERSION" -srcfolder "$FAN_STAGE" "$FAN_DIST/$FAN_NAME"
hdiutil verify "$FAN_DIST/$FAN_NAME"
(
  cd "$FAN_DIST"
  shasum -a 256 "$FAN_NAME" > "FanCompanion-$FAN_TAG_VERSION-SHA256SUMS.txt"
)
printf '\nDMG: %s/%s\nChecksum: %s/FanCompanion-%s-SHA256SUMS.txt\n' "$FAN_DIST" "$FAN_NAME" "$FAN_DIST" "$FAN_TAG_VERSION"
if [[ "${FAN_SIGN_IDENTITY:--}" == - ]]; then
  echo 'Distribution status: ad-hoc signed, NOT notarized. Publish as a test release.'
fi

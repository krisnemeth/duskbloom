#!/usr/bin/env bash
# Builds dist/Drift.app: an Apple Silicon, ad-hoc signed app bundle.
# With --zip, also dist/Drift.zip for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(cat VERSION)
APP=dist/Drift.app
MIN_MACOS=14.0

echo "→ Building"
args=(-c release --triple "arm64-apple-macosx$MIN_MACOS")
swift build "${args[@]}"
binary="$(swift build "${args[@]}" --show-bin-path)/Drift"

echo "→ Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$binary" "$APP/Contents/MacOS/Drift"
cp -R Resources/Fonts "$APP/Contents/Resources/Fonts"
sed "s/__VERSION__/$VERSION/g" Packaging/Info.plist > "$APP/Contents/Info.plist"

# The icon is rendered by the app's own shader.
if [[ ! -f Packaging/AppIcon.icns || "${REDRAW_ICON:-}" == 1 ]]; then
  echo "→ Rendering icon"
  tmp=$(mktemp -d)
  iconset="$tmp/AppIcon.iconset"
  mkdir -p "$iconset"
  "$APP/Contents/MacOS/Drift" --render-icon "$tmp/icon.png"
  for size in 16 32 128 256 512; do
    sips -z $size $size "$tmp/icon.png" --out "$iconset/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$tmp/icon.png" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$iconset" -o Packaging/AppIcon.icns
  rm -rf "$tmp"
fi
cp Packaging/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

echo "→ Signing (ad hoc)"
codesign --force --sign - --timestamp=none "$APP"

if [[ "${1:-}" == "--zip" ]]; then
  rm -f dist/Drift.zip
  ditto -c -k --keepParent "$APP" dist/Drift.zip
  echo "✓ dist/Drift.zip"
fi
echo "✓ $APP ($VERSION)"

#!/usr/bin/env bash
# Builds dist/Duskbloom.app: an Apple Silicon, ad-hoc signed app bundle.
# With --zip, also dist/Duskbloom.zip for a GitHub release, and
# dist/Lull.zip, the bridge that moves Lull 1.2 and earlier to Duskbloom.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(cat VERSION)
APP=dist/Duskbloom.app
MIN_MACOS=14.0

echo "→ Building"
args=(-c release --triple "arm64-apple-macosx$MIN_MACOS")
swift build "${args[@]}"
binary="$(swift build "${args[@]}" --show-bin-path)/Duskbloom"

echo "→ Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$binary" "$APP/Contents/MacOS/Duskbloom"
cp -R Resources/Fonts "$APP/Contents/Resources/Fonts"
sed "s/__VERSION__/$VERSION/g" Packaging/Info.plist > "$APP/Contents/Info.plist"

# The icon is rendered by the app's own shader.
if [[ ! -f Packaging/AppIcon.icns || "${REDRAW_ICON:-}" == 1 ]]; then
  echo "→ Rendering icon"
  tmp=$(mktemp -d)
  iconset="$tmp/AppIcon.iconset"
  mkdir -p "$iconset"
  "$APP/Contents/MacOS/Duskbloom" --render-icon "$tmp/icon.png"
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
  rm -f dist/Duskbloom.zip
  ditto -c -k --keepParent "$APP" dist/Duskbloom.zip
  echo "✓ dist/Duskbloom.zip"

  # Duskbloom was called Lull, and Lull's updater only installs a Lull.app
  # with Lull's bundle ID. So the bridge is this same program labelled as
  # Lull, with Duskbloom.app inside: opened as Lull, it installs Duskbloom
  # and removes itself (see Migration.swift).
  echo "→ Assembling the bridge, dist/Lull.zip"
  bridge=dist/bridge/Lull.app
  rm -rf dist/bridge dist/Lull.zip
  mkdir -p "$bridge/Contents/MacOS" "$bridge/Contents/Resources" "$bridge/Contents/Library"
  cp "$binary" "$bridge/Contents/MacOS/Duskbloom"
  cp Packaging/AppIcon.icns "$bridge/Contents/Resources/AppIcon.icns"
  cp "$APP/Contents/Info.plist" "$bridge/Contents/Info.plist"
  plutil -replace CFBundleIdentifier -string com.krisnemeth.lull "$bridge/Contents/Info.plist"
  plutil -replace CFBundleName -string Lull "$bridge/Contents/Info.plist"
  plutil -replace CFBundleDisplayName -string Lull "$bridge/Contents/Info.plist"
  ditto "$APP" "$bridge/Contents/Library/Duskbloom.app"
  codesign --force --sign - --timestamp=none "$bridge"
  # Lull's updater checks it this way before installing it.
  codesign --verify --deep --strict "$bridge"
  (cd dist/bridge && ditto -c -k --keepParent Lull.app ../Lull.zip)
  rm -rf dist/bridge
  echo "✓ dist/Lull.zip"
fi
echo "✓ $APP ($VERSION)"

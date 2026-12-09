#!/usr/bin/env bash
# Builds dist/Duskbloom.dmg: the usual Mac installer window, with Duskbloom on the
# left, Applications on the right and the background saying to drag one
# onto the other. Uses only macOS's own tools; Finder lays out the window,
# so the first run may ask to let Terminal control Finder.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=dist/Duskbloom.app
DMG=dist/Duskbloom.dmg
VOLUME=Duskbloom
# Window content size and icon centres: these match dmg-background.py.
WIDTH=660 HEIGHT=420 APP_X=180 APPS_X=480 ICON_Y=235

[[ -d $APP ]] || ./scripts/build.sh

tmp=$(mktemp -d)
mount=""
cleanup() {
  [[ -n $mount ]] && hdiutil detach "$mount" -quiet -force 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT

echo "→ Staging"
stage="$tmp/stage"
mkdir -p "$stage/.background"
ditto "$APP" "$stage/Duskbloom.app"
SetFile -a E "$stage/Duskbloom.app"  # label it "Duskbloom", not "Duskbloom.app"
ln -s /Applications "$stage/Applications"
cp Packaging/DMGBackground.tiff "$stage/.background/background.tiff"
cp Packaging/AppIcon.icns "$stage/.VolumeIcon.icns"

echo "→ Laying out the window"
hdiutil create -quiet -volname "$VOLUME" -srcfolder "$stage" -fs HFS+ -format UDRW -ov "$tmp/rw.dmg"
mount=$(hdiutil attach -readwrite -noverify -noautoopen "$tmp/rw.dmg" | awk -F'\t' '/\/Volumes\// { print $NF }')
SetFile -a C "$mount"  # use .VolumeIcon.icns as the disk's icon

osascript <<OSA
tell application "Finder"
  tell disk "$(basename "$mount")"
    open
    delay 1
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    -- The bounds include the title bar.
    set bounds of container window to {200, 120, 200 + $WIDTH, 120 + $HEIGHT + 28}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 13
    set background picture of opts to file ".background:background.tiff"
    set position of item "Duskbloom.app" of container window to {$APP_X, $ICON_Y}
    set position of item "Applications" of container window to {$APPS_X, $ICON_Y}
    update without registering applications
    delay 1
    close
  end tell
end tell
OSA

rm -rf "$mount/.fseventsd"
sync
hdiutil detach "$mount" -quiet
mount=""

echo "→ Compressing"
hdiutil convert -quiet "$tmp/rw.dmg" -format UDZO -imagekey zlib-level=9 -ov -o "$DMG"
echo "✓ $DMG ($(du -h "$DMG" | cut -f1 | tr -d ' '))"

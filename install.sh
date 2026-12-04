#!/usr/bin/env bash
# Installs the latest Lull release:
#   curl -fsSL https://raw.githubusercontent.com/krisnemeth/lull/main/install.sh | bash
set -euo pipefail

REPO="krisnemeth/lull"
URL="https://github.com/$REPO/releases/latest/download/Lull.zip"

if [[ "$(uname)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "Lull needs a Mac with Apple silicon (M1 or later)." >&2
  exit 1
fi
if [[ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Lull needs macOS 14 Sonoma or later." >&2
  exit 1
fi

DEST="/Applications"
[[ -w "$DEST" ]] || DEST="$HOME/Applications"
mkdir -p "$DEST"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Lull…"
curl -fsSL "$URL" -o "$tmp/Lull.zip"
ditto -x -k "$tmp/Lull.zip" "$tmp"

pkill -x Lull 2>/dev/null || true
# Lull was called Drift before 0.2.1.
pkill -x Drift 2>/dev/null || true
rm -rf "$DEST/Drift.app"
rm -rf "$DEST/Lull.app"
ditto "$tmp/Lull.app" "$DEST/Lull.app"
# Downloaded with curl, so there's normally no quarantine flag; clear it anyway.
xattr -dr com.apple.quarantine "$DEST/Lull.app" 2>/dev/null || true

open "$DEST/Lull.app"
echo "✓ Installed to $DEST/Lull.app. Look for the drop icon in your menu bar."

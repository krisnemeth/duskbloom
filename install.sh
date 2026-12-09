#!/usr/bin/env bash
# Installs the latest Duskbloom release:
#   curl -fsSL https://raw.githubusercontent.com/krisnemeth/duskbloom/main/install.sh | bash
set -euo pipefail

REPO="krisnemeth/duskbloom"
URL="https://github.com/$REPO/releases/latest/download/Duskbloom.zip"

if [[ "$(uname)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "Duskbloom needs a Mac with Apple silicon (M1 or later)." >&2
  exit 1
fi
if [[ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Duskbloom needs macOS 14 Sonoma or later." >&2
  exit 1
fi

DEST="/Applications"
[[ -w "$DEST" ]] || DEST="$HOME/Applications"
mkdir -p "$DEST"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Duskbloom…"
curl -fsSL "$URL" -o "$tmp/Duskbloom.zip"
ditto -x -k "$tmp/Duskbloom.zip" "$tmp"

pkill -x Duskbloom 2>/dev/null || true
# Duskbloom was called Drift before 0.2.1. It was Lull until 1.3.0: Duskbloom
# quits Lull, takes its settings and removes it when it opens.
pkill -x Drift 2>/dev/null || true
rm -rf "$DEST/Drift.app"
rm -rf "$DEST/Duskbloom.app"
ditto "$tmp/Duskbloom.app" "$DEST/Duskbloom.app"
# Downloaded with curl, so there's normally no quarantine flag; clear it anyway.
xattr -dr com.apple.quarantine "$DEST/Duskbloom.app" 2>/dev/null || true

open "$DEST/Duskbloom.app"
echo "✓ Installed to $DEST/Duskbloom.app. Look for its icon in your menu bar."

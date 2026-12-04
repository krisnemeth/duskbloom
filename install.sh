#!/usr/bin/env bash
# Installs the latest Drift release:
#   curl -fsSL https://raw.githubusercontent.com/krisnemeth/drift/main/install.sh | bash
set -euo pipefail

REPO="krisnemeth/drift"
URL="https://github.com/$REPO/releases/latest/download/Drift.zip"

if [[ "$(uname)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "Drift needs a Mac with Apple silicon (M1 or later)." >&2
  exit 1
fi
if [[ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Drift needs macOS 14 Sonoma or later." >&2
  exit 1
fi

DEST="/Applications"
[[ -w "$DEST" ]] || DEST="$HOME/Applications"
mkdir -p "$DEST"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Drift…"
curl -fsSL "$URL" -o "$tmp/Drift.zip"
ditto -x -k "$tmp/Drift.zip" "$tmp"

pkill -x Drift 2>/dev/null || true
rm -rf "$DEST/Drift.app"
ditto "$tmp/Drift.app" "$DEST/Drift.app"
# Downloaded with curl, so there's normally no quarantine flag; clear it anyway.
xattr -dr com.apple.quarantine "$DEST/Drift.app" 2>/dev/null || true

open "$DEST/Drift.app"
echo "✓ Installed to $DEST/Drift.app. Look for the drop icon in your menu bar."

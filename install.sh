#!/usr/bin/env bash
#
# Dig installer — run on the target Mac:
#
#   curl -fsSL https://raw.githubusercontent.com/lewisbaileyxyz/dig/main/install.sh | bash
#
# Downloads the latest Dig.app, drops it in /Applications (or ~/Applications
# if that's not writable), and clears the Gatekeeper quarantine flag so it opens
# without the "unidentified developer" wall — no Apple Developer account needed.
set -euo pipefail

REPO="lewisbaileyxyz/dig"
ASSET="Dig.app.zip"
URL="https://github.com/$REPO/releases/latest/download/$ASSET"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Dig is macOS-only." >&2
  exit 1
fi

DEST="/Applications"
if [[ ! -w "$DEST" ]]; then
  DEST="$HOME/Applications"
  mkdir -p "$DEST"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "→ Downloading Dig…"
curl -fL --progress-bar "$URL" -o "$TMP/$ASSET"

echo "→ Installing to $DEST/Dig.app…"
rm -rf "$DEST/Dig.app"
ditto -x -k "$TMP/$ASSET" "$DEST"

echo "→ Clearing quarantine…"
xattr -dr com.apple.quarantine "$DEST/Dig.app" 2>/dev/null || true

echo "✓ Installed. Launch it with:"
echo "    open \"$DEST/Dig.app\""

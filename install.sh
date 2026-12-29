#!/usr/bin/env bash
#
# Dig installer — run on the target Mac:
#
#   curl -fsSL https://raw.githubusercontent.com/lewisbaileyxyz/dig/main/install.sh | bash
#
# Downloads the latest Dig.app, checks it arrived intact, puts it in
# /Applications (or ~/Applications if that's not writable), and clears the
# Gatekeeper quarantine flag so it opens without the "unidentified developer"
# wall — no Apple Developer account needed. Your library (~/.music-db) is never
# touched, and the Dig you already have is only replaced once the new one is ready.
set -euo pipefail

main() {   # wrapped, so a half-downloaded script does nothing
  local repo="lewisbaileyxyz/dig" asset="Dig.app.zip"
  local url="${DIG_URL:-https://github.com/$repo/releases/latest/download}"

  [[ "$(uname -s)" == "Darwin" ]] || { echo "Dig is macOS-only." >&2; exit 1; }
  [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" == "1" ]] \
    || { echo "Dig needs an Apple Silicon Mac (M1 or newer)." >&2; exit 1; }
  [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ]] \
    || { echo "Dig needs macOS 13 or later." >&2; exit 1; }

  local dest="${DIG_DEST:-/Applications}"
  if [[ ! -w "$dest" ]]; then
    dest="$HOME/Applications"
    mkdir -p "$dest"
  fi
  if pgrep -f "^$dest/Dig.app/Contents/MacOS/Dig" >/dev/null; then
    echo "Dig is open. Quit it, then run this again." >&2
    exit 1
  fi

  TMP="$(mktemp -d)"
  NEW="$dest/.Dig.new.$$"
  trap 'rm -rf "$TMP" "$NEW"' EXIT

  echo "→ Downloading Dig…"
  curl -fL --progress-bar "$url/$asset" -o "$TMP/$asset"
  curl -fsSL "$url/$asset.sha256" -o "$TMP/$asset.sha256"

  echo "→ Checking the download…"
  ( cd "$TMP" && shasum -a 256 -c "$asset.sha256" >/dev/null 2>&1 ) \
    || { echo "The download didn't arrive intact. Nothing was changed; please try again." >&2; exit 1; }
  mkdir "$NEW"
  ditto -x -k "$TMP/$asset" "$NEW"
  codesign --verify --deep --strict "$NEW/Dig.app" 2>/dev/null \
    || { echo "The app failed its integrity check. Nothing was changed; please try again." >&2; exit 1; }

  echo "→ Installing to $dest/Dig.app…"
  xattr -dr com.apple.quarantine "$NEW/Dig.app" 2>/dev/null || true
  rm -rf "$dest/Dig.app"
  mv "$NEW/Dig.app" "$dest/Dig.app"

  echo "✓ Installed. Launch it with:"
  echo "    open \"$dest/Dig.app\""
}

main

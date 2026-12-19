#!/usr/bin/env bash
# Exports Akatekin for macOS, Windows, Linux and the web (iPhone/iPad/Android browsers) into dist/*.zip.
# Usage: ./package.sh [macos|windows|linux|web ...]   (default: all)
# Env: GODOT=/path/to/godot  (default: godot on PATH, else /Applications/Godot.app)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME="$ROOT/game"
DIST="$ROOT/dist"

if [ -n "${GODOT:-}" ]; then
  :
elif command -v godot >/dev/null 2>&1; then
  GODOT="$(command -v godot)"
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
  GODOT=/Applications/Godot.app/Contents/MacOS/Godot
else
  echo "Godot not found; set GODOT=/path/to/godot" >&2
  exit 1
fi

[ -f "$GAME/project.godot" ] || { echo "Missing $GAME/project.godot" >&2; exit 1; }
[ -f "$GAME/export_presets.cfg" ] || { echo "Missing $GAME/export_presets.cfg" >&2; exit 1; }

VERSION="$("$GODOT" --version | head -n 1)"
case "$VERSION" in
  4.8.*) ;;
  *) echo "Expected Godot 4.8, found $VERSION" >&2; exit 1 ;;
esac
TEMPLATE_VERSION="$(printf '%s' "$VERSION" | cut -d. -f1-3)"
TEMPLATE_VERSION="${TEMPLATE_VERSION%.official}"
case "$(uname -s)" in
  Darwin) TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates/$TEMPLATE_VERSION" ;;
  *) TEMPLATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$TEMPLATE_VERSION" ;;
esac
[ -d "$TEMPLATE_DIR" ] || { echo "Export templates missing: $TEMPLATE_DIR" >&2; exit 1; }

TARGETS=("$@")
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(macos windows linux web)

mkdir -p "$DIST"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/akatekin-pack.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

echo "Importing project"
"$GODOT" --headless --path "$GAME" --import >/dev/null 2>&1 || true

export_preset() {
  "$GODOT" --headless --path "$GAME" --export-release "$1" "$2"
  [ -e "$2" ] || { echo "Export failed: $2 not created" >&2; exit 1; }
}

replace() { mv -f "$1" "$2"; }

pack_macos() {
  local out="$WORK/Akatekin-macOS.zip"
  export_preset "macOS" "$out"
  mkdir "$WORK/macos-check"
  ditto -x -k "$out" "$WORK/macos-check"
  local app
  app="$(find "$WORK/macos-check" -maxdepth 1 -name '*.app' | head -n 1)"
  [ -n "$app" ] || { echo "No .app inside macOS zip" >&2; exit 1; }
  codesign --verify --deep --strict "$app"
  echo "macOS archs: $(lipo -archs "$app/Contents/MacOS/"* | head -n 1)"
  replace "$out" "$DIST/Akatekin-macOS.zip"
}

pack_dir() {
  local preset="$1" name="$2" binary="$3" folder="Akatekin-$2"
  mkdir -p "$WORK/$name/$folder"
  export_preset "$preset" "$WORK/$name/$folder/$binary"
  chmod +x "$WORK/$name/$folder/$binary"
  (cd "$WORK/$name" && zip -q -X -r "$WORK/Akatekin-$name.zip" "$folder" -x '*.console.exe')
  replace "$WORK/Akatekin-$name.zip" "$DIST/Akatekin-$name.zip"
}

# Web: a folder to upload to any https host (itch.io, GitHub Pages, Netlify). Single-threaded, so no special headers.
pack_web() {
  mkdir -p "$WORK/web/Akatekin-Web"
  export_preset "Web" "$WORK/web/Akatekin-Web/index.html"
  (cd "$WORK/web/Akatekin-Web" && zip -q -X -r "$WORK/Akatekin-Web.zip" .)
  replace "$WORK/Akatekin-Web.zip" "$DIST/Akatekin-Web.zip"
  rm -rf "$DIST/web"
  cp -R "$WORK/web/Akatekin-Web" "$DIST/web"
}

for target in "${TARGETS[@]}"; do
  case "$target" in
    macos) pack_macos ;;
    windows) pack_dir "Windows" "Windows" "Akatekin.exe" ;;
    linux) pack_dir "Linux" "Linux" "Akatekin.x86_64" ;;
    web) pack_web ;;
    *) echo "Unknown target: $target (use macos, windows, linux, web)" >&2; exit 1 ;;
  esac
done

ls -l "$DIST"/Akatekin-*.zip

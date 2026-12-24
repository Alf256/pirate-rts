#!/usr/bin/env bash
# Produit build/LesFreresDeLaCote.exe, sous Linux. Le premier appel télécharge
# 1,4 Go de modèles d'export Godot, dont seul celui de Windows est gardé.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=4.8-stable
SHA512=1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307

grep -q "^VERSION=$VERSION\$" scripts/godot.sh || {
  echo "La version de Godot diffère entre godot.sh et export_windows.sh." >&2
  exit 1
}

templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${VERSION/-/.}"
template=windows_release_x86_64.exe
if [ ! -f "$templates/$template" ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  archive=Godot_v${VERSION}_export_templates.tpz
  curl -fsSL --retry 3 -o "$tmp/$archive" \
    "https://github.com/godotengine/godot/releases/download/$VERSION/$archive"
  (cd "$tmp" && echo "$SHA512  $archive" | sha512sum -c -)
  mkdir -p "$templates"
  unzip -qj "$tmp/$archive" "templates/$template" -d "$tmp"
  mv "$tmp/$template" "$templates/$template"
  rm -rf "$tmp"
fi

# La version exportée contient le commit. Le fichier d'origine est remis après.
backup=$(mktemp)
cp project.godot "$backup"
trap 'cp "$backup" project.godot; rm -f "$backup"' EXIT
sed -i -E "s/^(config\/version=\"[^\"+]*)\"/\1+$(git rev-parse --short=7 HEAD)\"/" project.godot
grep '^config/version' project.godot

mkdir -p build
rm -f build/LesFreresDeLaCote.exe
scripts/godot.sh --headless --import
scripts/godot.sh --headless --export-release Windows build/LesFreresDeLaCote.exe
# Godot peut signaler une erreur d'export sans échouer.
[ -s build/LesFreresDeLaCote.exe ] || { echo "Aucun fichier produit." >&2; exit 1; }
ls -lh build/LesFreresDeLaCote.exe

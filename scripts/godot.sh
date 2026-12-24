#!/usr/bin/env bash
# Lance la version de Godot fixée pour le projet et l'installe au premier appel.
# Fonctionne sous Linux et sous Windows avec Git Bash.
set -euo pipefail

VERSION=4.8-stable

case "$(uname -s)" in
  Linux)
    archive=Godot_v${VERSION}_linux.x86_64.zip
    binary=Godot_v${VERSION}_linux.x86_64
    sha512=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
    ;;
  MINGW* | MSYS*)
    archive=Godot_v${VERSION}_win64.exe.zip
    binary=Godot_v${VERSION}_win64_console.exe
    sha512=77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a
    ;;
  *)
    echo "Système non pris en charge : $(uname -s)" >&2
    exit 1
    ;;
esac

cache="${XDG_CACHE_HOME:-$HOME/.cache}/pirate-rts"
dir="$cache/godot-$VERSION"

if [ ! -f "$dir/$binary" ]; then
  echo "Installation de Godot $VERSION dans $dir" >&2
  mkdir -p "$cache"
  # Dossier propre à cet appel : plusieurs agents peuvent installer en même temps.
  tmp=$(mktemp -d "$cache/install.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --retry 3 -o "$tmp/$archive" \
    "https://github.com/godotengine/godot/releases/download/$VERSION/$archive"
  (cd "$tmp" && echo "$sha512  $archive" | sha512sum -c - >&2)
  mkdir "$tmp/godot"
  if command -v unzip >/dev/null; then
    unzip -q "$tmp/$archive" -d "$tmp/godot"
  else
    # Git Bash n'a pas unzip, mais le tar de Windows ouvre les zip.
    (cd "$tmp/godot" && "$SYSTEMROOT/System32/tar.exe" -xf "../$archive")
  fi
  chmod +x "$tmp/godot/$binary"
  mv -T "$tmp/godot" "$dir" 2>/dev/null || [ -f "$dir/$binary" ]
  rm -rf "$tmp"
  trap - EXIT
fi

exec "$dir/$binary" "$@"

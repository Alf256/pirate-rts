#!/usr/bin/env bash
# Lance le jeu. Les arguments sont transmis à Godot.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d .godot ] || scripts/godot.sh --headless --import
scripts/godot.sh "$@"

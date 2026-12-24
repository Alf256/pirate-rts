#!/usr/bin/env bash
# Lance le jeu. Les arguments sont transmis à Godot.
set -euo pipefail
cd "$(dirname "$0")/.."

# Le même commit donne la même version que le .exe, donc on peut jouer ensemble.
# Un code modifié localement est signalé : il pourrait se comporter autrement.
PIRATE_RTS_COMMIT=$(git rev-parse --short=7 HEAD)
if [ -n "$(git status --porcelain -- sim net game ui project.godot)" ]; then
  PIRATE_RTS_COMMIT+=-modifié
fi
export PIRATE_RTS_COMMIT

# Sans import, Godot ignore les classes ajoutées par un git pull. Inutile si rien
# n'a changé depuis le dernier import d'un code sans modification.
stamp=.godot/imported_commit
changes=$(git status --porcelain)
if [ -n "$changes" ] || [ "$(cat "$stamp" 2>/dev/null)" != "$(git rev-parse HEAD)" ]; then
  echo "Préparation du jeu…" >&2
  rm -f "$stamp"
  log=$(mktemp)
  scripts/godot.sh --headless --import >"$log" 2>&1 || { cat "$log" >&2; exit 1; }
  rm -f "$log"
  [ -n "$changes" ] || git rev-parse HEAD >"$stamp"
fi

exec scripts/godot.sh "$@"

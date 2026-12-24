#!/usr/bin/env bash
# Lance les tests sans écran. Sans argument : tous. Sinon : les fichiers ou
# dossiers donnés, par exemple `scripts/test.sh test/sim/movement_test.gd`.
set -euo pipefail
cd "$(dirname "$0")/.."

[ $# -gt 0 ] || set -- test
targets=()
for path in "$@"; do
  [ -e "$path" ] || { echo "Introuvable : $path" >&2; exit 1; }
  targets+=(-a "res://$path")
done

log=$(mktemp)
trap 'rm -f "$log"' EXIT

# L'import enregistre les classes ; Godot signale les scripts invalides sans
# échouer, d'où la recherche dans sa sortie.
scripts/godot.sh --headless --import 2>&1 | tee "$log"
if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$log" >/dev/null; then
  echo "Un script ou une scène est invalide." >&2
  exit 1
fi

scripts/godot.sh --headless -s -d --remote-debug tcp://127.0.0.1:0 \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -c "${targets[@]}"

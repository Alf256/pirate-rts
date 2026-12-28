#!/usr/bin/env bash
# Lance les tests sans écran. Sans argument : tous. Sinon : les fichiers ou
# dossiers donnés, par exemple `scripts/test.sh test/sim/movement_test.gd`.
# `scripts/test.sh --lot 2/6` : le deuxième de six lots, à lancer en même temps.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = --lot ]; then
  number=${2%/*} count=${2#*/}
  # Les plus longs d'abord, chacun dans le lot le moins chargé. Un fichier nouveau et
  # rapide n'a rien à déclarer ici.
  set -- $(
    find test -name '*_test.gd' | awk '
      BEGIN {
        # Secondes mesurées sur GitHub le 28/12/2026, sur une machine lente ; 4 pour les autres.
        long["test/full_match/full_match_test.gd"] = 426
        long["test/full_match/peaceful_match_test.gd"] = 290
        long["test/sim/navigation_test.gd"] = 82
        long["test/sim/upgrade_test.gd"] = 76
        long["test/game/main_scene_test.gd"] = 62
        long["test/game/minimap_test.gd"] = 47
        long["test/sim/trading_post_test.gd"] = 45
        long["test/bots/computer_player_test.gd"] = 43
        long["test/sim/sea_quest_test.gd"] = 41
        long["test/sim/farm_extension_test.gd"] = 39
        long["test/sim/port_level_test.gd"] = 38
        long["test/sim/reserve_test.gd"] = 38
        long["test/sim/ship_class_test.gd"] = 31
        long["test/sim/road_test.gd"] = 31
        long["test/net/net_session_test.gd"] = 30
        long["test/sim/exploitation_test.gd"] = 23
        long["test/game/farm_work_test.gd"] = 23
        long["test/game/fog_display_test.gd"] = 22
        long["test/sim/trial_test.gd"] = 22
        long["test/sim/ship_duel_test.gd"] = 21
        long["test/sim/regrowth_test.gd"] = 20
      }
      { print ($0 in long ? long[$0] : 4), $0 }
    ' | LC_ALL=C sort -k1,1nr -k2 | awk -v n="$number" -v c="$count" '
      {
        best = 1
        for (lot = 2; lot <= c; lot++) if (load[lot] < load[best]) best = lot
        load[best] += $1
        if (best == n) print $2
      }
    '
  )
fi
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

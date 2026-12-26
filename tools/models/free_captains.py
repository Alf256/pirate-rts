"""Capitaines de navire de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`.

Deux par fichier : `captain_0` pour un navire ordinaire, `captain_1`, plus riche, pour le navire amiral.
"""
import sys
from functools import partial
from pathlib import Path

from free_people import GOLD, build
from free_soldiers import BLACK_LEATHER, GILT, LINEN, PIRATE_HAT, RED, ROYAL, SPANISH_HAT, officer

SIDE = 512
WINE = (0.42, 0.08, 0.08)
IVORY = (0.90, 0.88, 0.82)
NIGHT = (0.10, 0.10, 0.12)


def captain(d, coat, **options):
    officer(d, coat, has_epaulettes=False, **options)


def admiral(d, coat, plume, cape, is_ragged=False, **options):
    """Épaulettes, grande cape doublée et plume au chapeau."""
    officer(d, coat, **options)
    d.plume(plume)
    d.cape(*cape, is_ragged=is_ragged)


CAPTAINS = {
    'french': (
        partial(captain, coat=ROYAL, hat=GILT),
        partial(admiral, coat=ROYAL, scarf=IVORY, hat=GILT, plume=IVORY, cape=((0.10, 0.16, 0.44), GOLD)),
    ),
    'spanish': (
        partial(captain, coat=WINE, is_bearded=True, boots=(0.20, 0.13, 0.10), hat=SPANISH_HAT, white=(0.84, 0.74, 0.52)),
        partial(admiral, coat=NIGHT, is_bearded=True, hat=SPANISH_HAT, plume=RED, cape=(RED, GOLD), white=(0.84, 0.74, 0.52)),
    ),
    'pirate': (
        partial(captain, coat=(0.30, 0.17, 0.11), is_bearded=True, boots=(0.13, 0.11, 0.10), hat=PIRATE_HAT, white=(0.78, 0.70, 0.55)),
        partial(
            admiral, coat=NIGHT, is_bearded=True, boots=(0.13, 0.11, 0.10), hat=PIRATE_HAT, plume=RED,
            cape=((0.52, 0.08, 0.08), NIGHT), is_ragged=True, white=(0.55, 0.10, 0.09),
        ),
    ),
    'english': (
        partial(captain, coat=RED, hat=GILT),
        partial(admiral, coat=RED, scarf=LINEN, boots=BLACK_LEATHER, hat=GILT, plume=IVORY, cape=((0.10, 0.13, 0.30), IVORY)),
    ),
}


if __name__ == '__main__':
    models, kits = Path(sys.argv[1]), Path('tools/models/kits')
    for camp in sys.argv[2:] or CAPTAINS:
        figures = [
            (dress, tool, [(f'captain_{rank}', 0, rank * 2)])
            for rank, (dress, tool) in enumerate(zip(CAPTAINS[camp], (None, 'admiral')))
        ]
        build(f'captains_{camp}', figures, models, kits / 'kit_captains.glb', SIDE, 'sailors', is_soldier=False, detail=0.8)

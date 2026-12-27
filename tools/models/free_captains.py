"""Capitaines de navire de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`.

Deux par fichier : `captain_0` pour un navire ordinaire, `captain_1`, plus riche, pour le navire amiral.
"""
import sys
from functools import partial
from pathlib import Path

from free_people import GOLD, SHOES, build
from free_soldiers import GILT, LINEN, PIRATE_HAT, RED, ROYAL, SPANISH_HAT, face

SIDE = 512
WINE = (0.42, 0.08, 0.08)
IVORY = (0.90, 0.88, 0.82)
NIGHT = (0.11, 0.11, 0.14)
LEATHER = (0.30, 0.18, 0.10)
BRASS = (0.72, 0.54, 0.22)


def captain(d, coat, facing, waistcoat, breeches=IVORY, stockings=IVORY, hat=None, belt=LEATHER, is_bearded=False):
    """Justaucorps galonné d'or, baudrier de cuir et tricorne."""
    d.long_coat(coat, facing, waistcoat, breeches)
    d.stockings(stockings)
    d.wear(SHOES)
    d.baldric(belt, wide=0.018)
    d.stock()
    face(d, LINEN, is_bearded)
    d.tricorne(0.235, **(hat or GILT))


def admiral(d, plume, cape, is_ragged=False, **options):
    """Une grande cape doublée et une plume au chapeau."""
    captain(d, belt=BRASS, **options)
    d.plume(plume)
    d.cape(*cape, is_ragged=is_ragged)


CAPTAINS = {
    'french': (
        partial(captain, coat=ROYAL, facing=IVORY, waistcoat=IVORY),
        partial(admiral, coat=ROYAL, facing=BRASS, waistcoat=RED, plume=IVORY, cape=((0.10, 0.16, 0.44), GOLD)),
    ),
    'spanish': (
        partial(captain, coat=WINE, facing=(0.74, 0.50, 0.16), waistcoat=(0.84, 0.74, 0.52), breeches=NIGHT, is_bearded=True, hat=SPANISH_HAT),
        partial(
            admiral, coat=NIGHT, facing=BRASS, waistcoat=RED, breeches=NIGHT, stockings=RED, is_bearded=True,
            hat=SPANISH_HAT, plume=RED, cape=(RED, GOLD),
        ),
    ),
    'pirate': (
        partial(
            captain, coat=(0.30, 0.17, 0.11), facing=(0.45, 0.30, 0.16), waistcoat=(0.24, 0.30, 0.22),
            breeches=(0.36, 0.33, 0.24), stockings=(0.62, 0.56, 0.44), is_bearded=True, hat=PIRATE_HAT,
        ),
        partial(
            admiral, coat=NIGHT, facing=WINE, waistcoat=(0.55, 0.10, 0.09), breeches=NIGHT, stockings=(0.62, 0.56, 0.44),
            is_bearded=True, hat=PIRATE_HAT, plume=RED, cape=((0.52, 0.08, 0.08), NIGHT), is_ragged=True,
        ),
    ),
    'english': (
        partial(captain, coat=RED, facing=(0.10, 0.13, 0.30), waistcoat=IVORY),
        partial(admiral, coat=RED, facing=BRASS, waistcoat=IVORY, plume=IVORY, cape=((0.10, 0.13, 0.30), IVORY)),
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

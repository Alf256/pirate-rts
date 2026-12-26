"""Colons, marins et habitants de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`."""
import sys
import tempfile
from pathlib import Path

import bpy

from free_people import (
    GOLD, HANDS_PART, HEAD, JACKET, SHOES, TROUSERS, WEBBING, Dresser, dyed, exported, striped, warm,
)

ATLAS = Path('assets/models/atlas.jpg')
TOOLS = tuple(range(5, 20))
LINEN = (0.84, 0.79, 0.68)
BROWN = (0.40, 0.28, 0.18)
# Couleurs qui font reconnaître un camp de loin.
CAMPS = {
    'french': {'coat': (0.18, 0.29, 0.60), 'light': (0.42, 0.53, 0.74), 'cap': (0.16, 0.25, 0.55), 'trousers': [(0.78, 0.74, 0.65), BROWN, (0.36, 0.38, 0.44)]},
    'spanish': {'coat': (0.72, 0.40, 0.10), 'light': (0.80, 0.55, 0.20), 'cap': (0.62, 0.12, 0.09), 'trousers': [(0.52, 0.13, 0.10), BROWN, (0.58, 0.44, 0.27)]},
    'pirate': {'coat': (0.20, 0.17, 0.16), 'light': (0.42, 0.14, 0.13), 'cap': (0.60, 0.11, 0.10), 'trousers': [(0.29, 0.25, 0.21), (0.36, 0.33, 0.24), (0.24, 0.23, 0.25)]},
    'english': {'coat': (0.60, 0.13, 0.12), 'light': (0.66, 0.30, 0.26), 'cap': (0.22, 0.25, 0.36), 'trousers': [(0.72, 0.67, 0.57), BROWN, (0.38, 0.38, 0.40)]},
}


def body(d, trousers, is_bearded=False):
    d.wear(TROUSERS, change=dyed(trousers, 1.3))
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    if is_bearded:
        d.beard(warm)
    else:
        d.wear(HEAD, change=warm)


def farmer(d, camp, index):
    """Tunique matelassée aux couleurs du camp, chemise et chapeau de paille."""
    d.wear(JACKET, change=dyed(LINEN, 0.5))
    body(d, camp['trousers'][index % 3], index % 2 == 1)
    d.tunic(camp['light'] if index % 2 else camp['coat'])
    d.straw_hat(band=camp['cap'])


def craftsman(d, camp, index):
    """Chemise, bretelles de cuir et bonnet."""
    d.wear(JACKET, change=dyed(camp['light'], 0.5))
    body(d, camp['trousers'][index % 3], True)
    d.wear(WEBBING, change=dyed((0.36, 0.24, 0.14), 0.8))
    d.cap(camp['cap'], 1.18, 0.915)


def woman(d, camp, index):
    body(d, LINEN)
    d.under_skirt()
    d.dress(camp['light'], LINEN, camp['coat'])
    d.kerchief(camp['cap'])


def deckhand(d, camp, index):
    """Tricot à rayures et bonnet."""
    striped(d.wear(JACKET), LINEN, camp['coat'], 0.032)
    body(d, camp['trousers'][index % 3], index == 1)
    if index == 2:
        d.tricorne(0.215)
    else:
        d.cap(camp['cap'], 1.18 if index == 1 else 1.1)


def brute(d, camp, index):
    d.buccaneer()


FILES = {}
for name, camp in CAMPS.items():
    is_pirate = name == 'pirate'
    FILES[f'settlers_{name}'] = (camp, [farmer, craftsman, woman, brute if is_pirate else farmer], 0.5, 512)
    FILES[f'sailors_{name}'] = (camp, [deckhand, brute if is_pirate else deckhand, deckhand], 0.3, 256)


def build(name, folder, kits, scratch):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    camp, outfits, detail, side = FILES[name]
    figures = []
    for index, dress in enumerate(outfits):
        dresser = Dresser(folder, is_soldier=False, detail=detail)
        dress(dresser, camp, index)
        label, place = dresser.kit(kits / f'{name}.glb', index, TOOLS, ATLAS)
        figures.append((*dresser.done(label, side), place))
    exported(figures, name, side, scratch)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as made:
        for wanted in sys.argv[3:] or FILES:
            build(wanted, Path(sys.argv[1]), Path(sys.argv[2]), Path(made))

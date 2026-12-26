"""Soldats de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`."""
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np

import free_people as people
from free_people import (
    BUTTONS, HANDS_PART, HEAD, JACKET, SHOES, TROUSERS, WEBBING, Dresser, dyed, exported, is_blue, striped, warm,
)

ATLAS = Path('assets/models/atlas.jpg')
SIDE = 512
ARMS = (6, 7, 8, 11)
ROYAL = (0.16, 0.27, 0.62)
CREAM = (0.86, 0.82, 0.73)
RED = (0.62, 0.12, 0.10)


def fusilier(d, index):
    """Habit bleu à brandebourgs, basques longues, culotte blanche et tricorne."""
    d.wear(JACKET, change=dyed(ROYAL, 1.6, is_blue))
    d.wear(TROUSERS, change=lambda p: p * 1.08)
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    d.wear(WEBBING)
    d.buttons()
    if index % 2:
        d.beard(warm)
    else:
        d.wear(HEAD, change=warm)
    d.tricorne()


def french_officer(d, index):
    d.officer(ROYAL, boots=(0.16, 0.14, 0.13))
    d.wear(HANDS_PART, change=warm)
    d.wear(HEAD, change=warm)
    d.tricorne(0.235, trim=people.GOLD)


def french_soldier(d, index):
    d.officer(ROYAL, has_epaulettes=False, boots=(0.16, 0.14, 0.13))
    d.wear(HANDS_PART, change=warm)
    d.beard(warm)
    d.tricorne()


def halberdier(d, index):
    """Cuirasse, morion, manches et chausses rouges."""
    d.wear(JACKET, change=dyed(RED, 1.4, is_blue))
    d.wear(TROUSERS, change=dyed((0.55, 0.13, 0.10), 1.2))
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    d.breastplate()
    if index % 2:
        d.beard(warm)
    else:
        d.wear(HEAD, change=warm)
    d.morion()


def spanish_captain(d, index):
    d.officer((0.42, 0.08, 0.08), white=(0.84, 0.74, 0.52), boots=(0.20, 0.13, 0.10))
    d.wear(HANDS_PART, change=warm)
    d.beard(warm)
    d.tricorne(0.235, felt=(0.13, 0.08, 0.07), trim=people.GOLD, cockade=((0.8, 0.62, 0.2), (0.6, 0.1, 0.08)))


def buccaneer(d, index):
    d.buccaneer()


def pirate_captain(d, index):
    d.officer((0.11, 0.11, 0.12), white=(0.78, 0.70, 0.55), boots=(0.13, 0.11, 0.10))
    d.wear(HANDS_PART, change=warm)
    d.beard(warm)
    d.tricorne(0.235, felt=(0.09, 0.08, 0.08), trim=people.GOLD, cockade=((0.75, 0.7, 0.6), (0.5, 0.08, 0.08)))


def freebooter(d, index):
    """Tricot à rayures, culotte brune et bonnet."""
    striped(d.wear(JACKET), (0.84, 0.79, 0.68), (0.55, 0.12, 0.11))
    d.wear(TROUSERS, change=dyed((0.30, 0.25, 0.20), 1.2))
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    d.wear(WEBBING, change=dyed((0.34, 0.22, 0.13), 0.8))
    d.wear(HEAD, change=warm)
    d.cap((0.55, 0.10, 0.10), 1.12)


TROOPS = {
    'soldiers_french': [french_officer, fusilier, french_soldier],
    'soldiers_spanish': [spanish_captain, halberdier, halberdier],
    'soldiers_pirate': [buccaneer, pirate_captain, freebooter],
}


def build(name, folder, kits, scratch):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    figures = []
    for index, dress in enumerate(TROOPS[name]):
        dresser = Dresser(folder)
        dress(dresser, index)
        label, place = dresser.kit(kits / f'{name}.glb', index, ARMS, ATLAS)
        figures.append((*dresser.done(label, SIDE), place))
    exported(figures, name, SIDE, scratch)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as made:
        for wanted in sys.argv[3:] or TROOPS:
            build(wanted, Path(sys.argv[1]), Path(sys.argv[2]), Path(made))

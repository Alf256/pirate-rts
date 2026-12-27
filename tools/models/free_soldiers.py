"""Soldats de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`."""
import sys
from functools import partial
from pathlib import Path

import free_people as people
from free_people import (
    HANDS_PART, HEAD, JACKET, SHOES, TROUSERS, build, dyed, is_blue, warm, with_scarf,
)

SIDE = 512
# Part des triangles gardés : une unité reste sous 40 000.
DETAIL = 0.8
ROYAL = (0.16, 0.27, 0.62)
RED = (0.62, 0.12, 0.10)
SAFFRON = (0.74, 0.50, 0.16)
LINEN = (0.84, 0.79, 0.68)
BUFF = (0.80, 0.68, 0.44)
HIDE = (0.34, 0.22, 0.13)
BLACK_LEATHER = (0.16, 0.14, 0.13)


def face(d, scarf, is_bearded):
    d.wear(HANDS_PART, change=warm)
    if is_bearded:
        d.beard(warm)
    else:
        d.wear(HEAD, change=with_scarf(scarf))


def guardsman(d, coat, facing, waistcoat, breeches=(0.86, 0.83, 0.75), belt=(0.86, 0.80, 0.66), is_bearded=False, hat=None):
    """Justaucorps à larges parements, gilet, bas, baudrier et tricorne."""
    d.long_coat(coat, facing, waistcoat, breeches)
    d.stockings()
    d.wear(SHOES)
    if belt:
        d.baldric(belt)
    d.stock()
    face(d, LINEN, is_bearded)
    if hat != 'morion':
        d.tricorne(**(hat or {}))
    else:
        d.morion()


def officer(d, coat, scarf=LINEN, is_bearded=False, has_epaulettes=True, boots=BLACK_LEATHER, hat=None, **colors):
    """Grand habit galonné et bottes."""
    d.officer(coat, has_epaulettes=has_epaulettes, boots=boots, **colors)
    face(d, scarf, is_bearded)
    d.tricorne(0.235 if has_epaulettes else 0.215, **(hat or {}))


GILT = {'trim': people.GOLD}
SPANISH_HAT = {'felt': (0.13, 0.08, 0.07), 'trim': people.GOLD, 'cockade': ((0.8, 0.62, 0.2), (0.6, 0.1, 0.08))}
PIRATE_HAT = {'felt': (0.09, 0.08, 0.08), 'trim': people.GOLD, 'cockade': ((0.75, 0.7, 0.6), (0.5, 0.08, 0.08))}


def halberdier(d, sleeves=RED, hose=(0.55, 0.13, 0.10), is_bearded=False):
    """Cuirasse, morion, manches et chausses de couleur."""
    d.wear(JACKET, change=dyed(sleeves, 1.4, is_blue))
    d.wear(TROUSERS, change=dyed(hose, 1.2))
    d.wear(SHOES)
    d.breastplate()
    face(d, LINEN, is_bearded)
    d.morion()


def pikeman(d, coat=SAFFRON, facing=RED, breeches=(0.55, 0.13, 0.10), stockings=(0.84, 0.79, 0.68), is_bearded=False):
    """Cuirasse et morion par-dessus le justaucorps."""
    d.long_coat(coat, facing, facing, breeches, without=('shirt', 'cravat'))
    d.stockings(stockings)
    d.wear(SHOES)
    d.breastplate(1.1)
    d.stock()
    face(d, LINEN, is_bearded)
    d.morion()


def buccaneer(d):
    d.buccaneer()


def shirtsleeves(d, shirt, waistcoat, breeches, stockings, scarf=None, sash=None, is_bearded=False):
    """En manches de chemise : gilet, culotte, ceinture d'étoffe et foulard noué sur la tête."""
    d.long_coat(LINEN, LINEN, waistcoat, breeches, cravat=shirt, without=('coat', 'cravat', 'tabs'))
    d.under_shirt(shirt)
    d.stockings(stockings)
    d.wear(SHOES)
    if sash:
        d.sash(sash)
    face(d, LINEN, is_bearded)
    if scarf:
        d.headscarf(scarf)


def freebooter(d, belts=1, **outfit):
    """Un ou deux baudriers de cuir par-dessus la chemise."""
    shirtsleeves(d, **outfit)
    for side in (1, -1)[:belts]:
        d.baldric(HIDE, side)


def servant(d, is_bearded=False):
    """Servant d'une pièce : gilet bleu sur la chemise, foulard rouge."""
    shirtsleeves(d, LINEN, ROYAL, LINEN, LINEN, RED, RED, is_bearded)


def bomber(d, waistcoat=(0.22, 0.18, 0.17), scarf=(0.13, 0.12, 0.12)):
    """Artificier : gilet sombre, barbe, et un baril de poudre sur le dos."""
    shirtsleeves(d, (0.62, 0.55, 0.42), waistcoat, (0.36, 0.33, 0.24), (0.45, 0.38, 0.28), scarf, HIDE, True)
    d.straps(-0.185)


def brute(d):
    d.buccaneer()
    d.straps(-0.27)


def placed(places, *numbers):
    return [(f'soldier_{number}', *places[number]) for number in numbers]


# Deux rangs serrés pour une troupe, une bande éparse pour les pirates.
RANKS = [(1, -1.75), (1, 0), (1, 1.75), (-1.05, -1.75), (-1.05, 0), (-1.05, 1.75)]
BAND = [(1.45, -0.55), (0.7, 1.35), (0.25, -1.95), (-0.75, 0.15), (-1.25, 1.95), (-1.65, -1.25)]
SQUARE = [(1.05, -1.9), (1.05, 0), (1.05, 1.9), (-1.05, -1.9), (-1.05, 0), (-1.05, 1.9)]
# Le chef et trois servants autour de la pièce, puis la bande des artificiers.
CREW = [(-2.2, 1.45), (0.5, -2.05), (-1.3, -1.85), (0.2, 2.15)]
GANG = [(1.2, -0.7), (0.4, 1.55), (-0.75, -1.75), (-1.4, 0.45)]

TROOPS = {
    'soldiers_french': ('soldiers', [
        (partial(officer, coat=ROYAL, scarf=ROYAL, hat=GILT), 'musketeer', placed(RANKS, 1)),
        (partial(guardsman, coat=ROYAL, facing=RED, waistcoat=RED), 'musketeer', placed(RANKS, 0, 5)),
        (partial(guardsman, coat=ROYAL, facing=RED, waistcoat=RED, is_bearded=True, hat=GILT), 'musketeer', placed(RANKS, 2, 4)),
        (partial(guardsman, coat=ROYAL, facing=LINEN, waistcoat=LINEN, is_bearded=True), 'musketeer', placed(RANKS, 3)),
    ]),
    'soldiers_spanish': ('soldiers', [
        (partial(officer, coat=(0.42, 0.08, 0.08), is_bearded=True, boots=(0.20, 0.13, 0.10), hat=SPANISH_HAT, white=(0.84, 0.74, 0.52)), 'conquistador', placed(RANKS, 1)),
        (halberdier, 'conquistador', placed(RANKS, 0, 5)),
        (partial(halberdier, is_bearded=True), 'conquistador', placed(RANKS, 2, 4)),
        (partial(guardsman, coat=SAFFRON, facing=RED, waistcoat=RED, breeches=(0.55, 0.13, 0.10), is_bearded=True, hat='morion'), 'conquistador', placed(RANKS, 3)),
    ]),
    'soldiers_pirate': ('soldiers', [
        (buccaneer, 'buccaneer', placed(BAND, 0, 5)),
        (partial(
            guardsman, coat=(0.11, 0.11, 0.12), facing=(0.45, 0.08, 0.08), waistcoat=(0.45, 0.08, 0.08), breeches=(0.36, 0.33, 0.24),
            belt=HIDE, is_bearded=True, hat=PIRATE_HAT,
        ), 'buccaneer', placed(BAND, 1)),
        (partial(
            freebooter, shirt=LINEN, waistcoat=(0.42, 0.27, 0.15), breeches=(0.30, 0.25, 0.20), stockings=(0.72, 0.66, 0.54), scarf=RED, sash=RED,
        ), 'buccaneer', placed(BAND, 2, 4)),
        (partial(
            freebooter, belts=2, shirt=(0.70, 0.62, 0.46), waistcoat=(0.20, 0.26, 0.24), breeches=(0.36, 0.33, 0.24), stockings=(0.45, 0.38, 0.28),
            scarf=(0.16, 0.15, 0.16), sash=(0.72, 0.50, 0.16), is_bearded=True,
        ), 'buccaneer', placed(BAND, 3)),
    ]),
    'soldiers_english': ('soldiers', [
        (partial(officer, coat=RED, hat=GILT), 'musketeer', placed(RANKS, 1)),
        (partial(guardsman, coat=RED, facing=BUFF, waistcoat=BUFF), 'musketeer', placed(RANKS, 0, 2, 4)),
        (partial(guardsman, coat=RED, facing=BUFF, waistcoat=BUFF, is_bearded=True), 'musketeer', placed(RANKS, 3, 5)),
    ]),
    'gunners': ('gunners', [
        (partial(guardsman, coat=ROYAL, facing=RED, waistcoat=RED, hat=GILT), 'chief', placed(CREW, 0)),
        (servant, 'servant', placed(CREW, 1, 3)),
        (partial(servant, is_bearded=True), 'servant', placed(CREW, 2)),
    ]),
    'pikemen': ('pikemen', [
        (partial(pikeman, is_bearded=True), 'ensign', placed(SQUARE, 1, 3, 5)),
        (pikeman, 'pikeman', placed(SQUARE, 0, 2, 4)),
    ]),
    'bombers': ('bombers', [
        (brute, 'brute', placed(GANG, 0, 3)),
        (bomber, 'bomber', placed(GANG, 1)),
        (partial(bomber, waistcoat=(0.42, 0.12, 0.11), scarf=RED), 'bomber', placed(GANG, 2)),
    ]),
}


if __name__ == '__main__':
    models, kits = Path(sys.argv[1]), Path('tools/models/kits')
    for wanted in sys.argv[2:] or TROOPS:
        kit, figures = TROOPS[wanted]
        build(wanted, figures, models, kits / f'kit_{kit}.glb', SIDE, 'soldiers', detail=DETAIL)

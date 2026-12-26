"""Ouvriers, marins, habitants et figurants de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`."""
import sys
from functools import partial
from pathlib import Path

from free_people import (
    HANDS_PART, HEAD, JACKET, SHOES, TROUSERS, WEBBING, build, dyed, game, striped, warm, with_scarf,
)

LINEN = (0.84, 0.79, 0.68)
BROWN = (0.40, 0.28, 0.18)
# Couleurs qui font reconnaître un camp de loin.
CAMPS = {
    'french': {'coat': (0.18, 0.29, 0.60), 'light': (0.42, 0.53, 0.74), 'cap': (0.16, 0.25, 0.55), 'trousers': [(0.78, 0.74, 0.65), BROWN, (0.36, 0.38, 0.44)]},
    'spanish': {'coat': (0.72, 0.40, 0.10), 'light': (0.80, 0.55, 0.20), 'cap': (0.62, 0.12, 0.09), 'trousers': [(0.52, 0.13, 0.10), BROWN, (0.58, 0.44, 0.27)]},
    'pirate': {'coat': (0.20, 0.17, 0.16), 'light': (0.42, 0.14, 0.13), 'cap': (0.60, 0.11, 0.10), 'trousers': [(0.29, 0.25, 0.21), (0.36, 0.33, 0.24), (0.24, 0.23, 0.25)]},
    'english': {'coat': (0.60, 0.13, 0.12), 'light': (0.66, 0.30, 0.26), 'cap': (0.22, 0.25, 0.36), 'trousers': [(0.72, 0.67, 0.57), BROWN, (0.38, 0.38, 0.40)]},
}


def body(d, trousers, scarf, is_bearded=False):
    d.wear(TROUSERS, change=dyed(trousers, 1.3))
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    if is_bearded:
        d.beard(warm)
    else:
        d.wear(HEAD, change=with_scarf(scarf))


def farmer(d, camp, index):
    """Tunique matelassée aux couleurs du camp, chemise et chapeau de paille."""
    d.wear(JACKET, change=dyed(LINEN, 0.5))
    body(d, camp['trousers'][index % 3], camp['cap'], index % 2 == 1)
    d.tunic(camp['light'] if index % 2 else camp['coat'])
    d.straw_hat(band=camp['cap'])


def craftsman(d, camp, index, is_bearded=True):
    """Chemise, bretelles de cuir et bonnet."""
    d.wear(JACKET, change=dyed(camp['light'], 0.5))
    body(d, camp['trousers'][index % 3], camp['cap'], is_bearded)
    d.wear(WEBBING, change=dyed((0.36, 0.24, 0.14), 0.8))
    d.cap(camp['cap'], 1.18, 0.915)


def woman(d, camp):
    body(d, LINEN, LINEN)
    d.under_skirt()
    d.chemise(LINEN)
    d.dress(camp['light'], LINEN, camp['coat'])
    d.kerchief(camp['cap'])


def deckhand(d, camp, index, hat=None):
    """Tricot à rayures et bonnet."""
    striped(d.wear(JACKET), LINEN, camp['coat'], 0.032)
    body(d, camp['trousers'][index % 3], camp['cap'], index == 1)
    if hat == 'tricorne':
        d.tricorne(0.215)
    elif hat == 'straw':
        d.straw_hat(band=camp['cap'])
    else:
        d.cap(camp['cap'], 1.18, 0.915)


def brute(d, camp):
    d.buccaneer()


def merchant(d, camp):
    """Habit long sans épaulettes, bas clairs et tricorne."""
    d.officer(camp['coat'], has_epaulettes=False, boots=(0.20, 0.15, 0.12))
    d.wear(HANDS_PART, change=warm)
    d.wear(HEAD, change=with_scarf(LINEN))
    d.tricorne(0.215, cockade=(LINEN, camp['cap']))


def guard(d, camp):
    d.wear(JACKET, change=dyed(camp['coat'], 0.8))
    body(d, LINEN, LINEN, True)
    d.wear(WEBBING)
    d.tricorne(0.215, cockade=(LINEN, camp['cap']))


def fisher(d, camp):
    d.sit(SEATED_JOINTS)
    deckhand(d, camp, 2, 'straw')
    d.seated(SEAT)


def nobody(d, camp):
    """La poule est tout entière dans ses « outils »."""


# Assis : cuisses à plat, mollets pendants, les deux mains sur la canne. Les hanches descendent au niveau du ponton.
SEAT = 0.39
SEATED_JOINTS = {
    'rightArm': [game(0, 0.752, 0.112), game(-0.015, 0.625, 0.150), game(0.105, 0.578, 0.142)],
    'leftArm': [game(0, 0.752, -0.112), game(0.012, 0.622, -0.140), game(0.150, 0.615, -0.040)],
    'rightLeg': [game(0, 0.475, 0.058), game(0.225, 0.47, 0.075), game(0.24, 0.285, 0.078)],
    'leftLeg': [game(0, 0.475, -0.058), game(0.225, 0.47, -0.075), game(0.24, 0.285, -0.078)],
}

PLACES = [(1.15, -0.95), (0.75, 1.1), (-0.95, -0.7), (-1.2, 0.95)]


def labourers(camp, is_pirate):
    last = brute if is_pirate else partial(farmer, index=3)
    dresses = [partial(farmer, index=0), partial(craftsman, index=1), woman, last]
    return [(partial(dress, camp=camp), 'labourer', [(f'labourer_{i}', *PLACES[i])]) for i, dress in enumerate(dresses)]


def sailors(camp, is_pirate):
    second = brute if is_pirate else partial(deckhand, index=1)
    dresses = [partial(deckhand, index=0), second, partial(deckhand, index=2, hat='tricorne')]
    return [(partial(dress, camp=camp), 'sailor', [(f'sailor_{i}', 0, (i - 1) * 2)]) for i, dress in enumerate(dresses)]


def residents(camp, is_pirate):
    """Habitants des ports, par rôle ; `town_life.gd` les place et les anime."""
    roles = {
        'docker': (partial(craftsman, index=2), 'docker'),
        'woman': (woman, 'woman'),
        'merchant': (merchant, None),
        'gardener': (partial(farmer, index=3), 'gardener'),
        'carpenter': (partial(craftsman, index=0, is_bearded=False), 'carpenter'),
        'guard': (guard, 'guard'),
        'fisher': (fisher, 'fisher'),
        'hen': (nobody, 'hen'),
    }
    return [
        (partial(dress, camp=camp), tool, [(role, (i - 3.5) * 2.2, 0)])
        for i, (role, (dress, tool)) in enumerate(roles.items())
    ]


def friar(d, camp):
    """Robe de bure et capuce."""
    body(d, BROWN, LINEN, True)
    d.under_skirt()
    d.chemise(BROWN)
    d.dress(BROWN, BROWN, BROWN)


def workers(camp, is_pirate):
    """Figurants d'un seul geste, devant chaque bâtiment : `town_life.gd` les place et les anime."""
    roles = {
        'sawyer': (partial(craftsman, index=1), 'sawyer'),
        'pounder': (partial(farmer, index=2), 'pounder'),
        'weaver': (woman, None),
        'stirrer': (partial(craftsman, index=2, is_bearded=False), 'stirrer'),
        'stacker': (partial(farmer, index=1), 'stacker'),
        'clerk': (merchant, 'clerk'),
        'cooper': (partial(craftsman, index=0), 'cooper'),
        'sweeper': (woman, 'sweeper'),
    }
    if camp is CAMPS['french']:
        roles['tanner'] = (partial(craftsman, index=1), None)
    if camp is CAMPS['spanish']:
        roles['friar'] = (friar, None)
    if is_pirate:
        roles |= {
            'drinker': (partial(deckhand, index=1), 'drinker'),
            'tippler': (brute, 'drinker'),
            'fiddler': (partial(deckhand, index=2, hat='tricorne'), 'fiddler'),
            'dancer': (woman, None),
            'reveller': (partial(deckhand, index=0), None),
        }
    return [
        (partial(dress, camp=camp), tool, [(role, (i - 6) * 2.2, 0)])
        for i, (role, (dress, tool)) in enumerate(roles.items())
    ]


# Tenues, part des triangles gardés, côté de l'image d'un personnage et matière du jeu.
KINDS = {'labourers': (labourers, 0.5, 512, 'people'), 'sailors': (sailors, 0.3, 384, 'sailors'), 'residents': (residents, 0.4, 384, 'people'), 'workers': (workers, 0.35, 384, 'people')}


if __name__ == '__main__':
    models, kits = Path(sys.argv[1]), Path('tools/models/kits')
    for wanted in sys.argv[2:] or [f'{kind}_{camp}' for kind in KINDS for camp in CAMPS]:
        kind, camp = wanted.split('_')
        figures, detail, side, material = KINDS[kind]
        build(
            wanted, figures(CAMPS[camp], camp == 'pirate'), models, kits / f'kit_{kind}.glb', side, material,
            is_soldier=False, detail=detail,
        )

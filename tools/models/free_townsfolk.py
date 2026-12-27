"""Ouvriers, marins, habitants et figurants de chaque camp, d'après des modèles libres. Usage : voir `free_people.py`."""
import sys
from functools import partial
from pathlib import Path

from free_people import (
    HANDS_PART, HEAD, JACKET, SHOES, TROUSERS, build, dyed, game, striped, warm, with_scarf,
)
from free_soldiers import guardsman, shirtsleeves

LINEN = (0.84, 0.79, 0.68)
BROWN = (0.40, 0.28, 0.18)
HIDE = (0.46, 0.30, 0.17)
GREY = (0.42, 0.42, 0.44)
# Couleurs qui font reconnaître un camp de loin.
CAMPS = {
    'french': {'coat': (0.18, 0.29, 0.60), 'light': (0.42, 0.53, 0.74), 'cap': (0.16, 0.25, 0.55), 'trousers': [(0.78, 0.74, 0.65), BROWN, (0.36, 0.38, 0.44)]},
    'spanish': {'coat': (0.72, 0.40, 0.10), 'light': (0.80, 0.55, 0.20), 'cap': (0.62, 0.12, 0.09), 'trousers': [(0.52, 0.13, 0.10), BROWN, (0.58, 0.44, 0.27)]},
    'pirate': {'coat': (0.20, 0.17, 0.16), 'light': (0.42, 0.14, 0.13), 'cap': (0.60, 0.11, 0.10), 'trousers': [(0.29, 0.25, 0.21), (0.36, 0.33, 0.24), (0.24, 0.23, 0.25)]},
    'english': {'coat': (0.60, 0.13, 0.12), 'light': (0.66, 0.30, 0.26), 'cap': (0.22, 0.25, 0.36), 'trousers': [(0.72, 0.67, 0.57), BROWN, (0.38, 0.38, 0.40)]},
}
# Bonnet de laine à revers, et coiffe de toile froncée. Rayon et hauteur, du bord au sommet.
WOOL = [(0.0635, -0.018), (0.0650, -0.008), (0.0635, 0.002), (0.0605, 0.004), (0.0600, 0.022), (0.052, 0.044), (0.034, 0.062), (0.014, 0.074), (0.001, 0.077)]
MOB = [(0.0710, -0.028), (0.0635, -0.014), (0.0670, 0.002), (0.0690, 0.018), (0.0610, 0.036), (0.042, 0.049), (0.018, 0.055), (0.001, 0.056)]
HAIRS = [(0.30, 0.18, 0.10), (0.16, 0.11, 0.08), (0.45, 0.27, 0.13)]


def body(d, trousers, scarf, is_bearded=False):
    d.wear(TROUSERS, change=dyed(trousers, 1.3))
    d.wear(SHOES)
    d.wear(HANDS_PART, change=warm)
    if is_bearded:
        d.beard(warm)
    else:
        d.wear(HEAD, change=with_scarf(scarf))


def farmer(d, camp, index):
    """Chemise, gilet aux couleurs du camp, culotte, bas et chapeau de paille."""
    shirtsleeves(
        d, LINEN, camp['light'] if index % 2 else camp['coat'], camp['trousers'][index % 3], LINEN,
        sash=camp['cap'], is_bearded=index % 2 == 1,
    )
    d.straw_hat(band=camp['cap'])


def craftsman(d, camp, index, is_bearded=True):
    """Chemise teinte, gilet sombre, tablier de cuir, bonnet de laine ou foulard."""
    shirtsleeves(
        d, camp['light'] if index % 2 else LINEN, (BROWN, GREY, camp['coat'])[index % 3], camp['trousers'][(index + 1) % 3], (0.62, 0.56, 0.46),
        is_bearded=is_bearded,
    )
    d.apron(HIDE)
    if index % 2:
        d.headscarf(camp['cap'])
    else:
        d.bonnet(camp['cap'], WOOL, slouch=0.035)


def woman(d, camp, index=0):
    """Robe, tablier et fichu, coiffe ou chapeau de paille."""
    bodice, apron, skirt = (
        (camp['light'], LINEN, camp['coat']), (camp['coat'], camp['light'], camp['trousers'][1]), (BROWN, LINEN, camp['light']),
    )[index]
    body(d, skirt, LINEN)
    d.under_skirt()
    d.chemise(LINEN)
    d.dress(bodice, apron, skirt)
    if index == 0:
        d.finer_face(camp['cap'])
        return
    d.finer_face(HAIRS[index])
    if index == 1:
        d.bonnet((0.90, 0.87, 0.80), MOB, frills=0.05)
    else:
        d.straw_hat(0.950, band=camp['cap'])


def deckhand(d, camp, index, hat=None):
    """Tricot à rayures, ou chemise et gilet ; bonnet, foulard ou chapeau."""
    if index == 1:
        shirtsleeves(d, LINEN, camp['coat'], camp['trousers'][2], LINEN, scarf=camp['cap'], sash=camp['cap'], is_bearded=True)
        return
    striped(d.wear(JACKET), LINEN, camp['coat'], 0.032)
    body(d, camp['trousers'][index % 3], camp['cap'])
    if hat == 'tricorne':
        d.tricorne(0.215)
    elif hat == 'straw':
        d.straw_hat(band=camp['cap'])
    else:
        d.bonnet(camp['cap'], WOOL, slouch=0.035)


def brute(d, camp):
    d.buccaneer()


def merchant(d, camp):
    """Habit de drap brun, gilet et tricorne galonné aux couleurs du camp."""
    guardsman(d, (0.34, 0.25, 0.20), camp['coat'], camp['light'], belt=None, hat={'trim': (0.86, 0.66, 0.25), 'cockade': (LINEN, camp['cap'])})


def guard(d, camp):
    """Habit du camp, sans galon, et baudrier."""
    guardsman(d, camp['coat'], camp['light'], LINEN, is_bearded=True, hat={'cockade': (LINEN, camp['cap'])})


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
        'woman': (partial(woman, index=1), 'woman'),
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
    d.cowl(BROWN)


def workers(camp, is_pirate):
    """Figurants d'un seul geste, devant chaque bâtiment : `town_life.gd` les place et les anime."""
    roles = {
        'sawyer': (partial(craftsman, index=1), 'sawyer'),
        'pounder': (partial(farmer, index=2), 'pounder'),
        'weaver': (partial(woman, index=1), None),
        'stirrer': (partial(craftsman, index=2, is_bearded=False), 'stirrer'),
        'stacker': (partial(farmer, index=1), 'stacker'),
        'clerk': (merchant, 'clerk'),
        'cooper': (partial(craftsman, index=0), 'cooper'),
        'sweeper': (partial(woman, index=2), 'sweeper'),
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

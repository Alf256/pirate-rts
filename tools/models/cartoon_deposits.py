"""Gisements sauvages du style cartoon : maïs, pierre, épices, or et gibier.

Usage, depuis la racine du dépôt : python3 -B tools/models/cartoon_deposits.py [nom…]

En mètres, comme les modèles réalistes qu'ils remplacent : la paroi est derrière, vers -z.
"""
import math
import sys
from pathlib import Path

import numpy as np

from islanders import HOLLOW, rock
from toon_mesh import INK, Model, grid, mix, smooth

FOLDER = Path('assets/models')
# Plus sombres que sur les dessins : le soleil du jeu les éclaircit.
PALE, DARK_ROCK, SOIL, GOLD = '#a5a196', '#494347', '#7a6350', '#db8a04'
LEAVES = '#2c7a26', '#3f8f28', '#4f9a24'


def bush(m, x, z, s, color='#2c7a34'):
    for a, b, h, r in ((-.6, 0, .3, .52), (.6, .1, .3, .5), (0, .1, .58, .62)):
        m.ball(x + a * s, h * s, z + b * s, r * s, r * s * .85, color=color, n=9, count=6)
        m.ball(x + (a - .1) * s, (h + r * .45) * s, z + (b + .14) * s, r * s * .58, r * s * .42, color=mix(color, '#c8e860', .25), n=7, count=4, ink=0)


def blade(m, long, wide, color, droop=.6):
    """Feuille longue qui part de l'origine vers +z et retombe."""
    rows = []
    for k in np.linspace(0, 1, 4):
        w = wide * math.sin(math.pi * (k * .86 + .1)) * .5 if k < 1 else .01
        y, z = long * (k * .75 - droop * k * k), long * k * .8
        rows.append([(-w, y + w * .35, z), (0, y - .02, z), (w, y + w * .35, z), (0, y - .07, z)])
    pts, tri = grid(rows)
    side = pts[tri].mean(1)[:, 0]
    m.add(pts, tri, [mix(color, '#12301c', .3) if x > .001 else color for x in side], None, 30)


def corn(m, x, z, s, yaw):
    """Pied de maïs : une tige, cinq feuilles, un ou deux épis."""
    with m.at(x, 0, z, yaw, s=s):
        m.tube([(0, -.2, 0), (.03, .9, 0), (0, 1.75, 0)], [.085, .07, .04], '#5f8f2a', 5, 1, None, False)
        for i in range(5):
            with m.at(0, .3 + i * .27, 0, i * 137):
                blade(m, 1.0 - .08 * i, .38, LEAVES[i % 3])
        for i, a in enumerate((20, 200)):
            with m.at(0, .82 + .3 * i, 0, a, 28):
                m.lathe([(.05, 0), (.17, .14), (.19, .34), (.14, .56), (.02, .68)], '#e89a08', 6, z=.2)
                m.lathe([(.06, -.08), (.2, .04), (.22, .16), (.17, .24)], '#5a9a2a', 5, 0, z=.2)
        for a in (0, 120, 240):
            with m.at(0, 1.7, 0, a, 24):
                m.slab([(-.03, 0), (.03, 0), (.05, .3), (0, .42), (-.05, .3)], .05, '#c99a35', m.ink * .6)


def scattered(m, count, wide, deep, apart, x=0.0, z=0.0):
    """Places au hasard dans un ovale, jamais serrées."""
    spots = []
    for _ in range(4000):
        a, k = m.rnd.uniform(0, math.tau), math.sqrt(m.rnd.uniform(0, 1))
        spot = math.cos(a) * wide * k, math.sin(a) * deep * k
        if all(math.dist(spot, other) > apart for other in spots):
            spots.append(spot)
        if len(spots) == count:
            break
    return [(x + a, z + b) for a, b in spots]


def field_wild():
    m = Model(.065, 5)
    for x, z in scattered(m, 19, 5.6, 4.6, 1.7, 0, .8):
        corn(m, x, z, m.rnd.uniform(1.15, 1.4), m.rnd.uniform(0, 360))
    for x, z in ((-5.4, 4.2), (5.2, -2.6), (1.6, 5.6)):
        rock(m, x, z, .32)
    return m


def pepper(m, x, z, s, yaw):
    """Buisson à épices : un dôme de feuilles, des piments rouges et orange."""
    with m.at(x, 0, z, yaw, s=s):
        for a, b, h, r in ((-.42, .1, .34, .46), (.42, 0, .34, .45), (0, .08, .56, .52)):
            m.ball(a, h, b, r, r * .8, color=LEAVES[0], n=8, count=5)
            m.ball(a - .08, h + r * .42, b + .1, r * .6, r * .42, color=LEAVES[1], n=6, count=4, ink=0)
        for i in range(7):
            a = i * 2.4
            with m.at(math.cos(a) * .52, .72 + .09 * (i % 3), math.sin(a) * .46, math.degrees(-a) + 90, 10):
                m.lathe([(.01, -.34), (.08, -.14), (.105, .02)], ('#c4160a', '#cf4400')[i % 3 == 2], 5, m.ink * .7)


def plantation_wild():
    m = Model(.065, 11)
    for x, z in scattered(m, 15, 5.8, 4.8, 1.9, 0, .8):
        pepper(m, x, z, m.rnd.uniform(1.25, 1.55), m.rnd.uniform(0, 360))
    for x, z in ((-5.6, -1.6), (4.6, 5.2)):
        rock(m, x, z, .32)
    return m


def boulder(m, x, z, r, h, turn, color, cracks=2, vein=None):
    """Gros bloc à facettes, clair dessus, sombre à droite, fendu à l'encre ou d'or."""
    with m.at(x, 0, z, turn):
        n = 7
        t = (np.arange(n) + m.rnd.uniform(-.2, .2, n)) / n * math.tau
        k = m.rnd.uniform(.84, 1.14, n)
        rows = [np.stack([np.cos(t) * r * a * k, np.full(n, y) + (m.rnd.uniform(-.1, .1, n) * h if 0 < y < h else 0), np.sin(t) * r * a * k], 1) for a, y in ((1.06, -1.2), (1.05, h * .38), (.86, h * .78), (.5, h))]
        rows.append(np.tile([[0, h * 1.02, 0]], (n, 1)))
        pts, tri = grid(rows)
        a, b, c = (pts[tri[:, i]] for i in range(3))
        face = np.cross(b - a, c - a)
        face /= np.maximum(np.linalg.norm(face, axis=1), 1e-9)[:, None]
        face *= np.sign(np.sum(face * (pts[tri].mean(1) - [0, h * .4, 0]), 1))[:, None]
        # Trois tons, dans le repère du gisement quel que soit le tour du bloc.
        way = math.radians(turn)
        right = face[:, 0] * math.cos(way) + face[:, 2] * math.sin(way)
        colors = [mix(color, '#fff0cc', .3) if up > .62 else mix(color, INK, .38) if x > .45 else color for up, x in zip(face[:, 1], right)]
        m.add(pts, tri, colors, None, 8)
        for i in range(cracks if vein is None else 4):
            j = (i * 2 + 1) % n
            edge = [rows[1][j] * [1.0, .15, 1.0], (rows[1][j] * .5 + rows[1][(j + 1) % n] * .5) * [1, .9, 1], rows[2][j] * .55 + rows[2][(j + 1) % n] * .45]
            if vein is None:
                m.tube([p * [1.012, 1, 1.012] for p in edge], [.02, .05, .015], INK, 3, 1, 0, False)
            else:
                m.tube([p * [1.0, 1, 1.0] for p in edge], [.1, .24, .12], vein, 4, 1, m.ink * .6, False)


def stone_wild():
    m = Model(.1, 23)
    for x, z, r, h, turn in ((-4.7, -4.2, 2.0, 2.5, 10), (-1.8, -4.9, 2.3, 4.1, 50), (1.6, -5.0, 2.4, 4.6, 20), (4.8, -4.3, 2.0, 3.0, 75), (.1, -2.7, 1.6, 2.0, 35), (3.3, -2.4, 1.3, 1.4, 60), (-3.2, -2.1, 1.2, 1.3, 5)):
        boulder(m, x, z, r, h, turn, PALE)
    for x, z, r in ((-5.6, -.6, .75), (-1.6, .1, .6), (1.4, .5, .8), (5.4, -.9, .65), (3.6, 1.6, .4), (-3.6, 1.8, .45), (.2, 2.6, .35)):
        rock(m, x, z, r, color=PALE)
    bush(m, 6.1, -2.6, .55)
    return m


def nugget(m, x, z, r, y=0.0):
    rock(m, x, z, r, y, GOLD)
    m.ball(x - r * .3, y + r * .62, z + r * .3, r * .26, color='#ffd860', n=5, count=4, ink=0)


def gold_wild():
    m = Model(.1, 31)
    for x, z, r, h, turn in ((-3.6, -4.4, 2.1, 4.2, 15), (0, -5.0, 2.5, 6.6, 40), (3.5, -4.5, 2.1, 4.9, 70), (-1.6, -2.6, 1.4, 2.0, 0), (2.0, -2.5, 1.5, 2.4, 55)):
        boulder(m, x, z, r, h, turn, DARK_ROCK, vein=GOLD)
    for x, z, r in ((-5.4, -2.0, .8), (5.4, -2.2, .7), (-3.3, .4, .5), (3.9, .5, .55)):
        rock(m, x, z, r, color=DARK_ROCK)
    for x, z, r in ((-4.5, -1.0, .42), (-.4, -.3, .72), (1.0, .4, .5), (-1.4, .9, .4), (2.7, -.3, .45), (4.6, -.8, .36), (1.5, 1.7, .3), (-2.5, -.4, .36)):
        nugget(m, x, z, r)
    return m


def burrow(m, x, z, s, yaw):
    """Terrier : une butte de terre, un trou sombre, des mottes devant."""
    with m.at(x, 0, z, yaw, s=s):
        m.lathe([(1.25, -.4), (1.12, .1), (.86, .5), (.55, .66), (.42, .6), (.36, .1)], [SOIL, SOIL, mix(SOIL, '#ffd9a0', .2), mix(SOIL, INK, .3), HOLLOW], 9)
        m.lathe([(.4, .3), (.01, .32)], HOLLOW, 9, 0)
        for a, r in ((60, .2), (95, .15), (120, .22)):
            k = math.radians(a)
            rock(m, math.cos(k) * 1.45, math.sin(k) * 1.45, r, color=SOIL)


def tracks(m, points, s=.16):
    """Pistes : des empreintes à deux doigts, peintes au sol."""
    path = smooth(points, 3)
    for i, (x, z) in enumerate(path[:-1]):
        dx, dz = path[i + 1] - path[i]
        with m.at(x, .17, z, math.degrees(math.atan2(dx, dz)), s=s):
            side = .8 if i % 2 else -.8
            for a, b, r in ((0, 0, .55), (-.45, .8, .28), (.45, .8, .28)):
                m.lathe([(r, 0), (.01, .1)], '#7d5230', 5, 0, x=side + a, z=b)


def furs_wild():
    m = Model(.08, 47)
    for x, z, s, yaw in ((-1.8, -3.2, 1.15, 20), (2.9, -2.4, 1.0, -30), (-2.6, .9, .85, 60), (2.2, 2.2, .75, 0)):
        burrow(m, x, z, s, yaw)
    # Tronc creux, un abri de plus.
    with m.at(-4.4, .55, -5.0, 14):
        m.tube([(-1.9, 0, 0), (1.9, 0, 0)], .62, '#5c4d40', 9, 1, None, False, 30, '#c08c4a')
        for a, b in ((-1.96, -1.93), (1.93, 1.96)):
            m.tube([(a, 0, 0), (b, 0, 0)], .42, HOLLOW, 9, 1, 0, False, 30, HOLLOW)
        m.log((-.5, .4, 0), (-.9, 1.2, .1), .14, '#5c4d40', 5)
    bush(m, 5.2, -4.4, .95)
    bush(m, 3.7, -5.3, .75, '#3f8f2c')
    bush(m, -5.7, -1.2, .6, '#3f8f2c')
    for x, z, r in ((5.0, .6, .38), (-4.9, 2.8, .3), (.4, -4.8, .42)):
        rock(m, x, z, r)
    tracks(m, [(-1.2, -1.7), (.4, -.4), (.3, 1.6), (-.6, 3.6)])
    tracks(m, [(3.6, -.9), (4.2, 1.6), (3.4, 4.0)])
    return m


MODELS = {'cartoon_field_wild': field_wild, 'cartoon_stone_wild': stone_wild, 'cartoon_plantation_wild': plantation_wild, 'cartoon_gold_wild': gold_wild, 'cartoon_furs_wild': furs_wild}

if __name__ == '__main__':
    for name in sys.argv[1:] or MODELS:
        MODELS[name]().write(FOLDER / f'{name}.glb', 1.0, 0)

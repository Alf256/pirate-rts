"""Animaux du style cartoon : baleines, dauphin, poissons et blaireau, d'après
`docs/concepts/cartoon/animaux.svg`.

Usage, depuis la racine du dépôt : python3 -B tools/models/cartoon_animals.py [nom…]

L'avant est vers +X, et chaque corps tient dans les cotes du modèle réaliste qu'il remplace : il
nage, souffle et se plie de la même façon. Un seul maillage par fichier, lu par
`cartoon_animal.gdshader` : `UV` porte la couleur, `UV2` dit si le point est de l'encre (1) ou une
marque de vieille baleine (2 de plus), puis dans quelle attitude du blaireau il se montre.
"""
import math
import sys
from pathlib import Path

import numpy as np

from toon_mesh import INK, Model, grid, mix, smooth

FOLDER = Path('assets/models')
RELIC = 'relic'
POSES = ('trot', 'dig', 'guard')


class Hide:
    """Peau tendue le long de x : rangées (x, hauteur du milieu, demi-hauteur, demi-largeur). Un angle de 0
    regarde +z, 90 le dos."""

    def __init__(self, keys, sides=16, steps=3, power=2.0):
        self.rows, self.sides, self.power = smooth(keys, steps), sides, power
        self.rows[:, 2:] = np.maximum(self.rows[:, 2:], .01)

    def point(self, x, angle, lift=0.0):
        a, e = math.radians(angle), 2 / self.power
        y, h, w = (np.interp(x, self.rows[:, 0], self.rows[:, i]) for i in (1, 2, 3))
        c, s = math.cos(a), math.sin(a)
        c, s = math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s)
        return np.array([x, y + (h + lift) * s, (w + lift) * c])

    def put(self, m, color, ink=None):
        """`color(x, angle)` peint chaque facette ; leurs bords sont nets."""
        angles = np.arange(self.sides) * 360 / self.sides
        pts, tri = grid([[self.point(x, a) for a in angles] for x in self.rows[:, 0]])
        half, colors = 180 / self.sides, []
        for i in range(len(self.rows) - 1):
            for a in angles:
                colors += [color((self.rows[i, 0] + self.rows[i + 1, 0]) / 2, a + half)] * 2
        for x in (self.rows[0, 0], self.rows[-1, 0]):
            colors += [color(x, a + half) for a in angles]
        m.add(pts, tri, colors, ink, 70)

    def _lay(self, m, pts, tri, color):
        """Couche de peinture, tournée vers le dehors."""
        pts, tri = np.array(pts), np.array(tri)
        a, b, c = (pts[tri[:, i]] for i in range(3))
        middle = (a + b + c) / 3
        out = middle - np.column_stack([middle[:, 0], np.interp(middle[:, 0], self.rows[:, 0], self.rows[:, 1]), 0 * middle[:, 0]])
        wrong = np.sum(np.cross(b - a, c - a) * out, 1) < 0
        tri[wrong] = tri[wrong][:, ::-1]
        m.add(pts, tri, color, 0, 80, True)

    def stroke(self, m, path, width, color=INK, lift=.03, steps=3, both=True):
        """Trait posé sur la peau, par ces points (x, angle), des deux côtés du corps."""
        for flip in (False, True) if both else (False,):
            line = smooth(path, steps) if steps > 1 else np.array(path, float)
            p = np.array([self.point(x, 180 - a if flip else a, lift) for x, a in line])
            way = np.gradient(p, axis=0)
            out = p - np.array([[x, np.interp(x, self.rows[:, 0], self.rows[:, 1]), 0] for x in p[:, 0]])
            side = np.cross(out, way)
            side /= np.maximum(np.linalg.norm(side, axis=1), 1e-6)[:, None]
            taper = np.full(len(p), width / 2)
            taper[[0, -1]] *= .45
            n = len(p)
            self._lay(m, np.concatenate([p + side * taper[:, None], p - side * taper[:, None]]), [q for i in range(n - 1) for q in ((i, i + n, i + n + 1), (i, i + n + 1, i + 1))], color)

    def spot(self, m, x, angle, long, wide, color, lift=.025, n=7, both=True, tilt=0.0):
        """Tache ovale. `wide` se mesure sur la peau, comme `long`."""
        h = np.interp(x, self.rows[:, 0], self.rows[:, 2])
        for flip in (False, True) if both else (False,):
            pts = []
            for k in range(n):
                t = k / n * math.tau + tilt
                a = angle + math.degrees(math.sin(t) * wide / h)
                pts.append(self.point(x + math.cos(t) * long, 180 - a if flip else a, lift))
            self._lay(m, pts, [(0, k, k + 1) for k in range(1, n - 1)], color)

    def eye(self, m, x, angle, r, iris='#e0ac3c'):
        self.spot(m, x, angle, r * 1.5, r * 1.4, INK, .03, 8)
        self.spot(m, x, angle, r, r * .95, iris, .05, 8)
        self.spot(m, x + r * .15, angle, r * .55, r * .6, INK, .07, 6)
        self.stroke(m, [(x - r * 2.2, angle + math.degrees(r * .9 / np.interp(x, self.rows[:, 0], self.rows[:, 2]))), (x, angle + math.degrees(r * 1.7 / np.interp(x, self.rows[:, 0], self.rows[:, 2]))), (x + r * 2.2, angle + math.degrees(r * 1.0 / np.interp(x, self.rows[:, 0], self.rows[:, 2])))], r * .75, INK, .08, 2)

    def scar(self, m, x, angle, long, tilt, color):
        """Balafre recousue."""
        h = np.interp(x, self.rows[:, 0], self.rows[:, 2])
        way, over = math.radians(tilt), math.degrees(1 / h)

        def at(u, v):
            return x + u * math.cos(way) - v * math.sin(way), angle + (u * math.sin(way) + v * math.cos(way)) * over
        self.stroke(m, [at(-long, 0), at(0, long * .1), at(long, 0)], .12, color, .05, 2)
        for u in (-.6, 0, .6):
            self.stroke(m, [at(u * long, -.22), at(u * long, .22)], .09, color, .055, 1)


def sheet(m, poly, thick, color, edge=None, ink=None, **place):
    """Nageoire plate : le polygone (x, z) couché à l'horizontale, puis placé."""
    with m.at(**place):
        with m.at(pitch=90):
            m.slab(poly, thick, color, ink, side=edge or color, edge=edge or color)


def flukes(m, x, y, s, color):
    under = mix(color, INK, .3)
    for side in (1, -1):
        poly = [(.75, 0), (.95, .28 * side), (.35, 1.0 * side), (-.35, 1.9 * side), (-.95, 2.5 * side), (-.85, 1.6 * side), (-.55, .85 * side), (-.42, .2 * side), (-.3, 0)]
        sheet(m, [(a * s, b * s) for a, b in poly], .2, color, under, x=x, y=y)


def harpoon(m, body, x, angle, lean, s=1.0):
    """Vieux harpon planté, son bout de corde pend."""
    foot = body.point(x, angle)
    with m.at(*foot, pitch=(90 - angle) * .5, roll=lean, s=s):
        m.tube([(0, -.2, 0), (0, .35, 0)], .07, '#97a3a9', 5, 1, .05)
        m.tube([(0, .3, 0), (0, 1.75, 0)], .085, '#9a6233', 5, 1, .06)
        m.tube([(0, 1.4, 0), (.28, 1.1, .08), (.16, .6, .16), (.4, .25, .2)], .045, '#e3c98d', 4, 2, .045)


def humpback():
    m = Model(.15, 5)
    skin, pale, gleam = '#1c2c55', '#d3d6c8', '#33508a'
    body = Hide([(-6.7, .28, .24, .22), (-5.6, .24, .4, .36), (-4.0, .1, .74, .78), (-2.0, -.08, 1.08, 1.35), (0, -.22, 1.32, 1.82), (2.0, -.24, 1.32, 1.95), (3.4, -.16, 1.12, 1.7), (4.6, -.04, .76, 1.15), (5.25, .04, .42, .66), (5.5, .06, .14, .2)])

    def paint(x, a):
        if 180 < a < 360:
            deep = abs(a - 270)
            if x > -1.2 and deep < (90 if x > 1.6 else 68 if x > .2 else 45):
                return pale
        return gleam if -4.6 < x < 4.4 and 68 < a < 112 else skin
    body.put(m, paint)
    flukes(m, -6.32, .28, 1.0, skin)
    # Petit aileron, loin en arrière.
    with m.at(-2.6, .85, 0):
        m.slab([(-.8, -.1), (.75, -.05), (.1, .32), (-.35, .62), (-.45, .2)], .22, skin)
    for side in (1, -1):
        # Longues nageoires blanches au bord noueux, plus sombres dessous.
        fin = [(.75, 0), (.95, .8), (.7, 1.35), (.75, 1.9), (.35, 2.5), (.25, 3.1), (-.35, 4.1), (-.55, 3.2), (-.5, 2.2), (-.45, 1.0), (-.35, 0)]
        sheet(m, [(a, b * side) for a, b in fin], .2, pale, mix(pale, INK, .35), x=1.5, y=-.75, z=1.35 * side, pitch=16 * side, yaw=10 * side)
    for k in range(5):
        body.stroke(m, [(-.4 + .4 * k, 285 + 14 * k), (2.0, 286 + 14 * k), (4.2, 288 + 13 * k), (5.2, 290 + 12 * k)], .07, mix(pale, INK, .5))
    body.stroke(m, [(5.45, 6), (4.4, 0), (3.3, -1), (2.5, -20)], .13)
    body.eye(m, 2.75, 16, .17)
    for x, a in ((3.4, 62), (3.9, 48), (4.4, 58), (4.9, 45), (4.2, 82), (4.8, 80), (3.7, 30)):
        body.spot(m, x, a, .17, .16, INK, .03, 7)
        body.spot(m, x, a, .1, .1, '#a9bccb', .06, 6)
    for x, a in ((-3.2, 25), (-2.3, 8), (-1.4, 34), (-.4, 12), (.6, 30)):
        body.spot(m, x, a, .3, .16, mix(skin, gleam, .75))
    with m.joint(RELIC):
        body.scar(m, .2, 48, .55, 10, '#c9d4de')
        body.scar(m, -2.6, 45, .42, -20, '#c9d4de')
        harpoon(m, body, 1.0, 68, 24)
        harpoon(m, body, -.8, 108, 32, .85)
    return m


def blue():
    m = Model(.14, 7)
    skin, pale, gleam = '#175d96', '#b4d2dc', '#3587bd'
    body = Hide([(-6.8, .26, .2, .2), (-5.6, .22, .34, .34), (-4.0, .12, .6, .7), (-2.0, 0, .86, 1.15), (0, -.08, 1.0, 1.5), (2.0, -.1, 1.04, 1.68), (3.6, -.04, .94, 1.55), (4.8, .04, .62, 1.08), (5.3, .08, .36, .64), (5.5, .1, .14, .24)])

    def paint(x, a):
        if x > -.4 and abs(a - 270) < (90 if x > 2.2 else 68 if x > .6 else 45):
            return pale
        return gleam if -4.6 < x < 4.8 and 78 < a < 102 else skin
    body.put(m, paint)
    flukes(m, -6.42, .26, .86, skin)
    with m.at(-4.1, .62, 0):
        m.slab([(-.55, -.1), (.5, -.05), (0, .22), (-.35, .42)], .18, skin)
    for side in (1, -1):
        fin = [(.55, 0), (.6, .6), (.2, 1.4), (-.55, 2.0), (-.4, 1.1), (-.35, 0)]
        sheet(m, [(a, b * side) for a, b in fin], .18, mix(skin, INK, .1), mix(skin, INK, .35), x=1.9, y=-.6, z=1.2 * side, pitch=22 * side, yaw=14 * side)
    for x, a in zip(m.rnd.uniform(-5.0, 2.6, 46), m.rnd.uniform(-8, 74, 46)):
        size = m.rnd.uniform(.1, .24)
        body.spot(m, x, a, size, size * .62, mix(skin, '#d3ebf4', .5) if m.rnd.random() < .7 else mix(skin, '#12304c', .45), .025, 6)
    for k in range(5):
        body.stroke(m, [(.4 + .4 * k, 285 + 14 * k), (2.4, 286 + 14 * k), (4.4, 288 + 13 * k), (5.2, 290 + 12 * k)], .065, mix(pale, INK, .5))
    body.stroke(m, [(5.45, 6), (4.4, 0), (3.4, -1), (2.7, -18)], .12)
    body.eye(m, 2.95, 18, .14)
    with m.joint(RELIC):
        body.scar(m, -.4, 46, .5, 12, '#eaf6fa')
        body.scar(m, 1.6, 50, .42, -24, '#eaf6fa')
        harpoon(m, body, .4, 70, 26, .9)
        harpoon(m, body, -1.6, 106, 30, .8)
    return m


def sperm():
    m = Model(.15, 9)
    skin, pale, gleam = '#3d3c42', '#a39c98', '#5b5960'
    body = Hide([(-6.6, .28, .26, .24), (-5.5, .24, .44, .4), (-4.0, .1, .84, .85), (-2.0, -.06, 1.18, 1.45), (0, -.12, 1.3, 1.85), (1.6, -.1, 1.26, 1.8), (3.2, 0, 1.14, 1.55), (4.7, .02, 1.08, 1.4), (5.3, .02, .96, 1.2), (5.5, .02, .6, .75)], power=2.5)

    def paint(x, a):
        if x > 2.4 and abs(a - 270) < 50:
            return mix(skin, pale, .6)
        return gleam if -3.8 < x < 5.2 and 68 < a < 112 else skin
    body.put(m, paint)
    flukes(m, -6.22, .28, 1.02, skin)
    for x, s in ((-2.7, 1.0), (-3.6, .6), (-4.3, .45)):
        with m.at(x, body.point(x, 90)[1] - .08, 0, s=s):
            m.slab([(-.6, -.1), (.6, -.1), (.05, .36), (-.3, .4)], .3, skin)
    for side in (1, -1):
        fin = [(.65, 0), (.75, .6), (.45, 1.25), (-.15, 1.6), (-.55, 1.2), (-.45, 0)]
        sheet(m, [(a, b * side) for a, b in fin], .2, mix(skin, INK, .12), mix(skin, INK, .4), x=1.0, y=-.75, z=1.45 * side, pitch=24 * side, yaw=12 * side)
    # Mâchoire étroite sous la tête, avec ses dents.
    m.tube([(1.9, -1.22, 0), (3.4, -1.38, 0), (4.8, -1.26, 0)], [.36, .32, .2], pale, 7, 2)
    for x in (2.8, 3.3, 3.8, 4.3):
        for side in (1, -1):
            m.lathe([(.09, 0), (.01, .3)], '#fff6dc', 4, .04, x=x, y=-1.14, z=.26 * side)
    # Rides le long des flancs.
    for k in range(5):
        a = -14 + 17 * k
        body.stroke(m, [(-4.2 + .2 * k, a + 4), (-3.0, a - 3), (-1.8, a + 5), (-.6, a - 2), (.9 - .12 * k, a + 3)], .075, mix(skin, INK, .45))
    body.stroke(m, [(5.35, -52), (4.4, -50), (3.0, -44), (2.0, -34), (1.6, -22)], .14)
    body.eye(m, 1.9, 0, .16)
    with m.joint(RELIC):
        for x, a, long, tilt in ((3.9, 46, .6, -28), (4.6, 20, .42, 24), (3.0, 24, .42, 70), (-1.6, 52, .5, -8)):
            body.scar(m, x, a, long, tilt, '#e8d8c6')
        harpoon(m, body, -.4, 66, 28)
        harpoon(m, body, 1.4, 104, 16, .9)
    return m


def dolphin():
    m = Model(.09, 11)
    skin, pale, gleam = '#215f8a', '#d6e2da', '#4a93bd'
    body = Hide([(-2.15, .02, .1, .08), (-1.6, .04, .2, .17), (-.8, .08, .38, .36), (0, .1, .47, .47), (.7, .08, .42, .44), (1.15, .04, .28, .3), (1.32, -.02, .14, .16), (1.7, -.06, .08, .1), (1.85, -.06, .04, .05)], 12, 2)

    def paint(x, a):
        if x > -1.3 and abs(a - 270) < 62:
            return pale
        return gleam if -1.5 < x < 1.0 and 59 < a < 121 else skin
    body.put(m, paint)
    flukes(m, -2.1, .02, .37, skin)
    with m.at(-.1, .48, 0):
        m.slab([(-.42, -.1), (.45, -.08), (.12, .24), (-.42, .56), (-.3, .2)], .13, mix(skin, INK, .12))
    for side in (1, -1):
        sheet(m, [(a, b * side) for a, b in ((.26, 0), (.2, .32), (-.28, .68), (-.16, .3), (-.2, 0))], .1, mix(skin, INK, .12), x=.5, y=-.14, z=.32 * side, pitch=28 * side)
    body.stroke(m, [(1.8, 0), (1.35, -8), (.95, -14)], .05, INK, .015, 2)
    body.eye(m, .95, 14, .065)
    return m


def fish(color, stripe, fin):
    m = Model(.07, 13)
    pale, gleam = mix(color, '#fff3d0', .7), mix(color, '#ffffff', .42)
    body = Hide([(-1.05, 0, .13, .07), (-.75, .02, .26, .15), (-.4, .04, .42, .25), (0, .04, .5, .3), (.4, .02, .47, .3), (.75, -.02, .34, .24), (1.0, -.05, .19, .15), (1.15, -.06, .06, .05)], 10, 2)

    def paint(x, a):
        if abs(a - 270) < 56:
            return pale
        if any(low < x < low + .2 for low in (-.6, -.2, .2)):
            return stripe
        return gleam if 60 < a < 120 else color
    body.put(m, paint)
    with m.at(-1.0, 0, 0):
        m.slab([(.1, .1), (-.3, .42), (-.65, .6), (-.46, 0), (-.65, -.56), (-.3, -.36), (.1, -.1)], .1, fin)
    with m.at(0, .46, 0):
        m.slab([(-.62, -.1), (.42, -.06), (.2, .2), (-.2, .3), (-.72, .16)], .1, fin)
    with m.at(-.05, -.36, 0):
        m.slab([(-.4, .05), (.2, .05), (-.05, -.24), (-.45, -.28)], .09, fin)
    for side in (1, -1):
        sheet(m, [(a, b * side) for a, b in ((.16, 0), (-.06, .3), (-.34, .34), (-.1, 0))], .06, fin, ink=.045, x=.38, y=-.1, z=.24 * side, pitch=30 * side)
    body.stroke(m, [(.52, 70), (.44, 10), (.52, -52)], .055, INK, .02, 2)
    body.stroke(m, [(1.13, -10), (.95, -24)], .05, INK, .02, 1)
    body.eye(m, .78, 24, .085)
    return m


FUR, NIGHT, CREAM, CLAW = '#74767c', '#26262c', '#efe6d3', '#eadfbe'


def tuft(m, base, way, long, wide, color, ink=None):
    """Mèche : une pointe à trois faces."""
    way = np.array(way, float) / np.linalg.norm(way)
    side = np.cross(way, [.2, .1, 1.0])
    side /= np.linalg.norm(side)
    up, base = np.cross(way, side), np.array(base, float)
    foot = [base + wide * (math.cos(t) * side + math.sin(t) * up) for t in (0, math.tau / 3, 2 * math.tau / 3)]
    m.add(foot + [base + way * long], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], color, ink, 20)


def coat(m, body, spots, color, long=.3, back=1.0):
    """Mèches couchées vers l'arrière, en travers du dos."""
    for x, a in spots:
        foot, out = body.point(x, a, -.05), body.point(x, a, 1) - body.point(x, a)
        tuft(m, foot, out * .75 + np.array([-back, 0, 0]), long, long * .36, color)


def paw(m, x, y, z, s=1.0, yaw=0.0, roll=0.0):
    with m.at(x, y, z, yaw, 0, roll, s):
        m.ball(.06, .09, 0, .24, .12, .17, NIGHT, 2.4, 5, None, 3)
        for k in (-1, 0, 1):
            tuft(m, (.2, .08, .1 * k), (1, -.25, .12 * k), .28, .055, CLAW, .03)


def badger_head(m, snarl=False):
    """Tête longue et basse, museau vers +x : bande noire sur l'œil, front et joues clairs."""
    head = Hide([(-.42, .02, .26, .26), (-.2, .05, .34, .36), (.08, .04, .32, .34), (.36, -.02, .22, .23), (.66, -.08, .15, .15), (.86, -.09, .12, .12), (.92, -.09, .06, .06)], 10, 1)

    def paint(x, a):
        side = min(abs(a - 0), abs(a - 180), abs(a - 360))
        up = a if a < 90 else 180 - a if a < 270 else a - 360
        if x < .72 and 0 < up < 68:
            return NIGHT
        return mix(CREAM, '#8b7d70', .35) if up < -45 else CREAM
    head.put(m, paint)
    m.ball(.92, -.05, 0, .1, .09, .11, '#17141a', 2.0, 5, None, 3)
    for side in (1, -1):
        with m.at(-.24, .3, .25 * side, pitch=18 * side):
            m.ball(0, .04, 0, .13, .14, .08, NIGHT, 2.0, 5, None, 4)
            m.ball(.05, .09, 0, .08, .08, .06, CREAM, 2.0, 5, 0, 3)
        # Joue hérissée.
        for y, z in ((-.12, .3), (-.24, .2)):
            tuft(m, (-.26, y, z * side), (-1, -.35, .35 * side), .3, .1, CREAM)
    head.eye(m, .2, 26, .055, '#e59a2c')
    if snarl:
        with m.at(.12, -.2, 0, roll=-20):
            m.slab([(-.05, .02), (.62, .06), (.66, -.04), (.3, -.12), (-.05, -.1)], .22, '#7c2f35')
            for x in (.3, .42, .54):
                for side in (1, -1):
                    m.lathe([(.035, 0), (.004, .12)], '#fff6dc', 4, .02, x=x, y=.02, z=.08 * side)
        for side in (1, -1):
            m.lathe([(.004, -.17), (.042, 0)], '#fff6dc', 4, .02, x=.7, y=-.17, z=.08 * side)
    else:
        head.stroke(m, [(.88, -46), (.6, -42), (.34, -30)], .035, INK, .02, 2)


def trunk(m, keys):
    """Corps gris, ventre noir, dos clair, et son pelage hérissé."""
    body = Hide(keys, 10, 1, 2.2)

    def paint(x, a):
        if 180 < a < 360:
            return NIGHT
        return mix(FUR, '#f0f2f4', .3) if 60 < a < 120 else FUR
    body.put(m, paint)
    low, high = keys[0][0], keys[-1][0]
    spots = [(x, a) for i, x in enumerate(np.linspace(low + .22, high - .3, 6)) for a in ((90, 48, 132) if i % 2 else (70, 110, 26, 154))]
    coat(m, body, spots, mix(FUR, INK, .1))
    return body


def tail(m, x, y, roll):
    with m.at(x, y, 0, roll=roll):
        m.tube([(.1, 0, 0), (-.25, .02, 0), (-.55, -.04, 0)], [.15, .13, .03], CREAM, 6, 1, None, False)


def leg(m, x, z, high, r=.17):
    m.tube([(x - .04, high, z * .86), (x, high * .5, z), (x, .1, z)], [r * 1.25, r, r * .85], NIGHT, 4, 1, None, False)
    paw(m, x, 0, z)


def badger():
    m = Model(.045, 17)
    long = [(-1.15, .6, .2, .22), (-.95, .64, .36, .4), (-.5, .7, .44, .5), (.05, .7, .43, .48), (.5, .7, .36, .4), (.78, .7, .27, .29)]
    with m.joint('trot'):
        trunk(m, long)
        tail(m, -1.1, .66, -14)
        for x in (-.7, .42):
            for z in (.33, -.33):
                leg(m, x, z, .52)
        with m.at(.98, .66, 0, roll=-20):
            badger_head(m)
    with m.joint('dig'):
        # La croupe en l'air, le museau dans son trou.
        with m.at(0, .12, 0, roll=-13):
            trunk(m, long)
            tail(m, -1.1, .7, -38)
        for z in (.33, -.33):
            leg(m, -.7, z, .66)
            m.tube([(.45, .5, .3 * (1 if z > 0 else -1)), (.75, .26, z), (1.0, .12, z * .8)], [.2, .17, .14], NIGHT, 4, 1, None, False)
            paw(m, 1.0, .04, z * .8)
        with m.at(1.0, .45, 0, roll=-36):
            badger_head(m)
        m.lathe([(.42, -.1), (.32, .1), (.02, .2)], '#8d5a30', 6, None, x=1.95, z=.05)
        for x, y, z in ((1.5, .5, .4), (1.95, .72, -.2), (1.3, .75, -.42), (2.1, .42, .32)):
            m.ball(x, y, z, .075, color='#8d5a30', n=5, count=4, ink=.03)
    with m.joint('guard'):
        # Dressé sur ses pattes de derrière, griffes et dents dehors.
        with m.at(-.1, .92, 0, roll=72):
            trunk(m, [(-.95, .0, .3, .36), (-.7, .0, .46, .5), (-.2, .02, .47, .52), (.3, .02, .4, .46), (.7, .02, .3, .36), (.95, .02, .22, .26)])
        tail(m, -.45, .2, 8)
        for side in (1, -1):
            m.tube([(-.25, .5, .3 * side), (.02, .3, .4 * side), (.02, .12, .38 * side)], [.24, .22, .16], NIGHT, 4, 1, None, False)
            paw(m, .08, 0, .38 * side, 1.15)
            m.tube([(.1, 1.45, .34 * side), (.5, 1.2, .46 * side), (.85, 1.38, .36 * side)], [.17, .15, .12], NIGHT, 4, 1, None, False)
            paw(m, .85, 1.32, .36 * side, 1.0, 0, 38)
        with m.at(.36, 2.0, 0, roll=-6, s=1.05):
            badger_head(m, True)
    return m


ANIMALS = {
    'cartoon_whale_humpback': humpback, 'cartoon_whale_blue': blue, 'cartoon_whale_sperm': sperm, 'cartoon_dolphin': dolphin,
    'cartoon_fish_green': lambda: fish('#1f9a92', '#0f5f5e', '#f2a91f'), 'cartoon_fish_orange': lambda: fish('#e06a1c', '#fff0d2', '#c93a22'),
    'cartoon_fish_blue': lambda: fish('#3565bd', '#f5c02c', '#f5c02c'), 'cartoon_badger': badger,
}


def write(m, path):
    """Un maillage d'une seule matière, `toon_animal`."""
    _, stacks, _ = m._shape(1.0, 0)
    ink = np.where((c := np.array([int(INK[i:i + 2], 16) / 255 for i in (1, 3, 5)])) <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    rows = []
    for name, (solid, hull) in stacks.items():
        mark, pose = 2 if name == RELIC else 0, POSES.index(name) if name in POSES else 0
        for part in solid:
            rows.append(np.column_stack([part, np.tile((mark, pose), (len(part), 1))]))
        for part in hull:
            rows.append(np.column_stack([part, np.tile((*ink, mark + 1, pose), (len(part), 1))]))
    data, index = np.unique(np.round(np.concatenate(rows), 4), axis=0, return_inverse=True)
    normal = data[:, 3:6] / np.maximum(np.linalg.norm(data[:, 3:6], axis=1), 1e-9)[:, None]
    # Rouge, puis vert et bleu dans un même nombre ; en racine, pour garder les tons sombres.
    tint = np.sqrt(data[:, 6:9].clip(0, 1))
    color = np.column_stack([tint[:, 0], np.round(tint[:, 1] * 255) + .05 + tint[:, 2] * .9])
    blob, views, access = b'', [], []
    for values, kind, code, target in ((data[:, :3], 'VEC3', 5126, 34962), (normal, 'VEC3', 5126, 34962), (color, 'VEC2', 5126, 34962), (data[:, 9:11], 'VEC2', 5126, 34962), (index.reshape(-1), 'SCALAR', 5125, 34963)):
        values = values.astype('<f4' if code == 5126 else '<u4')
        raw = values.tobytes()
        views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(raw), 'target': target})
        blob += raw
        access.append({'bufferView': len(views) - 1, 'componentType': code, 'count': len(values), 'type': kind})
    access[0] |= {'min': data[:, :3].astype('<f4').min(0).tolist(), 'max': data[:, :3].astype('<f4').max(0).tolist()}
    Model._save(path, {
        'asset': {'version': '2.0', 'generator': 'cartoon_animals.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': path.stem, 'mesh': 0}],
        'meshes': [{'name': path.stem, 'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2, 'TEXCOORD_1': 3}, 'indices': 4, 'material': 0}]}],
        'buffers': [{'byteLength': len(blob)}], 'bufferViews': views, 'accessors': access, 'materials': [{'name': 'toon_animal', 'pbrMetallicRoughness': {'metallicFactor': 0}}],
    }, blob)
    print(f'{path.name}: {len(index.reshape(-1)) // 3} triangles, {path.stat().st_size // 1024} ko, de {data[:, :3].min(0).round(2)} à {data[:, :3].max(0).round(2)}')


if __name__ == '__main__':
    for name in sys.argv[1:] or ANIMALS:
        write(ANIMALS[name](), FOLDER / f'{name}.glb')

"""Faction indigène : bâtiments, pirogues et unités, d'après `docs/concepts/indigenes/`.

Usage, depuis la racine du dépôt (Python et numpy suffisent) :
    python3 tools/models/islanders.py [nom…]

Les bâtiments sont en mètres, l'avant ou le large vers +X, le sol à zéro.
"""
import math
import sys
from contextlib import contextmanager, nullcontext
from multiprocessing import Pool
from pathlib import Path

import numpy as np

from toon_mesh import INK, Body, Model, grid, mix, smooth

FOLDER = Path('assets/models')
THATCH, LEAF, WOOD, PLANK, WALL, HIDE = '#dba544', '#7aa838', '#94603a', '#a56d42', '#ecd6a2', '#c98d54'
JADE, RED, GOLD, BONE, BLUE = '#1fa58a', '#d9432b', '#ffc22e', '#f6e8c0', '#2684c9'
SKIN, SHINE, HAIR, FUR, HOLLOW = '#a9623a', '#c98450', '#2b2027', '#9c7d5e', '#3b1f17'
DIRT, STONE = '#cf9f55', '#a9a590'
MANGO, GUAVA, PLUM = '#ffa927', '#e8412f', '#9a4fb0'
SEA_BED = -3.0


def oval(a, b, n=16, x=0, y=0):
    return [(x + a * math.cos(i / n * math.tau), y + b * math.sin(i / n * math.tau)) for i in range(n)]


def sun(m, r, z=0.0, color=GOLD):
    """Soleil à huit rayons, dans le plan xy."""
    for i in range(8):
        a = i / 8 * math.tau
        m_at = lambda t, k: (math.cos(a + t) * r * k, math.sin(a + t) * r * k)
        with m.at(z=z):
            m.slab([m_at(-.24, 1.25), m_at(0, 2.0), m_at(.24, 1.25)], .05, color, 0)
    with m.at(z=z):
        m.ball(0, 0, 0, r, r, r * .35, color, ink=0)


def emblem(m, x, y, z, s=1.0, pitch=0.0, what=None):
    """Écu jade sur un toit, tourné vers l'avant."""
    with m.at(x, y, z, 0, pitch, 0, s):
        shield = smooth([(-.62, .58), (0, .84), (.62, .58), (.76, -.06), (.5, -.62), (0, -.86), (-.5, -.62), (-.76, -.06)], 3, True)
        m.slab(shield, .22, JADE, edge='#187a68')
        m.slab(shield * .84, .25, '#2bb89b', 0)
        (what or (lambda: sun(m, .27, .14)))()


def rock(m, x, z, r, y=0.0, color=STONE):
    pts, tri = Body.ball(r, r * .62, r * .85, 2.6, 5).mesh(7)
    pts = pts * m.rnd.uniform(.86, 1.12, (len(pts), 1)) + [x, y + r * .25, z]
    m.add(pts, tri, color, crease=15)


def bush(m, x, z, s, color='#3f9142'):
    for a, b, h, r in ((-.6, 0, .3, .52), (.6, .1, .3, .5), (0, .4, .32, .52), (0, -.4, .35, .5), (0, 0, .62, .62)):
        m.ball(x + a * s, h * s, z + b * s, r * s, r * s * .85, color=color, n=12, count=8)
        m.ball(x + a * s - .1 * s, (h + r * .5) * s, z + (b + .18) * s, r * s * .55, r * s * .4, color=mix(color, '#d8f07a', .32), n=10, count=6, ink=0)


def fruit(m, x, y, z, r, color):
    m.ball(x, y, z, r, color=color, n=10, count=7, ink=m.ink * .7)
    m.ball(x - r * .3, y + r * .45, z + r * .45, r * .45, color=mix(color, '#fff3c0', .7), n=6, count=4, ink=0)


def basket(m, x, z, r, h, fruits=(), y=0.0):
    stripe = '#d9a24a'
    m.lathe([(r * .74, 0), (r * .86, h * .3), (r * .9, h * .42), (r * .96, h * .66), (r, h * .78), (r * 1.08, h * .8), (r * 1.08, h), (r * .9, h), (r * .8, h * .72)],
            [stripe, stripe, JADE, stripe, mix(stripe, INK, .25), '#e8bb62', '#e8bb62', HOLLOW], 14, x=x, y=y, z=z)
    for i, c in enumerate(fruits):
        a = i * 2.4
        k = r * .52 if i else 0
        fruit(m, x + math.cos(a) * k, y + h * (.96 if i else 1.16), z + math.sin(a) * k, r * .4, c)


def pot(m, x, z, r, color):
    m.lathe([(r * .5, 0), (r * .95, r * .5), (r, r * .8), (r * .98, r * 1.1), (r * .6, r * 1.55), (r * .45, r * 1.75), (r * .66, r * 1.95), (r * .5, r * 1.95), (r * .36, r * 1.7)],
            [color, color, BONE, color, color, color, color, HOLLOW], 14, x=x, z=z)


def fire(m, x, z, s=1.0):
    with m.at(x, 0, z, s=s):
        for i in range(8):
            a = i / 8 * math.tau
            rock(m, math.cos(a) * .56, math.sin(a) * .56, .2)
        for a in (.4, 1.5, 2.6):
            m.log((-math.cos(a) * .5, .1, -math.sin(a) * .5), (math.cos(a) * .5, .16, math.sin(a) * .5), .09, WOOD)
        for i, (r, h, c) in enumerate(((.42, 1.0, '#ff8a1e'), (.26, .66, '#ffd24a'))):
            m.lathe([(r * .5, .08), (r, .3), (r * .62, h * .62), (.01, h)], c, 7, m.ink * .7 if not i else 0, 20, z=.0 if not i else .24)
        for a in range(4):
            m.lathe([(.12, .1), (.17, .3), (.01, .74 - .08 * (a % 2))], '#ff7512', 5, m.ink * .7, 20, x=math.cos(a * 1.57 + .5) * .3, z=math.sin(a * 1.57 + .5) * .3)


def plinth(m, rx, rz, x=0.0, z=0.0, deep=.66):
    """Terre battue, au bord en dents."""
    pts, n = [], 34
    for i in range(n):
        a, k = i / n * math.tau, 1 + (.05 if i % 2 else -.05) * m.rnd.uniform(.5, 1.4)
        pts.append((math.cos(a) * rx * k, math.sin(a) * rz * k))
    with m.at(x, .05 - deep / 2, z, pitch=-90):
        m.slab(pts, deep, DIRT, 0, edge='#a9793a')
    with m.at(x, -.27, z, pitch=-90):
        m.slab([(a * .8, b * .8) for a, b in pts], .68, '#c4924a', 0)


def roof(m, w, low, high, rows, color=THATCH, count=8):
    """Chaume en grosses mèches, un rang sur l'autre."""
    h = high - low
    half = lambda k: w * (.13 + .87 * k ** .86)
    m.lathe([(half(1) * .8, low + .05), (half(.5) * .88, low + h * .5), (half(0) * .8, high)], mix(color, INK, .5), 18, 0)
    for row in reversed(range(rows)):
        k0, k1 = max(row / rows - .08, 0), (row + 1) / rows
        a, b, y0, y1 = half(k0), half(k1), high - h * k0, high - h * k1
        n = count + round(row * 1.5)
        slope = math.atan2(b - a, y0 - y1)
        out, up = math.cos(slope), math.sin(slope)
        for i in range(n):
            t = (i + (row % 2) * .5) / n * math.tau
            tone = mix(color, '#7a4a1c' if m.rnd.random() < .5 else '#fff0b0', m.rnd.uniform(0, .13))
            tip = m.rnd.uniform(1.16, 1.3)
            step = math.pi / n * 1.03

            def place(x, y, z):
                r = a + (b - a) * y + z * out
                return math.sin(t + x) * r, y0 + (y1 - y0) * y + z * up, math.cos(t + x) * r
            m.leaf([(0, step, .0), (.45, step, .1), (.88, step * .98, .3), (tip, step * .12, .34)], .2, tone, mix(tone, '#4a2a20', .16), m.ink * 1.5, place)
            if m.rnd.random() < .55:
                m.leaf([(.46, step * .1, .2), (.64, step * .14, .27), (.88, step * .1, .37)], .02, *[mix(tone, '#fff6cc', .5)] * 2, 0, lambda x, y, z: place(x - step * .45, y, z))
    for k in range(3):
        t = k / 3 * math.tau + .5
        m.log((math.sin(t) * .1, high - .3, math.cos(t) * .1), (math.sin(t) * w * .15, high + w * .22, math.cos(t) * w * .15), w * .042, WOOD)
    m.rope(0, high + .02, 0, w * .15, 3, w * .04)


def arc(m, r, t0, t1, low, high, thick, color, ink=None):
    """Panneau courbe d'un mur rond ; `low` et `high` peuvent varier le long de l'arc."""
    low, high = (np.atleast_1d(v) for v in (low, high))
    n = max(len(low), len(high), 5)
    ts, us = np.linspace(t0, t1, n), np.linspace(0, 1, n)
    lo, hi = np.interp(us, np.linspace(0, 1, len(low)), low), np.interp(us, np.linspace(0, 1, len(high)), high)
    rows = [[(math.sin(t) * q, y, math.cos(t) * q) for q, y in ((r, a), (r + thick, a), (r + thick, b), (r, b))] for t, a, b in zip(ts, lo, hi)]
    m.add(*grid(rows), color, ink, 25)


def hut(m, x, z, w, h, rise, rows, band, y=0.0, door=0.0, thatch=THATCH, walls=WALL, what=None, count=8):
    """Hutte ronde. La porte regarde l'avant, tournée de `door` degrés."""
    with m.at(x, y, z):
        m.lathe([(w, -.3), (w, h + .1), (w * .8, h + .3)], walls, 24)
        n = max(round(w * 9), 12)
        for i in range(n):
            t = i / n * math.tau
            m.tube([(math.sin(t) * w, 0, math.cos(t) * w), (math.sin(t) * w, h, math.cos(t) * w)], .022, mix(walls, INK, .6), 4, 1, 0, False)
        m.lathe([(w * .97, h * .42), (w + .07, h * .42), (w + .07, h * .68), (w * .97, h * .68)], band, 24, m.ink * .7)
        for i in range(n):
            t = (i + .5) / n * math.tau
            half = math.pi / n * .62
            arc(m, w + .06, t - half, t + half, h * .47, [h * .47, h * .64, h * .47], .035, BONE, 0)
        with m.at(yaw=door):
            t = .33 if w > 1.8 else .4
            arc(m, w * .9, -t, t, -.02, h * 1.05, w * .1 + .1, HOLLOW, 0)
            for side in (-1, 1):
                a = side * (t + .03)
                m.log((math.sin(a) * (w + .1), -.05, math.cos(a) * (w + .1)), (math.sin(a) * (w + .1), h * 1.1, math.cos(a) * (w + .1)), .1, WOOD)
            arc(m, w + .12, -t, t, [h * .62, h * .34, h * .56, h * .34, h * .62], h * 1.08, .05, RED, m.ink * .7)
        roof(m, w * 1.3, h * 1.02, h + rise, rows, thatch, count)
        if what is not False:
            k = .5
            r = w * 1.3 * (.13 + .87 * k ** .86)
            emblem(m, 0, h + rise * (1 - k), r + .42, w * .42, -math.degrees(math.atan2(w * 1.3 * .75, rise)) * .9, what)


def standard(m, x, z, h=3.0, y=0.0, yaw=0.0):
    """Bannière au soleil, coiffée de trois plumes."""
    with m.at(x, y, z, yaw):
        m.log((0, -.3, 0), (0, h, 0), .1)
        m.log((-.55, h - .15, .1), (.55, h - .15, .1), .075)
        with m.at(0, h - .2, .16):
            m.slab([(-.42, 0), (-.4, -1.3), (0, -1.66), (.4, -1.3), (.42, 0)], .08, JADE)
            for side in (0, 180):
                with m.at(0, -.7, 0, side):
                    sun(m, .16, .05)
        for k, c in ((-1, RED), (1, GOLD), (0, JADE)):
            with m.at(k * .06, h - .05, 0, roll=-k * 28):
                m.feather(.9, .34, c)


def pier(m, length, wide, start=0.0, top=.28):
    """Ponton vers le large, à planches inégales."""
    count = round(length / .52)
    for z in np.linspace(start + .5, start + length - .3, max(round(length / 2), 2)):
        for side in (-1, 1):
            m.log((side * wide * .42, SEA_BED, z), (side * wide * .42, top + .42, z), .16)
            m.rope(side * wide * .42, top + .2, z, .19, 2, .045)
    for side in (-1, 1):
        m.log((side * wide * .34, top - .2, start), (side * wide * .34, top - .2, start + length), .1)
    for i in range(count):
        j = m.rnd.uniform(-.1, .1)
        with m.at(j, top, start + (i + .5) * length / count, m.rnd.uniform(-2.5, 2.5)):
            m.slab([(-wide / 2, -.07), (wide / 2, -.07), (wide / 2, .07), (-wide / 2, .07)], length / count * .84, PLANK if i % 2 else WOOD)


def deck(m, x, z, wx, wz, top):
    """Plancher sur pilotis."""
    for a in (-.82, 0, .82):
        for b in (-.82, .82):
            m.log((x + a * wx, SEA_BED, z + b * wz), (x + a * wx, top, z + b * wz), .17)
    n = round(wx * 2 / .55)
    for i in range(n):
        with m.at(x - wx + (i + .5) * 2 * wx / n, top, z + m.rnd.uniform(-.08, .08)):
            m.slab([(-wx / n * .92, -.1), (wx / n * .92, -.1), (wx / n * .92, .1), (-wx / n * .92, .1)], wz * 2, PLANK if i % 2 else WOOD)


def spear(m, a, b, s=1.0):
    a, b = np.array(a, float), np.array(b, float)
    m.log(a, b, .055 * s)
    way = (b - a) / np.linalg.norm(b - a)
    with m.at(*b, yaw=0, roll=-math.degrees(math.atan2(way[0], way[1])), pitch=math.degrees(math.asin(np.clip(way[2], -1, 1)))):
        m.leaf([(-.05, .16 * s, .05), (.18 * s, .2 * s, .06), (.7 * s, .01, 0)], .06 * s, '#e4e1d2', '#a3a090')
        m.rope(0, -.12 * s, 0, .07 * s, 2, .035 * s)


def fish(m, s=1.0, color='#3fb4c9'):
    """Poisson la tête vers -x."""
    with m.at(s=s):
        shape = smooth([(-.62, .02), (-.28, .27), (.2, .2), (.44, .04), (.78, .34), (.68, 0), (.78, -.34), (.42, -.08), (.18, -.25), (-.28, -.27)], 3, True)
        m.slab(shape, .2, color, m.ink / max(s, .5) * .7)
        for side in (1, -1):
            m.slab([(-.55, -.04), (.4, -.03), (.16, -.2), (-.26, -.23)], .21, mix(color, '#ffffff', .4), 0)
            m.ball(-.4, .07, side * .1, .08, .08, .03, '#ffffff', ink=0, n=8, count=5)
            m.ball(-.41, .07, side * .125, .04, .04, .02, INK, ink=0, n=8, count=5)
        m.tube([(-.24, .2, .105), (-.16, 0, .115), (-.24, -.2, .105)], .02, INK, 4, 3, 0)


class Hull:
    """Coque de pirogue le long de x, relevée aux deux bouts."""

    def __init__(self, long, wide, deep, rise, power=2.6):
        self.long, self.wide, self.deep, self.rise, self.power = long, wide, deep, rise, power

    def point(self, t, u, out=0.0):
        """`t` : -1 à 1 le long de la coque ; `u` : -1 à 1 d'un bord à l'autre, 0 à la quille."""
        q = abs(t)
        half = max(self.wide * (1 - q ** self.power) ** .8, .05) + out
        top = self.rise * q ** 3.2
        keel = -self.deep * (1 - q ** 3.4) + self.rise * .82 * q ** 5
        a = u * math.pi / 2
        x = t * self.long * (1 - .05 * abs(math.cos(a)) * q)
        return x, top + (keel - out - top) * abs(math.cos(a)) ** .75, half * math.sin(a)

    def build(self, m, band, color='#a5683a'):
        ts = np.sin(np.linspace(-math.pi / 2, math.pi / 2, 29))
        us = np.array([-1, -.9, -.62, -.44, -.26, -.1, .1, .26, .44, .62, .9, 1])
        thick = .1
        rows = []
        for t in ts:
            outer = [self.point(t, u) for u in us]
            inner = []
            for u in us[::-1]:
                x, y, z = self.point(t * .965, u * .999)
                k = max(1 - thick / max(self.wide * (1 - abs(t) ** self.power) ** .8, .11), .1)
                inner.append((x, max(y, -.24) + (.0 if abs(u) > .98 else .04), z * k))
            rows.append(outer + inner)
        pts, tri = grid(rows, True)
        n = len(us)
        colors = []
        for f in tri:
            js = [v % (2 * n) if v < len(ts) * 2 * n else 0 for v in f]
            colors.append(color if max(js) < n and max(js) - min(js) <= 1 else ('#d6a56a' if any(j in (n - 1, 0) for j in js) else '#5a321d'))
        m.add(pts, tri, colors, crease=40)
        # Bande peinte et dents claires, sur chaque bord.
        for side in (-1, 1):
            def strip(t0, t1, u0, u1, tone, lift, count, saw=False):
                pts, tri = [], []
                for i in range(count):
                    a, b = t0 + (t1 - t0) * i / count, t0 + (t1 - t0) * (i + 1) / count
                    q = [self.point(a, side * u0, lift), self.point(b, side * u0, lift)]
                    q += [self.point((a + b) / 2, side * u1, lift)] if saw else [self.point(b, side * u1, lift), self.point(a, side * u1, lift)]
                    k = len(pts)
                    pts += q
                    for f in ([(0, 1, 2)] if saw else [(0, 1, 2), (0, 2, 3)]):
                        tri.append(tuple(k + j for j in (f if side > 0 else f[::-1])))
                m.add(pts, tri, tone, 0, 80, True)
            strip(-.95, .95, .64, .89, band, .012, 56)
            strip(-.6, .6, .68, .85, BONE, .028, 14, True)


# Personnages, en unités de cent pixels du dessin : les pieds à zéro, sept de haut.

def skin_shine(m, body, *shapes):
    for s in shapes:
        m.paint(body, smooth(s, 3, True), SHINE)


def legs(m, cuff, gap=.76):
    for side in (-1, 1):
        x = side * gap
        with m.joint('leg_left' if side < 0 else 'leg_right', x, 2.2, 0):
            leg(m, side, x, cuff)


def leg(m, side, x, cuff):
    m.tube([(x * .95, 2.3, 0), (x, 1.5, .06), (x, .5, 0)], [.56, .56, .44], SKIN, 12)
    foot = Body.ball(.47, .36, .82, 2.5, 9)
    with m.at(x * 1.03, .34, .3, side * 9):
        m.body(foot, SKIN, n=16)
        for k in (-.2, .06, .3):
            m.tube([(k * 1.0, .12, .72), (k * 1.05, -.12, .8)], .035, INK, 4, 1, 0)
    with m.at(x, .86, 0):
        m.lathe([(.5, -.24), (.6, -.2), (.6, .2), (.5, .24)], cuff, 14)


def torso(m):
    body = m.body(Body([(1.95, .95, .66), (2.4, 1.1, .74), (3.0, 1.25, .82), (3.6, 1.62, .96, .04), (4.15, 1.84, .98, .04), (4.6, 1.6, .84), (4.9, .95, .6), (5.05, .5, .42)], 2.5), SKIN, n=24)
    for side in (-1, 1):
        skin_shine(m, body, [(side * .22, 4.0), (side * .7, 4.22), (side * 1.2, 4.06), (side * 1.22, 3.72), (side * .7, 3.56), (side * .26, 3.66)], [(side * .16, 2.74), (side * .62, 2.8), (side * .6, 3.1), (side * .16, 3.06)])
        m.stroke(body, [(0, 3.42), (side * .5, 3.32), (side * 1.0, 3.42), (side * 1.36, 3.66)], .075)
        m.stroke(body, [(side * .06, 3.42), (side * .5, 4.2), (side * 1.0, 4.4)], .05, mix(SKIN, INK, .5), side=-1)
    m.stroke(body, [(0, 4.3), (0, 3.4), (0, 2.5)], .07)
    m.stroke(body, [(0, 4.5), (0, 3.4), (0, 2.5)], .07, side=-1)
    m.stroke(body, [(-.7, 2.66), (0, 2.58), (.7, 2.66)], .05)
    return body


def limb(m, points, cuff=GOLD, r=.45, where=.8):
    """Bras, bracelet au poignet, et poing fermé au bout."""
    m.tube(points, [r * .98, r * 1.05, r * .92, r * .88], SKIN, 12)
    path = smooth(points, 10)
    k = int(len(path) * where)
    way = path[k] - path[k - 3]
    way /= np.linalg.norm(way)
    pitch, yaw = math.degrees(math.acos(np.clip(way[1], -1, 1))), math.degrees(math.atan2(way[0], way[2]))
    with m.at(*path[k], yaw, pitch):
        m.lathe([(r * .9, -.2), (r * 1.15, -.17), (r * 1.15, .17), (r * .9, .2)], cuff, 14)


def fist(m, x, y, z, yaw=0.0, s=1.0, pitch=0.0):
    with m.at(x, y, z, yaw, pitch, s=s):
        m.body(Body.ball(.54, .48, .52, 2.9, 10), SKIN, n=16)
        for k in (-.27, 0, .27):
            m.tube([(k, .3, .49), (k, -.1, .52)], .035, INK, 4, 1, 0)


def head(m, look='fierce', paint=RED, hair=True, cap=False):
    """Tête carrée au regard dur, le milieu du visage à l'origine."""
    face = m.body(Body([(-1.12, .62, .56, .1), (-.98, .92, .8, .06), (-.5, 1.12, .98), (.1, 1.2, 1.04), (.7, 1.14, 1.0), (1.05, .8, .7), (1.16, .4, .4)], 2.7), SKIN, n=28)
    for side in (-1, 1):
        x = side * .52
        skin_shine(m, face, [(side * .5, -.46), (side * .86, -.42), (side * .88, -.2), (side * .56, -.26)])
        lid = [(x - side * .42, -.06), (x + side * .4, .26), (x + side * .36, -.1), (x + side * .08, -.26), (x - side * .3, -.24)]
        big = [(x + (a - x) * 1.24, .02 + (b - .02) * 1.3) for a, b in lid]
        m.paint(face, big, INK, .014)
        m.paint(face, lid, '#fff6dc' if hair else '#ffe98a', .024)
        m.paint(face, oval(.11, .13, 10, x - side * .02, -.07), INK, .034)
        m.tube([(x - side * .5, .02, face.front(x - side * .5, .1) + .05), (x, .24, face.front(x, .3) + .06), (x + side * .5, .46, face.front(x + side * .5, .4) + .04)], [.12, .13, .07], INK, 7, 3, 0)
        for k in (0, .24):
            m.stroke(face, [(side * .6, -.34 - k), (side * 1.08, -.28 - k)], .11, paint, .02)
    m.ball(0, -.22, face.front(0, -.22) + .06, .2, .24, .2, SKIN, 2.4, 10, m.ink * .7)
    if look == 'sly':
        m.stroke(face, [(-.4, -.64), (.05, -.78), (.48, -.68), (.66, -.46)], .1)
        m.stroke(face, [(.58, -.4), (.74, -.5)], .07)
    else:
        m.stroke(face, [(-.5, -.74), (-.1, -.62), (.5, -.72)], .11)
        m.stroke(face, [(-.18, -.94), (.18, -.94)], .07)
    if hair:
        # Une calotte en arrière, une frange dentelée, deux pans droits jusqu'aux épaules.
        with m.at(0, .34, -.32):
            m.body(Body([(-1.55, 1.12, .7, -.1), (-1.2, 1.32, .92), (-.3, 1.4, 1.02), (.5, 1.4, 1.1), (1.0, 1.12, .92), (1.3, .5, .45)], 2.8), HAIR, n=28)
        n, rows = 15, []
        for i in range(n):
            x = -1.24 + 2.48 * i / (n - 1)
            base = .52 if i % 2 else .74
            if abs(x) > 1.05:
                base = -1.05
            z = lambda y, o: max(face.front(min(max(x, -1.12), 1.12), min(y, .9)), -.1) + o
            rows.append([(x, base, z(base, .0)), (x, base, z(base, .16)), (x, .95, z(.7, .2)), (x * .8, 1.36, .5), (x * .8, 1.3, -.1)])
        m.add(*grid(rows), HAIR, crease=35)
        m.ball(-.5, 1.42, .42, .34, .1, .2, '#75656a', ink=0)
    return face


def necklace(m):
    body = Body([(4.2, 1.9, 1.0, .03), (4.7, 1.45, .8, .03), (4.95, .9, .6, .03)], 2.5)
    for i in range(11):
        a = math.pi * (i + .5) / 11
        x, y = -math.cos(a) * .98, 4.72 - math.sin(a) * .42
        with m.at(x, y, body.front(x, y) + .06, x * 18, -14):
            m.slab([(-.1, .12), (.1, .12), (.07, -.17), (-.07, -.17)], .12, (GOLD, JADE, BONE)[i % 3], m.ink * .6)


def belt(m, color='#8a5630'):
    m.lathe([(1.06, 2.12), (1.22, 2.18), (1.22, 2.5), (1.08, 2.56)], color, 20)


def kilt(m, color, low=1.2, teeth=11):
    """Pagne court au bas dentelé."""
    rows, n = [], teeth * 2
    for i in range(n + 1):
        a = i / n * math.tau
        y = low if i % 2 else low + .3
        ring = lambda r, h: (math.sin(a) * r * 1.1, h, math.cos(a) * r * .84)
        rows.append([ring(1.02, 2.3), ring(1.32, y), ring(1.24, y), ring(.96, 2.3)])
    m.add(*grid(rows, True, (False, False)), color, crease=30)


def monkey(m, sack=False, is_free=False):
    """Ouistiti : grosses touffes blanches, regard de voleur. `is_free` : articulé, pour courir seul."""
    part = m.joint if is_free else (lambda *_: nullcontext())
    for side in (-1, 1):
        with part('leg_left' if side < 0 else 'leg_right', side * .3, .4, .1):
            m.tube([(side * .2, .4, .05), (side * .5, .36, .3), (side * .42, .12, .2)], [.17, .15, .11], FUR, 8)
            m.ball(side * .45, .1, .34, .16, .1, .26, '#5d4231', n=8, count=6)
    with part('body', 0, .4, 0):
        body = Body([(.08, .28, .24), (.35, .47, .38), (.75, .46, .38), (1.1, .3, .28), (1.2, .1, .1)], 2.2)
        m.body(body, FUR, n=14)
        m.paint(body, oval(.25, .34, 12, 0, .52), '#f3dfb6')
        with part('tail', 0, .35, -.3):
            tail = smooth([(-.1, .3, -.3), (-.9, .2, -.7), (-1.4, .75, -.6), (-1.3, 1.4, -.45), (-.85, 1.45, -.4), (-.85, 1.05, -.4)], 5)
            for i in range(0, len(tail) - 1, 3):
                m.tube(tail[i:i + 4], .15, ('#d9bf95', '#5d4231')[(i // 3) % 2], 8, 1, round_ends=False)
        if sack:
            with part('loot', -.55, 1.15, -.5), m.at(-.55, 1.15, -.5, 0, 0, 10):
                m.body(Body([(-.75, .3, .3), (-.5, .62, .56), (0, .74, .66), (.5, .56, .5), (.7, .4, .36)], 2.2), BONE, n=16)
                for i, c in enumerate((GOLD, MANGO, GOLD, GOLD)):
                    fruit(m, math.cos(i * 1.7) * .24, .84 + .06 * (i % 2), math.sin(i * 1.7) * .2, .2, c)
                for yaw in (0, 180):
                    with m.at(0, 0, 0, yaw):
                        sun(m, .15, .66)
        left = [(-.3, 1.0, .1), (-.5, .95, .34), (-.42, 1.3, .1)] if sack else [(-.3, .98, .05), (-.66, .74, .16), (-.4, .46, .3)]
        right = [(.32, .98, .05), (.8, .8, .22), (1.0, 1.15, .3)] if sack else [(.32, .98, .05), (.78, 1.0, .1), (.86, 1.5, .16)]
        m.tube(left, .12, FUR, 8)
        with part('arm_right', .32, .98, .05):
            m.tube(right, .12, FUR, 8)
        with part('head', 0, 1.2, 0):
            muzzle(m)


def muzzle(m):
    with m.at(0, 1.62, .08):
        for side in (-1, 1):
            with m.at(side * .52, 0, -.12, side * 14):
                m.slab([(0, .44), (side * .56, .8), (side * .44, .36), (side * .84, .22), (side * .5, 0), (side * .7, -.36), (0, -.36)], .2, '#fdf6e2', edge='#d8cdbb')
        skull = m.body(Body.ball(.66, .62, .56, 2.4, 11), FUR, n=18)
        m.paint(skull, smooth([(-.54, .06), (-.42, .36), (-.04, .2), (.04, .2), (.42, .36), (.54, .06), (.36, -.4), (0, -.5), (-.36, -.4)], 3, True), '#f7e2b8')
        m.paint(skull, [(-.15, .58), (0, .2), (.15, .58)], '#fdf6e2', .02)
        for side in (-1, 1):
            m.paint(skull, oval(.22, .22, 14, side * .27, .02), INK, .022)
            m.paint(skull, oval(.16, .16, 14, side * .27, .02), '#ffb52e', .032)
            m.paint(skull, oval(.08, .08, 10, side * .25, 0), INK, .042)
            m.paint(skull, oval(.035, .035, 6, side * .3, .07), '#ffffff', .052)
            m.stroke(skull, [(side * .5, .34), (side * .08, .17)], .1, lift=.05)
        m.ball(0, -.2, .58, .1, .07, .07, INK, ink=0, n=8, count=5)
        m.stroke(skull, [(-.2, -.32), (.04, -.39), (.28, -.28)], .06, lift=.024)


# Gestes.

def ease(t, a, b):
    """De 0 à 1 entre deux instants, en douceur."""
    k = min(max((t - a) / (b - a), 0), 1)
    return k * k * (3 - 2 * k)


def stride(m, arms, more=None):
    """Attente et marche communes aux unités. `arms` : part du balancement de chaque bras chargé."""
    wave = lambda t: math.sin(t * math.tau)
    sides = {'arm_left': 1, 'arm_right': -1}
    more = more or {}
    m.clip('idle-loop', 2.6, {
        'body': lambda t: (0, wave(t) * 1.2, wave(t) * 1.4, (0, wave(2 * t) * .04, 0)), 'head': lambda t: (wave(t) * 12, 0, 0),
        'leg_left': lambda t: (0, 0, 0), 'leg_right': lambda t: (0, 0, 0),
    } | {arm: (lambda t, k=side: (0, wave(t + .15) * 3 * k, 0)) for arm, side in sides.items()} | more)
    m.clip('walk-loop', .8, {
        'body': lambda t: (wave(t) * 5, 4, wave(t) * 3, (0, abs(wave(t)) * .2 - .1, 0)), 'head': lambda t: (-wave(t) * 4, -3, 0),
        'leg_left': lambda t: (0, wave(t) * 34, 0, (0, max(math.cos(t * math.tau), 0) * -.0 + max(-math.cos(t * math.tau), 0) * .3, 0)),
        'leg_right': lambda t: (0, -wave(t) * 34, 0, (0, max(math.cos(t * math.tau), 0) * .3, 0)),
    } | {arm: (lambda t, k=arms[arm] * side: (0, -wave(t) * 30 * k, 0)) for arm, side in sides.items()} | more)


# Bâtiments.

def el_pueblo():
    m = Model(.05, 4)
    # Le village domine la grève ; le ponton descend vers l'eau, à zéro.
    m.moved = np.array([0, 1.0, -2.6])
    plinth(m, 7.2, 4.6, 0, -.7, 2.2)
    hut(m, 0, -1.4, 2.7, 2.0, 4.9, 5, JADE)
    hut(m, -4.7, -.2, 1.55, 1.4, 2.6, 3, RED, door=-14, what=False)
    hut(m, 4.7, -.2, 1.55, 1.4, 2.6, 3, GOLD, door=14, what=False)
    standard(m, -2.35, 1.9)
    standard(m, 2.35, 1.9)
    fire(m, -4.3, 2.7, 1.1)
    pot(m, 4.0, 2.6, .55, '#c8562f')
    pot(m, 5.15, 2.3, .42, JADE)
    for x, z, r in ((-6.4, 1.6, .5), (6.3, 1.4, .45), (2.6, 3.5, .3)):
        rock(m, x, z, r)
    bush(m, -6.6, -1.9, .85)
    bush(m, 6.7, -1.8, .95)
    m.moved = np.zeros(3)
    pier(m, 7.4, 2.2, 1.0, .85)
    with m.at(2.6, .4, 6.6, 78):
        Hull(2.1, .55, .55, .75).build(m, JADE)
    return m


def feast():
    """La fête du village, sur sa place de terre battue : grand feu, ronde de quatre danseurs, deux tambours."""
    m = Model(.05, 91)
    m.lathe([(.01, .06), (2.5, .06), (2.85, -.04), (2.9, -1.2)], [DIRT, '#c4924a', '#a9793a'], 26)
    moves, wave = {}, lambda t: math.sin(t * math.tau)
    hop = lambda t, late: abs(math.sin((t * 8 + late) * math.tau))
    size = .2

    def arm(points):
        m.tube(points, [.46, .4, .5], SKIN, 6, 2)

    def villager(name, colors, arms):
        """Vu de loin et en nombre : les volumes de `torso` et de `head`, sans leurs détails."""
        with m.joint(name, 0, 2.2, 0):
            m.body(Body([(1.95, .95, .66), (3.0, 1.25, .82), (4.15, 1.84, .98), (5.0, .6, .45)], 2.5), SKIN, n=10)
            m.lathe([(1.0, 4.95), (1.75, 4.45), (1.5, 4.2)], colors[1], 9)
            kilt(m, colors[0], teeth=6)
            with m.at(0, 6.05, .1):
                face = m.body(Body([(-1.12, .62, .56), (-.5, 1.12, .98), (.6, 1.16, 1.0), (1.1, .5, .5)], 2.7), SKIN, n=12)
                with m.at(0, .34, -.32):
                    m.body(Body([(-1.5, 1.12, .7), (-.3, 1.42, 1.02), (.5, 1.42, 1.15), (1.3, .5, .45)], 2.8), HAIR, n=12)
                m.lathe([(1.3, .42), (1.4, .5), (1.4, .82), (1.3, .9)], colors[1], 12)
                for side in (-1, 1):
                    m.paint(face, oval(.24, .2, 7, side * .5, -.05), '#fff6dc', .03, fine=1)
                    m.paint(face, oval(.12, .14, 6, side * .47, -.07), INK, .05, fine=1)
                m.stroke(face, [(-.4, -.6), (0, -.72), (.4, -.6)], .13, steps=1)
                for i in (-1, 0, 1):
                    with m.at(i * .34, 1.0, -.5, 0, -14, i * -16):
                        m.slab([(-.2, 0), (-.26, .9), (0, 1.6), (.26, .9), (.2, 0)], .14, (colors[1], GOLD, colors[0])[i + 1])
            arms()
        for side in (-1, 1):
            x = side * .76
            with m.joint(f'{name}_leg_{side + 1}', x, 2.2, 0):
                m.tube([(x * .95, 2.3, 0), (x, .4, 0)], [.56, .44], SKIN, 6, 1)
                m.ball(x * 1.03, .32, .3, .45, .34, .78, SKIN, 2.5, 8, count=4)

    with m.at(0, .06, 0):
        with m.joint('flames', 0, 0, 0):
            # Vu de loin : un trait plus fin, sinon les pierres deviennent des taches.
            m.ink = .025
            fire(m, 0, 0, 1.35)
            m.ink = .05
        moves['ring'] = lambda t: (t * 360, 0, 0)
        with m.joint('ring', 0, 0, 0):
            for i, colors in enumerate(((JADE, RED), (RED, GOLD), (GOLD, BLUE), (BLUE, JADE))):
                a, name = i / 4 * math.tau + .4, f'dancer_{i}'

                def raised():
                    for side in (-1, 1):
                        arm([(side * 1.55, 4.3, .1), (side * 2.35, 4.9, .3), (side * 2.15, 6.5, .5)])
                with m.at(math.cos(a) * 1.3, 0, math.sin(a) * 1.3, math.degrees(math.atan2(-math.cos(a), -math.sin(a))), s=size):
                    villager(name, colors, raised)
                late = i * .25
                moves[name] = lambda t, late=late: (wave(t * 8 + late) * 26, 0, 0, (0, hop(t, late) * .16, 0))
                for side in (0, 2):
                    # Un pied puis l'autre.
                    moves[f'{name}_leg_{side}'] = lambda t, late=late, side=side: (0, 0, 0, (0, max(wave(t * 8 + late + side / 4), 0) * .26, 0))
        for i, (x, colors) in enumerate(((-2.3, (RED, JADE)), (2.3, (JADE, RED)))):
            name = f'drummer_{i}'
            with m.at(x, 0, .3, 90 if x < 0 else -90, s=size):
                m.lathe([(.8, 0), (1.15, .5), (1.3, 1.7), (1.25, 2.75), (1.34, 2.8), (1.34, 3.0), (1.18, 3.06), (.01, 3.06)],
                        [WOOD, RED, WOOD, GOLD, BONE, BONE, '#f3dfb6'], 10, z=2.0)

                def beating():
                    for side in (-1, 1):
                        with m.joint(f'{name}_arm_{side + 1}', side * 1.55, 4.3, .1):
                            arm([(side * 1.55, 4.3, .1), (side * 1.9, 3.7, .7), (side * .6, 3.55, 2.0)])
                villager(name, colors, beating)
            moves[name] = lambda t, i=i: (wave(t * 4 + i * .5) * 7, 0, 0)
            for side in (0, 2):
                moves[f'{name}_arm_{side}'] = lambda t, i=i, side=side: (0, 0, 0, (0, abs(wave(t * 8 + side / 8 + i * .125)) * .17, 0))
    moves['flames'] = lambda t: (wave(t * 8) * 5, 0, 0)
    m.clip('dance-loop', 8.0, moves, 96)
    return m


def marmoset_face(m, z):
    """Tête de ouistiti, en or sur l'écu."""
    with m.at(z=z):
        for side in (-1, 1):
            m.slab([(side * x, y) for x, y in ((.18, .28), (.56, .46), (.48, .2), (.6, .06), (.44, -.08), (.2, -.14))][::side], .05, BONE, 0)
        m.slab(oval(.34, .38, 16), .08, GOLD, 0)
    with m.at(z=z + .06):
        for side in (-1, 1):
            m.slab(oval(.08, .09, 8, side * .13, .05), .06, INK, 0)


def training_camp():
    """Camp de dressage : le portique et sa corde à fruit, le cerceau, l'établi au marteau."""
    m = Model(.045, 11)
    plinth(m, 4.6, 4.0, 0, .2)
    hut(m, 0, -.9, 2.05, 1.55, 3.3, 4, GOLD, thatch=LEAF, walls=HIDE, what=lambda: marmoset_face(m, .14))
    for i in range(13):
        a = math.radians(92 + i * 176 / 12)
        x, z, h = math.sin(a) * 3.95, .1 + math.cos(a) * 3.5, m.rnd.uniform(1.2, 1.6)
        with m.at(x, 0, z, math.degrees(a)):
            m.lathe([(.24, -.3), (.24, h), (.01, h + .4)], [WOOD, mix(WOOD, '#ffe6b0', .4)], 7, crease=30)
    # Portique.
    with m.at(-2.9, 0, 1.9, 14):
        for a in (-1, 1):
            m.log((a * 1.3, -.2, 0), (a * 1.15, 2.5, 0), .13)
            m.rope(a * 1.15, 2.45, 0, .17, 2, .06)
        m.log((-1.55, 2.5, 0), (1.55, 2.5, 0), .12)
        m.tube([(.35, 2.5, 0), (.4, 1.75, .04), (.35, 1.2, 0)], .05, '#e3c98d', 6, 2)
        fruit(m, .35, 1.0, 0, .27, MANGO)
        m.tube([(-.55, 2.5, 0), (-.55, 1.35, 0)], .05, '#e3c98d', 6, 1)
        m.log((-.85, 1.35, 0), (-.25, 1.35, 0), .07)
    # Cerceau de vannerie au bout d'un piquet.
    with m.at(3.05, 0, 1.7, -16):
        m.log((0, -.2, 0), (0, .95, 0), .13)
        ring = [(math.sin(a) * .85, 1.75 + math.cos(a) * .85, 0) for a in np.linspace(0, math.tau, 25)]
        m.tube(ring, .13, RED, 7, 1)
        for i in range(8):
            a = i / 8 * math.tau
            with m.at(math.sin(a) * .85, 1.75 + math.cos(a) * .85, 0, 0, 0, -math.degrees(a)):
                m.lathe([(.15, -.09), (.18, 0), (.15, .09)], BONE, 7, m.ink * .5)
    # Établi : un maillet y attend.
    with m.at(.15, 0, 2.75, -8):
        for a in (-1, 1):
            for b in (-1, 1):
                m.log((a * .75, -.2, b * .26), (a * .7, .72, b * .24), .09)
        with m.at(0, .8, 0, pitch=-90):
            m.slab([(-1.0, -.45), (1.0, -.45), (1.0, .45), (-1.0, .45)], .16, '#b9814e')
        m.log((-.55, .98, .1), (.2, .98, -.1), .07)
        m.log((.12, .98, -.36), (.28, .98, .2), .19, STONE, 8)
        for x in (.6, .78):
            m.log((x, .88, .1), (x, 1.12, .1), .04, '#d8d5c4')
    basket(m, 2.0, 3.0, .42, .62, (MANGO, GUAVA, PLUM, MANGO))
    fruit(m, 1.35, .2, 3.35, .16, GUAVA)
    for x, z, r in ((-4.1, 3.0, .32), (4.3, 2.7, .38)):
        rock(m, x, z, r)
    return m


def sprig(m, x, y, z, s, yaw, color, tilt=24):
    """Feuille large, posée à plat ou dressée."""
    with m.at(x, y, z, yaw, -90 + tilt, s=s):
        m.slab([(0, 0), (.26, .2), (.32, .5), (0, .95), (-.32, .5), (-.26, .2)], .07, color)


def trellis(m, x, z):
    """Treille basse : le feuillage court sur les perches, les fruits pendent dessous et mûrissent dessus."""
    wide, deep, high = 1.15, 1.75, 1.75
    with m.at(x, 0, z):
        for a in (-1, 1):
            for b in (-1, 0, 1):
                m.log((a * wide, -.3, b * deep), (a * wide, high, b * deep), .1)
                m.rope(a * wide, high - .08, b * deep, .13, 2, .05)
            m.log((a * wide, high, -deep - .3), (a * wide, high, deep + .3), .085)
        for i in range(6):
            b = -deep + i * deep * .4
            m.log((-wide - .35, high + .14, b), (wide + .35, high + .14, b), .06, '#b9814e')
        for i in range(38):
            a, b = m.rnd.uniform(-wide - .2, wide + .2), m.rnd.uniform(-deep - .1, deep + .1)
            # Des trous laissent voir les perches.
            if math.sin(a * 3.1 + 1) + math.cos(b * 2.6) > -1.1:
                sprig(m, a, high + .24, b, m.rnd.uniform(.7, .95), m.rnd.uniform(0, 360), ('#5aa52c', '#7cbf3a', '#3f8f3a')[i % 3], 8)
        for a, b, c in ((-.7, -1.3, MANGO), (.55, -.9, GUAVA), (-.35, .1, MANGO), (.75, .75, MANGO), (-.8, 1.25, GUAVA)):
            fruit(m, a, high + .42, b, .23, c)
        for a, b, c in ((1.25, -1.1, MANGO), (1.25, .5, GUAVA), (-.6, 1.95, MANGO), (.1, 1.95, GUAVA), (.75, 1.95, MANGO), (-1.25, -.4, GUAVA), (-1.25, .9, MANGO)):
            m.tube([(a, high, b), (a, high - .4, b)], .03, '#3f8f3a', 5, 1, 0)
            fruit(m, a, high - .52, b, .2, c)


def garden(m, x, z):
    """Carré de terre bordé de rondins : un rang d'ananas, un de courges, un autre d'ananas."""
    wide, deep = 1.35, 1.65
    with m.at(x, 0, z):
        with m.at(0, .1, 0, pitch=-90):
            m.slab([(-wide, -deep), (wide, -deep), (wide, deep), (-wide, deep)], .34, '#8a5a30')
        for side in (-1, 1):
            m.log((side * wide, .2, -deep - .15), (side * wide, .2, deep + .15), .15)
            m.log((-wide - .15, .24, side * deep), (wide + .15, .24, side * deep), .15)
        for row in range(3):
            a = -.85 + row * .85
            for i in range(4 if row != 1 else 3):
                b = -1.2 + i * (.8 if row != 1 else 1.15)
                if row != 1:
                    m.ball(a, .55, b, .25, .34, color=MANGO, n=8, count=6)
                    for k in range(5):
                        with m.at(a, .82, b, k * 72, 0, 24):
                            m.slab([(-.09, 0), (0, .52), (.09, 0)], .05, '#3f8f3a' if k % 2 else '#7cbf3a')
                else:
                    m.ball(a, .46, b, .34, .25, color='#f07b3c', n=9, count=6)
                    m.log((a, .66, b), (a + .06, .84, b), .05, '#5aa52c')
                    for k in (40, 220):
                        sprig(m, a, .34, b, .62, k + i * 30, '#5aa52c', 12)


def gatherers_camp():
    m = Model(.045, 21)
    plinth(m, 4.8, 3.7, 0, .3)
    hut(m, 0, -.6, 1.6, 1.35, 3.0, 4, GOLD, count=7, what=lambda: (fruit(m, 0, -.08, .16, .38, MANGO), m.slab([(0, .3), (.34, .62), (.62, .46), (.3, .22)], .34, '#a5dc4a', 0)))
    trellis(m, -3.35, -.75)
    garden(m, 3.4, -.9)
    with m.at(2.7, 0, 1.75, 12):
        for a in (-1, 1):
            for b in (-1, 1):
                m.log((a * .95, -.2, b * .3), (a * .95, .75, b * .3), .08)
        with m.at(0, .8, 0):
            m.slab([(-1.2, -.07), (1.2, -.07), (1.2, .07), (-1.2, .07)], .95, PLANK)
        for i in range(10):
            fruit(m, -.9 + (i % 5) * .45, 1.06, -.2 + (i // 5) * .42, .19, (GUAVA, MANGO, PLUM)[i % 3])
    basket(m, -1.0, 2.6, .56, .8, (MANGO, GUAVA, MANGO, PLUM, MANGO))
    basket(m, .55, 2.95, .64, .9, (GUAVA, PLUM, MANGO, GUAVA, PLUM))
    basket(m, -3.7, 2.0, .46, .64, (PLUM, PLUM, GUAVA, PLUM))
    for x, z, c in ((-2.0, 3.0, MANGO), (-1.75, 3.2, GUAVA), (1.5, 3.2, PLUM)):
        fruit(m, x, .24, z, .16, c)
    rock(m, 4.4, 1.6, .36)
    return m


def storehouse():
    """Le grenier du village : une case sur pilotis, à l'abri des rats et de la marée."""
    m = Model(.045, 33)
    plinth(m, 4.2, 3.5, 0, .3)
    top = 1.15
    for x in (-1.75, 0, 1.75):
        for z in (-1.9, .5):
            m.log((x, -.2, z), (x, top, z), .13, WOOD)
            m.lathe([(.13, 0), (.34, .02), (.34, .1), (.13, .12)], PLANK, 10, x=x, y=.72, z=z)
    for i in range(9):
        with m.at(-2.1 + i * .525, top - .1, -.7):
            m.slab([(-.25, -.08), (.25, -.08), (.25, .08), (-.25, .08)], 3.6 + .16 * (i % 2), PLANK if i % 2 else mix(PLANK, INK, .14))
    hut(m, 0, -.75, 1.45, 1.2, 2.6, 4, JADE, y=top, count=7, what=lambda: basket(m, 0, .1, .34, .42, (MANGO,), -.2))
    for side in (-1, 1):
        m.log((side * .36, .02, 2.25), (side * .36, top + .1, 1.0), .07)
    for i in range(4):
        m.log((-.44, .25 + i * .27, 2.05 - i * .28), (.44, .25 + i * .27, 2.05 - i * .28), .055, '#b9814e')
    basket(m, -1.75, .45, .4, .56, (MANGO, GUAVA, PLUM, MANGO), top)
    basket(m, 1.75, .45, .4, .56, (PLUM, GUAVA, PLUM), top)
    pot(m, -2.5, 2.2, .5, '#c9663c')
    pot(m, -1.6, 2.65, .38, '#e0a13f')
    basket(m, 1.75, 2.35, .56, .78, (GUAVA, MANGO, GUAVA, PLUM, MANGO))
    for i, (x, y) in enumerate(((2.75, .2), (3.15, .2), (2.95, .52))):
        m.log((x, y, .5), (x, y, 1.75), .19)
    rock(m, -3.6, 1.0, .36)
    bush(m, 3.5, -1.2, .7)
    return m


# Niveaux du village et du grenier : chacun ne porte que ce qu'il ajoute au précédent.

def drum(m, x, z, y, w, h, rise, rows, band):
    """Étage posé sur un grand toit : un tambour de cannes, puis un second toit."""
    with m.at(x, y, z):
        m.lathe([(w, 0), (w, h + .1), (w * .8, h + .2)], WALL, 18)
        m.lathe([(w * .97, h * .5), (w + .07, h * .5), (w + .07, h * .78), (w * .97, h * .78)], band, 18, m.ink * .7)
        roof(m, w * 1.38, h, h + rise, rows, count=7)


def plumes(m, x, y, z, s):
    """Couronne de plumes au sommet d'un toit."""
    m.rope(x, y - .1 * s, z, .3 * s, 3, .09 * s)
    for k, c in ((-2, RED), (2, GOLD), (-1, JADE), (1, RED), (0, GOLD)):
        # Croisées, pour se voir de partout.
        for yaw in (0, 90):
            with m.at(x, y, z, yaw):
                with m.at(k * .1 * s, 0, .03 * k, roll=-k * 24):
                    m.feather(2.1 * s, .75 * s, c)


def lookout(m, x, z, y, band):
    """Mirador : quatre perches, un plancher, un petit toit."""
    with m.at(x, y, z):
        for a in (-.75, .75):
            for b in (-.75, .75):
                m.log((a, -1.2, b), (a * .72, 3.9, b * .72), .12)
        for yaw in (0, 90, 180, 270):
            with m.at(yaw=yaw):
                m.log((-.72, .5, .74), (.6, 2.7, .62), .07)
        hut(m, 0, 0, .8, .85, 1.7, 2, band, 3.7, count=6, what=False)


def pueblo_2():
    """Une palissade sur chaque flanc."""
    m = Model(.05, 41)
    m.moved = np.array([0, 1.0, -2.6])
    for side in (-1, 1):
        plinth(m, 1.3, 3.0, side * 6.9, -.9, 2.2)
        for i in range(9):
            t = i / 8
            x, z, h = side * (6.9 + math.sin(t * math.pi) * .75), 1.6 - t * 4.9, 1.7 + .28 * math.sin(i * 2.3)
            m.tube([(x, -.5, z), (x, h, z), (x, h + .5, z)], [.24, .22, .02], WOOD if i % 2 else PLANK, 6, 1)
        for y in (.55, 1.25):
            m.tube([(side * (6.9 + math.sin(t * math.pi) * .75 + .24), y, 1.6 - t * 4.9) for t in np.linspace(0, 1, 7)], .07, '#e3c98d', 5, 1)
    return m


def pueblo_3():
    """Deux huttes de plus, derrière la grande."""
    m = Model(.05, 42)
    m.moved = np.array([0, 1.0, -2.6])
    for side, band in ((-1, GOLD), (1, RED)):
        plinth(m, 2.3, 1.9, side * 3.5, -4.3, 2.2)
        hut(m, side * 3.5, -4.3, 1.4, 1.35, 2.9, 3, band, door=180 - side * 20, what=False)
    return m


def pueblo_4():
    """Un étage sur le grand toit, et des provisions."""
    m = Model(.05, 43)
    m.moved = np.array([0, 1.0, -2.6])
    drum(m, 0, -1.4, 5.5, 1.35, 1.25, 2.6, 3, RED)
    basket(m, -5.6, 2.35, .5, .62, (MANGO, GUAVA, MANGO))
    basket(m, 3.0, 2.7, .5, .62, (GUAVA, PLUM, GUAVA))
    return m


def pueblo_5():
    """La couronne de plumes et deux miradors."""
    m = Model(.05, 44)
    m.moved = np.array([0, 1.0, -2.6])
    plumes(m, 0, 9.75, -1.4, 1.0)
    for side, band in ((-1, GOLD), (1, RED)):
        plinth(m, 1.35, 1.35, side * 6.5, -4.6, 2.2)
        lookout(m, side * 6.5, -4.6, 0, band)
    return m


def small_store(m, x, z, band):
    top = .85
    with m.at(x, 0, z):
        for a in (-.62, .62):
            for b in (-.62, .62):
                m.log((a, -.4, b), (a, top, b), .11, WOOD)
        m.lathe([(.01, top - .1), (1.12, top - .1), (1.12, top + .06), (.01, top + .06)], PLANK, 8)
        hut(m, 0, 0, .86, .8, 1.55, 3, band, top, count=6, what=False)


def storehouse_2():
    m = Model(.045, 45)
    small_store(m, -3.2, -1.7, RED)
    return m


def storehouse_3():
    m = Model(.045, 46)
    small_store(m, 3.2, -1.7, GOLD)
    return m


def storehouse_4():
    m = Model(.045, 47)
    drum(m, 0, -.75, 3.75, .74, .8, 1.6, 2, RED)
    basket(m, -3.1, 1.3, .42, .56, (MANGO, GUAVA, PLUM))
    return m


def storehouse_5():
    m = Model(.045, 48)
    plumes(m, 0, 6.1, -.75, .62)
    standard(m, -2.45, 1.5, 2.6)
    standard(m, 2.45, 1.4, 2.6)
    return m


# Chantiers : un membre par couche, nommé d'après les stades où il se voit (`ConstructionStage`).

def logs(m, x, z, yaw=0.0, y=0.0):
    with m.at(x, y, z, yaw):
        for i, (a, b) in enumerate(((-.36, .16), (0, .16), (.36, .16), (-.18, .44), (.18, .44))):
            m.log((-1.0 - .06 * (i % 2), b, a), (1.0, b, a), .16, WOOD if i % 2 else PLANK)


def thatch(m, x, z, y=0.0):
    """Trois bottes de chaume debout."""
    with m.at(x, y, z):
        for a, b, lean in ((-.36, 0, -5), (.36, .05, 6), (0, -.32, 0)):
            with m.at(a, 0, b, roll=lean):
                m.lathe([(.01, 0), (.3, 0), (.17, .62), (.36, 1.2), (.01, 1.12)], THATCH, 8)
                m.rope(0, .62, 0, .19, 2, .05)


def village_site():
    """Une hutte en chantier : les piquets, la charpente, le toit, puis les murs."""
    m = Model(.045, 49)
    w, h = 1.75, 1.5
    ring = [(math.sin(t) * w, math.cos(t) * w) for t in np.linspace(0, math.tau, 9)[:-1] + math.tau / 16]
    with m.joint('stage_1_4'):
        plinth(m, 3.7, 3.3)
        logs(m, 2.3, 2.2, 18)
    with m.joint('stage_1_3'):
        thatch(m, -2.4, 2.0)
    with m.joint('stage_1_1'):
        for i, (x, z) in enumerate(ring):
            m.log((x, -.2, z), (x, .55 + .2 * (i % 3), z), .11)
    with m.joint('stage_2_4'):
        for i, (x, z) in enumerate(ring):
            m.log((x, -.2, z), (x, h, z), .11)
            a, b = ring[(i + 1) % 8]
            m.log((x, h, z), (a, h, b), .08)
    with m.joint('stage_2_2'):
        for x, z in ring:
            m.log((x * 1.3, h - .15, z * 1.3), (x * .1, h + 2.6, z * .1), .085)
        for k in (.72, .4):
            m.tube([(x * 1.32 * k, h + 2.75 * (1 - k) - .1, z * 1.32 * k) for x, z in ring + ring[:1]], .05, '#e3c98d', 5, 1)
        m.rope(0, h + 2.5, 0, .2, 3, .06)
    with m.joint('stage_3_4'):
        roof(m, w * 1.3, h * 1.02, h + 2.6, 4)
    with m.joint('stage_4_4'):
        m.lathe([(w * .94, -.2), (w * .94, h)], WALL, 20)
        m.lathe([(w * .93, h * .42), (w, h * .42), (w, h * .68), (w * .93, h * .68)], JADE, 20, m.ink * .7)
    return m


def works(spots, scaffold, high, y=0.0):
    """Travaux autour d'un ouvrage que l'on agrandit : matériaux, puis échafaudage à l'arrière-plan du toit."""
    m = Model(.045, 50)
    with m.joint('stage_1_4'):
        logs(m, *spots[0], 25, y)
    with m.joint('stage_1_3'):
        thatch(m, *spots[1], y)
    with m.joint('stage_2_4'):
        for side in (-1, 1):
            x, z = side * scaffold[0], scaffold[1]
            for a in (-.45, .45):
                for b in (-.4, .4):
                    m.log((x + a, y - .4, z + b), (x + a, y + high, z + b), .08)
            for level in (.52, .94):
                with m.at(x, y + high * level, z):
                    m.slab([(-.62, -.05), (.62, -.05), (.62, .05), (-.62, .05)], 1.15, PLANK)
            for a, b in ((-.45, .4), (.45, -.4)):
                m.rope(x + a, y + high * .52, z + b, .1, 2, .04)
            for i in range(int(high / .4)):
                m.log((x - .3, y + .3 + i * .4, z + .5), (x + .3, y + .3 + i * .4, z + .5), .04, '#b9814e')
    return m


def pueblo_works():
    return works(((-3.0, .55), (5.2, .4)), (3.1, -2.1), 3.6, 1.0)


def storehouse_works():
    return works(((2.6, 3.0), (-3.0, 3.0)), (2.2, -.2), 2.9)


def fishing_village():
    m = Model(.048, 31)
    top = .55
    # Passerelle depuis la grève, puis les deux planchers.
    for i in range(7):
        with m.at(-.6, .12 + i * .07, -3.4 + i * .5, m.rnd.uniform(-3, 3)):
            m.slab([(-.85, -.07), (.85, -.07), (.85, .07), (-.85, .07)], .42, PLANK if i % 2 else WOOD)
    for side in (-1, 1):
        m.log((side * .6 - .6, -.1, -3.7), (side * .6 - .6, .4, -.2), .09)
    deck(m, -3.0, 1.6, 1.85, 2.0, top)
    deck(m, 1.6, 2.2, 2.7, 2.7, top)
    hut(m, 1.6, 1.8, 1.9, 1.45, 3.1, 4, JADE, top + .08, what=lambda: fish_badge(m))
    hut(m, -3.0, 1.4, 1.15, 1.1, 1.95, 3, GOLD, top + .08, count=7, what=False)
    # Séchoir.
    for x in (-4.5, -1.5):
        m.log((x, SEA_BED, 5.2), (x, 1.9, 5.2), .13)
    m.log((-4.8, 1.75, 5.2), (-1.2, 1.75, 5.2), .1)
    for x, c in ((-3.9, '#3fb4c9'), (-3.0, '#f07b3c'), (-2.1, '#3fb4c9')):
        m.tube([(x, 1.7, 5.2), (x, 1.4, 5.2)], .03, INK, 5, 1, 0)
        with m.at(x, .85, 5.2, 0, 0, -90):
            fish(m, .85, c)
    # Filet tendu et ses flotteurs.
    for x in (3.0, 5.6):
        m.log((x, SEA_BED, 6.3), (x, 1.9, 6.3), .13)
    low = lambda u: -.25 - .55 * math.sin(u * math.pi)
    high = lambda u: 1.65 - .5 * math.sin(u * math.pi)
    spot = lambda u, v: (3.0 + 2.6 * u, low(u) + (high(u) - low(u)) * v, 6.3 + .22 * math.sin(u * math.pi))
    for k in np.linspace(-1, 1, 12):
        for sign in (1, -1):
            line = [(u, (u - k) if sign > 0 else 1 - (u - k)) for u in np.linspace(0, 1, 25)]
            line = [spot(u, v) for u, v in line if 0 <= v <= 1]
            if len(line) > 1:
                m.tube(line, .025, BONE, 4, 1, 0, False)
    for v in (0, 1):
        m.tube([spot(u, v) for u in np.linspace(0, 1, 9)], .045, '#e3c98d', 5, 1, m.ink * .5)
    for u in (.1, .3, .5, .7, .9):
        fruit(m, *spot(u, 0), .15, RED)
    basket(m, 3.6, 4.3, .36, .5, y=top + .08)
    with m.at(.7, .4, 7.0, 6):
        Hull(2.0, .52, .5, .7).build(m, GOLD)
    return m


def fish_badge(m):
    for side in (.17,):
        with m.at(z=side, roll=-14):
            fish(m, .72, GOLD)


# Navires.

def rower(m, x, facing, reach, z=0.0, number=None):
    """Pagayeur assis ; `reach` : le bord où plonge sa pagaie."""
    number = number or (1 if x < 0 else 2)
    with m.at(x, -1.02, z, facing * 90, s=.43), m.joint(f'rower_{number}', 0, 2.4, 0):
        torso(m)
        necklace(m)
        kilt(m, RED, 1.7)
        belt(m)
        for side in (-1, 1):
            m.tube([(side * .7, 2.2, .2), (side * .8, 2.35, 1.2), (side * .8, 1.6, 1.7)], [.55, .5, .4], SKIN, 10)
        with m.at(0, 6.05, .1, 0, -9):
            head(m)
        with m.joint(f'paddle_{number}', 0, 4.3, .2):
            a, b = np.array([-reach * .5, 5.2, 1.7]), np.array([reach * 4.0, 2.3, 1.5])
            m.log(a, b, .11)
            way = b - a
            with m.at(*b, 0, 0, math.degrees(math.atan2(way[0], -way[1]))):
                m.slab(smooth([(-.3, .1), (.3, .1), (.46, -.8), (0, -1.6), (-.46, -.8)], 4, True), .16, GOLD)
            h1, h2 = a + way * .12, a + way * .42
            limb(m, [(-reach * 1.5, 4.25, .1), (-reach * 1.75, 4.1, .9), h1 + [-reach * .6, -.2, -.2], h1], where=.72)
            limb(m, [(reach * 1.55, 4.2, .1), (reach * 2.2, 3.6, .5), h2 + [reach * .1, .3, -.3], h2], where=.72)
            fist(m, *h1, -reach * 20)
            fist(m, *h2, reach * 20)


def claw_sail(m):
    """Mât et voile en pince, tendue entre deux espars, sous un panache."""
    m.log((0, -.4, 0), (0, 6.2, 0), .15)
    foot = np.array([0, 1.35, .2])
    tips = np.array([[-3.15, 6.5, .35], [3.15, 6.6, .35]])
    rows, tones = [], []
    n, k = 17, 9
    for v in np.linspace(.02, 1, k):
        row = []
        for u in np.linspace(0, 1, n):
            edge = foot + (tips[0] - foot) * v * (1 - u) + (tips[1] - foot) * v * u
            dip = math.sin(u * math.pi)
            edge = edge + np.array([0, -1.55 * dip * v ** 3, .62 * dip * v])
            row.append(edge)
        rows.append(row)
    front, back = np.array(rows), np.array(rows) - [0, 0, .07]
    loop = [np.concatenate([f, b[::-1]]) for f, b in zip(front, back)]
    pts, tri = grid(loop)
    for i, f in enumerate(tri):
        band = min(f) // (2 * n) if i < (k - 1) * 4 * n else 0
        tones.append({7: JADE, 6: RED}.get(band, '#f3e2b4'))
    m.add(pts, tri, tones, crease=40)
    for tip in tips:
        way = tip - foot
        m.log(foot - way * .04, foot + way * 1.07, .11)
    m.rope(0, 1.55, .1, .3, 4, .07)
    for z, yaw in ((.86, 0), (.5, 180)):
        with m.at(0, 3.5, z if yaw == 0 else .42, yaw):
            emblem(m, 0, 0, 0, .8)
    for i, c in ((-1, RED), (1, GOLD), (0, BLUE)):
        with m.at(i * .06, 6.1, 0, roll=-i * 27):
            m.feather(1.05, .42, c)


def outrigger_canoe():
    m = Model(.055, 41)
    m.moved = np.array([0, .3, 0])
    hull = Hull(5.6, .95, .95, 1.3)
    with m.at(y=.35):
        hull.build(m, JADE)
        for x in (-1.0, 1.05):
            m.log((x, .02, -.95), (x, .02, .95), .09)
    # Balancier, d'un seul bord.
    for x in (-1.9, 1.9):
        m.tube([(x, .55, -1.05), (x, .75, 1.2), (x, .6, 2.4), (x, .12, 3.1)], .12, WOOD, 8)
        m.rope(x, .62, .92, .16, 3, .05, pitch=90)
        m.rope(x, .1, 3.15, .3, 4, .06, roll=90)
    m.tube([(-4.0, .22, 3.15), (-3.4, .02, 3.15), (3.4, .02, 3.15), (4.0, .22, 3.15)], [.14, .26, .26, .26, .14], '#b9814e', 10)
    claw_sail(m)
    rower(m, -3.1, 1, 1)
    rower(m, 3.0, 1, -1)
    basket(m, -1.35, 0, .5, .85, (MANGO, GUAVA, MANGO, MANGO), .02)
    basket(m, 1.35, 0, .5, .85, (PLUM, GUAVA, PLUM, PLUM), .02)
    # Les deux pagaies plongent ensemble : devant, tirée dans l'eau, puis relevée. Le large est à droite du premier.
    def pull(reach):
        return lambda t: (reach * math.cos(t * math.tau) * -24, 0, reach * (math.sin(t * math.tau) * 11 + 4))
    lean = lambda t: (0, 0, -math.cos(t * math.tau) * 9)
    m.clip('paddle-loop', 1.5, {'rower_1': lean, 'rower_2': lean, 'paddle_1': pull(1), 'paddle_2': pull(-1)}, 20)
    rest = lambda t: (0, 0, math.sin(t * math.tau) * 1.5)
    m.clip('idle-loop', 3.0, {'rower_1': rest, 'rower_2': rest, 'paddle_1': lambda t: (0, 0, 14), 'paddle_2': lambda t: (0, 0, -14)}, 12)
    return m


def parrot_prow(m):
    """Tête de perroquet sculptée, tournée vers +x ; l'origine est au bas du cou."""
    m.tube([(-.1, -.5, 0), (0, .1, 0), (.08, .7, 0)], [.3, .36, .42], RED, 10)
    m.lathe([(.4, -.05), (.44, .06), (.4, .17)], GOLD, 12)
    m.ball(.12, .98, 0, .6, .56, .46, RED)
    m.tube([(.52, 1.12, 0), (.95, 1.06, 0), (1.16, .72, 0), (1.1, .42, 0)], [.31, .27, .17, .04], GOLD, 9)
    for side in (-1, 1):
        m.ball(.3, 1.1, side * .4, .19, .19, .1, '#fff6dc', ink=.03)
        m.ball(.35, 1.1, side * .49, .09, .1, .05, INK, ink=0)
    for turned, color in ((62, BLUE), (36, GOLD), (10, RED)):
        with m.at(-.12, 1.36, 0, 0, 0, turned):
            m.feather(1.0, .42, color)


def great_pirogue():
    """Navire amiral : deux coques sous une plateforme, une cabine de chaume et une grande voile."""
    m = Model(.065, 61)
    m.moved = np.array([0, .3, 0])
    hull = Hull(7.0, .95, 1.0, 1.35)
    for z, band in ((-1.75, RED), (1.75, JADE)):
        with m.at(0, .35, z):
            hull.build(m, band)
            for end in (-1, 1):
                with m.at(end * 6.72, 1.3, 0, 0 if end > 0 else 180, s=.92):
                    parrot_prow(m)
        for x in (-2.0, 2.0):
            with m.at(x, .06, z + math.copysign(.98, z), 0 if z > 0 else 180):
                emblem(m, 0, 0, 0, .62, -14)
    # Traverses et plancher, d'une coque à l'autre.
    for x in (-2.7, 0.0, 2.7):
        m.log((x, .5, -2.75), (x, .5, 2.75), .15)
        for side in (-1, 1):
            m.rope(x, .5, side * 2.45, .19, 3, .055, pitch=90)
    for i in range(9):
        z = (i - 4) * .37
        m.log((-3.45, .74, z), (3.45, .74, z), .19, ('#b9814e', '#a56d42', '#c08a56')[i % 3])
    hut(m, -1.75, 0, 1.2, .95, 1.75, 4, JADE, y=.92, door=90, what=False)
    with m.at(1.15, .55, 0, s=1.42):
        claw_sail(m)
    basket(m, 1.95, 1.3, .42, .7, (MANGO, GUAVA, MANGO, MANGO), .92)
    basket(m, 1.95, -1.3, .42, .7, (PLUM, GUAVA, PLUM, PLUM), .92)
    flagship_chief(m, 2.95, .93, 0)
    for number, x, z in ((1, -3.8, -1.75), (2, 3.7, -1.75), (3, -3.8, 1.75), (4, 3.7, 1.75)):
        rower(m, x, 1, 1 if z < 0 else -1, z, number)
    # Les quatre pagaies plongent ensemble, chaque bord vers le large.
    def pull(reach):
        return lambda t: (reach * math.cos(t * math.tau) * -24, 0, reach * (math.sin(t * math.tau) * 11 + 4))
    lean = lambda t: (0, 0, -math.cos(t * math.tau) * 9)
    rest = lambda t: (0, 0, math.sin(t * math.tau) * 1.5)
    sides = {1: 1, 2: 1, 3: -1, 4: -1}
    # Le grand chef scande la nage de son bâton ; à l'arrêt, il regarde au loin.
    beat = lambda t: (0, 0, 0, (0, max(math.sin(t * math.tau), 0) * .16, 0))
    chief = {'chief': lambda t: (0, 0, math.sin(t * math.tau) * -2)}, {'chief': lambda t: (math.sin(t * math.tau) * 14, 0, 0)}
    m.clip('paddle-loop', 1.7, {f'rower_{n}': lean for n in sides} | {f'paddle_{n}': pull(r) for n, r in sides.items()} | chief[0] | {'chief_arm': beat}, 20)
    m.clip('idle-loop', 3.0, {f'rower_{n}': rest for n in sides} | {f'paddle_{n}': (lambda t, r=r: (0, 0, r * 14)) for n, r in sides.items()} | chief[1] | {'chief_arm': lambda t: (0, 0, 0)}, 12)
    return m


# Équipages : les gestes et les outils de `assets/models/sailor_limbs.gdshaderinc`.

# Taille d'un marin du jeu, 2,9, et numéro de chaque membre ou outil du shader.
CREW = 2.9 / 7.5
CREW_LIMBS = {'': 0, 'leg_left': 1, 'leg_right': 2, 'arm_left': 3, 'arm_right': 4, 'mop': 6, 'ramrod': 8, 'bucket': 9, 'sack': 10, 'cord': 11, 'oar': 12, 'harpoon': 13}
# Hanche, épaule et main droite au repos ; `islander_joints.gdshaderinc` les répète, à l'échelle `CREW`.
CREW_HIP, CREW_SHOULDER, CREW_REACH = 2.2, 4.3, 2.15


@contextmanager
def held(m, tool, angle, lean, inward):
    """Outil tenu de la main droite, dessiné dans la pose de travail, l'origine à la main ; donne la hauteur
    du pont. `angle`, `lean` et `inward` : ceux du geste, dans le shader."""
    a, b = math.radians(angle), math.radians(lean)
    y, z = CREW_SHOULDER - CREW_REACH * math.cos(a) - CREW_HIP, .2 + CREW_REACH * math.sin(a)
    y, z = CREW_HIP + y * math.cos(b) + z * math.sin(b), z * math.cos(b) - y * math.sin(b)
    with m.joint(tool), m.at(-2.0, CREW_SHOULDER, 0, 0, angle), m.at(0, CREW_HIP - CREW_SHOULDER, 0, 0, lean), m.at(0, y - CREW_HIP, z):
        yield -y


def crew_tools(m):
    """Balai, écouvillon, seau, sac, cordage, pagaie et harpon : un seul se montre à la fois."""
    with held(m, 'mop', 43, -24, .45) as deck:
        m.log((-.1, 1.9, -1.1), (.5, deck + .5, 1.5), .13)
        with m.at(.5, deck, 1.55):
            m.lathe([(.75, .05), (.5, .5), (.16, .75)], [THATCH, RED], 8)
    with held(m, 'ramrod', 66, -13, .35):
        m.log((.1, .3, -3.0), (0, -.4, 3.6), .13)
        with m.at(0, -.4, 3.6, 0, 84):
            m.lathe([(.34, -.4), (.42, 0), (.34, .4)], BONE, 8)
    with m.joint('bucket'):
        m.lathe([(.5, .35), (.72, 1.45), (.58, 1.45), (.5, 1.1)], ['#d9a24a', JADE, HOLLOW], 9, x=-2.1, z=.2)
        m.tube([(-2.75, 1.4, .2), (-2.1, 2.1, .2), (-1.45, 1.4, .2)], .07, '#e3c98d', 5, 2, m.ink * .6)
    with m.joint('sack'):
        with m.at(-2.55, 5.7, -.1, 0, 0, 8):
            m.lathe([(.55, -1.4), (1.0, -.9), (1.08, -.5), (1.08, -.05), (.95, .7), (.45, 1.25)], ['#d9a24a', '#d9a24a', JADE, '#d9a24a', '#e8bb62'], 10)
    with m.joint('cord'):
        m.tube([(0, 17, 1.3), (0, 8, 1.7), (0, 4.6, 2.2), (.3, 2.0, 2.2), (.2, .2, 2.6)], .13, '#e3c98d', 5, 2, round_ends=False)
        for i in range(2):
            m.lathe([(.55, .02 + i * .26), (.95, .02 + i * .26), (.95, .28 + i * .26), (.55, .28 + i * .26)], '#e3c98d', 9, m.ink * .7, z=2.4)
    with m.joint('oar'):
        m.log((-.5, 4.8, 2.55), (-16.4, 4.8, 2.55), .14)
        with m.at(-16.2, 4.8, 2.55, 0, 90, 90):
            m.slab([(-.25, .1), (.25, .1), (.62, 1.0), (.5, 2.2), (0, 2.8), (-.5, 2.2), (-.62, 1.0)], .16, GOLD)
    with held(m, 'harpoon', 157, 9, .05):
        m.log((0, .5, -4.2), (0, -.2, 4.0), .12)
        with m.at(0, -.2, 4.0, 0, 95):
            m.leaf([(-.1, .3, .1), (.36, .4, .12), (1.4, .02, 0)], .12, '#e4e1d2', '#a3a090')


def crew_head(m, paint, band=None, look='fierce'):
    """Vu de loin et en nombre : les volumes de `head`, avec les seuls détails qui se lisent."""
    face = m.body(Body([(-1.12, .62, .56, .1), (-.5, 1.12, .98), (.6, 1.16, 1.0), (1.1, .5, .5)], 2.7), SKIN, n=14)
    with m.at(0, .34, -.32):
        m.body(Body([(-1.55, 1.12, .7, -.1), (-1.0, 1.36, .95), (.4, 1.42, 1.14), (1.0, 1.12, .92), (1.3, .5, .45)], 2.8), HAIR, n=14)
    if band:
        with m.at(0, .72, -.26):
            m.lathe([(1.4, -.24), (1.54, -.2), (1.54, .2), (1.4, .24)], band, 14, crease=60)
    for side in (-1, 1):
        x = side * .52
        m.paint(face, [(x - side * .42, -.06), (x + side * .4, .26), (x + side * .36, -.14), (x, -.3), (x - side * .34, -.26)], '#fff6dc', .03, fine=1)
        m.paint(face, oval(.13, .15, 7, x - side * .02, -.08), INK, .05, fine=1)
        m.stroke(face, [(x - side * .5, .02), (x + side * .5, .42)], .2, lift=.07, steps=2)
        for k in (0, .26):
            m.stroke(face, [(side * .62, -.36 - k), (side * 1.06, -.3 - k)], .16, paint, .06, steps=3)
    m.ball(0, -.24, face.front(0, -.24) + .04, .2, .24, .2, SKIN, 2.4, 7, m.ink * .6, 5)
    m.stroke(face, [(-.4, -.62), (.1, -.78), (.6, -.5)] if look == 'sly' else [(-.45, -.74), (0, -.64), (.45, -.74)], .12, lift=.03, steps=2)


def crewman(m, colors, cuff, arms=None):
    """Corps d'un marin : pagne, ceinture, bracelets. `arms` dessine d'autres bras que ceux au repos."""
    for side in (-1, 1):
        x = side * .76
        with m.joint('leg_left' if side > 0 else 'leg_right', x, CREW_HIP, 0):
            m.tube([(x * .95, 2.5, 0), (x, 1.2, .05), (x, .4, 0)], [.56, .52, .44], SKIN, 7, 1, round_ends=False)
            m.ball(x * 1.03, .32, .3, .46, .34, .8, SKIN, 2.5, 8, count=4)
            m.lathe([(.5, .62), (.62, .66), (.62, 1.06), (.5, 1.1)], cuff, 8, x=x)
    body = m.body(Body([(1.95, .95, .66), (3.0, 1.25, .82), (4.15, 1.84, .98, .04), (4.7, 1.4, .8), (5.05, .5, .42)], 2.5), SKIN, n=14)
    m.stroke(body, [(0, 4.2), (0, 2.6)], .08, steps=1)
    m.stroke(body, [(-1.3, 3.66), (-.5, 3.34), (0, 3.44), (.5, 3.34), (1.3, 3.66)], .08, steps=2)
    collar = Body([(4.2, 1.9, 1.0, .03), (4.7, 1.45, .8, .03), (4.95, .9, .6, .03)], 2.5)
    for i in range(7):
        a = math.pi * (i + .5) / 7
        x, y = -math.cos(a) * .98, 4.72 - math.sin(a) * .42
        with m.at(x, y, collar.front(x, y) + .06, x * 18, -14):
            m.slab([(-.16, .14), (.16, .14), (.11, -.22), (-.11, -.22)], .12, (GOLD, JADE, BONE)[i % 3], m.ink * .5)
    kilt(m, colors[0], teeth=8)
    m.lathe([(1.06, 2.06), (1.26, 2.12), (1.26, 2.5), (1.08, 2.56)], colors[1], 14)
    if arms:
        arms()
        return
    for side in (-1, 1):
        with m.joint('arm_left' if side > 0 else 'arm_right', side * 1.6, CREW_SHOULDER, .1):
            m.tube([(side * 1.6, 4.3, .05), (side * 2.02, 3.3, .08), (side * 2.0, 2.3, .2)], [.47, .48, .4], SKIN, 7, 1)
            m.lathe([(.4, 2.5), (.54, 2.54), (.54, 2.86), (.4, 2.9)], cuff, 8, x=side * 2.0, z=.14)
            m.ball(side * 2.0, CREW_REACH, .2, .5, .46, .5, SKIN, 2.8, 8, count=4)


def crown(m, plumes):
    """Plumes dressées derrière le bandeau : pour chacune, angle, longueur et couleur."""
    for angle, long, color in plumes:
        with m.at(math.sin(math.radians(angle)) * .9, .85, -.25, 0, -8, -angle):
            m.feather(long, .62, color, m.ink * .7)


def straw_hat(m):
    m.lathe([(2.25, .7), (2.3, .8), (1.56, 1.06), (1.5, 1.36), (1.2, 1.98), (.35, 2.2)], [THATCH, THATCH, RED, THATCH, '#e8bb62'], 14, z=-.2)


def shrunk(draw):
    """Le personnage à la taille des marins du jeu."""
    m = Model(.1, 63)
    with m.at(s=CREW):
        draw(m)
    return m


def hauler(m):
    crewman(m, (RED, BONE), JADE)
    with m.at(0, 6.05, .1):
        crew_head(m, JADE, JADE)
        with m.at(1.1, .8, .3, 0, -8, -24):
            m.feather(1.3, .55, RED, m.ink * .7)
    crew_tools(m)


def deck_lookout(m):
    crewman(m, (BONE, RED), GOLD)
    with m.at(0, 6.05, .1):
        crew_head(m, RED)
        straw_hat(m)
    crew_tools(m)


def porter(m):
    crewman(m, (GOLD, JADE), RED)
    with m.at(0, 6.05, .1):
        crew_head(m, GOLD, look='sly')
        for side in (-1, 1):
            # Deux tresses, nouées de rouge.
            for i in range(3):
                m.ball(side * 1.15, -1.0 - i * .4, .62, .27, .27, .25, HAIR, n=7, count=4)
            m.ball(side * 1.15, -2.1, .62, .2, .16, .2, RED, n=7, count=4)
    crew_tools(m)


def boatswain(m):
    """Le chef de bord : couronne courte et cape de feuilles."""
    crewman(m, (JADE, GOLD), GOLD)
    for i in range(7):
        a = (i - 3) * 15
        with m.at(math.sin(math.radians(a)) * 1.9, 4.75, -.82, 180, 168, a * .8):
            m.feather(3.3, 1.05, (JADE, '#2f8f5a')[i % 2], m.ink * .8)
    with m.at(0, 6.05, .1):
        crown(m, [(k * 24, 1.35 - abs(k) * .12, (RED, GOLD, JADE)[abs(k)]) for k in (-2, 2, -1, 1, 0)])
        crew_head(m, GOLD, RED)


def grand_chief(m, arms=None):
    """Le grand chef : coiffe en éventail, manteau de plumes et pectoral au soleil."""
    crewman(m, (RED, GOLD), GOLD, arms)
    for i in range(7):
        a = (i - 3) * 15
        with m.at(math.sin(math.radians(a)) * 1.9, 4.75, -.82, 180, 168, a * .8):
            m.feather(3.4, 1.05, (RED, GOLD, BLUE)[i % 3], m.ink * .8)
    for side in (-1, 1):
        for k, c in ((0, RED), (1, GOLD)):
            with m.at(side * (1.35 + k * .4), 4.85 - k * .2, .25, side * 40, 168, 0):
                m.feather(1.1, .6, c, m.ink * .7)
    with m.at(0, 3.85, 1.06, 0, -6):
        m.slab(smooth([(-.55, .4), (0, .55), (.55, .4), (.62, -.05), (0, -.55), (-.62, -.05)], 2, True), .16, GOLD, m.ink * .8)
        m.slab(oval(.22, .22, 9), .22, JADE, m.ink * .4)
    with m.at(0, 6.05, .1):
        crown(m, [(k * 21, 2.5 - abs(k) * .08, (RED, GOLD, BLUE)[abs(k) % 3]) for k in (-4, 4, -3, 3, -2, 2, -1, 1, 0)])
        crew_head(m, RED, GOLD)


def flagship_chief(m, x, y, z):
    """Le grand chef debout à la proue, tourné vers l'avant, son bâton au soleil dans la main."""
    def arms():
        m.tube([(1.6, 4.3, .05), (2.6, 3.4, 0), (1.5, 2.45, .7)], [.47, .48, .4], SKIN, 9, 3)
        m.ball(1.4, 2.45, .8, .5, .46, .5, SKIN, 2.8, 9, count=6)
        with m.joint('chief_arm', -1.6, CREW_SHOULDER, .1):
            m.tube([(-1.6, 4.3, .05), (-2.5, 3.6, .3), (-2.5, 4.1, 1.2)], [.47, .48, .4], SKIN, 9, 3)
            m.ball(-2.5, 4.25, 1.35, .52, .48, .52, SKIN, 2.8, 9, count=6)
            m.log((-2.5, .1, 1.35), (-2.5, 7.0, 1.35), .16)
            with m.at(-2.5, 7.6, 1.35):
                m.slab(oval(.8, .8, 16), .34, JADE)
                for yaw in (0, 180):
                    with m.at(yaw=yaw):
                        sun(m, .34, .2)
    with m.at(x, y, z, 90, s=.43), m.joint('chief', 0, 0, 0):
        grand_chief(m, arms)


def canoe_slip():
    """Le tronc brut, puis creusé, sur ses rondins ; le navire fini le remplace."""
    m = Model(.05, 43)
    for x in (-2.9, 0, 2.9):
        m.log((x, -.72, -1.5), (x, -.72, 1.5), .22)
    with m.joint('stage_1_1', 0, 0, 0):
        trunk(m, (-5.0, .2, 0), (5.0, .2, 0), .72)
    with m.joint('stage_2_2', 0, 0, 0):
        with m.at(y=.65):
            Hull(5.6, .95, .95, 1.3).build(m, '#b9814e')
        for x, z in ((-1.6, 1.5), (.9, 1.7), (2.2, -1.5), (-.4, -1.6)):
            with m.at(x, -.8, z, x * 90):
                m.slab([(-.3, -.12), (.32, -.1), (.2, .12), (-.24, .1)], .08, '#d6a56a')
    return m


def fishing_canoe():
    m = Model(.05, 51)
    m.moved = np.array([0, .3, 0])
    with m.at(y=.32):
        Hull(4.2, .92, .9, 1.15).build(m, RED)
        for x in (-2.0, 1.9):
            m.log((x, .06, -.8), (x, .06, .8), .09)
    with m.at(.2, -.1, 0, 28, s=.47):
        legs(m, GOLD)
        fisher_body = m.joint('body', 0, 2.2, 0)
        fisher_body.__enter__()
        torso(m)
        necklace(m)
        kilt(m, BONE, 1.0)
        belt(m, RED)
        with m.at(0, 6.05, .1, 0, -9):
            head(m, paint=JADE)
            with m.at(0, .1, 0, 0, -9):
                m.lathe([(2.05, .66), (2.0, .78), (1.36, 1.02), (1.3, 1.36), (1.2, 1.42), (.75, 2.0), (.01, 2.2)], [THATCH, THATCH, JADE, THATCH, THATCH, mix(THATCH, '#fff3c0', .3)], 22, z=-.1)
        with m.joint('arm_right', 1.55, 4.3, .1):
            limb(m, [(1.6, 4.3, .1), (2.4, 4.4, .5), (2.75, 5.4, .8), (2.7, 6.0, .85)])
            fist(m, 2.7, 6.2, .9)
            with m.joint('net', 2.7, 6.1, .95):
                # Épervier levé, encore plein.
                with m.at(3.0, 5.1, 1.25, 12):
                    rim = [(math.cos(a) * 1.15, math.sin(a) * .8 - 1.2) for a in np.linspace(0, math.tau, 15)[:-1]]
                    bag = Body([(-2.3, .3, .2), (-1.9, .95, .55), (-1.2, 1.2, .72), (-.3, .95, .55), (.6, .5, .3), (1.05, .16, .14)], 2.1)
                    m.body(bag, '#79ccd0', n=18)
                    for side in (1, -1):
                        for k in np.linspace(-3.2, 3.2, 12):
                            for s in (1, -1):
                                line = [(x, y) for y in np.linspace(-2.1, .8, 24) for x in [k + s * (y + .6) * .75] if abs(x) < np.interp(y, bag.rows[:, 0], bag.rows[:, 1]) * .97]
                                if len(line) > 2:
                                    m.stroke(bag, line, .06, BONE, .02, side, 1)
                        for x, y, a, c in ((-.2, -1.0, 24, '#f07b3c'), (.15, -1.65, -20, '#3f8fd0')):
                            with m.at(x, y, bag.front(x, y, side) + side * .02, 0 if side > 0 else 180, 0, a):
                                fish(m, .72, c)
                    for i in range(9):
                        a = i / 9 * math.tau
                        fruit(m, math.cos(a) * .72, -2.12, math.sin(a) * .5, .19, RED)
        limb(m, [(-1.6, 4.3, .1), (-2.3, 3.6, .3), (-2.35, 2.8, .7), (-2.2, 2.5, .85)])
        fist(m, -2.2, 2.35, .9)
        fisher_body.__exit__(None, None, None)
    basket(m, -1.75, 0, .52, .85, y=.0)
    for i, c in enumerate(('#3fb4c9', '#f07b3c', '#3fb4c9')):
        with m.at(-1.95 + i * .2, 1.0, -.1 + (i % 2) * .22, 20 - i * 20, 0, -70 - i * 20):
            fish(m, .52, c)
    wave = lambda t: math.sin(t * math.tau)
    m.clip('idle-loop', 3.0, {'body': lambda t: (wave(t) * 4, 0, wave(t) * 1.5), 'arm_right': lambda t: (0, wave(t) * 3, 0), 'net': lambda t: (0, wave(t + .2) * 7, wave(t) * 5)})
    # Il hisse le filet, le secoue, puis le laisse redescendre.
    lift = lambda t: ease(t, 0, .35) - ease(t, .6, 1.0)
    m.clip('haul-loop', 2.2, {
        'body': lambda t: (0, 16 - lift(t) * 22, 0), 'arm_right': lambda t: (0, 34 - lift(t) * 44, 0),
        'net': lambda t: (0, -(50 - lift(t) * 66) + math.sin(t * math.tau * 6) * 6 * lift(t), 0),
    }, 26)
    return m


# Unités.

# Plus grandes que des soldats : ce sont des unités seules, à reconnaître de loin.
UNIT = .62


def parrot_warrior():
    m = Model(.09, 61)
    legs(m, GOLD)
    with m.joint('body', 0, 2.2, 0):
        torso(m)
        kilt(m, BONE, 1.3)
        with m.at(0, 0, 1.1, 0, -4):
            for i, c in enumerate((RED, GOLD, RED, JADE, RED, GOLD)):
                m.slab([(-.42, 2.2 - i * .25), (.42, 2.2 - i * .25), (.43, 1.95 - i * .25), (-.43, 1.95 - i * .25)], .1, c, m.ink * .8 if i in (0, 5) else m.ink * .5)
        belt(m)
        with m.at(0, 2.34, 1.12):
            m.body(Body.ball(.42, .4, .2, 2.5, 8), GOLD, n=16)
            m.ball(0, 0, .16, .17, .2, .12, JADE, ink=m.ink * .5)
        for side in (-1, 1):
            for k, c in ((-1, RED), (1, RED), (0, BLUE)):
                with m.at(side * .76 + k * .28, .84, .58 - abs(k) * .12, k * 26, 172, 0):
                    m.feather(.66, .34, c, m.ink * .7)
        # Mantelet : trois rangs de plumes sur les épaules, ouvert sur la poitrine.
        for radius, y, long, c in ((1.72, 4.18, 1.25, BLUE), (1.62, 4.46, 1.1, GOLD), (1.4, 4.76, 1.0, RED)):
            for i in range(17):
                a = math.radians(28 + i * 304 / 16)
                with m.at(math.sin(a) * radius, y, math.cos(a) * radius * .66, math.degrees(a), 180 - 16, 0):
                    m.feather(long, .62, c, m.ink * .7)
        for i in range(5):
            with m.at((i - 2) * .28, 2.2, -.86, 180, 158, (i - 2) * 11):
                m.feather(1.75, .62, (BLUE, GOLD, RED, GOLD, BLUE)[i], m.ink * .8)
        with m.joint('arm_left', -1.55, 4.25, .1):
            # Bras au bouclier.
            limb(m, [(-1.6, 4.25, .1), (-2.35, 3.8, .2), (-2.5, 3.0, .7), (-2.2, 2.7, 1.2)])
            with m.at(-2.35, 2.75, 1.5, -22, 0, 0):
                for i in range(5):
                    with m.at((i - 2) * .36, -1.05 + abs(i - 2) * .14, -.05, 0, 0, 180 + (i - 2) * 14):
                        m.feather(1.1, .46, (BLUE, GOLD, RED, GOLD, BLUE)[i], m.ink * .8)
                m.slab(oval(1.32, 1.42, 24), .26, '#a86d3c')
                for r, c, z in ((1.08, JADE, .02), (.76, BONE, .05), (.54, RED, .08)):
                    with m.at(z=z):
                        m.slab(oval(r, r * 1.07, 22), .26, c, m.ink * .35)
                for i in range(12):
                    a = i / 12 * math.tau
                    with m.at(z=.16):
                        m.slab([(math.cos(a + d) * r, math.sin(a + d) * r * 1.07) for d, r in ((-.15, .8), (0, 1.02), (.15, .8))], .03, GOLD, 0)
                m.ball(0, 0, .24, .26, .28, .16, GOLD, ink=m.ink * .6)
        with m.joint('arm_right', 1.55, 4.25, .1):
            # Bras levé et massue.
            limb(m, [(1.6, 4.25, .1), (2.6, 4.0, .2), (2.95, 4.9, .45), (2.9, 5.55, .55)])
            fist(m, 2.9, 5.75, .6)
            with m.at(2.9, 5.75, .62, 0, 8, -14):
                m.lathe([(.17, -1.0), (.2, -.9), (.2, .5), (.42, 1.3), (.56, 2.2), (.58, 2.75), (.4, 3.15), (.05, 3.25)], '#7d4c2b', 12)
                m.rope(0, .62, 0, .25, 2, .09)
                for y, r, c in ((1.55, .5, GOLD), (1.95, .55, JADE), (2.35, .6, GOLD)):
                    m.lathe([(r - .06, y - .1), (r + .02, y - .1), (r + .04, y + .1), (r - .04, y + .1)], c, 12, m.ink * .4)
                for i in range(12):
                    a, y = i * math.tau / 4 + (i // 4) * .7, 1.75 + (i // 4) * .42
                    with m.at(math.cos(a) * .52, y, math.sin(a) * .52, -math.degrees(a), 0, -90):
                        m.lathe([(.14, 0), (.13, .08), (.01, .46)], '#d8d5c4', 6, m.ink * .7, 25)
        with m.joint('head', 0, 4.9, 0):
            # Tête sous le capuchon d'ara.
            with m.at(0, 5.95, .12, 0, -12):
                head(m, hair=False)
            with m.at(0, 6.55, -.26, 0, -17):
                # Le capuchon s'ouvre sur le visage et descend dans la nuque.
                m.body(Body([(-1.7, .95, .5, -.45), (-1.2, 1.3, .8, -.32), (-.4, 1.42, 1.02, -.16), (.2, 1.46, 1.22, .04), (.8, 1.38, 1.26, .06), (1.35, .98, .95), (1.62, .4, .4)], 2.4), RED, n=26)
                m.tube([(-1.24, .28, 1.0), (-.7, .36, 1.42), (0, .4, 1.56), (.7, .36, 1.42), (1.24, .28, 1.0)], [.14, .2, .2, .14], RED, 8)
                for side in (-1, 1):
                    m.tube([(side * 1.24, .34, .95), (side * 1.3, -.5, .72), (side * 1.18, -1.4, .62)], [.18, .2, .13], RED, 8)
                    with m.at(side * 1.0, .82, .92, side * 48, -10):
                        m.slab(oval(.44, .4, 16), .2, BONE, m.ink * .7)
                        m.slab(oval(.25, .25, 14, 0, -.02), .27, GOLD, m.ink * .5)
                        m.slab(oval(.12, .12, 10, 0, -.02), .3, INK, 0)
                        m.tube([(-.42, .24, .14), (0, .38, .16), (.42, .24, .14)], .08, INK, 6, 3, 0)
                # Bec crochu, plat sur les côtés.
                rows = []
                for t in np.linspace(0, 1, 9):
                    a = t * 1.75
                    c = np.array([0, .72 + math.cos(a) * .3 - .62 * t ** 2, 1.14 + math.sin(a) * .8])
                    w, h = .5 * (1 - t) ** .75 + .02, .46 * (1 - t) ** .7 + .02
                    up = np.array([0, math.cos(a * .9), math.sin(a * .9)])
                    rows.append([c + np.array([math.cos(q) * w, 0, 0]) + up * math.sin(q) * h for q in np.arange(12) / 12 * math.tau])
                m.add(*grid(rows), '#4b4752', crease=50)
                for i, c in enumerate((BLUE, GOLD, RED, GOLD, BLUE, RED, GOLD)):
                    k = i - 3
                    with m.at(k * .13, 1.3 - abs(k) * .05, -.35, 0, -18, -k * 15):
                        m.feather(1.75 - abs(k) * .13, .64, c, m.ink * .8)
    stride(m, {'arm_left': .35, 'arm_right': .6})
    # Il arme la massue par-dessus l'épaule, l'abat, puis se remet en garde.
    raise_, hit = lambda t: ease(t, .0, .35) - ease(t, .4, .52), lambda t: ease(t, .4, .52) - ease(t, .65, 1.0)
    m.clip('attack', .9, {
        'body': lambda t: (raise_(t) * 24 - hit(t) * 26, -raise_(t) * 9 + hit(t) * 20, 0, (0, 0, hit(t) * .35)),
        'arm_right': lambda t: (0, -raise_(t) * 42 + hit(t) * 78, -raise_(t) * 8),
        'arm_left': lambda t: (hit(t) * 18, -raise_(t) * 14, 0),
        'head': lambda t: (-raise_(t) * 18 + hit(t) * 18, -hit(t) * 10, 0),
        'leg_left': lambda t: (0, -hit(t) * 22, 0),
        'leg_right': lambda t: (0, hit(t) * 14, 0),
    }, 24)
    return m


def marmoset_trainer():
    m = Model(.09, 71)
    legs(m, JADE)
    with m.joint('body', 0, 2.2, 0):
        torso(m)
        necklace(m)
        kilt(m, JADE, 1.2)
        belt(m)
        # Besace de friandises.
        strap = Body([(1.9, 1.05, .75), (2.6, 1.22, .86), (3.4, 1.55, .99, .04), (4.1, 1.88, 1.03, .04), (4.6, 1.64, .88), (4.95, .95, .66)], 2.5)
        for side in (1, -1):
            line = [(-1.15 + 2.2 * u, 2.3 + 2.45 * u) for u in np.linspace(0, 1, 12)]
            m.tube([(x, y, strap.front(x, y, side) + side * .02) for x, y in line], .1, HIDE, 6, 1, m.ink * .7)
        with m.at(-1.25, 1.9, .62, -24):
            m.body(Body([(-.6, .3, .2), (-.35, .6, .34), (.2, .62, .36), (.45, .6, .32)], 2.6), HIDE, n=16)
            m.lathe([(.55, -.06), (.655, -.06), (.655, .1), (.55, .1)], RED, 16, 0)
            for x, c in ((-.32, MANGO), (0, GUAVA), (.32, MANGO)):
                fruit(m, x, .56, 0, .23, c)
        with m.joint('arm_right', 1.55, 4.25, .1):
            # Bâton à grelots.
            limb(m, [(1.6, 4.25, .1), (2.35, 3.7, .3), (2.5, 3.5, .9), (2.35, 3.75, 1.3)])
            fist(m, 2.35, 3.85, 1.4)
            m.log((2.45, 0, 1.42), (2.3, 6.4, 1.42), .15)
            with m.at(2.28, 6.6, 1.42):
                m.slab(smooth([(0, .62), (.5, .2), (.36, -.34), (0, -.52), (-.36, -.34), (-.5, .2)], 3, True), .32, GOLD)
                m.slab(oval(.2, .2, 12), .4, JADE, m.ink * .5)
                for k, c in ((-1, RED), (1, BLUE)):
                    with m.at(k * .2, -.4, 0, 0, 0, 180 + k * 22):
                        m.feather(1.0, .4, c, m.ink * .8)
        with m.joint('arm_left', -1.55, 4.25, .1):
            # L'autre poing porte un ouistiti.
            limb(m, [(-1.6, 4.25, .1), (-2.6, 3.9, .3), (-2.95, 4.7, .6), (-2.9, 5.2, .7)])
            fist(m, -2.9, 5.4, .72)
            with m.at(-2.9, 5.84, .72, 8, s=.98), m.joint('pet'):
                monkey(m)
        with m.joint('head', 0, 4.9, 0):
            with m.at(0, 6.05, .1, 0, -9):
                head(m, 'sly')
                with m.at(0, .72, -.12):
                    m.lathe([(1.36, -.2), (1.5, -.16), (1.5, .2), (1.36, .24)], RED, 22, crease=60)
                    for i in range(22):
                        a = (i + .5) / 22 * math.tau
                        arc(m, 1.49, a - .12, a + .12, -.1, [-.1, .14, -.1], .03, BONE, 0)
                for x, a, c in ((1.0, -24, JADE), (.72, -4, GOLD)):
                    with m.at(x, .8, .5, 0, -8, a):
                        m.feather(1.5, .5, c, m.ink * .8)
    pet = lambda t: (math.sin(t * math.tau) * 10, 0, math.sin(t * math.tau * 2) * 5)
    stride(m, {'arm_left': .2, 'arm_right': .3}, {'pet': pet})
    # Il tend le poing : le ouistiti s'élance.
    out = lambda t: ease(t, .05, .4) - ease(t, .65, 1.0)
    m.clip('send', 1.2, {
        'body': lambda t: (out(t) * 22, out(t) * 9, 0),
        'arm_left': lambda t: (-out(t) * 14, out(t) * 52, 0),
        'arm_right': lambda t: (0, -out(t) * 12, 0),
        'head': lambda t: (out(t) * 8, -out(t) * 6, 0),
        'pet': lambda t: (0, out(t) * 14, 0, (0, math.sin(min(t / .5, 1) * math.pi) * .25, 0)),
        'leg_left': lambda t: (0, -out(t) * 16, 0),
        'leg_right': lambda t: (0, out(t) * 10, 0),
    }, 20)
    return m


def marmoset():
    """Le ouistiti voleur, seul. Le butin est un membre à part, que le jeu montre ou cache."""
    m = Model(.075, 81)
    monkey(m, True, True)
    hop = lambda t: abs(math.sin(t * math.tau))
    wave = lambda t: math.sin(t * math.tau)
    m.clip('run-loop', .5, {
        'body': lambda t: (0, 14 + wave(t) * 9, 0, (0, hop(t) * .22, 0)),
        'leg_left': lambda t: (0, wave(t) * 48, 0, (0, hop(t) * .12, 0)), 'leg_right': lambda t: (0, -wave(t) * 48, 0, (0, hop(t) * .12, 0)),
        'arm_right': lambda t: (0, wave(t) * 40, 0), 'tail': lambda t: (wave(t) * 14, -12, 0), 'head': lambda t: (0, -10 - wave(t) * 6, 0),
    })
    m.clip('idle-loop', 2.0, {
        'body': lambda t: (0, wave(t) * 2, 0), 'tail': lambda t: (wave(t) * 16, 0, 0),
        'head': lambda t: (wave(t) * 26, 0, wave(2 * t) * 5), 'arm_right': lambda t: (0, wave(2 * t) * 8, 0),
        'leg_left': lambda t: (0, 0, 0), 'leg_right': lambda t: (0, 0, 0),
    })
    m.clip('grab', .7, {
        'body': lambda t: (0, 34 * math.sin(t * math.pi), 0), 'arm_right': lambda t: (0, -50 * math.sin(t * math.pi), 0),
        'head': lambda t: (0, -16 * math.sin(t * math.pi), 0), 'tail': lambda t: (0, -20 * math.sin(t * math.pi), 0),
    })
    return m


# Numéro de chaque membre dans `game/labourers/marmoset_limbs.gdshaderinc`.
WORKER_LIMBS = {'': 0, 'body': 0, 'leg_left': 1, 'leg_right': 2, 'tail': 3, 'arm_right': 4, 'head': 5, 'load': 6, 'goods': 7, 'arm_left': 8,
                'tool_axe': 10, 'tool_pick': 11, 'tool_fruit': 12, 'tool_spear': 14, 'tool_hammer': 15}


def marmoset_worker():
    """Le ouistiti ouvrier, vu de loin et en nombre : peu de triangles, un seul maillage que le shader anime.
    Il a sur lui tous ses outils et son sac ; seuls ceux du moment se voient."""
    m = Model(.055, 82)
    for side in (-1, 1):
        with m.joint('leg_left' if side < 0 else 'leg_right', side * .28, .5, 0):
            m.tube([(side * .22, .5, 0), (side * .46, .4, .22), (side * .4, .1, .1)], [.18, .15, .12], FUR, 6, 2)
            m.ball(side * .42, .1, .26, .17, .1, .27, '#5d4231', n=6, count=3)
    m.body(Body([(.1, .3, .26), (.45, .5, .4), (.85, .46, .36), (1.25, .24, .22)], 2.2), FUR, n=9)
    m.paint(Body([(.1, .3, .26), (.45, .5, .4), (.85, .46, .36), (1.25, .24, .22)], 2.2), oval(.27, .34, 8, 0, .6), '#f3dfb6', .03, fine=1)
    with m.joint('tail', 0, .4, -.3):
        tail = smooth([(0, .35, -.32), (-.5, .2, -.75), (-.8, .75, -.8), (-.6, 1.3, -.7), (-.25, 1.2, -.65)], 2)
        for i in range(0, len(tail) - 1, 2):
            m.tube(tail[i:i + 3], .14, ('#d9bf95', '#5d4231')[(i // 2) % 2], 6, 1, round_ends=False)
    with m.joint('arm_left', -.34, 1.05, .05):
        m.tube([(-.32, 1.05, .05), (-.7, .85, .16), (-.55, .55, .34)], .12, FUR, 6, 2)
    shoulder = .34, 1.05, .05
    with m.joint('arm_right', *shoulder):
        m.tube([(.32, 1.05, .05), (.78, 1.05, .1), (.86, 1.5, .16)], .12, FUR, 6, 2)
    with m.at(.86, 1.12, .2):
        with m.joint('tool_axe', *(np.array(shoulder) - (.86, 1.12, .2))):
            m.log((0, 0, 0), (0, 1.35, 0), .06, n=5)
            with m.at(0, 0, 0, -90):
                m.slab([(-.16, .98), (.14, .94), (.5, .8), (.56, 1.12), (.5, 1.42), (.14, 1.28), (-.16, 1.24)], .13, '#8d99a0')
        with m.joint('tool_pick', *(np.array(shoulder) - (.86, 1.12, .2))):
            m.log((0, 0, 0), (0, 1.35, 0), .06, n=5)
            m.tube([(0, 1.0, -.55), (0, 1.25, 0), (0, 1.0, .6)], [.04, .11, .04], BONE, 5, 2)
        with m.joint('tool_hammer', *(np.array(shoulder) - (.86, 1.12, .2))):
            m.log((0, 0, 0), (0, 1.0, 0), .06, n=5)
            m.log((0, 1.0, -.3), (0, 1.0, .3), .17, STONE, 7)
        with m.joint('tool_spear', *(np.array(shoulder) - (.86, 1.12, .2))):
            m.log((0, .4, -1.0), (0, .4, 1.3), .05, n=5)
            with m.at(0, .4, 1.3, 0, 90):
                m.slab([(-.13, 0), (0, .5), (.13, 0)], .08, BONE)
        with m.joint('tool_fruit', *(np.array(shoulder) - (.86, 1.12, .2))):
            m.ball(0, .52, .02, .19, color=MANGO, n=7, count=5)
    with m.joint('load', 0, 1.1, -.4):
        # Haut sur le dos : on le voit de face, au-dessus des oreilles.
        with m.at(0, 1.85, -.62, 0, -8, s=1.2):
            m.body(Body([(-.7, .3, .28), (-.45, .6, .5), (0, .68, .56), (.45, .5, .44), (.6, .38, .34)], 2.2), '#a8703a', n=9)
            m.lathe([(.47, .36), (.5, .4), (.5, .5), (.44, .54)], JADE, 9)
    with m.joint('goods', 0, 1.1, -.4):
        # Blanc : le shader lui donne la couleur de ce qu'il porte.
        for x, y, z, k in ((-.24, 2.72, -.5, .3), (.24, 2.74, -.66, .32), (0, 2.92, -.54, .31)):
            m.ball(x, y, z, k, color='#ffffff', n=6, count=4)
    with m.joint('head', 0, 1.25, 0), m.at(0, 1.66, .08):
        for side in (-1, 1):
            with m.at(side * .5, 0, -.12, side * 14):
                m.slab([(0, .44), (side * .56, .8), (side * .44, .36), (side * .84, .22), (side * .5, 0), (side * .7, -.36), (0, -.36)], .2, '#fdf6e2', edge='#d8cdbb')
        skull = m.body(Body.ball(.66, .62, .56, 2.4, 6), FUR, n=11)
        m.paint(skull, [(-.54, .06), (-.42, .36), (-.04, .2), (.04, .2), (.42, .36), (.54, .06), (.36, -.4), (0, -.5), (-.36, -.4)], '#f7e2b8', .03, fine=1)
        for side in (-1, 1):
            m.paint(skull, oval(.19, .2, 8, side * .27, .0), INK, .05, fine=1)
            m.paint(skull, oval(.06, .06, 5, side * .31, .07), '#ffffff', .07, fine=1)
        m.ball(0, -.2, .6, .1, .07, .07, INK, ink=0, n=5, count=3)
    return m


# Où se tient chacun des quatre d'une équipe, comme dans `labourers_*.glb`.
CREW_PLACES = (1.15, -.95), (.75, 1.1), (-.95, -.7), (-1.2, .95)


def trail_pieces():
    """Ce qui borde un sentier : deux cailloux et une touffe d'herbe, un maillage chacun."""
    m = Model(.045, 83)
    with m.joint('stone_a'):
        rock(m, 0, 0, .3)
    with m.joint('stone_b'):
        rock(m, 0, 0, .22, color=mix(STONE, DIRT, .4))
        rock(m, .3, .12, .14)
    with m.joint('grass'):
        for i, (lean, h) in enumerate(((-30, .55), (-10, .8), (12, .7), (34, .5))):
            with m.at((i - 1.5) * .09, 0, 0, i * 40, 0, -lean):
                m.slab([(-.08, -.05), (-.05, h * .6), (0, h), (.06, h * .55), (.08, -.05)], .05, ('#5f9a3c', '#7fb84a')[i % 2])
    return m


def axe(m, s=1.0):
    """Hache de pierre dressée depuis le bas du manche, tranchant vers +x."""
    with m.at(s=s):
        m.log((0, 0, 0), (0, 2.3, 0), .07)
        m.slab([(-.26, 1.72), (.2, 1.66), (.7, 1.42), (.82, 1.95), (.7, 2.44), (.2, 2.2), (-.26, 2.14)], .17, '#8d99a0')
        m.rope(0, 1.94, 0, .13, 3, .055)


def pick(m, s=1.0):
    """Pic à pointe de pierre."""
    with m.at(s=s):
        m.log((0, 0, 0), (0, 2.3, 0), .07)
        m.tube([(-1.0, 1.55, 0), (-.5, 2.0, 0), (0, 2.12, 0), (.5, 2.0, 0), (1.0, 1.55, 0)], [.03, .13, .15, .13, .03], '#8d99a0', 7, 3)
        m.rope(0, 2.05, 0, .16, 3, .055)


def crossed(m, tool, y, z, s):
    """Deux outils en croix sur un toit, chaque tranchant vers l'extérieur."""
    for side in (-1, 1):
        with m.at(0, y, z, 0, -34), m.at(-side * .92, -.95, side * .06, 0, 0, -side * 42):
            with m.at(yaw=0 if side > 0 else 180):
                tool(m, s)


def trunk(m, a, b, r):
    """Tronc coupé : écorce sombre, bouts clairs et cernés."""
    m.tube([a, b], r, '#7a5337', 12, 1, None, False, 30, '#e2b06a')
    a, b = np.array(a, float), np.array(b, float)
    way = (b - a) / np.linalg.norm(b - a)
    for end, sign in ((a, -1), (b, 1)):
        m.tube([end, end + way * sign * .012], r * .55, '#c48d4a', 12, 1, 0, False, 30, '#c48d4a')
        m.tube([end, end + way * sign * .024], r * .36, '#e2b06a', 12, 1, 0, False, 30, '#e2b06a')


def loggers_camp():
    m = Model(.045, 41)
    plinth(m, 4.5, 3.7, 0, .2)
    hut(m, -.75, -1.0, 1.85, 1.45, 3.1, 4, BLUE, what=lambda: (m.slab([(-.08, -.5), (.08, -.5), (.09, -.12), (-.09, -.12)], .3, GOLD, 0), m.slab(smooth([(-.5, -.12), (-.4, .2), (-.24, .44), (0, .54), (.24, .44), (.4, .2), (.5, -.12)], 3, True), .3, GOLD, 0)))
    with m.at(-.75, 0, 0):
        crossed(m, axe, 3.1, .74, 1.12)
    # Les troncs attendent, empilés.
    for x, y in ((2.1, .4), (2.86, .4), (3.62, .4), (2.48, 1.06), (3.24, 1.06), (2.86, 1.72)):
        trunk(m, (x, y, -1.9), (x, y, .5 + .1 * math.sin(x * 9)), .38)
    for x in (1.62, 4.1):
        for z in (-1.5, .1):
            m.log((x, -.3, z), (x, 1.5, z), .09)
    # Un tronc sur ses chevalets, à moitié scié.
    for x in (-.55, 1.35):
        for a in (-1, 1):
            m.log((x, -.1, 2.75 + a * .5), (x, 1.05, 2.75 - a * .3), .08)
    trunk(m, (-1.3, .98, 2.75), (2.2, .98, 2.75), .33)
    with m.at(.4, 1.28, 2.75, 90, 0, -7):
        teeth = [(1.0 - .1 * i, -.16 if i % 2 else -.04) for i in range(21)]
        m.slab([(-1.0, .16), (1.0, .16)] + teeth, .05, '#c3ced2')
        for a in (-1, 1):
            m.log((a * 1.05, -.22, 0), (a * 1.05, .5, 0), .07)
    # Planches et souche.
    for i in range(4):
        for k in (-1, 0, 1):
            with m.at(-3.0 + .08 * (i % 2), .12 + i * .17, 2.0 + k * .36, 3 * (i % 2)):
                m.slab([(-1.05, -.07), (1.05, -.07), (1.05, .07), (-1.05, .07)], .32, '#d9a24a' if (i + k) % 2 else '#c98d3f')
    m.lathe([(.55, -.1), (.42, .12), (.38, .5)], '#7a5337', 10, x=3.35, z=2.4)
    m.lathe([(0, .5), (.38, .5), (.38, .54), (0, .54)], '#e2b06a', 10, x=3.35, z=2.4)
    with m.at(4.3, 1.5, 2.4, 0, 0, 138):
        axe(m, .72)
    rock(m, -4.0, .4, .34)
    bush(m, -3.6, -1.4, .7)
    return m


def crag(m, x, z, r, h, turn=0, color='#8f8373'):
    """Pan de roche à facettes, le dessus plus clair."""
    with m.at(x, 0, z, turn):
        n = 6
        t = (np.arange(n) + m.rnd.uniform(-.18, .18, n)) / n * math.tau
        k = m.rnd.uniform(.86, 1.12, n)
        rows = [np.stack([np.cos(t) * r * a * k, np.full(n, y) + (m.rnd.uniform(-.12, .12, n) if y > 0 else 0), np.sin(t) * r * a * k], 1) for a, y in ((1.08, -2.0), (1.0, h * .42), (.98, h * .45), (.95, h * .93), (.86, h))]
        rows.append(np.tile([[0, h * 1.02, 0]], (n, 1)))
        pts, tri = grid(rows)
        high = pts[tri].mean(1)[:, 1]
        m.add(pts, tri, [mix(color, '#fff0cc', .42) if y > h * .9 else mix(color, '#fff0cc', .14) if y > h * .43 else color for y in high], None, 12)


def block(m, x, z, w=.62, h=.7, d=.6, y=0.0, yaw=0.0, color='#c9c2ac'):
    with m.at(x, y + h / 2, z, yaw):
        m.slab([(-w, -h / 2), (w, -h / 2), (w, h / 2), (-w, h / 2)], d * 2, color, edge=mix(color, INK, .12))
        for a in (-.4, .2):
            m.tube([(w * a, h * .1, d + .01), (w * (a + .3), h * .16, d + .01)], .025, mix(color, INK, .5), 4, 1, 0)


def quarry():
    """La carrière : ses gradins de roche s'adossent à la montagne."""
    m = Model(.05, 51)
    plinth(m, 6.7, 4.6, 0, 1.2, 1.2)
    for x, z, r, h, turn in ((-5.0, -4.2, 2.4, 3.4, 10), (-2.0, -5.2, 2.7, 5.2, 40), (1.4, -5.6, 2.8, 6.1, 5), (4.6, -4.8, 2.5, 4.5, 25), (6.0, -2.6, 1.6, 2.4, 50), (-6.2, -2.0, 1.5, 1.9, 0), (2.9, -3.3, 1.7, 2.6, 15), (.4, -3.7, 1.6, 1.7, 33)):
        crag(m, x, z, r, h, turn)
    for x, z, y in ((-4.8, -4.0, 3.4), (1.0, -5.4, 6.1), (4.9, -4.7, 4.5)):
        for a in (-.3, 0, .3):
            m.lathe([(.1, 0), (.01, .5 - abs(a) * .5)], '#5f9a12', 5, 0, x=x + a, y=y - .05, z=z + a * .6)
    hut(m, -2.5, -.1, 1.95, 1.5, 3.2, 4, PLUM, walls='#c9c2ac', what=lambda: m.slab([(-.48, -.32), (-.36, .14), (-.06, .4), (.34, .24), (.5, -.32)], .3, GOLD, 0))
    with m.at(-2.5, 0, 0):
        crossed(m, pick, 3.2, 1.74, 1.12)
    # La chèvre lève un bloc.
    top = (2.7, 4.3, 1.0)
    for foot in ((1.1, -.2, 2.0), (4.3, -.2, 2.0), (2.7, -.2, -1.2)):
        m.log(foot, top, .13)
    m.rope(2.7, 4.1, 1.0, .24, 3, .08)
    m.tube([(2.7, 4.0, 1.0), (2.7, 2.35, 1.0)], .06, '#e3c98d', 6, 1)
    for a in (-1, 1):
        m.tube([(2.7, 2.35, 1.0), (2.7 + a * .66, 1.95, 1.0), (2.7 + a * .66, 1.2, 1.0)], .05, '#e3c98d', 6, 1)
    block(m, 2.7, 1.0, y=1.2)
    # Blocs prêts et éclats.
    block(m, -5.3, 2.6, yaw=8)
    block(m, -3.85, 3.0, color='#b9b29a', yaw=-6)
    block(m, -4.6, 2.75, y=.7, yaw=14, color='#d6cfb8')
    block(m, .9, 3.9, yaw=-12, color='#b9b29a')
    for x, z, r in ((-1.9, 3.9, .3), (-.6, 4.4, .22), (2.4, 4.0, .3), (5.2, 2.9, .5), (5.9, 1.9, .36)):
        rock(m, x, z, r)
    with m.at(4.5, .05, 3.6, 20, 0, -24):
        pick(m, .85)
    bush(m, -6.2, .8, .7)
    return m


MODELS = {
    'islander_pueblo': (el_pueblo, 1.0), 'islander_feast': (feast, 1.0), 'islander_training_camp': (training_camp, 1.0), 'islander_gatherers_camp': (gatherers_camp, 1.0), 'islander_storehouse': (storehouse, 1.0), 'islander_fishing_village': (fishing_village, 1.0), 'islander_loggers_camp': (loggers_camp, 1.0), 'islander_quarry': (quarry, 1.0),
    'islander_outrigger': (outrigger_canoe, 1.0), 'islander_canoe_slip': (canoe_slip, 1.0), 'islander_great_pirogue': (great_pirogue, 1.0), 'islander_fishing_canoe': (fishing_canoe, 1.0), 'islander_marmoset_trainer': (marmoset_trainer, UNIT), 'islander_parrot_warrior': (parrot_warrior, UNIT), 'islander_marmoset': (marmoset, .75),
    'islander_trail': (trail_pieces, 1.0), 'islander_site': (village_site, 1.0), 'islander_works_pueblo': (pueblo_works, 1.0), 'islander_works_storehouse': (storehouse_works, 1.0),
    'islander_pueblo_2': (pueblo_2, 1.0), 'islander_pueblo_3': (pueblo_3, 1.0), 'islander_pueblo_4': (pueblo_4, 1.0), 'islander_pueblo_5': (pueblo_5, 1.0),
    'islander_storehouse_2': (storehouse_2, 1.0), 'islander_storehouse_3': (storehouse_3, 1.0), 'islander_storehouse_4': (storehouse_4, 1.0), 'islander_storehouse_5': (storehouse_5, 1.0),
}

CREWS = {
    'islander_sailors': {'sailor_0': hauler, 'sailor_1': deck_lookout, 'sailor_2': porter},
    'islander_captains': {'captain_0': boatswain, 'captain_1': grand_chief},
}


def make(name):
    if name == 'islander_labourers':
        marmoset_worker().write_figures(FOLDER / f'{name}.glb', 'labourer', CREW_PLACES, WORKER_LIMBS)
        return
    if name in CREWS:
        Model.write_crew(FOLDER / f'{name}.glb', {title: shrunk(draw) for title, draw in CREWS[name].items()}, CREW_LIMBS)
        return
    build, scale = MODELS[name]
    # Les pirogues sont dessinées dans leur longueur : leur avant est déjà vers +X.
    build().write(FOLDER / f'{name}.glb', scale, 0 if name in ('islander_outrigger', 'islander_canoe_slip', 'islander_great_pirogue', 'islander_fishing_canoe') else 90)


if __name__ == '__main__':
    with Pool(3) as pool:
        pool.map(make, sys.argv[1:] or [*MODELS, *CREWS, 'islander_labourers'], 1)

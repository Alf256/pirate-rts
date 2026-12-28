"""Végétation et rochers du style cartoon : des dessins à plat, dressés face à la caméra par
`game/map/cartoon_plants.gdshader`. Toute la planche tient dans une image.

Usage, depuis la racine du dépôt :
    python3 tools/models/cartoon_plants.py planche.svg
puis rendre ce fichier sur fond transparent, à 2048 x 2304, dans `assets/world/cartoon_plants.webp, sans perte`.
Chaque case se lit dans `CartoonPlants.CELLS`, dans le même ordre : quatre grandes par ligne sur
trois lignes, puis huit petites par ligne.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, 'docs/concepts/indigenes')
from toon import Toon, mix  # noqa: E402

INK = '#24160d'
LIME, LEAF, DEEP, TEAL, OLIVE = '#93cf2e', '#5fb52e', '#2f9440', '#2a8c5e', '#a8b53a'
BARK, SAND, WOOD, STONE, STRAW = '#c08a45', '#dcae62', '#94603a', '#a9a590', '#dcb94e'
MANGO, RED, PINK, WHITE = '#ffa927', '#e8412f', '#f0609a', '#fff3cf'
rnd = random.Random(9)


def bend(x, y, angle, long, droop, k):
    """Point de la nervure d'une palme à la part `k`, et son cap."""
    a = math.radians(angle)
    side = 1 if math.cos(a) >= 0 else -1
    px = x + math.cos(a) * long * (k - .12 * k * k)
    py = y - math.sin(a) * long * k + droop * long * k ** 2.1
    e = .01
    qx = math.cos(a) * long * (1 - .24 * k)
    qy = -math.sin(a) * long + droop * long * 2.1 * max(k, e) ** 1.1
    n = math.hypot(qx, qy)
    return px, py, qx / n, qy / n, side


def frond(t, x, y, angle, long, droop, wide, color, teeth=5, w=9):
    """Palme arquée : bord du haut lisse, bord du bas fendu, reflet le long de la nervure."""
    top, low, rib, shine = [], [], [], []
    for i in range(9):
        k = i / 8
        px, py, dx, dy, side = bend(x, y, angle, long, droop, k)
        h = wide * math.sin(math.pi * min(k * .92 + .08, 1)) ** .7
        top.append((px + dy * side * h * .5, py - dx * side * h * .5))
        rib.append((px, py))
        if 1 <= i <= 6:
            shine.append((px + dy * side * h * .26, py - dx * side * h * .26))
    for i in range(teeth, 0, -1):
        for back, deep in ((0, 1.0), (.1, .38)):
            k = max(i / (teeth + .35) - back, .02)
            px, py, dx, dy, side = bend(x, y, angle, long, droop, k)
            h = wide * math.sin(math.pi * min(k * .92 + .08, 1)) ** .7 * deep * .8
            px, py = px + dx * h * .35 * (deep == 1), py + dy * h * .35 * (deep == 1)
            low.append((px - dy * side * h, py + dx * side * h, 1))
    tip = rib[-1]
    outline = top[:-1] + [(tip[0], tip[1], 1)] + low
    shade = [(a, b, 1) for a, b in rib] + low

    def marks():
        t.line(shine, w * 1.25, mix(color, '#f2ff9a', .5))
        t.line(rib[:8], w * .5, mix(color, INK, .62))
        for i in range(1, teeth):
            k = i / (teeth + .35)
            px, py, dx, dy, side = bend(x, y, angle, long, droop, k)
            h = wide * .42
            t.line([(px, py), (px - dy * side * h + dx * h * .7, py + dx * side * h + dy * h * .7)], w * .4, mix(color, INK, .55))
    t.form(outline, color, [shade], ink=INK, w=w, cast=(0, 0), rim=0, inner=marks)


def trunk(t, points, r0, r1, color=BARK, rings=9, w=9):
    """Tronc annelé, plus large au pied."""
    n, left, right, mids = 14, [], [], []
    for i in range(n + 1):
        k = i / n
        a, b, c = points
        px = (1 - k) ** 2 * a[0] + 2 * k * (1 - k) * b[0] + k * k * c[0]
        py = (1 - k) ** 2 * a[1] + 2 * k * (1 - k) * b[1] + k * k * c[1]
        dx = 2 * (1 - k) * (b[0] - a[0]) + 2 * k * (c[0] - b[0])
        dy = 2 * (1 - k) * (b[1] - a[1]) + 2 * k * (c[1] - b[1])
        m = math.hypot(dx, dy)
        r = r1 + (r0 - r1) * (1 - k) ** 2.2
        left.append((px + dy / m * r, py - dx / m * r))
        right.append((px - dy / m * r, py + dx / m * r))
        mids.append((px, py, dx / m, dy / m, r))
    outline = left + right[::-1]
    dark = [((a[0] * .3 + b[0] * .7), (a[1] * .3 + b[1] * .7)) for a, b in zip(left, right)] + [(x + 30, y) for x, y in right[::-1]]

    def marks():
        t.line([(p[0] - p[4] * .5, p[1]) for p in mids[1:-1]], r1 * .5, mix(color, '#fff3c0', .5))
        for i in range(1, rings + 1):
            k = i / (rings + 1) * n
            px, py, dx, dy, r = mids[int(k)]
            t.line([(px + dy * r, py - dx * r), (px + dx * -r * .34, py - dy * r * .34), (px - dy * r, py + dx * r)], w * .55, mix(color, INK, .75))
    t.form(outline, color, [dark], ink=INK, w=w, cast=(0, 0), rim=0, inner=marks)


def nuts(t, x, y, r=15, color='#b5672b'):
    for dx, dy in ((-r * .95, 2), (r * .9, 0), (0, r * .9)):
        t.raw(f'<circle cx="{x + dx}" cy="{y + dy}" r="{r}" fill="{mix(color, "#2a1030", .3)}" stroke="{INK}" stroke-width="7"/><circle cx="{x + dx - r * .2}" cy="{y + dy - r * .22}" r="{r * .66}" fill="{color}"/><circle cx="{x + dx - r * .34}" cy="{y + dy - r * .4}" r="{r * .24}" fill="#ffdf9a"/>')


def foot(t, x, y, wide, color=LEAF):
    """Touffe et ombre au pied : l'arbre tient au sol sans ombre portée."""
    t.raw(f'<ellipse cx="{x}" cy="{y}" rx="{wide}" ry="{wide * .2}" fill="#2c4a1c" opacity="1"/>')
    for k in (-.62, .5):
        blades(t, x + wide * k, y + 3, wide * .3, color, 3, 6)


def blades(t, x, y, s, color, n=5, w=7):
    """Touffe d'herbe d'un seul trait. À l'encre noire, vue de loin, elle ferait une tache."""
    pts = [(x - s * .5, y, 1)]
    for i in range(n):
        k = (i + .5) / n * 2 - 1
        tall = s * (1.75 - abs(k) * .85) * (1 if i % 2 == 0 else .74)
        tip = (x + k * s * 1.45, y - tall)
        root = x + k * s * .5
        pts += [(root - s * .2, y - s * .22, 1), ((root + tip[0]) / 2 - s * .2, y - tall * .6), (tip[0], tip[1], 1), ((root + tip[0]) / 2 + s * .22, y - tall * .5)]
    pts += [(x + s * .6, y - s * .2, 1), (x + s * .5, y, 1), (x, y + s * .12)]
    t.form(pts, color, [[(x + s * .05, y + 9, 1), (x + s * .3, y - s * 2, 1), (x + s * 2, y - s * 2, 1), (x + s * 2, y + 9, 1)]], ink=mix(color, INK, .5), w=w * .6, cast=(0, 0), rim=0)


def clump(t, x, y, a, b, color, lobes=9, w=9, seed=1, marks=5):
    """Masse de feuillage au bord en lobes, ombrée dessous, piquée de feuilles claires."""
    r = random.Random(seed)
    turn = r.uniform(0, 1)
    d = ''
    spots = []
    for i in range(lobes):
        u = math.tau * (i + turn) / lobes
        k = r.uniform(.92, 1.06)
        spots.append((x + math.cos(u) * a * k, y + math.sin(u) * b * k))
    d = f'M{spots[0][0]:.1f} {spots[0][1]:.1f}'
    for i in range(lobes):
        p, q = spots[i], spots[(i + 1) % lobes]
        rad = math.dist(p, q) * .56
        d += f'A{rad:.1f} {rad:.1f} 0 0 1 {q[0]:.1f} {q[1]:.1f}'
    d += 'Z'
    big = 1.45

    def inner():
        t.raw(f'<ellipse cx="{x - a * .16}" cy="{y - b * .3}" rx="{a * 1.12}" ry="{b * .98}" fill="{color}"/>')
        t.raw(f'<ellipse cx="{x - a * .3}" cy="{y - b * .62}" rx="{a * .62}" ry="{b * .42}" fill="{mix(color, "#eaff8c", .32)}"/>')
        for _ in range(marks):
            u, v = r.uniform(-.75, .7), r.uniform(-.7, .7)
            px, py, s = x + u * a, y + v * b, min(a, b) * .17
            t.line([(px - s, py), (px, py + s * .7), (px + s, py)], w * .62, mix(color, INK, .5))
        for _ in range(marks):
            u, v = r.uniform(-.8, .3), r.uniform(-.9, 0)
            px, py, s = x + u * a, y + v * b, min(a, b) * .13
            t.line([(px - s, py), (px, py + s * .7), (px + s, py)], w * .7, mix(color, '#f2ff9a', .6))
    t.form([(x - a * big, y - b * big), (x + a * big, y + b * big)], color, ink=INK, w=w, cast=(0, 0), rim=0, inner=lambda: (t.raw(f'<path d="{d}" fill="{mix(color, "#123322", .42)}"/>'), inner()), d=d)


def stone(t, x, y, a, b, color=STONE, w=9, moss=False):
    """Rocher à facettes."""
    pts = [(x - a, y, 1), (x - a * .92, y - b * .5, 1), (x - a * .5, y - b * .95, 1), (x + a * .1, y - b, 1), (x + a * .62, y - b * .74, 1), (x + a, y - b * .22, 1), (x + a * .9, y, 1), (x, y + b * .1, 1)]
    dark = [(x + a * .18, y + b * .2, 1), (x + a * .1, y - b * .4, 1), (x + a * .3, y - b * .72, 1), (x + a * 2, y - b, 1), (x + a * 2, y + b * .2, 1)]
    light = [(x - a * .8, y - b * .52, 1), (x - a * .46, y - b * .84, 1), (x + a * .08, y - b * .88, 1), (x - a * .08, y - b * .52, 1)]

    def marks():
        t.line([(x + a * .1, y - b * .4, 1), (x - a * .28, y - b * .3, 1), (x - a * .4, y, 1)], w * .5, mix(color, INK, .6))
        if moss:
            t.flat([(x - a * .95, y - b * .7, 1), (x - a * .5, y - b * .56), (x - a * .3, y - b * .72), (x, y - b * .5), (x + a * .3, y - b * .7), (x + a * .55, y - b * .55), (x + a, y - b * .9, 1), (x, y - b * 1.4, 1)], '#6fa832')
    t.form(pts, color, [dark], [light], ink=INK, w=w, cast=(0, 0), rim=0, inner=marks)


# Cap, longueur et chute de chaque palme, celles du fond d'abord.
CROWN = ((112, .7, .12), (64, .74, .14), (160, 1.0, .5), (20, 1.0, .5), (136, .95, .34), (42, .95, .34), (186, .92, .5), (-6, .92, .5), (212, .66, .42), (-34, .66, .42))


def crown(t, x, y, long, wide, tones, spots=CROWN, w=9):
    for i, (angle, size, droop) in enumerate(spots):
        frond(t, x, y, angle, long * size, droop, wide, tones[i % len(tones)], 5 if size > .8 else 4, w)


GREENS = (DEEP, LEAF, DEEP, LEAF, LEAF, LIME, LIME, LEAF, LEAF, LIME)


def palm(t):
    foot(t, 250, 492, 62)
    trunk(t, ((250, 490), (226, 340), (262, 196)), 34, 17)
    crown(t, 262, 190, 215, 58, GREENS)
    nuts(t, 262, 206)


def palm_leaning(t):
    foot(t, 130, 492, 62)
    trunk(t, ((130, 490), (150, 330), (318, 222)), 34, 16, rings=10)
    crown(t, 318, 214, 178, 54, GREENS)
    nuts(t, 316, 230)


def palm_royal(t):
    foot(t, 256, 494, 48)
    trunk(t, ((256, 492), (262, 330), (256, 172)), 25, 14, SAND, 11, 8)
    t.form([(238, 178, 1), (240, 128), (256, 104), (272, 128), (275, 178, 1)], LEAF, [[(258, 190, 1), (260, 100, 1), (300, 100, 1), (300, 190, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)
    crown(t, 256, 118, 150, 40, (DEEP, LEAF, DEEP, LEAF, LEAF, LIME, LEAF, LIME), ((112, .8, .14), (66, .8, .14), (166, 1, .5), (14, 1, .5), (142, 1, .36), (38, 1, .36), (196, .8, .4), (-16, .8, .4)), 8)


def palm_cluster(t):
    foot(t, 250, 494, 92)
    trunk(t, ((222, 490), (170, 400), (120, 300)), 22, 11, w=8, rings=7)
    crown(t, 120, 296, 124, 38, GREENS, w=8)
    trunk(t, ((284, 490), (360, 420), (396, 340)), 22, 11, w=8, rings=6)
    crown(t, 396, 334, 112, 36, GREENS, w=8)
    trunk(t, ((250, 490), (242, 330), (272, 184)), 25, 13, w=8, rings=10)
    crown(t, 272, 178, 162, 46, GREENS, w=8)
    nuts(t, 272, 190, 12)


def fan(t, x, y, angle, s, color):
    """Feuille en éventail."""
    pts, n = [(0, 0, 1)], 8
    for i in range(n):
        a = math.radians(-168 + i * 156 / (n - 1))
        pts.append((math.cos(a) * s, math.sin(a) * s, 1))
        if i < n - 1:
            b = a + math.radians(78 / (n - 1))
            pts.append((math.cos(b) * s * .7, math.sin(b) * s * .7, 1))
    t.push(x, y, angle)

    def ribs():
        for i in range(n):
            a = math.radians(-168 + i * 156 / (n - 1))
            t.line([(0, 0), (math.cos(a) * s * .8, math.sin(a) * s * .8)], 4, mix(color, INK, .5))
        t.line([(-s * .34, -s * .2), (-s * .7, -s * .4)], 9, mix(color, '#f2ff9a', .55))
    t.form(pts, color, [[(0, 20, 1), (s * .1, -s * 1.2, 1), (s * 1.4, -s * 1.2, 1), (s * 1.4, 20, 1)]], ink=INK, w=9, cast=(0, 0), rim=0, inner=ribs)
    t.pop()


def fan_palm(t):
    foot(t, 256, 492, 60)
    trunk(t, ((256, 490), (248, 380), (256, 270)), 32, 20, rings=6)
    for x, y, a, s, c in ((150, 250, -62, 116, DEEP), (362, 250, 62, 116, DEEP), (186, 186, -30, 122, LEAF), (326, 186, 30, 122, LEAF), (256, 160, 0, 128, LIME), (182, 300, -84, 104, LEAF), (330, 300, 84, 104, LEAF), (222, 262, -34, 104, LIME), (292, 264, 34, 104, LIME)):
        t.line([(256, 278), (x, y)], 17, INK)
        t.line([(256, 278), (x, y)], 8, LEAF)
        fan(t, x, y, a, s, c)


def boughs(t, base, ends, r, color=WOOD, w=9):
    for x, y in ends:
        t.line([base, ((base[0] + x) / 2, (base[1] + y) / 2 + 12), (x, y)], r * 2 + w * 2, INK)
    for x, y in ends:
        t.line([base, ((base[0] + x) / 2, (base[1] + y) / 2 + 12), (x, y)], r * 2, color)


def bole(t, x, y, top, r, color=WOOD, flare=1.9):
    """Tronc à contreforts."""
    pts = [(x - r * flare, y, 1), (x - r * 1.05, y - (y - top) * .3), (x - r * .8, top, 1), (x + r * .8, top, 1), (x + r * 1.05, y - (y - top) * .3), (x + r * flare, y, 1), (x + r * .5, y - 12), (x + r * .1, y + 4, 1), (x - r * .6, y - 12)]

    def marks():
        t.line([(x - r * .45, top + 10), (x - r * .5, y - 40)], r * .3, mix(color, '#fff3c0', .4))
        t.line([(x + r * .1, top + 30), (x + r * .16, y - 50)], 5, mix(color, INK, .6))
    t.form(pts, color, [[(x + r * .3, y + 9, 1), (x + r * .3, top - 9, 1), (x + r * 3, top, 1), (x + r * 3, y + 9, 1)]], ink=INK, w=9, cast=(0, 0), rim=0, inner=marks)


def kapok(t):
    foot(t, 256, 494, 84)
    bole(t, 256, 494, 210, 27, '#b59a78', 2.7)
    boughs(t, (256, 268), ((176, 206), (336, 204)), 7, '#b59a78')
    clump(t, 128, 186, 104, 62, DEEP, 9, seed=2)
    clump(t, 386, 184, 104, 62, DEEP, 9, seed=3)
    clump(t, 256, 128, 158, 88, LEAF, 12, seed=4, marks=8)


def jungle_tree(t):
    foot(t, 256, 494, 62)
    bole(t, 256, 494, 260, 23)
    clump(t, 176, 250, 96, 80, DEEP, 8, seed=5)
    clump(t, 344, 244, 92, 78, DEEP, 8, seed=6)
    clump(t, 258, 150, 130, 116, LEAF, 10, seed=7, marks=8)


def fig(t):
    foot(t, 256, 494, 80)
    bole(t, 256, 494, 300, 34, '#a07a55', 2.0)
    clump(t, 138, 280, 112, 82, DEEP, 9, seed=8)
    clump(t, 376, 280, 112, 82, TEAL, 9, seed=9)
    clump(t, 256, 208, 168, 118, '#4aa53a', 12, seed=10, marks=9)
    for x, y in ((180, 240), (268, 176), (336, 256), (236, 282)):
        t.raw(f'<circle cx="{x}" cy="{y}" r="11" fill="#8a3f8f" stroke="{INK}" stroke-width="5"/>')


def island_tree(t):
    foot(t, 256, 494, 66)
    boughs(t, (256, 484), ((262, 210), (150, 290), (366, 266)), 13)
    clump(t, 146, 268, 106, 58, DEEP, 9, seed=11)
    clump(t, 372, 242, 108, 60, LEAF, 9, seed=12)
    clump(t, 250, 168, 142, 78, LIME, 11, seed=13, marks=7)


def mangrove(t):
    t.raw('<ellipse cx="256" cy="488" rx="120" ry="20" fill="#3d5a3a"/>')
    boughs(t, (256, 330), ((116, 492), (180, 496), (240, 498), (300, 496), (356, 494), (404, 488)), 8, '#8f5b45')
    boughs(t, (256, 340), ((256, 230),), 15, '#8f5b45')
    clump(t, 150, 234, 104, 74, TEAL, 9, seed=14)
    clump(t, 366, 232, 102, 74, TEAL, 9, seed=15)
    clump(t, 256, 166, 140, 92, '#3da266', 11, seed=16, marks=7)


def acacia(t):
    foot(t, 256, 494, 56, STRAW)
    boughs(t, (256, 490), ((140, 250), (256, 226), (378, 240)), 11, '#9c6a40')
    clump(t, 126, 236, 112, 40, OLIVE, 10, seed=17)
    clump(t, 390, 226, 110, 40, OLIVE, 10, seed=18)
    clump(t, 256, 178, 168, 54, '#b9c648', 13, seed=19, marks=7)


def crag(t):
    t.raw('<ellipse cx="262" cy="484" rx="190" ry="26" fill="#3f4a2c"/>')
    stone(t, 370, 486, 112, 200)
    stone(t, 200, 490, 132, 420, '#b3ad95')
    stone(t, 300, 496, 96, 150, '#9a9784')


# Petites cases, de 256.
def banana(t):
    for a, s, d, c in ((150, 118, .6, DEEP), (30, 118, .6, DEEP), (118, 128, .3, LEAF), (62, 128, .3, LIME), (176, 92, .5, LEAF), (4, 92, .5, LIME)):
        frond(t, 128, 204, a, s, d * .75, 54, c, 4, 8)


def fern(t):
    for a, s, c in ((160, 118, DEEP), (20, 118, DEEP), (132, 112, LEAF), (48, 112, LEAF), (184, 88, LIME), (-4, 88, LIME), (90, 104, LIME)):
        frond(t, 128, 206, a, s, .36, 34, c, 5, 7)


def hearts(t, tones, bloom=None):
    for x, y, a, s, c in ((66, 170, -50, 1, tones[0]), (190, 170, 50, 1, tones[0]), (98, 126, -20, 1.05, tones[1]), (164, 122, 22, 1.05, tones[1]), (128, 178, 0, 1.1, tones[2])):
        t.line([(128, 236), (x, y)], 13, INK)
        t.line([(128, 236), (x, y)], 5, LEAF)
        t.push(x, y, a, s, s)
        t.form([(0, 34, 1), (-36, 14), (-32, -26), (0, -50, 1), (32, -26), (36, 14)], c, [[(0, 40, 1), (0, -60, 1), (60, -60, 1), (60, 40, 1)]], ink=INK, w=8, cast=(0, 0), rim=0, inner=lambda c=c: (t.line([(0, 30), (0, -40)], 4, mix(c, INK, .5)), t.line([(-16, -16), (-20, 6)], 7, mix(c, '#f2ff9a', .6))))
        t.pop()
    if bloom:
        for x, y in ((72, 88), (186, 78)):
            t.line([(128, 220), (x, y)], 10, INK)
            t.form([(x, y + 22, 1), (x - 25, y), (x - 14, y - 26), (x, y - 14, 1), (x + 14, y - 26), (x + 25, y)], bloom, ink=INK, w=7, cast=(5, 5), rim=0)
            t.line([(x, y + 4), (x + 5, y - 20)], 7, '#ffd84a')


def anthurium(t):
    hearts(t, (DEEP, LEAF, LIME), RED)


def calathea(t):
    hearts(t, ('#2e8f62', '#57b06a', '#8fcf6a'))


def pachira(t):
    t.line([(128, 238), (124, 170), (130, 110)], 28, INK)
    t.line([(128, 236), (124, 170), (130, 112)], 14, WOOD)
    for a in (196, 164, -16, 16, 128, 52, 90):
        frond(t, 130, 112, a, 92, .3, 34, LIME if a in (90, 16, 164) else LEAF, 1, 7)


def bush_of(color, seed, bloom=None):
    def draw(t):
        t.raw('<ellipse cx="128" cy="232" rx="104" ry="15" fill="#2c4a1c"/>')
        clump(t, 74, 188, 50, 38, mix(color, '#123322', .2), 7, 8, seed, 2)
        clump(t, 184, 190, 48, 36, mix(color, '#123322', .2), 7, 8, seed + 1, 2)
        clump(t, 128, 156, 72, 60, color, 9, 8, seed + 2, 5)
        for x, y in ((92, 140), (136, 116), (170, 158), (118, 178), (66, 190), (196, 194)) if bloom else ():
            for i in range(5):
                a = i / 5 * math.tau
                t.raw(f'<circle cx="{x + math.cos(a) * 9}" cy="{y + math.sin(a) * 9}" r="8" fill="{bloom}" stroke="{INK}" stroke-width="3"/>')
            t.raw(f'<circle cx="{x}" cy="{y}" r="7" fill="#ffd84a"/>')
    return draw


def agave(t):
    for k, h, c in ((-1.0, 74, DEEP), (1.0, 74, DEEP), (-.66, 124, TEAL), (.66, 124, TEAL), (-.3, 160, '#5fb99a'), (.32, 158, '#5fb99a'), (0, 178, '#7fcaa6')):
        x = 128 + k * 100
        t.form([(108 + k * 14, 236, 1), (112 + k * 52, 236 - h * .55), (x, 236 - h, 1), (142 + k * 50, 236 - h * .42), (148 + k * 14, 236, 1)], c, [[(128 + k * 10, 240, 1), (x, 236 - h, 1), (x + 60, 236 - h, 1), (190 + k * 30, 240, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)


def tuft_of(color, n=7):
    return lambda t: (blades(t, 176, 226, 48, mix(color, '#123322', .25), n - 2, 7), blades(t, 72, 228, 50, mix(color, '#123322', .16), n - 2, 7), blades(t, 124, 242, 72, color, n, 9))


def herbs(t):
    blades(t, 70, 236, 34, LEAF, 5)
    blades(t, 186, 230, 36, DEEP, 5)
    blades(t, 128, 242, 44, LIME, 5)


def wildflowers(t):
    herbs(t)
    for x, y, c in ((62, 150, PINK), (118, 128, WHITE), (184, 142, MANGO), (150, 172, PINK)):
        t.line([(x, y), (x + 4, 226)], 5, INK)
        for i in range(5):
            a = i / 5 * math.tau - .3
            t.raw(f'<circle cx="{x + math.cos(a) * 13}" cy="{y + math.sin(a) * 13}" r="11" fill="{c}" stroke="{INK}" stroke-width="4"/>')
        t.raw(f'<circle cx="{x}" cy="{y}" r="9" fill="#ffd84a" stroke="{INK}" stroke-width="3"/>')


def pebbles(t):
    stone(t, 84, 226, 52, 52, w=7)
    stone(t, 178, 230, 44, 40, '#c2bba0', 7)
    stone(t, 132, 242, 30, 26, '#8f8c7c', 6)


def twigs(t):
    for a, b, c, d in ((40, 232, 200, 196), (70, 200, 214, 236)):
        t.log(a, b, c, d, 9, WOOD, 7)
    t.line([(120, 214), (104, 176)], 16, INK)
    t.line([(120, 214), (104, 178)], 6, WOOD)


def rock(t):
    t.raw('<ellipse cx="132" cy="230" rx="112" ry="16" fill="#3f4a2c"/>')
    stone(t, 116, 232, 94, 118)
    stone(t, 196, 238, 46, 54, '#9a9784')


def mossy_rock(t):
    t.raw('<ellipse cx="132" cy="230" rx="112" ry="16" fill="#2c4a1c"/>')
    stone(t, 122, 232, 104, 126, '#9ba08c', moss=True)
    blades(t, 206, 240, 26, LEAF, 4)


def coast_rock(t):
    stone(t, 176, 232, 66, 78, '#8b8878')
    stone(t, 92, 236, 78, 116, '#b3ad95')


def driftwood(t):
    t.line([(150, 196), (196, 140), (190, 116)], 27, INK)
    t.line([(150, 196), (196, 140), (190, 118)], 13, '#d3b48a')
    t.log(28, 214, 226, 206, 20, '#d3b48a', 8)


BIG = palm, palm_leaning, palm_royal, palm_cluster, fan_palm, kapok, jungle_tree, fig, island_tree, mangrove, acacia, crag
SMALL = (
    banana, fern, anthurium, calathea, pachira, bush_of('#4aa53a', 21), bush_of(LEAF, 31, PINK), bush_of('#c9a544', 41),
    agave, tuft_of('#6fbf30'), tuft_of(STRAW), herbs, wildflowers, pebbles, twigs, rock, mossy_rock, coast_rock, driftwood,
)


def sheet():
    out, defs, n = [], '', 0
    for index, (draw, side) in enumerate([(d, 512) for d in BIG] + [(d, 256) for d in SMALL]):
        t = Toon(side, side, index + 1)
        t.n = n
        draw(t)
        n = t.n
        defs += ''.join(t.defs)
        k = index if side == 512 else index - len(BIG)
        x, y = (k % 4 * 512, k // 4 * 512) if side == 512 else (k % 8 * 256, 1536 + k // 8 * 256)
        out.append(f'<svg x="{x}" y="{y}" width="{side}" height="{side}" viewBox="0 0 {side} {side}">' + '\n'.join(t.out) + '</svg>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2048 2304" width="2048" height="2304"><defs>{defs}</defs>' + '\n'.join(out) + '</svg>'


if __name__ == '__main__':
    Path(sys.argv[1]).write_text(sheet())

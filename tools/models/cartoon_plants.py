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
from toon import Toon, mix, soft  # noqa: E402

INK = '#24160d'
LIME, LEAF, DEEP, TEAL, OLIVE = '#93cf2e', '#5fb52e', '#2f9440', '#2a8c5e', '#a8b53a'
BARK, SAND, WOOD, STONE, STRAW = '#c08a45', '#dcae62', '#94603a', '#a9a590', '#dcb94e'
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


# Petites cases, de 256. Le trait des plantes basses est vert : à l'encre noire, vues de loin, elles
# feraient des taches.
RIM = '#1f5220'
# Pied sombre, milieu, pointe claire.
MEADOW, FRESH, COOL = ('#2c7d22', '#55a828', '#bfe04a'), ('#3a8c24', '#76c02c', '#dcf060'), ('#1f7030', '#3f9c3a', '#9cd850')
DRY, BLUEISH = ('#9a6a24', '#d3a53c', '#f6de85'), ('#17684f', '#3a9d7c', '#a5dcb0')


def shades(t, tones, top, bottom):
    """Dégradé vertical, du pied à la pointe."""
    t.n += 1
    stops = ''.join(f'<stop offset="{k}" stop-color="{c}"/>' for k, c in zip((0, .5, 1), tones))
    t.defs.append(f'<linearGradient id="g{t.n}" gradientUnits="userSpaceOnUse" x1="0" y1="{bottom:.0f}" x2="0" y2="{top:.0f}">{stops}</linearGradient>')
    return f'url(#g{t.n})'


def lance(x, y, tip, wide, belly=.35, curl=.3):
    """Feuille effilée du pied (x, y) à `tip`, qui part droit puis s'incline."""
    tx, ty = tip
    # Milieu tiré vers la verticale du pied : la lame retombe.
    cx, cy = x + (tx - x) * curl, y + (ty - y) * .62
    left, right = [], []
    for i in range(9):
        k = i / 8
        px = (1 - k) ** 2 * x + 2 * k * (1 - k) * cx + k * k * tx
        py = (1 - k) ** 2 * y + 2 * k * (1 - k) * cy + k * k * ty
        dx = 2 * (1 - k) * (cx - x) + 2 * k * (tx - cx)
        dy = 2 * (1 - k) * (cy - y) + 2 * k * (ty - cy)
        n = math.hypot(dx, dy) or 1
        w = wide / 2 * (k / belly * .5 + .5 if k < belly else (1 - (k - belly) / (1 - belly)) ** .65)
        left.append((px + dy / n * w, py - dx / n * w))
        right.append((px - dy / n * w, py + dx / n * w))
    spine = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(left, right)]
    return left[:-1] + [(tx, ty, 1)] + right[:-1][::-1], spine


def sheaf(t, leaves, tones, w=4, rib=False, ink=RIM):
    """Gerbe de feuilles `(x, y, pointe, largeur[, ventre])` : une seule silhouette cernée, puis chaque feuille."""
    drawn = [lance(*leaf) for leaf in leaves]
    top = min(leaf[2][1] for leaf in leaves)
    bottom = max(leaf[1] for leaf in leaves)
    fills = [shades(t, [mix(c, tones[0], dim) for c in tones], top, bottom) for dim in (.45, .2, 0)]
    for outline, _ in drawn:
        t.raw(f'<path d="{soft(outline)}" fill="{ink}" stroke="{ink}" stroke-width="{w * 1.9}" stroke-linejoin="round"/>')
    for i, (outline, spine) in enumerate(drawn):
        fill = fills[min(3 * i // len(drawn), 2)]
        t.raw(f'<path d="{soft(outline)}" fill="{fill}" stroke="{ink}" stroke-width="{w * .42}" stroke-linejoin="round"/>')
        if rib:
            t.line(spine[1:8], w * .5, mix(tones[0], RIM, .3))
        t.line([(a - 2.2, b) for a, b in spine[4:7]], w * .55, mix(tones[2], '#ffffff', .35), .75)


def grassy(x, y, wide, high, count, seed, thick=11, spread=1.0):
    """Lames d'une touffe : les hautes au milieu et derrière, les courtes devant et couchées."""
    r = random.Random(seed)
    leaves = []
    for row, (tall, share) in enumerate(((1.0, .8), (.8, 1.0), (.5, .92))):
        n = count - row
        for i in range(n):
            k = (i + .5 + r.uniform(-.25, .25)) / n * 2 - 1
            h = high * tall * (1 - .42 * abs(k) ** 1.6) * r.uniform(.84, 1.08)
            root = x + k * wide * .42 * share
            leaves.append((root, y + 5 * (1 - abs(k)), (x + k * wide * share * spread * r.uniform(.9, 1.12), y - h), thick * r.uniform(.85, 1.2)))
    return leaves


def bloom(t, x, y, r, color, heart='#f7b71d'):
    for i in range(5):
        a = i / 5 * math.tau - .3
        t.raw(f'<circle cx="{x + math.cos(a) * r}" cy="{y + math.sin(a) * r}" r="{r * .78}" fill="{color}" stroke="{RIM}" stroke-width="2.6"/>')
    for i in range(5):
        a = i / 5 * math.tau - .3
        t.raw(f'<circle cx="{x + math.cos(a) * r}" cy="{y + math.sin(a) * r}" r="{r * .7}" fill="{color}"/>')
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r * .62}" fill="{heart}" stroke="{mix(heart, INK, .45)}" stroke-width="2"/>')


def berry(t, x, y, r=9, color='#e02c18'):
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" stroke="#5d1010" stroke-width="3.4"/><circle cx="{x - r * .3}" cy="{y - r * .35}" r="{r * .3}" fill="#ffd0b0"/>')


def twig(t, x, y, tip, pairs, size, tones, w=4):
    """Tige garnie de petites feuilles par paires."""
    _, spine = lance(x, y, tip, 2)
    t.line(spine, w * 2.4, RIM)
    t.line(spine, w, tones[1])
    leaves = [(*spine[-1], math.atan2(spine[-1][1] - spine[-2][1], spine[-1][0] - spine[-2][0]))]
    for i in range(pairs):
        k = (i + 1.4) / (pairs + 1.2) * 8
        a, b = spine[int(k)], spine[min(int(k) + 1, 8)]
        px, py = (a[c] + (b[c] - a[c]) * (k % 1) for c in (0, 1))
        way = math.atan2(b[1] - a[1], b[0] - a[0])
        leaves += [(px, py, way - .95), (px, py, way + .95)]
    for px, py, a in leaves[::-1]:
        dx, dy = math.cos(a), math.sin(a)
        s = size
        pts = [(px, py, 1), (px + dx * s * .5 - dy * s * .3, py + dy * s * .5 + dx * s * .3), (px + dx * s, py + dy * s, 1), (px + dx * s * .5 + dy * s * .3, py + dy * s * .5 - dx * s * .3)]
        t.raw(f'<path d="{soft(pts)}" fill="{mix(tones[1], tones[2], .5 if dy < 0 else .1)}" stroke="{RIM}" stroke-width="{w * .8}" stroke-linejoin="round"/>')


def hummock(t, x, y, a, b, tones, seed, flowers=None):
    """Buisson bas : un dôme de petites feuilles, plus clair en haut."""
    r = random.Random(seed)
    leaves = []
    for row in range(6):
        k = row / 5
        n = 11 - row
        for i in range(n):
            u = (i + .5 + r.uniform(-.3, .3)) / n * 2 - 1
            px = x + u * a * math.sqrt(max(1 - (k * .92) ** 2, .06))
            leaves.append((px, y - b * k * r.uniform(.9, 1.05), u, k))
    shapes = []
    for px, py, u, k in leaves:
        way = -math.pi / 2 + u * 1.25 + r.uniform(-.3, .3)
        dx, dy, s = math.cos(way), math.sin(way), a * .3 * r.uniform(.85, 1.15)
        qx, qy = px - dx * s * .3, py - dy * s * .3
        shapes.append((soft([(qx, qy, 1), (qx + dx * s * .5 - dy * s * .3, qy + dy * s * .5 + dx * s * .3), (qx + dx * s, qy + dy * s, 1), (qx + dx * s * .5 + dy * s * .3, qy + dy * s * .5 - dx * s * .3)]), k))
    for d, _ in shapes:
        t.raw(f'<path d="{d}" fill="{RIM}" stroke="{RIM}" stroke-width="10" stroke-linejoin="round"/>')
    t.raw(f'<ellipse cx="{x}" cy="{y - b * .42}" rx="{a * .86}" ry="{b * .5}" fill="{tones[0]}"/>')
    for d, k in shapes[::-1]:
        c = mix(tones[0], tones[1], min(k * 2.2 + .15, 1)) if k < .45 else mix(tones[1], tones[2], (k - .45) * 1.5)
        t.raw(f'<path d="{d}" fill="{c}" stroke="{mix(tones[0], RIM, .55)}" stroke-width="2.6" stroke-linejoin="round"/>')
    for u, v in ((-.55, .5), (-.1, .86), (.5, .62), (.12, .4), (-.72, .16), (.76, .22)) if flowers else ():
        bloom(t, x + u * a, y - v * b, 8.5, flowers)


def broad(x, y, spots, wide):
    """Grandes feuilles larges depuis un même pied : `(décalage de la pointe, hauteur)`."""
    return [(x + dx * .1, y, (x + dx, y - h), wide, .5, .22) for dx, h in spots]


def banana(t):
    sheaf(t, broad(128, 238, ((-60, 205), (62, 200), (0, 222), (-104, 150), (106, 146), (-34, 176), (38, 170), (-92, 74), (94, 70)), 46), FRESH, 5, True)


def fern(t):
    sheaf(t, broad(128, 238, ((-52, 150), (54, 146), (0, 168), (-92, 104), (94, 100), (-28, 122), (30, 116), (-84, 48), (86, 46)), 30), COOL, 4.4, True)


def anthurium(t):
    sheaf(t, broad(128, 238, ((-46, 168), (50, 160), (-96, 112), (98, 108), (2, 150), (-60, 72), (64, 68)), 50), MEADOW, 5, True)
    for x, y in ((92, 84), (170, 72), (134, 124)):
        t.line([(128 + (x - 128) * .5, 190), (x, y + 10)], 7, RIM)
        t.form([(x, y + 20, 1), (x - 21, y - 2), (x - 10, y - 24), (x + 4, y - 30, 1), (x + 20, y - 8)], '#e8301f', ink='#6a1212', w=5, cast=(5, 4), rim=0)
        t.line([(x, y + 4), (x + 3, y - 17)], 6, '#ffd84a')


def calathea(t):
    for x, y, high in ((78, 236, 120), (178, 236, 128), (128, 240, 172)):
        twig(t, x, y, (x + (x - 128) * .5, y - high), 4, 38, BLUEISH)
    sheaf(t, grassy(128, 238, 62, 58, 5, 3, 13), COOL)


def pachira(t):
    for x, tip in ((104, (56, 88)), (150, (204, 84)), (126, (128, 34)), (112, (92, 58)), (142, (166, 52))):
        twig(t, x, 238, tip, 6, 25, FRESH)
    sheaf(t, grassy(128, 239, 50, 74, 5, 5, 12), MEADOW)


def bush(t):
    hummock(t, 128, 226, 96, 112, MEADOW, 21)


def flower_bush(t):
    hummock(t, 128, 226, 98, 106, FRESH, 31, '#ffd23c')


def dry_bush(t):
    hummock(t, 128, 228, 92, 92, DRY, 41)


def agave(t):
    sheaf(t, broad(128, 238, ((-40, 148), (42, 146), (0, 176), (-88, 112), (90, 110), (-20, 118), (24, 112), (-98, 54), (100, 52), (-52, 70), (54, 66)), 25), BLUEISH, 4.4)


def grass(t):
    sheaf(t, grassy(128, 238, 104, 152, 8, 51, 17), MEADOW)


def dry_grass(t):
    sheaf(t, grassy(128, 238, 104, 138, 8, 52, 16), DRY, ink='#7a4e18')


def herbs(t):
    sheaf(t, grassy(70, 236, 44, 80, 4, 53, 14), COOL)
    sheaf(t, grassy(186, 234, 46, 88, 4, 54, 14), MEADOW)
    sheaf(t, grassy(128, 241, 60, 112, 5, 55, 16), FRESH)


def wildflowers(t):
    sheaf(t, grassy(128, 239, 100, 116, 7, 56, 16), MEADOW)
    for x, y, c in ((58, 150, '#ffffff'), (104, 112, '#ffd23c'), (156, 128, '#ffffff'), (204, 156, '#ffd23c'), (128, 176, '#ff7fb0')):
        bloom(t, x, y, 10, c, '#f08a1d' if c == '#ffd23c' else '#f7b71d')


def maize(t):
    """Maïs sauvage : de longues feuilles qui retombent, des épis dorés dans leur robe."""
    sheaf(t, broad(128, 240, ((-34, 218), (36, 214), (0, 232), (-84, 176), (86, 170)), 24), MEADOW, 4.6, True)
    for x, y, a in ((98, 122, -16), (160, 114, 15), (128, 74, 2)):
        t.push(x, y, a)
        t.line([(0, 40), (0, 80)], 10, RIM)
        t.form([(-17, 34), (-19, 4), (-12, -28), (0, -42), (12, -28), (19, 4), (17, 34)], '#ffc52a', [[(4, 50, 1), (7, -50, 1), (40, -40, 1), (40, 50, 1)]], ink='#6b3d0c', w=5, cast=(0, 0), rim=0,
               inner=lambda: [t.line([(-20, v), (20, v + 3)], 2.6, '#c9820f') for v in range(-28, 34, 11)] + [t.line([(u, -40), (u, 40)], 2.6, '#c9820f') for u in (-7, 4)])
        for side in (-1, 1):
            t.raw(f'<path d="M0 46C{side * 26} 40 {side * 28} 8 {side * 20} -12C{side * 13} 8 {side * 8} 22 0 30Z" fill="{FRESH[1]}" stroke="{RIM}" stroke-width="4" stroke-linejoin="round"/>')
        t.pop()
    sheaf(t, broad(128, 241, ((-108, 112), (110, 106), (-62, 88), (66, 82), (-96, 46), (98, 44), (-22, 70), (26, 66)), 24), FRESH, 4.6, True)


def spices(t):
    """Buisson à épices : une touffe d'herbes hautes et des grappes de baies rouges."""
    sheaf(t, grassy(128, 238, 92, 150, 7, 61, 15), MEADOW)
    for x, tip in ((92, (44, 104)), (166, (212, 98)), (120, (104, 58)), (138, (160, 52))):
        twig(t, x, 236, tip, 4, 25, FRESH)
        for dx, dy in ((0, -4), (-13, 9), (12, 11), (-1, 21)):
            berry(t, tip[0] + dx, tip[1] + dy, 10)
    sheaf(t, grassy(128, 241, 84, 74, 7, 62, 13), FRESH)
    for x, y in ((74, 176), (184, 170), (128, 156)):
        for dx, dy in ((-9, 0), (9, 2), (0, 13)):
            berry(t, x + dx, y + dy, 9)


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
    banana, fern, anthurium, calathea, pachira, bush, flower_bush, dry_bush, agave, grass, dry_grass, herbs,
    wildflowers, pebbles, twigs, rock, mossy_rock, coast_rock, driftwood, maize, spices,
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

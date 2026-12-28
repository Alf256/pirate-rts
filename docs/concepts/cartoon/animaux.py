"""Planche des animaux du style cartoon : baleines, dauphin, poissons et blaireaux.

Usage, depuis la racine du dépôt : python3 docs/concepts/cartoon/animaux.py docs/concepts/cartoon/animaux.svg
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, 'docs/concepts/indigenes')
from toon import Toon, jag, mix, soft  # noqa: E402

INK = '#1b1a22'
W, H = 1800, 1640
SHORE = 1090


def hide(t, pts, color, belly=None, marks=None, w=9, light=(), dark=()):
    """Peau d'une bête : dos clair en haut, ventre dans l'ombre, marques dessinées dedans."""
    t.form(pts, color, dark, light, ink=INK, w=w, cast=(0, 0), rim=0, inner=lambda: (belly and t.flat(*belly), marks and marks()))


def eye(t, x, y, r=8, brow=-12):
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r + 3}" fill="{INK}"/><circle cx="{x}" cy="{y}" r="{r * .72}" fill="#e9c46a"/><circle cx="{x + r * .15}" cy="{y}" r="{r * .42}" fill="{INK}"/><circle cx="{x + r * .3}" cy="{y - r * .3}" r="{r * .2}" fill="#fff"/>')
    t.line([(x - r * 1.8, y - r * 1.1), (x, y - r * 1.5), (x + r * 1.9, y - r * .6 + brow * .1)], 5, INK)


def scars(t, spots, color):
    for x, y, a, s in spots:
        t.push(x, y, a)
        t.line([(-s, 0), (0, -s * .1), (s, 0)], 4.5, color)
        for k in (-.55, 0, .55):
            t.line([(k * s, -s * .26), (k * s, s * .26)], 3.2, color)
        t.pop()


def harpoon(t, x, y, a, s=1.0):
    """Vieux harpon planté, son bout de corde pend."""
    t.push(x, y, a, s, s)
    t.line([(0, 6), (0, -74)], 15, INK)
    t.line([(0, 4), (0, -72)], 7, '#a8713e')
    t.line([(0, 6), (0, -14)], 8, '#a9b4ba')
    t.line([(0, -58), (18, -44), (10, -20), (26, -2)], 9, INK)
    t.line([(0, -58), (18, -44), (10, -20), (26, -2)], 4.4, '#e3c98d')
    t.pop()


def flukes(t, x, y, a, s, color, tip=None):
    """Queue de baleine, relevée, vue de trois quarts."""
    t.push(x, y, a, s, s)
    far = [(0, 0), (-28, -44), (-22, -92), (12, -128, 1), (30, -96), (34, -52), (26, 4)]
    near = [(6, 6), (-46, -26), (-104, -34), (-148, -14, 1), (-112, 12), (-74, 26, 1), (-40, 34), (10, 28)]
    t.form(far, mix(color, INK, .25), ink=INK, w=9 / s, cast=(0, 0), rim=0)
    t.form(near, color, [[(20, 20), (-60, 14), (-160, -8, 1), (-120, 40, 1), (20, 60, 1)]], ink=INK, w=9 / s, cast=(0, 0), rim=0)
    t.line([(-20, 4), (-70, -8), (-112, -14)], 5, mix(color, '#dff3ff', .4))
    t.pop()


def spout(t, x, y, kind):
    """Souffle : large et touffu, haut et droit, ou court et penché vers l'avant."""
    puffs = {
        'bushy': ((0, -30, 20), (-22, -66, 28), (24, -70, 30), (-48, -108, 32), (0, -114, 38), (50, -110, 32)),
        'tall': ((0, -30, 13), (2, -68, 17), (-3, -110, 21), (3, -156, 27), (-16, -198, 25), (20, -200, 26)),
        'leaning': ((12, -22, 16), (36, -46, 21), (66, -66, 26), (100, -78, 25), (86, -100, 21)),
    }[kind]
    for grow, color in ((6, '#2f7f95'), (0, '#ffffff')):
        for dx, dy, r in puffs:
            t.raw(f'<circle cx="{x + dx}" cy="{y + dy}" r="{r + grow}" fill="{color}"/>')
    for dx, dy, r in puffs:
        t.raw(f'<circle cx="{x + dx + r * .16}" cy="{y + dy + r * .2}" r="{r * .7}" fill="#cdeef2"/><circle cx="{x + dx - r * .1}" cy="{y + dy - r * .12}" r="{r * .66}" fill="#ffffff"/>')


def root(t, x, y, a, wide, color):
    """Efface le trait entre le corps et la queue."""
    t.push(x, y, a)
    t.flat([(-26, -wide * .5), (24, -wide), (62, -wide * 1.1), (62, wide * 1.02), (24, wide * .9), (-26, wide * .5)], color)
    t.pop()


def swell(t, x, y, a, b):
    """Eau plus claire sous la bête, et quelques vaguelettes."""
    t.flat([(p, q) for p, q, _ in jag(x, y, a, b, 9, .07, int(x))], '#5ad0d2')
    for k in (-.8, -.35, .3, .75):
        t.line([(x + a * k, y + b * .62), (x + a * k + 24, y + b * .62 - 7), (x + a * k + 52, y + b * .62)], 6, '#c8f5ee')


def grooves(t, lines, color, w=4):
    for pts in lines:
        t.line(pts, w, color)


def humpback(t):
    skin, pale = '#3d4a63', '#e8ebe2'
    flukes(t, 26, 96, 4, 1.0, skin)
    # Nageoire du fond.
    t.form([(424, 120), (470, 176), (498, 232), (520, 262, 1), (478, 252), (430, 206), (392, 150)], mix(pale, INK, .28), ink=INK, w=8, cast=(0, 0), rim=0)
    body = [(4, 88), (70, 52), (150, 22), (206, 4), (226, -22, 1), (256, -4), (340, -20), (440, -22), (520, -6), (590, 26), (640, 62, 1), (628, 96), (560, 140), (460, 166), (340, 158), (220, 134), (110, 114), (30, 118)]

    def marks():
        t.flat([(250, 200, 1), (300, 128), (420, 128), (520, 108), (640, 66, 1), (660, 200, 1)], pale)
        grooves(t, [[(330 + 16 * k, 122 + 8 * k + (4 - k) * 3), (440 + 10 * k, 130 + 7 * k), (560 + 4 * k, 104 + 8 * k), (640, 74 + 6 * k)] for k in range(6)], mix(pale, INK, .42))
        t.line([(120, 40), (230, 16), (360, 0), (480, 2), (560, 26)], 13, mix(skin, '#9fc4e8', .42))
        for x, y in ((170, 78), (206, 98), (268, 82), (142, 100), (300, 60)):
            t.raw(f'<ellipse cx="{x}" cy="{y}" rx="13" ry="7" fill="{mix(skin, "#9fc4e8", .25)}"/>')
    hide(t, body, skin, None, marks)
    root(t, 18, 98, -6, 13, skin)
    t.line([(642, 64), (580, 78), (520, 80), (476, 98)], 7, INK)
    for x, y in ((530, 14), (556, 26), (582, 40), (606, 54), (566, 48), (540, 36)):
        t.raw(f'<circle cx="{x}" cy="{y}" r="6.5" fill="{INK}"/><circle cx="{x - 1}" cy="{y - 2}" r="4" fill="{mix(skin, "#cfe4f7", .5)}"/>')
    eye(t, 494, 70, 8)
    # Longue nageoire blanche, au bord noueux.
    t.form([(400, 122), (436, 130), (446, 168), (430, 196), (432, 226), (404, 250), (396, 280), (352, 312, 1), (346, 270), (354, 226), (366, 170)], pale, [[(430, 130), (424, 190), (386, 270), (350, 314, 1), (470, 300, 1), (470, 130, 1)]], ink=INK, w=9, cast=(0, 0), rim=0)
    scars(t, ((300, 34, -8, 26), (180, 58, 14, 20)), '#c7d3df')
    harpoon(t, 352, -12, -24)


def blue(t):
    skin, pale = '#5a93b8', '#cfe3ea'
    flukes(t, 24, 74, 8, .86, skin)
    body = [(2, 70), (90, 44), (170, 26), (190, 6, 1), (222, 18), (360, 0), (520, -6), (640, 0), (740, 22), (800, 52, 1), (786, 82), (700, 112), (560, 128), (400, 118), (240, 100), (110, 90), (30, 94)]

    def marks():
        t.flat([(350, 180, 1), (430, 102), (580, 104), (720, 78), (800, 54, 1), (840, 180, 1)], pale)
        grooves(t, [[(450 + 18 * k, 104 + 5 * k), (600 + 10 * k, 104 + 5 * k), (720, 82 + 8 * k), (790, 60 + 6 * k)] for k in range(5)], mix(pale, INK, .4))
        r = random.Random(3)
        for _ in range(74):
            x, y = r.uniform(70, 640), r.uniform(6, 92)
            t.raw(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{r.uniform(5, 13):.0f}" ry="{r.uniform(3, 7):.0f}" fill="{mix(skin, r.choice(("#dff2fa", "#dff2fa", "#1c3d5c")), .42)}"/>')
        t.line([(230, 30), (380, 12), (540, 6), (680, 18), (750, 34)], 11, mix(skin, '#eafaff', .55))
    hide(t, body, skin, None, marks)
    root(t, 14, 79, -6, 10, skin)
    t.line([(802, 54), (720, 62), (640, 60), (604, 78)], 7, INK)
    eye(t, 626, 48, 7)
    t.form([(520, 100), (556, 108), (548, 150), (512, 192, 1), (500, 150)], mix(skin, INK, .12), [[(540, 100), (534, 150), (508, 196, 1), (580, 190, 1), (580, 100, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)
    scars(t, ((330, 50, 10, 22),), '#eaf6fa')


def sperm(t):
    skin, pale = '#75615b', '#c9b7a8'
    flukes(t, 24, 96, 2, 1.02, skin)
    # Mâchoire étroite, dents.
    t.form([(420, 150), (500, 154), (580, 150), (612, 160), (590, 180), (500, 188), (420, 178)], pale, [[(410, 172), (500, 174), (620, 166), (620, 200, 1), (410, 200, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)
    for x in range(480, 600, 20):
        t.form([(x - 6, 156, 1), (x, 140, 1), (x + 6, 156, 1)], '#fff6dc', ink=INK, w=4, cast=(0, 0), rim=0)
    body = [(2, 88), (70, 62), (130, 42), (150, 18, 1), (182, 28), (204, 10, 1), (240, 14), (330, -18), (440, -36), (560, -38), (622, -24), (640, 20), (640, 90), (622, 136), (560, 146), (470, 144), (420, 160), (330, 170), (220, 150), (110, 118), (30, 114)]

    def marks():
        for k in range(9):
            y = 6 + k * 17
            t.line([(120 + 16 * k, y + 42), (190 + 10 * k, y + 28), (270, y + 34), (350, y + 16), (420 - 4 * k, y + 20)], 4.6, mix(skin, INK, .34))
        t.line([(230, 30), (330, 0), (440, -20), (556, -22), (608, -10)], 14, mix(skin, '#f2dfcc', .4))
        t.flat([(470, 160, 1), (520, 118), (600, 112), (660, 90, 1), (660, 170, 1)], mix(skin, pale, .55))
    hide(t, body, skin, None, marks)
    root(t, 18, 97, -6, 13, skin)
    t.line([(636, 134), (560, 146), (470, 146), (430, 128)], 8, INK)
    eye(t, 430, 100, 8)
    t.form([(330, 140), (376, 142), (384, 178), (350, 214), (318, 216, 1), (314, 176)], mix(skin, INK, .14), [[(360, 140), (360, 186), (316, 218, 1), (410, 210, 1), (400, 140, 1)]], ink=INK, w=9, cast=(0, 0), rim=0)
    scars(t, ((540, 34, -28, 30), (586, 70, 20, 22), (500, 76, 60, 20), (280, 74, -10, 22)), '#e8d8c6')
    t.line([(588, 2), (566, 14), (580, 26), (560, 38)], 4.5, '#e8d8c6')
    harpoon(t, 300, -2, -30)
    harpoon(t, 384, -26, -14, .9)


def dolphin(t):
    skin, pale = '#5e8fae', '#e6eee6'
    t.form([(2, 66), (-34, 40), (-66, 34, 1), (-52, 66), (-62, 104, 1), (-28, 96), (8, 86)], skin, [[(-60, 74), (0, 78), (10, 100, 1), (-70, 120, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)
    t.form([(140, 4), (126, -36), (98, -64, 1), (166, -52), (204, 4)], mix(skin, INK, .14), ink=INK, w=8, cast=(0, 0), rim=0)
    body = [(-6, 68), (60, 24), (150, -4), (232, -4), (292, 18), (322, 42), (366, 52), (384, 62, 1), (366, 76), (316, 84), (240, 102), (140, 98), (50, 86)]

    def marks():
        t.flat([(40, 130, 1), (110, 84), (220, 82), (310, 70), (400, 64, 1), (400, 130, 1)], pale)
        t.line([(70, 34), (150, 10), (230, 8), (284, 26)], 10, mix(skin, '#e6f7ff', .5))
    hide(t, body, skin, None, marks, 8)
    root(t, 6, 73, -10, 8, skin)
    t.line([(384, 62), (330, 66), (300, 60)], 5.5, INK)
    eye(t, 286, 46, 6)
    t.form([(200, 84), (238, 88), (222, 124), (184, 146, 1), (188, 112)], mix(skin, INK, .14), ink=INK, w=8, cast=(0, 0), rim=0)


def fish(t, color, stripe, fin, w=7):
    t.form([(-2, 34), (-40, 4), (-58, -4, 1), (-46, 34), (-58, 74, 1), (-38, 64)], fin, ink=INK, w=w, cast=(0, 0), rim=0)
    t.form([(56, 4), (70, -24), (112, -34, 1), (146, -10), (156, 8)], fin, ink=INK, w=w, cast=(0, 0), rim=0)
    t.form([(80, 62), (74, 92, 1), (116, 78), (122, 60)], fin, ink=INK, w=w, cast=(0, 0), rim=0)
    body = [(-8, 34), (40, 8), (100, -8), (158, 0), (200, 24), (212, 36, 1), (198, 50), (150, 70), (90, 74), (36, 58)]

    def marks():
        t.flat([(0, 110, 1), (30, 50), (110, 54), (212, 40, 1), (230, 110, 1)], mix(color, '#fff6da', .68))
        for x in (44, 78, 112):
            t.flat([(x, -20, 1), (x + 15, -20, 1), (x + 24, 26), (x + 8, 54, 1), (x + 6, 24)], stripe)
        t.line([(40, 18), (96, 4), (150, 10)], 6, mix(color, '#ffffff', .6))
        for x, y in ((62, 46), (90, 42), (118, 46), (76, 58), (104, 58)):
            t.line([(x, y - 6), (x + 7, y), (x, y + 6)], 3, mix(color, INK, .4))
    hide(t, body, color, None, marks, w)
    t.line([(154, 6), (146, 32), (156, 62)], 4.6, INK)
    t.line([(212, 37), (188, 42)], 4.6, INK)
    eye(t, 178, 26, 6, 0)


def paw(t, x, y, s=1.0, color='#2d2a30'):
    t.push(x, y, 0, s, s)
    t.form([(-22, -30), (10, -34), (26, -14), (48, -6), (52, 6), (-20, 8), (-26, -8)], color, ink=INK, w=7, cast=(0, 0), rim=0)
    for k in range(4):
        t.form([(24 + 8 * k, -2 - k, 1), (40 + 9 * k, 2 - k), (46 + 9 * k, 13 - k, 1), (30 + 8 * k, 8 - k, 1)], '#efe3c4', ink=INK, w=3.6, cast=(0, 0), rim=0)
    t.pop()


def shag(points, deep, seed):
    """Bord de fourrure : des mèches vives entre ces points."""
    r, out = random.Random(seed), []
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = max(int(math.dist((ax, ay), (bx, by)) / 24), 1)
        nx, ny = (by - ay), -(bx - ax)
        long = math.hypot(nx, ny) or 1
        for i in range(n):
            k = i / n
            out.append((ax + (bx - ax) * k, ay + (by - ay) * k, 1))
            j = k + .12 / n
            d = deep * r.uniform(.8, 1.5)
            out.append((ax + (bx - ax) * j + nx / long * d, ay + (by - ay) * j + ny / long * d, 1))
    return out


FUR, NIGHT, CREAM = '#8a837d', '#2d2a30', '#f3ecdc'


def badger_head(t, a=0, snarl=False):
    """Tête de profil, longue et basse : bande noire sur l'œil, joue blanche, truffe luisante."""
    t.push(0, 0, a)
    for x, y, s in ((-20, -44, .82), (12, -52, 1)):
        t.push(x, y, -12, s, s)
        t.form([(-20, 18), (-22, -8), (-4, -24), (18, -12), (18, 16)], NIGHT, ink=INK, w=7, cast=(0, 0), rim=0)
        t.flat([(-10, -10), (-2, -20), (12, -10), (4, -8)], CREAM)
        t.pop()
    if snarl:
        t.form([(60, 26), (112, 30), (148, 26), (142, 46), (96, 60), (50, 50)], '#7c2f35', ink=INK, w=7, cast=(0, 0), rim=0)
        for x in (74, 92, 110, 126):
            t.form([(x - 6, 50, 1), (x, 34, 1), (x + 6, 49, 1)], '#fff6dc', ink=INK, w=3.4, cast=(0, 0), rim=0)
    outline = [(-52, -28, 1), (-20, -48), (24, -50), (72, -34), (124, -8), (158, 2), (168, 14), (158, 28), (110, 32), (60, 42), (22, 60, 1), (6, 44, 1), (-16, 66, 1), (-26, 42, 1), (-52, 50, 1), (-46, 8)]

    def marks():
        t.flat([(-80, 6), (-20, -26), (30, -26), (80, -14), (132, 8), (108, 18), (60, 14), (0, 22), (-80, 34)], NIGHT)
        t.flat([(-60, 30), (-10, 34), (60, 24), (150, 22), (150, 44), (40, 70), (-60, 70)], '#d8cdbd', .75)
    hide(t, outline, CREAM, None, marks, 8)
    t.form([(144, 2), (160, -4), (176, 6), (172, 22), (154, 22)], '#1a171c', ink=INK, w=5, cast=(0, 0), rim=0)
    t.line([(156, 4), (164, 3)], 4, '#a9a3ad')
    if snarl:
        for x, long in ((136, 18), (116, 13)):
            t.form([(x - 6, 26, 1), (x + 1, 26 + long, 1), (x + 7, 25, 1)], '#fff6dc', ink=INK, w=3.6, cast=(0, 0), rim=0)
    else:
        t.line([(156, 28), (120, 34), (86, 32), (70, 24)], 5, INK)
    t.raw(f'<circle cx="54" cy="-3" r="8.5" fill="#d99a35"/><circle cx="56" cy="-3" r="4.6" fill="{INK}"/><circle cx="58" cy="-6" r="2" fill="#fff"/>')
    t.line([(36, -13), (56, -14), (72, -5)], 5.5, INK)
    for x, y in ((128, 14), (136, 18), (122, 20)):
        t.raw(f'<circle cx="{x}" cy="{y}" r="2" fill="{INK}"/>')
    t.pop()


def locks(t, spots, color, s=22, w=5):
    """Mèches du pelage."""
    for x, y, a in spots:
        t.push(x, y, a)
        t.line([(-s, -3), (0, 5), (s, 0)], w, color)
        t.pop()


def badger_walk(t):
    """Il trotte, nez au sol."""
    t.raw('<ellipse cx="180" cy="196" rx="260" ry="24" fill="#4c7a16" opacity=".75"/>')
    for x, y in ((66, 186), (300, 186)):
        t.form([(x - 26, y - 66), (x + 26, y - 66), (x + 16, y - 8), (x - 18, y - 8)], mix(NIGHT, INK, .5), ink=INK, w=7, cast=(0, 0), rim=0)
        paw(t, x, y, .82, mix(NIGHT, INK, .5))
    t.form(shag([(-24, 78), (-76, 66), (-104, 92)], 10, 5) + [(-112, 104, 1), (-72, 116), (-20, 122)], CREAM, [[(-120, 100, 1), (-20, 100), (-20, 140, 1), (-120, 140, 1)]], ink=INK, w=8, cast=(0, 0), rim=0)
    back = shag([(-40, 104), (-26, 48), (20, 8), (90, -14), (170, -10), (250, 10), (318, 40), (356, 74)], 11, 8)
    under = [(360, 120), (322, 148, 1), (300, 138, 1), (276, 160, 1), (244, 144, 1), (212, 164, 1), (170, 148, 1), (128, 166, 1), (92, 150, 1), (50, 166, 1), (20, 146), (-30, 140)]

    def marks():
        t.flat([(-60, 200, 1), (-40, 116), (60, 122), (180, 112), (300, 116), (400, 90, 1), (400, 200, 1)], NIGHT)
        t.flat([(-10, 40), (60, 8), (170, 4), (270, 28), (300, 44), (200, 32), (80, 34), (0, 66)], mix(FUR, '#fff4dc', .42))
        locks(t, ((20, 76, -20), (74, 60, -8), (130, 72, 4), (186, 58, 6), (240, 76, 14), (104, 96, 0), (166, 96, 6), (44, 102, -10), (286, 66, 24), (226, 100, 8)), mix(FUR, INK, .45))
        locks(t, ((60, 34, -12), (124, 26, 0), (188, 30, 8), (244, 44, 16)), mix(FUR, '#fff4dc', .75), 16, 4)
    hide(t, back + under, FUR, None, marks)
    for x, y in ((8, 192), (250, 192)):
        t.form([(x - 34, y - 78), (x + 34, y - 74), (x + 22, y - 8), (x - 20, y - 8)], NIGHT, ink=INK, w=8, cast=(0, 0), rim=0)
        t.line([(x - 14, y - 58), (x - 12, y - 30)], 6, mix(NIGHT, '#ffffff', .22))
        paw(t, x, y)
    t.push(368, 104, 0, 1.08, 1.08)
    badger_head(t, 16)
    t.pop()


def badger_guard(t):
    """Dressé sur ses pattes, il montre les dents."""
    t.raw('<ellipse cx="56" cy="292" rx="150" ry="22" fill="#4c7a16" opacity=".75"/>')
    t.form(shag([(-44, 226), (-96, 232), (-118, 262)], 9, 5) + [(-120, 276, 1), (-76, 282), (-30, 270)], CREAM, ink=INK, w=8, cast=(0, 0), rim=0)
    t.form([(96, 92), (134, 96), (168, 126), (186, 156), (160, 172), (124, 150), (90, 130)], mix(NIGHT, INK, .4), ink=INK, w=8, cast=(0, 0), rim=0)
    left = shag([(-66, 262), (-74, 200), (-58, 130), (-26, 70), (16, 34)], 11, 9)
    right = [(80, 40), (112, 88), (122, 150), (118, 210), (108, 262), (60, 284), (-20, 286)]

    def marks():
        t.flat([(40, 60, 1), (96, 70), (140, 160), (120, 300, 1), (10, 300, 1), (24, 200), (20, 110)], NIGHT)
        t.flat([(-70, 230), (-50, 140), (0, 60), (20, 60), (-20, 130), (-44, 210)], mix(FUR, '#fff4dc', .42))
        locks(t, ((-30, 170, -70), (-6, 130, -64), (-34, 216, -80), (-8, 190, -76), (2, 238, -84), (12, 92, -60)), mix(FUR, INK, .45))
        locks(t, ((58, 126, -84), (66, 176, -88), (62, 228, -90), (92, 152, -88), (92, 206, -92)), mix(NIGHT, '#ffffff', .24))
    hide(t, left + right, FUR, None, marks)
    for x in (-12, 92):
        paw(t, x, 290, 1.08)
    # Pattes avant levées, griffes dehors.
    t.form([(20, 108), (60, 96), (104, 122), (142, 160), (120, 186), (76, 166), (26, 150)], NIGHT, ink=INK, w=8, cast=(0, 0), rim=0)
    t.line([(44, 114), (84, 128), (112, 152)], 6, mix(NIGHT, '#ffffff', .22))
    for x, y in ((142, 160), (186, 144)):
        for k in range(4):
            t.push(x - 12 + 4 * k, y + 14 - 9 * k, 34 - 12 * k)
            t.form([(-2, -6, 1), (18, -6), (32, 5, 1), (12, 7), (-2, 6, 1)], '#efe3c4', ink=INK, w=4, cast=(0, 0), rim=0)
            t.pop()
    t.push(46, 24, 0, 1.12, 1.12)
    badger_head(t, -6, True)
    t.pop()


def badger_dig(t):
    """Il gratte : la terre vole, on voit surtout son dos."""
    t.raw('<ellipse cx="150" cy="190" rx="230" ry="24" fill="#4c7a16" opacity=".75"/>')
    t.form([(-40, 62, 1), (-78, 40), (-104, 14, 1), (-66, 14), (-22, 34)], CREAM, ink=INK, w=8, cast=(0, 0), rim=0)
    back = shag([(-44, 142), (-46, 78), (-10, 26), (60, 6), (136, 24), (198, 70), (236, 124)], 11, 12)

    def marks():
        t.flat([(-60, 200, 1), (-40, 132), (60, 136), (160, 130), (250, 120, 1), (250, 200, 1)], NIGHT)
        t.flat([(-30, 70), (10, 30), (80, 22), (150, 50), (180, 78), (100, 52), (20, 60)], mix(FUR, '#fff4dc', .42))
        locks(t, ((0, 92, -30), (50, 80, -6), (104, 84, 12), (152, 104, 30), (30, 116, -6), (86, 114, 8)), mix(FUR, INK, .45))
    hide(t, back + [(216, 164), (150, 172, 1), (120, 160, 1), (84, 176, 1), (40, 160, 1), (0, 176, 1), (-36, 166)], FUR, None, marks)
    for x in (0, 150):
        t.form([(x - 32, 122), (x + 32, 124), (x + 22, 180), (x - 20, 180)], NIGHT, ink=INK, w=8, cast=(0, 0), rim=0)
        paw(t, x, 188)
    t.push(218, 116, 0, .98, .98)
    badger_head(t, 26)
    t.pop()
    t.form([(250, 206), (282, 184), (326, 178), (372, 176), (416, 186), (446, 210), (380, 220), (300, 220)], '#a86f3d', [[(400, 160, 1), (396, 200), (300, 230, 1), (470, 230, 1), (470, 160, 1)]], [[(284, 196), (326, 184), (366, 184), (310, 198)]], ink=INK, w=8, cast=(0, 0), rim=0)
    for x, y, r in ((330, 84, 9), (364, 108, 7), (352, 62, 6), (300, 96, 6), (388, 78, 8), (398, 130, 6)):
        t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#a86f3d" stroke="{INK}" stroke-width="4.5"/>')


def label(t, x, y, text, size=30, color='#0d3f4c'):
    t.raw(f'<text x="{x}" y="{y}" font-family="Noto Sans, DejaVu Sans, sans-serif" font-weight="700" font-size="{size}" fill="{color}" text-anchor="middle">{text}</text>')


def put(t, x, y, draw, s=1.0, a=0):
    t.push(x, y, a, s, s)
    draw(t)
    t.pop()


def main(target):
    t = Toon(W, H, 5)
    t.raw(f'<rect width="{W}" height="{H}" fill="#3fbcc6"/>')
    for i, (x, y, r, c) in enumerate(((300, 260, 300, '#36afbc'), (1300, 200, 340, '#36afbc'), (900, 620, 420, '#4cc7cd'), (1500, 720, 280, '#36afbc'), (200, 820, 240, '#4cc7cd'))):
        t.flat([(a, b) for a, b, _ in jag(x, y, r, r * .4, 9, .1, i)], c)
    r = random.Random(8)
    for _ in range(46):
        x, y = r.uniform(20, W - 80), r.uniform(20, SHORE - 60)
        t.line([(x, y), (x + 24, y - 7), (x + 52, y)], 5, '#7fdcdc')

    # Trois baleines, à leur taille l'une par rapport à l'autre.
    for spot in ((420, 400, 390, 92), (1290, 360, 420, 70), (460, 950, 400, 76), (1130, 800, 200, 36), (1560, 850, 230, 50)):
        swell(t, *spot)
    spout(t, 130 + 478 * 1.02, 226, 'bushy')
    put(t, 130, 250, humpback, 1.02)
    label(t, 420, 610, 'Baleine à bosse')
    spout(t, 960 + 690 * .9, 262, 'tall')
    put(t, 960, 260, blue, .9)
    label(t, 1310, 490, 'Baleine bleue')
    spout(t, 150 + 606 * 1.02, 764, 'leaning')
    put(t, 150, 790, sperm, 1.02)
    label(t, 470, 1048, 'Cachalot')

    put(t, 1000, 690, dolphin, .84, -16)
    t.flat([(a, b, 1) for a, b, _ in jag(960, 782, 92, 26, 9, .3, 4)], '#f4fffb')
    label(t, 1120, 900, 'Dauphin')
    for x, y, a, s, look in ((1420, 660, -14, .82, ('#2aa7a0', '#14706f', '#ffc53a')), (1590, 760, 6, .92, ('#ef7d2d', '#fff1d8', '#d8452b')), (1400, 830, 8, .74, ('#4c7fd0', '#ffd23c', '#ffd23c'))):
        put(t, x, y, lambda q, look=look: fish(q, *look), s, a)
    t.flat([(a, b, 1) for a, b, _ in jag(1404, 742, 60, 18, 8, .3, 6)], '#f4fffb')
    label(t, 1550, 960, 'Poissons')

    # Le rivage et les blaireaux.
    t.flat([(-20, SHORE + 20)] + [(x, SHORE + 12 * math.sin(x / 90)) for x in range(60, W, 120)] + [(W + 20, SHORE + 10), (W + 20, H + 20, 1), (-20, H + 20, 1)], '#f0d189')
    t.flat([(-20, SHORE + 62)] + [(x, SHORE + 54 + 14 * math.sin(x / 70 + 1)) for x in range(60, W, 90)] + [(W + 20, SHORE + 60), (W + 20, H + 20, 1), (-20, H + 20, 1)], '#8dba27')
    for i, (x, y, q) in enumerate(((260, 1500, 200), (900, 1280, 190), (1560, 1460, 210))):
        t.flat(jag(x, y, q, q * .3, 10, .16, i), '#79a51b')
    for _ in range(34):
        t.tuft(r.uniform(20, W - 20), r.uniform(SHORE + 100, H - 16), r.uniform(9, 16), r.choice(['#5f9a12', '#b3d84e']))
    put(t, 190, 1330, badger_walk, .98)
    put(t, 900, 1230, badger_guard, .98)
    put(t, 1330, 1340, badger_dig, .98)
    label(t, 900, 1600, 'Blaireaux : il flaire, il se défend, il creuse', 30, '#2c4a10')
    Path(target).write_text(t.svg())


if __name__ == '__main__':
    main(sys.argv[1])

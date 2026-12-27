"""El pueblo, second style."""
from pathlib import Path

from ink import *

THATCH, WOOD, CANE, JADE = '#b08a4c', '#6b4a30', '#c4a067', '#2f7565'
RED, GOLD, BONE, SEA = '#a83222', '#c98a2c', '#dcc79c', '#3f7f86'
PALM, EARTH, ROCK = '#5f7436', '#b08a58', '#857b6c'


def pole(s, x1, y1, x2, y2, w=16, color=WOOD):
    a = math.atan2(y2 - y1, x2 - x1)
    dx, dy = -math.sin(a) * w / 2, math.cos(a) * w / 2
    ux, uy = math.cos(a) * w * .3, math.sin(a) * w * .3
    s.form([(x1 + dx, y1 + dy), (x2 + dx * .85, y2 + dy * .85), (x2 + ux, y2 + uy), (x2 - dx * .85, y2 - dy * .85), (x1 - dx, y1 - dy)], color,
           [([(x1, y1), (x2, y2), (x2 - dx * 1.4, y2 - dy * 1.4), (x1 - dx * 1.4, y1 - dy * 1.4)] if dx < 0 else [(x1, y1), (x2, y2), (x2 + dx * 1.4, y2 + dy * 1.4), (x1 + dx * 1.4, y1 + dy * 1.4)], -.36)],
           [[(x1 + (x2 - x1) * .3 - dx * .3, y1 + (y2 - y1) * .3 - dy * .3), (x1 + (x2 - x1) * .62 - dx * .3, y1 + (y2 - y1) * .62 - dy * .3)]], ink=5, r=4, brush=3)


def roof(s, cx, top, base, w, rows):
    """Paille usée, en rangs, plus sombre du côté droit."""
    half = lambda t: w * (.07 + .93 * t ** .9)
    h = base - top
    for row in reversed(range(rows)):
        t0, t1 = max(row / rows - .1, 0), (row + 1) / rows
        a, b, y0, y1 = half(t0), half(t1), top + h * t0, top + h * t1
        bow = b * .2
        n = max(int(b / 13), 6)
        fringe = []
        for i in range(n * 2 + 1):
            u = 1 - i / n
            long = rnd.uniform(4, 26) if i % 2 == 0 else rnd.uniform(-8, 6)
            fringe.append((cx + u * b + rnd.uniform(-3, 3), y1 + bow * (1 - u * u) + long))
        pts = [(cx - a, y0), (cx, y0 + a * .2), (cx + a, y0)] + fringe
        dark = [(cx + a * .3, y0), (cx + a * 1.2, y0), (cx + b * 1.2, y1 + 40), (cx + b * .34, y1 + bow + 40)]
        light = [(cx - a * .7, y0), (cx - a * .25, y0), (cx - b * .3, y1 + bow), (cx - b * .72, y1 + bow * .6)]
        shade = [(cx - a * 1.1, y0 - 4), (cx + a * 1.1, y0 - 4), (cx + a * 1.12, y0 + h / rows * .42), (cx, y0 + h / rows * .5 + a * .2), (cx - a * 1.1, y0 + h / rows * .4)]

        def straw():
            for i in range(int(n * 3.4)):
                u = rnd.uniform(-1, 1)
                k0, k1 = rnd.uniform(0, .55), rnd.uniform(.65, 1.1)
                x = lambda k: cx + u * (a + (b - a) * k)
                y = lambda k: y0 + (y1 - y0) * k + (a * .2 + (bow - a * .2) * k) * (1 - u * u)
                s.stroke([(x(k0), y(k0)), (x(k1), y(k1))], rnd.uniform(2.5, 5), INK if rnd.random() < .72 else '#f0d592', rnd.uniform(.35, .75))
        s.form(pts, mix(THATCH, '#8a6538', rnd.uniform(0, .35)), [(light, .16), (dark, -.34), (shade, -.44)], ink=3.6, r=3, inner=straw, brush=14)


def hut(s, cx, base, w, h, rows, band, door=0):
    s.raw(f'<path d="{cut([(cx - w * 1.2, base + 4), (cx, base + w * .4), (cx + w * 1.7, base + w * .22), (cx + w * 1.5, base - 10)], 20)}" fill="#3a2110" opacity=".38"/>')
    bow = w * .17
    arc = lambda y, k=1: [(cx + w * u * k, y + bow * (1 - u * u)) for u in (-1, -.6, -.2, .2, .6, 1)]

    def canes():
        n = int(w / 7.5)
        for i in range(n):
            u = -1 + 2 * (i + .5) / n
            x = cx + u * w
            s.stroke([(x + rnd.uniform(-1, 1), base - h), (x + rnd.uniform(-2, 2), base + bow * (1 - u * u))], rnd.uniform(2.5, 5), INK, .75)
        for k in (.28, .8):
            y = base - h * (1 - k)
            low, high = arc(y), arc(y + 15)
            s.raw(f'<path d="{cut(low + high[::-1], 2)}" fill="{band if k < .5 else WOOD}" stroke="{INK}" stroke-width="4"/>')
            if k < .5:
                for i in range(int(w / 9)):
                    u = -1 + 2 * (i + .5) / int(w / 9)
                    x, yy = cx + u * w, y + bow * (1 - u * u)
                    s.raw(f'<path d="M{x - 6} {yy + 13}L{x} {yy + 3}L{x + 6} {yy + 13}Z" fill="{BONE}"/>')
        s.raw(f'<path d="{cut([(cx - w, base - h), (cx + w, base - h), (cx + w, base - h * .74), (cx, base - h * .62), (cx - w, base - h * .74)])}" fill="#1d0c0a" opacity=".5"/>')
    s.form(arc(base - h) + arc(base)[::-1], CANE, [([(cx + w * .3, base - h), (cx + w * 1.1, base - h), (cx + w * 1.1, base + 60), (cx + w * .4, base + 60)], -.38)], ink=6.5, r=3, inner=canes)
    x, y, dw, dh = cx + door * w, base + bow * (1 - door * door), w * .27, h * .8
    s.form([(x - dw, y), (x - dw * .84, y - dh), (x + dw * .84, y - dh * 1.02), (x + dw, y - 1)], '#24140e', brush=3)
    pole(s, x - dw, y + 3, x - dw * .88, y - dh, 11)
    pole(s, x + dw, y + 2, x + dw * .88, y - dh, 11)
    s.form([(x - dw * .8, y - dh), (x + dw * .8, y - dh), (x + dw * .72, y - dh * .74), (x + dw * .3, y - dh * .5), (x + dw * .36, y - dh * .16), (x - dw * .1, y - dh * .42), (x - dw * .72, y - dh * .66)], '#8d5a38',
           [([(x + dw * .1, y - dh), (x + dw, y - dh), (x + dw, y), (x + dw * .16, y - dh * .3)], -.38)], [[(x - dw * .3, y - dh * .94), (x - dw * .1, y - dh * .6)]], 5, 5)
    roof(s, cx, base - h - w * 1.32, base - h + 6, w * 1.34, rows)
    top = base - h - w * 1.32
    for k in (-1, 0, 1):
        pole(s, cx + k * 5, top + 22, cx + k * 20 + 3, top - 28 + abs(k) * 5, 9)
    s.lash(cx, top + 8, 15, 10, 0, turns=4)


def palm(s, x, y, h, lean, size=1.0):
    n, left, right = 6, [], []
    for i in range(n + 1):
        t = i / n
        c, w = x + lean * t ** 1.7, (19 - 8 * t) * size
        left.append((c - w, y - h * t))
        right.append((c + w, y - h * t))
    s.form(left + right[::-1], '#8a6a45', [([((a + b) / 2, yy) for (a, yy), (b, _) in zip(left, right)] + [(p[0] + 8, p[1]) for p in right[::-1]], -.36)], ink=6, r=4)
    for i in range(1, 14):
        t = i / 14
        c, w = x + lean * t ** 1.7, (19 - 8 * t) * size
        s.stroke([(c - w, y - h * t + 4), (c, y - h * t + 8), (c + w, y - h * t)], 4.5)
    tx, ty = x + lean, y - h
    for angle, long in ((-118, .95), (112, 1), (-92, 1), (84, .98), (-140, .78), (142, .8), (-62, .95), (56, .98), (-28, .8), (22, .84)):
        s.feather(tx, ty, angle, 178 * size * long, 58 * size, mix(PALM, '#3f4d22' if rnd.random() < .5 else '#8c8f42', rnd.uniform(.1, .5)), ink=4.5, bend=.2 if angle < 0 else -.2)
    for dx, dy in ((-12, 8), (10, 12), (0, 20)):
        s.form([(tx + dx - 13, ty + dy), (tx + dx - 4, ty + dy - 13), (tx + dx + 11, ty + dy - 6), (tx + dx + 11, ty + dy + 10), (tx + dx - 4, ty + dy + 14)], '#6b4426', [([(tx + dx + 2, ty + dy - 14), (tx + dx + 20, ty + dy), (tx + dx, ty + dy + 20)], -.4)], ink=4.5, r=5, brush=2)


def rock(s, x, y, w):
    s.form([(x - w, y), (x - w * .8, y - w * .5), (x - w * .2, y - w * .78), (x + w * .5, y - w * .6), (x + w, y - w * .08), (x + w * .8, y + w * .12), (x - w * .6, y + w * .14)], ROCK,
           [([(x + w * .1, y - w), (x + w * 1.2, y - w), (x + w * 1.1, y + w * .3), (x + w * .1, y + w * .3), (x + w * .3, y - w * .3)], -.38), ([(x - w * .7, y - w * .46), (x - w * .2, y - w * .74), (x + w * .06, y - w * .6), (x - w * .5, y - w * .3)], .24)],
           [[(x + w * .06, y - w * .6), (x + w * .24, y - w * .3), (x + w * .1, y)]], 5.5, 5, brush=8)


def pot(s, x, y, r, color='#a0522d'):
    def band():
        s.raw(f'<path d="M{x - r * 1.2} {y - r * 1.05}L{x + r * 1.2} {y - r * 1.05}L{x + r * 1.2} {y - r * .72}L{x - r * 1.2} {y - r * .72}Z" fill="{BONE}"/>')
        s.stroke([(x - r + r * .33 * i, y - r * (.76 if i % 2 else 1.02)) for i in range(7)], 5)
    s.form([(x - r * .5, y - r * 1.8), (x + r * .5, y - r * 1.84), (x + r * .42, y - r * 1.5), (x + r, y - r * .95), (x + r * .86, y - r * .3), (x + r * .4, y), (x - r * .45, y), (x - r * .9, y - r * .35), (x - r, y - r), (x - r * .42, y - r * 1.5)], color,
           [([(x + r * .2, y - r * 2), (x + r * 1.2, y - r * 2), (x + r * 1.2, y + 5), (x, y + 5), (x + r * .5, y - r * .8)], -.4)], ink=5, r=5, inner=band, brush=5)


def canoe(s, x, y, w):
    h = w * .2
    s.form([(x - w * .93, y - h * .72), (x + w * .93, y - h * .78), (x + w * .6, y - h * .1), (x - w * .6, y - h * .05)], '#2c1a10', brush=0)

    def grain():
        for k in (.25, .6, .95):
            s.stroke([(x - w * .8, y - h * .3 + h * k * .6), (x, y + h * k), (x + w * .8, y - h * .35 + h * k * .6)], 4, INK, .7)
        for i in range(15):
            px = x - w * .56 + i * w * .08
            s.raw(f'<path d="M{px} {y + h * .34}L{px + w * .03} {y + h * .08}L{px + w * .06} {y + h * .34}Z" fill="{JADE if i % 2 else RED}"/>')
    s.form([(x - w, y - h * 1.15), (x - w * .84, y - h * .55), (x - w * .5, y - h * .12), (x + w * .5, y - h * .16), (x + w * .84, y - h * .6), (x + w, y - h * 1.25), (x + w * .96, y - h * .3), (x + w * .66, y + h * .62), (x - w * .64, y + h * .66), (x - w * .95, y - h * .2)], '#7a5232',
           [([(x + w * .2, y - h), (x + w * 1.1, y - h * 1.5), (x + w, y + h), (x, y + h), (x + w * .3, y + h * .3)], -.35)], ink=6.5, r=8, inner=grain)
    s.stroke([(x - w * .9, y + h * .74), (x, y + h * .95), (x + w * .9, y + h * .7)], 9, '#e9e2c2', .85)


def pueblo():
    s = Sheet(1640, 1230)
    s.x = -70
    water = [(70, 850), (240, 760), (700, 800), (1180, 790), (1430, 880), (1410, 1020), (1180, 1130), (760, 1185), (330, 1165), (110, 1060)]

    def waves():
        for _ in range(44):
            x, y, w = rnd.uniform(120, 1400), rnd.uniform(860, 1130), rnd.uniform(24, 64)
            s.stroke([(x - w, y), (x - w * .3, y - 7), (x + w * .3, y + 3), (x + w, y - 3)], 6, rnd.choice(['#dfe6cc', '#1d4a52', '#1d4a52']), .6)
    s.form(water, SEA, [([(100, 980), (700, 1060), (1400, 960), (1440, 1230), (60, 1230)], -.24), ([(200, 860), (700, 900), (1300, 850), (1200, 900), (700, 940), (260, 920)], .2)], ink=6, r=40, inner=waves, brush=40)
    land = [(110, 700), (200, 590), (420, 520), (780, 490), (1130, 520), (1330, 600), (1410, 710), (1350, 800), (1150, 870), (900, 890), (640, 912), (380, 890), (190, 820)]
    s.form(land, EARTH, [([(110, 740), (380, 850), (640, 872), (900, 850), (1150, 830), (1420, 740), (1420, 960), (110, 960)], -.33), ([(420, 640), (760, 690), (1080, 640), (1000, 780), (640, 800), (430, 760)], .16),
                         ([(150, 640), (420, 520), (780, 485), (1130, 515), (1340, 620), (1130, 610), (780, 570), (420, 600)], -.18)],
           [[(520, 860), (540, 890)], [(1020, 850), (1010, 880)], [(1240, 800), (1236, 836)]], 7, 30, brush=60)
    palm(s, 205, 690, 400, -40, 1.02)
    palm(s, 1300, 700, 440, 52, 1.1)
    palm(s, 1110, 570, 380, 30, .82)
    hut(s, 370, 650, 124, 100, 5, RED, .16)
    hut(s, 1110, 660, 130, 104, 5, GOLD, -.16)
    hut(s, 735, 700, 208, 146, 7, JADE)
    # Poteau sculpté du village.
    pole(s, 978, 826, 972, 520, 42, '#7a5232')
    for y in (556, 640, 724):
        s.form([(948, y + 30), (976, y), (1006, y + 28), (978, y + 60)], RED if y == 640 else JADE, [([(978, y - 4), (1012, y + 28), (978, y + 66)], -.36)], ink=5, r=3, brush=4)
        s.form([(965, y + 30), (977, y + 18), (990, y + 29), (978, y + 42)], BONE, ink=3.5, r=2, brush=0)
        s.stroke([(950, y + 68), (1004, y + 65)], 6)
        s.stroke([(950, y + 75), (1004, y + 72)], 5)
    for k, c in ((-2, '#2c5872'), (-1, RED), (0, GOLD), (1, RED), (2, '#2c5872')):
        s.feather(972 + k * 7, 520, k * 21, 86, 26, c, ink=4)
    # Foyer et boucan.
    pole(s, 520, 838, 536, 716, 12)
    pole(s, 680, 842, 662, 718, 12)
    pole(s, 512, 730, 692, 726, 12)
    for x in (560, 600, 640):
        s.form([(x - 9, 732), (x + 9, 731), (x + 12, 766), (x + 1, 782), (x - 11, 764)], '#8e3a26', [([(x + 1, 730), (x + 15, 730), (x + 12, 785), (x + 2, 785)], -.4)], ink=4, r=4, brush=2)
    s.form([(566, 848), (560, 812), (580, 822), (588, 786), (606, 808), (620, 794), (626, 822), (642, 814), (636, 850)], '#cf6a1f', [([(584, 850), (582, 828), (600, 812), (612, 830), (622, 850)], .5)], ink=5, r=5, brush=0)
    for x, y in ((545, 852), (568, 862), (600, 866), (632, 862), (656, 850)):
        rock(s, x, y, 16)
    pot(s, 432, 800, 36)
    pot(s, 484, 826, 25, '#7d4a2c')
    for x, y, w in ((1180, 836, 46), (1236, 846, 28), (180, 812, 42), (1370, 760, 34), (862, 868, 24)):
        rock(s, x, y, w)
    for x, y, z in ((260, 742, 62), (1250, 772, 66), (1075, 810, 48), (330, 846, 50)):
        s.grass(x, y, z)
    # Ponton.
    rows = [(392 - i * 10, 858 + i * 22) for i in range(9)]
    for i in (1, 4, 8):
        x, y = rows[i]
        for side in (-1, 1):
            pole(s, x + side * 64, y + 92, x + side * 66, y - 26, 19)
            s.stroke([(x + side * 64 - 24, y + 90), (x + side * 64, y + 97), (x + side * 64 + 26, y + 88)], 8, '#e9e2c2', .9)
    for x, y in rows:
        j, k = rnd.uniform(-8, 8), rnd.uniform(-8, 8)
        s.form([(x - 74 + j, y - 11), (x + 72 + k, y - 13), (x + 76 + k, y + 11), (x - 72 + j, y + 13)], mix('#8a6240', '#6b4a30', rnd.random()), [([(x + 14, y - 16), (x + 90, y - 16), (x + 90, y + 16), (x + 26, y + 16)], -.28)],
               [[(x - 58 + j, y - 1), (x - 6, y + 1)], [(x + 10, y + 3), (x + 56, y)]], 5, 4, brush=5)
    s.lash(rows[4][0] - 66, rows[4][1] - 10, 13, 12)
    s.lash(rows[8][0] + 66, rows[8][1] - 10, 13, 12)
    canoe(s, 690, 1010, 200)
    canoe(s, 1090, 960, 150)
    return s


if __name__ == '__main__':
    (Path(__file__).parent / 'el-pueblo.svg').write_text(pueblo().svg())

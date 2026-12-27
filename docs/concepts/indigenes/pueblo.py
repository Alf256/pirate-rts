"""El pueblo, troisième style : un seul bloc trapu, ponton devant."""
from pathlib import Path

from toon import *

THATCH, WOOD, WALL = '#dba544', '#94603a', '#ecd6a2'
JADE, RED, GOLD, BONE = '#1fa58a', '#d9432b', '#ffc22e', '#f6e8c0'
INK = '#3a2210'


def roof(t, cx, top, base, w, rows, lobes, color=THATCH):
    """Grosses mèches de paille en quelques rangs."""
    h = base - top
    half = lambda k: w * (.13 + .87 * k ** .86)
    for row in reversed(range(rows)):
        k0, k1 = max(row / rows - .1, 0), (row + 1) / rows
        a, b, y0, y1 = half(k0), half(k1), top + h * k0, top + h * k1
        n = lobes + row
        bow = b * .22
        pts = [(cx - a, y0, 1), (cx, y0 - a * .12), (cx + a, y0, 1)]
        cuts = []
        for i in range(n + 1):
            u = 1 - 2 * i / n
            x, y = cx + u * b, y1 + bow * (1 - u * u)
            if 0 < i < n:
                pts.append((x, y - 15 + rnd.uniform(-4, 4), 1))
                cuts.append((u, x, y))
            elif i == 0:
                pts.append((x + 4, y - 20))
            if i < n:
                um = u - 1 / n
                pts.append((cx + um * b + rnd.uniform(-5, 5), y1 + bow * (1 - um * um) + rnd.uniform(16, 32), 1))
            else:
                pts.append((x - 4, y - 20))

        def locks():
            lo = mix(color, '#2a1030', .36)
            t.flat([(cx - a - 30, y0 - 20, 1), (cx + a + 30, y0 - 20, 1), (cx + a + 26, y0 + h / rows * .5), (cx, y0 + h / rows * .5 + a * .24 + 10), (cx - a - 26, y0 + h / rows * .5)], lo)
            t.flat([(cx + a * .35, y0, 1), (cx + b * .42, y1 + bow), (cx + b * .46, y1 + 80, 1), (cx + b * 1.3, y1 + 60, 1), (cx + a * 1.4, y0, 1)], lo)
            for u, x, y in cuts:
                x0 = cx + u * a
                t.line([(x0 + (x - x0) * .45, y0 + (y - y0) * .45), (x, y - 14)], 6, INK, .8)
                if u < .3:
                    t.line([(x0 + (x - x0) * .55 - b / n * .75, y0 + (y - y0) * .6), (x - b / n * .75, y - 4)], 9, mix(color, '#fff3c0', .5))
        t.form(pts, color, ink=INK, w=9, cast=(0, 0), rim=0, inner=locks)


def sun(t, x, y, r, back=JADE):
    for i in range(8):
        a = math.tau * i / 8
        t.flat([(x + math.cos(a - .24) * r * 1.2, y + math.sin(a - .24) * r * 1.2, 1), (x + math.cos(a) * r * 1.95, y + math.sin(a) * r * 1.95, 1), (x + math.cos(a + .24) * r * 1.2, y + math.sin(a + .24) * r * 1.2, 1)], GOLD)
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{GOLD}"/><circle cx="{x - r * .15}" cy="{y - r * .18}" r="{r * .55}" fill="#fff0a0"/>')


def hut(t, cx, base, w, h, rise, rows, lobes, band, door=0, thatch=THATCH, walls=WALL):
    bow = w * .2
    wall = [(cx - w, base - h, 1), (cx + w, base - h, 1), (cx + w * .96, base, 1), (cx, base + bow * 1.5), (cx - w * .96, base, 1)]

    def cane():
        for i in range(1, 9):
            u = -1 + i / 4.5
            t.line([(cx + u * w, base - h), (cx + u * w * .97, base + bow * 1.2 * (1 - u * u) + 4)], 5, mix(walls, INK, .55))
        t.raw(f'<path d="M{cx - w * 1.1} {base - h * .5}Q{cx} {base - h * .5 + bow * 2.2} {cx + w * 1.1} {base - h * .5}" fill="none" stroke="{INK}" stroke-width="40"/><path d="M{cx - w * 1.1} {base - h * .5}Q{cx} {base - h * .5 + bow * 2.2} {cx + w * 1.1} {base - h * .5}" fill="none" stroke="{band}" stroke-width="28"/>')
        for i in range(9):
            u = -.9 + i * .225
            x, y = cx + u * w, base - h * .5 + bow * 1.1 * (1 - u * u)
            t.flat([(x - 10, y + 10, 1), (x, y - 9, 1), (x + 10, y + 10, 1)], BONE)
        t.flat([(cx - w * 1.1, base - h * 1.1, 1), (cx + w * 1.1, base - h * 1.1, 1), (cx + w * 1.1, base - h * .72, 1), (cx, base - h * .6 + bow), (cx - w * 1.1, base - h * .72, 1)], '#2a1030', .42)
        t.flat([(cx + w * .5, base - h, 1), (cx + w * .54, base + bow * 2, 1), (cx + w * 1.2, base + bow * 2, 1), (cx + w * 1.2, base - h, 1)], '#2a1030', .33)
    t.form(wall, walls, ink=INK, w=10, cast=(0, 0), rim=0, inner=cane)
    x, y, a, b = cx + door * w, base + bow * .75 * (1 - door * door) + 3, w * .31, h * .98
    t.form([(x - a, y, 1), (x - a * .9, y - b * .7), (x, y - b), (x + a * .9, y - b * .7), (x + a, y, 1), (x, y + 7)], '#3b1f17', [], ink=INK, w=9, cast=(0, 0), rim=0)
    t.form([(x - a * .85, y - b * .75), (x, y - b * .98), (x + a * .85, y - b * .75), (x + a * .55, y - b * .3, 1), (x + a * .2, y - b * .52, 1), (x - a * .2, y - b * .28, 1), (x - a * .72, y - b * .46, 1)], RED, ink=INK, w=6, cast=(7, 5), rim=4)
    roof(t, cx, base - h - rise, base - h + 14, w * 1.42, rows, lobes, thatch)
    top = base - h - rise
    for k in (-1, 1, 0):
        t.log(cx + k * 6, top + 22, cx + k * 26, top - 40 + abs(k) * 12, 9, w=7)
    t.rope(cx, top + 8, w * .19, 11)


def pueblo():
    t = Toon(1100, 1180)
    t.meadow()
    # Le lagon occupe le bas, avec sa berge en dents.
    shore = [(-20, 935, 1)] + [(x + rnd.uniform(-16, 16), 930 + math.sin(x * .011) * 24 + (rnd.uniform(4, 30) if i % 2 else -rnd.uniform(0, 14)), 1) for i, x in enumerate(range(20, 1110, 40))] + [(1130, 930, 1), (1130, 1220, 1), (-20, 1220, 1)]
    t.flat([(x, y - 22, 1) for x, y, _ in shore], '#4d7d0e')
    t.flat([(x, y - 6, 1) for x, y, _ in shore], '#a9793a')
    t.flat([(x, y + 14, 1) for x, y, _ in shore], '#e6c56b')
    t.flat([(x, y + 42) for x, y, _ in shore], '#9fe6d6')
    t.flat([(x, y + 56) for x, y, _ in shore], '#2bb3bd')
    t.flat([(-20, 1090), (260, 1070), (560, 1110), (840, 1064), (1130, 1096, 1), (1130, 1220, 1), (-20, 1220, 1)], '#1b8fa6')
    for x, y, s in ((90, 1050, 34), (980, 1040, 40), (820, 1140, 46), (150, 1140, 40), (560, 1150, 34)):
        t.line([(x - s, y), (x - s * .3, y - 8), (x + s * .3, y + 2), (x + s, y - 6)], 8, '#c9f5e6')
    # Terre battue et ombre portée, au bord en dents d'herbe.
    t.flat(jag(575, 770, 462, 208, 22, .07, 2), '#4d7d0e')
    t.flat(jag(552, 760, 440, 190, 24, .06, 5), '#a9793a')
    t.flat(jag(546, 748, 408, 166, 24, .05, 6), '#cf9f55')
    t.flat([(300, 800), (520, 872), (800, 850), (985, 770), (940, 690), (600, 700)], '#8b5d33')
    # Deux petites huttes collées à la grande.
    hut(t, 226, 752, 124, 108, 196, 3, 5, RED, -.12)
    hut(t, 874, 752, 124, 108, 196, 3, 5, GOLD, .12)
    hut(t, 550, 800, 204, 150, 372, 5, 6, JADE)
    # Emblème sur le grand toit.
    t.form([(486, 436), (548, 410), (612, 436), (624, 500), (598, 556), (550, 580), (500, 556), (474, 500)], JADE, ink=INK, w=10, cast=(11, 10), rim=6, inner=lambda: sun(t, 548, 494, 25))
    # Étendards et plumes.
    for X, side in ((392, -1), (708, 1)):
        t.push(X, 884, 0, .7, .7)
        t.push(0, -878)
        x = 0
        t.log(x, 878, x, 566, 12)
        t.form([(x - 44, 596, 1), (x + 44, 596, 1), (x + 41, 730, 1), (x, 768, 1), (x - 41, 730, 1)], JADE, [[(x + 12, 590, 1), (x + 60, 590, 1), (x + 60, 780, 1), (x + 4, 780, 1)]], ink=INK, w=9, cast=(0, 0), rim=5, inner=lambda x=x: sun(t, x, 662, 14))
        t.log(x - 56, 594, x + 56, 594, 9)
        for k, c in ((-1, RED), (1, GOLD), (0, JADE)):
            t.feather(x + k * 8, 566, k * 27, 84, 32, c, ink=INK)
        t.pop()
        t.pop()
    # Foyer, jarres, rochers.
    t.flat([(170, 902), (240, 926), (320, 902), (240, 880)], '#8b5d33')
    t.form([(205, 896), (194, 850), (216, 862), (226, 812, 1), (250, 846), (264, 826, 1), (272, 866), (286, 856, 1), (280, 896)], '#ff8a1e', light=[[(220, 896), (222, 868), (240, 850), (258, 870), (264, 896)]], ink='#8c2a12', w=8, cast=(0, 0), rim=0)
    for x, y, r in ((190, 896, 21), (218, 912, 22), (256, 914, 23), (290, 898, 21)):
        t.rock(x, y, r)
    for x, y, r, c in ((880, 876, 42, '#c8562f'), (946, 890, 31, '#1fa58a')):
        t.form([(x - r * .55, y - r * 1.75, 1), (x + r * .55, y - r * 1.75, 1), (x + r * .42, y - r * 1.4), (x + r, y - r * .7), (x + r * .6, y + r * .1), (x, y + r * .2), (x - r * .6, y + r * .1), (x - r, y - r * .7), (x - r * .42, y - r * 1.4)], c, ink=INK, w=8, cast=(r * .32, 5), rim=6,
               inner=lambda x=x, y=y, r=r: t.line([(x - r + r * .4 * i, y - r * (.55 if i % 2 else .88), 1) for i in range(6)], 7, BONE))
    t.rock(108, 868, 36)
    t.rock(1006, 850, 30)
    t.rock(660, 936, 22)
    t.bush(76, 690, 46)
    t.bush(1026, 684, 50)
    # Ponton court et massif.
    for y in (964, 1080):
        for x in (430, 602):
            t.line([(x - 26, y + 74), (x, y + 80), (x + 26, y + 72)], 9, '#c9f5e6')
            t.log(x, y + 64, x, y - 26, 17)
    for i in range(6):
        y, j = 902 + i * 34, rnd.uniform(-9, 9)
        w = 82 + i * 4
        t.form([(516 - w + j, y - 15, 1), (516 + w + j * .4, y - 17, 1), (516 + w + 4, y + 14, 1), (516 - w - 4 + j, y + 17, 1)], WOOD if i % 2 else '#a56d42', [[(516 - w - 20, y + 5, 1), (516 + w + 20, y + 3, 1), (516 + w + 20, y + 40, 1), (516 - w - 20, y + 40, 1)]], ink=INK, w=8, cast=(0, 0), rim=0,
               inner=lambda y=y, w=w: [t.line([(516 - w * .7, y - 7), (516 - w * .1, y - 8)], 6, '#d9a066'), t.line([(516 + w * .1, y + 1), (516 + w * .6, y)], 5, INK, .7)])
    # Pirogue.
    x, y = 790, 1040
    t.line([(x - 130, y + 52), (x, y + 66), (x + 140, y + 46)], 11, '#c9f5e6')
    t.form([(x - 128, y - 34), (x, y - 14), (x + 130, y - 40), (x + 80, y + 16), (x - 80, y + 16)], '#4a2716', ink=INK, w=8, cast=(0, 0), rim=0)
    t.form([(x - 168, y - 66, 1), (x - 110, y - 14), (x, y + 2), (x + 112, y - 18), (x + 172, y - 74, 1), (x + 146, y + 8), (x + 84, y + 50), (x - 80, y + 52), (x - 146, y + 12)], '#a5683a', ink=INK, w=10, cast=(6, 16), rim=7,
           inner=lambda: t.line([(x - 90 + 20 * i, y + (30 if i % 2 else 16), 1) for i in range(10)], 8, JADE))
    return t


if __name__ == '__main__':
    (Path(__file__).parent / 'el-pueblo.svg').write_text(pueblo().svg())

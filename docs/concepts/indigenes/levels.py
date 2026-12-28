"""Niveaux 1 à 5 du village et de son grenier, et leurs chantiers : une planche."""
from pathlib import Path

from props import *
from pueblo import *

EARTH = '#cf9f55'


def ground(t, cx, cy, rx, ry, seed):
    t.flat(jag(cx, cy + 12, rx * 1.05, ry * 1.1, 24, .06, seed), '#4d7d0e')
    t.flat(jag(cx, cy + 6, rx, ry, 24, .05, seed + 1), '#a9793a')
    t.flat(jag(cx, cy, rx * .94, ry * .88, 24, .05, seed + 2), EARTH)


def crown(t, x, y, s):
    """Plumes au sommet du grand toit."""
    for k, c in ((-2, RED), (2, GOLD), (-1, JADE), (1, RED), (0, GOLD)):
        t.feather(x + k * 9 * s, y, k * 24, 130 * s, 46 * s, c, ink=INK)
    t.rope(x, y, 34 * s, 11)


def tier(t, cx, base, w, rise, rows, lobes, band):
    """Étage posé sur le grand toit : un tambour de cannes, puis un second toit."""
    h = 64
    t.form([(cx - w, base - h, 1), (cx + w, base - h, 1), (cx + w, base, 1), (cx, base + w * .3), (cx - w, base, 1)], WALL, ink=INK, w=9, cast=(0, 0), rim=0,
           inner=lambda: [t.line([(cx - w, base - 24), (cx, base - 24 + w * .3), (cx + w, base - 24)], 26, band),
                          t.flat([(cx + w * .4, base - h, 1), (cx + w * 1.1, base - h, 1), (cx + w * 1.1, base + 40, 1), (cx + w * .4, base + 60, 1)], '#2a1030', .33)])
    roof(t, cx, base - h - rise, base - h + 16, w * 1.5, rows, lobes)
    top = base - h - rise
    for k in (-1, 1, 0):
        t.log(cx + k * 6, top + 22, cx + k * 24, top - 34 + abs(k) * 12, 8, w=7)
    t.rope(cx, top + 8, w * .27, 10)


def stakes(t, xs, y, h):
    for i, x in enumerate(xs):
        k = h * (1 + .1 * math.sin(i * 2.3))
        t.form([(x - 15, y, 1), (x - 15, y - k, 1), (x, y - k - 30, 1), (x + 15, y - k, 1), (x + 15, y, 1)], WOOD if i % 2 else '#a56d42',
               [[(x + 3, y - k - 40, 1), (x + 30, y - k, 1), (x + 30, y + 20, 1), (x + 3, y + 20, 1)]], ink=INK, w=7, cast=(0, 0), rim=0)
    t.line([(xs[0] - 12, y - h * .55), (xs[-1] + 12, y - h * .55)], 13, INK)
    t.line([(xs[0] - 12, y - h * .55), (xs[-1] + 12, y - h * .55)], 7, '#e3c98d')


def lookout(t, x, y, band):
    """Mirador : quatre perches, un plancher, un petit toit."""
    for dx in (-52, 52):
        t.log(x + dx, y, x + dx * .72, y - 330, 12)
    t.line([(x - 48, y - 60), (x + 42, y - 210)], 12, INK)
    t.line([(x + 48, y - 60), (x - 42, y - 210)], 12, INK)
    hut(t, x, y - 250, 64, 62, 118, 2, 4, band, 0)


def banner(t, X, side):
    t.push(X, 884, 0, .7, .7)
    t.push(0, -878)
    t.log(0, 878, 0, 566, 12)
    t.form([(-44, 596, 1), (44, 596, 1), (41, 730, 1), (0, 768, 1), (-41, 730, 1)], JADE, [[(12, 590, 1), (60, 590, 1), (60, 780, 1), (4, 780, 1)]], ink=INK, w=9, cast=(0, 0), rim=5, inner=lambda: sun(t, 0, 662, 14))
    t.log(-56, 594, 56, 594, 9)
    for k, c in ((-1, RED), (1, GOLD), (0, JADE)):
        t.feather(k * 8, 566, k * 27, 84, 32, c, ink=INK)
    t.pop()
    t.pop()


def jetty(t):
    t.flat(jag(516, 1010, 330, 96, 20, .05, 9), '#2bb3bd')
    for y in (964, 1060):
        for x in (430, 602):
            t.log(x, y + 44, x, y - 26, 17)
    for i in range(5):
        y, w = 902 + i * 34, 82 + i * 4
        t.form([(516 - w, y - 15, 1), (516 + w, y - 17, 1), (516 + w + 4, y + 14, 1), (516 - w - 4, y + 17, 1)], WOOD if i % 2 else '#a56d42', ink=INK, w=8, cast=(0, 0), rim=0)


def village(t, level):
    ground(t, 548, 770, 520, 190, 5)
    jetty(t)
    if level >= 3:
        for x, c in ((372, GOLD), (728, RED)):
            hut(t, x, 590, 104, 92, 176, 3, 5, c)
    if level >= 5:
        for x, c in ((120, GOLD), (980, RED)):
            lookout(t, x, 700, c)
    if level >= 2:
        stakes(t, range(28, 130, 32), 800, 92)
        stakes(t, range(972, 1090, 32), 800, 92)
    hut(t, 226, 752, 124, 108, 196, 3, 5, RED, -.12)
    hut(t, 874, 752, 124, 108, 196, 3, 5, GOLD, .12)
    hut(t, 550, 800, 204, 150, 372, 5, 6, JADE)
    if level >= 4:
        tier(t, 550, 392, 96, 178, 3, 5, RED)
    if level >= 5:
        crown(t, 550, 146, 1.15)
    emblem(t, 548, 520, .95)
    banner(t, 392, -1)
    banner(t, 708, 1)
    if level >= 2:
        fire(t, 246, 884, .9)
        for x, y, r, c in ((880, 876, 42, '#c8562f'), (946, 890, 31, JADE)):
            pot(t, x, y, r, c)
    if level >= 4:
        for x in (96, 1004):
            basket(t, x, 912, 46, 52, (GOLD, RED, GOLD))


def granary(t, level):
    ground(t, 548, 850, 420, 130, 11)

    def raised(x, y, s, band, tall=False):
        t.push(x, y, 0, s, s)
        for a in (-150, -50, 50, 150):
            t.log(a, 130, a, -10, 17)
            t.form([(a - 34, 52, 1), (a + 34, 52, 1), (a + 24, 72, 1), (a - 24, 72, 1)], '#a56d42', ink=INK, w=6, cast=(0, 0), rim=0)
        t.form([(-196, -34, 1), (196, -34, 1), (206, 14, 1), (0, 34), (-206, 14, 1)], '#a56d42', ink=INK, w=10, cast=(0, 0), rim=5)
        hut(t, 0, -36, 140, 116, 240, 4, 5, band)
        if tall:
            tier(t, 0, -262, 74, 140, 2, 5, RED)
        t.pop()
    if level >= 2:
        raised(262, 770, .66, RED)
    if level >= 3:
        raised(838, 770, .66, GOLD)
    raised(550, 800, 1.0, JADE, level >= 4)
    if level >= 5:
        crown(t, 550, 330, .95)
        emblem(t, 550, 610, .6)
        for x in (356, 744):
            banner(t, x, 1)
    for i in range(4):
        t.log(516 - i * 3, 920 - i * 30, 584 + i * 3 - 6, 920 - i * 30, 8, '#b9814e')
    basket(t, 330, 940, 50, 58, (GOLD, RED, GOLD))
    if level >= 2:
        pot(t, 768, 936, 40, '#c8562f')
    if level >= 4:
        basket(t, 850, 930, 44, 50, (RED, GOLD, RED))
        pot(t, 250, 920, 34, JADE)


def bundle(t, x, y):
    for dx in (-34, 34, 0):
        t.form([(x + dx - 22, y, 1), (x + dx - 12, y - 74), (x + dx - 26, y - 130, 1), (x + dx, y - 116), (x + dx + 26, y - 132, 1), (x + dx + 12, y - 74), (x + dx + 24, y, 1)], THATCH, ink=INK, w=7, cast=(6, 4), rim=4)
        t.rope(x + dx, y - 70, 17, 8, turns=2)


def site(t, step):
    """Chantier : le cercle de pieux et la paille, puis la charpente, puis le toit à moitié couvert."""
    ground(t, 548, 800, 420, 150, 21)
    w = 210
    if step == 3:
        roof(t, 550, 330, 640, 300, 4, 6)
    for i in range(7):
        a = math.pi * i / 6
        x, y = 550 - math.cos(a) * w, 740 + math.sin(a) * 60
        t.log(x, y, x, y - (170 if step > 1 else 90 + 20 * (i % 3)), 13)
    if step > 1:
        t.log(550 - w - 20, 590, 550 + w + 20, 590, 12)
    if step == 2:
        for k in (-1, -.5, .5, 1, 0):
            t.log(550 + k * (w + 60), 610, 550 + k * 18, 320, 11)
        for y, k in ((520, .72), (430, .43)):
            t.line([(550 - k * (w + 50), y), (550, y + 26), (550 + k * (w + 50), y)], 14, INK)
            t.line([(550 - k * (w + 50), y), (550, y + 26), (550 + k * (w + 50), y)], 7, '#e3c98d')
    if step > 1:
        t.rope(550, 330, 34, 11)
    if step < 3:
        bundle(t, 240, 880)
    for i, y in enumerate((900, 878, 856)):
        t.log(760 + i * 12, y, 960 - i * 12, y, 15)
    monkey(t, 420 if step != 2 else 640, 900, .5)


def label(t, x, y, text, size=64):
    t.raw(f'<text x="{x}" y="{y}" font-family="DejaVu Sans" font-weight="bold" font-size="{size}" fill="{INK}" text-anchor="middle">{text}</text>')


def sheet():
    wide = 1130
    t = Toon(wide * 5 + 60, 3360)
    t.raw(f'<rect width="{t.w}" height="{t.h}" fill="#8fbf3a"/>')
    for row, (draw, count) in enumerate(((village, 5), (granary, 5), (site, 3))):
        for i in range(count):
            shift = 1 if row == 2 else 0
            t.push(30 + (i + shift) * wide, (20, 1250, 2230)[row])
            draw(t, i + 1)
            t.pop()
            title = f'{("Village", "Grenier")[row]} {i + 1}' if row < 2 else f'Chantier, étape {i + 1}'
            label(t, 30 + (i + shift) * wide + 548, (20, 1250, 2230)[row] + (1190 if row == 0 else 1070), title)
    return t


if __name__ == '__main__':
    (Path(__file__).parent / 'planche-niveaux.svg').write_text(sheet().svg())

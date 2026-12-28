"""Voiles, pavillon et flamme des navires pris par les Indigènes."""
from pathlib import Path

from units import *

CLOTH = '#f3e2b4'


def bands(t, path, wide=1.0):
    """Bandes jade puis rouge, et triangles d'os dans la jade."""
    t.line(path, 74 * wide, JADE)
    low = [(p[0], p[1] + 56 * wide, *p[2:]) for p in path]
    t.line(low, 20 * wide, RED)


def square_sail():
    t = Toon(1000, 1000, 81)
    sea(t)
    t.log(500, 960, 500, 60, 26, w=12)

    def cloth():
        bands(t, [(120, 236), (500, 262), (880, 236)])
        for i in range(9):
            t.flat([(170 + i * 78, 262, 1), (203 + i * 78, 216, 1), (236 + i * 78, 262, 1)], BONE)
        bands(t, [(120, 770), (500, 800), (880, 770)], .7)
        for x in (300, 700):
            t.line([(x, 160), (x + (14 if x > 500 else -14), 460), (x, 840)], 6, mix(CLOTH, INK, .3))
        t.flat([(640, 100, 1), (960, 100, 1), (960, 900, 1), (600, 900, 1), (680, 500)], '#2a1030', .2)
    t.form([(170, 150, 1), (830, 150, 1), (852, 480), (880, 830, 1), (500, 790), (120, 830, 1), (148, 480)], CLOTH, ink=DARK, w=13, cast=(0, 0), rim=10, inner=cloth)
    t.log(120, 146, 880, 146, 22, w=12)
    for x in (210, 500, 790):
        t.rope(x, 146, 27, 12, 90, 3)
    emblem(t, 500, 530, 2.0)
    return t


def lateen_sail():
    t = Toon(1000, 1000, 82)
    sea(t)
    t.log(420, 960, 420, 120, 24, w=12)

    def cloth():
        t.push(0, 0)
        bands(t, [(180, 720), (420, 560), (640, 330), (760, 130)])
        t.pop()
        t.line([(300, 860), (560, 700), (800, 560)], 6, mix(CLOTH, INK, .3))
        t.flat([(560, 860, 1), (700, 560), (800, 100, 1), (960, 100, 1), (960, 900, 1)], '#2a1030', .2)
    t.form([(150, 760, 1), (480, 470), (770, 90, 1), (800, 440), (880, 800, 1), (520, 850)], CLOTH, ink=DARK, w=13, cast=(0, 0), rim=10, inner=cloth)
    t.log(110, 796, 800, 50, 20, w=12)
    t.rope(420, 460, 34, 13, 43, 4)
    emblem(t, 650, 640, 1.5)
    return t


def flag():
    t = Toon(1000, 1000, 83)
    sea(t)
    t.log(190, 960, 190, 90, 22, w=12)

    def cloth():
        for y in (268, 612):
            t.line([(150, y), (380, y - 34), (640, y + 30), (920, y - 6)], 52, RED)
            t.line([(150, y + (40 if y < 400 else -40)), (380, y + (6 if y < 400 else -74)), (640, y + (70 if y < 400 else -10)), (920, y + (34 if y < 400 else -46))], 14, BONE)
        t.flat([(560, 200, 1), (700, 260), (700, 640), (560, 700, 1), (640, 460)], '#2a1030', .16)
    t.form([(200, 236, 1), (400, 200), (640, 264), (880, 226, 1), (828, 340, 1), (880, 440, 1), (828, 550, 1), (880, 648, 1), (640, 690), (400, 626), (200, 662, 1)], JADE, ink=DARK, w=13, cast=(0, 0), rim=9, inner=cloth)
    sun(t, 520, 446, 74)
    for k, c in ((-1, RED), (1, GOLD), (0, BLUE)):
        t.feather(190 + k * 12, 106, k * 28, 110, 44, c, w=9)
    t.rope(190, 250, 32, 13)
    t.rope(190, 648, 32, 13)
    return t


if __name__ == '__main__':
    for name, draw in (('voile-carree', square_sail), ('voile-latine', lateen_sail), ('pavillon', flag)):
        (Path(__file__).parent / f'{name}.svg').write_text(draw().svg())

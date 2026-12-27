"""Cadre de la minimap de la faction. Image de `assets/hud/minimap/islander.webp`."""
from pathlib import Path

from happiness import GOLD, INK, RED, ray
from toon import *

JADE, WOOD, SAND = '#1fa58a', '#a8683a', '#e9c98a'
C = 320


def ring(r, n=48):
    return [(C + math.cos(i / n * math.tau) * r, C + math.sin(i / n * math.tau) * r) for i in range(n)]


def at(a, r):
    return C + math.cos(a) * r, C + math.sin(a) * r


def frame():
    t = Toon(640, 640)
    # Plumes d'ara de part et d'autre du soleil.
    for side in (-1, 1):
        for k, c in ((3, '#2f6fd0'), (2, GOLD), (1, RED)):
            a = -math.pi / 2 + side * (.12 + .085 * k)
            tip, foot, turn = at(a, 316 - k * 5), at(a, 236), a + math.pi / 2
            w = 13
            dx, dy = math.cos(turn) * w, math.sin(turn) * w
            mid = at(a, 285)
            t.form([(*foot, 1), (mid[0] - dx, mid[1] - dy), (*tip, 1), (mid[0] + dx, mid[1] + dy)], c, ink=INK, w=5, cast=(4, 4), rim=2)
            t.line([foot, at(a, 300 - k * 5)], 3, INK)
    t.form(ring(290), WOOD, ink=INK, w=7, cast=(10, 12), rim=4)
    t.form(ring(270), JADE, ink=INK, w=5, cast=(-8, -9), rim=0)
    # Une frise en dents, comme sur la coque des pirogues.
    n = 60
    for i in range(n):
        a = math.tau * i / n
        t.flat([(*at(a - .045, 266), 1), (*at(a, 240), 1), (*at(a + .045, 266), 1)], SAND if i % 2 else RED)
    t.form(ring(228), SAND, ink=INK, w=5, cast=(-6, -7), rim=0)
    for i in range(72):
        a = math.tau * i / 72
        t.line([at(a, 202), at(a, 214 if i % 6 else 222)], 2.5, '#8a5a2e')
    # Ligatures de corde.
    for q in range(4):
        for d in (-.05, 0, .05):
            a = math.pi / 4 + q * math.pi / 2 + d
            t.line([at(a, 204), at(a, 291)], 13, INK)
            t.line([at(a, 206), at(a, 289)], 8, '#d8b06a')
    return t


def cardinals(t):
    for a, letter in ((0, 'E'), (math.pi / 2, 'S'), (math.pi, 'O')):
        x, y = at(a, 252)
        t.form([(x + math.cos(i / 16 * math.tau) * 29, y + math.sin(i / 16 * math.tau) * 29) for i in range(16)], GOLD, ink=INK, w=6, cast=(5, 6), rim=3)
    # Le soleil de la faction au nord.
    x, y = at(-math.pi / 2, 252)
    for i in range(12):
        b = math.tau * i / 12
        t.form([((px - 256) * .27 + x, (py - 256) * .27 + y, *rest) for px, py, *rest in ray(b, 120, 232 if i % 2 == 0 else 196, .25)], GOLD if i % 2 == 0 else RED, ink=INK, w=4, cast=(2, 2), rim=1)
    t.form([(x + math.cos(i / 20 * math.tau) * 39, y + math.sin(i / 20 * math.tau) * 39) for i in range(20)], GOLD, ink=INK, w=6, cast=(5, 6), rim=3)
    return t


def svg():
    text = cardinals(frame()).svg()
    letters = ''.join('<text x="%.0f" y="%.0f" font-family="DejaVu Serif" font-weight="bold" font-size="36" text-anchor="middle" fill="%s">%s</text>' % (*[v + d for v, d in zip(at(a, 252), (0, 13))], INK, s) for a, s in ((0, 'E'), (math.pi / 2, 'S'), (math.pi, 'O'), (-math.pi / 2, 'N')))
    return text.replace('</svg>', letters + '</svg>')


if __name__ == '__main__':
    (Path(__file__).parent / 'cadre-minimap.svg').write_text(svg())

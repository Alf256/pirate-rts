"""Montre de la minimap des Indigènes : un anneau de bois et de corde, surmonté de leur soleil.

Usage, depuis la racine du dépôt : python3 -B docs/concepts/indigenes/minimap_frame.py dossier_de_sortie

Écrit les huit pièces de `assets/hud/minimap/islander_*.webp` en `.svg`, aux mesures de
`tools/models/watch.py` : l'unité est le rayon du boîtier.
"""
import sys
from pathlib import Path

from happiness import GOLD, INK, RED, ray
from toon import *

JADE, WOOD, SAND, ROPE = '#1fa58a', '#a8683a', '#e9c98a', '#d8b06a'
# Côté de chaque pièce en unités, puis en pixels.
SPANS = {'case': (2.5, 768), 'ring': (2.0, 768), 'hand': (1.5, 576), 'dial': (.56, 256)} | {k: (.2, 128) for k in 'neso'}


class Piece(Toon):
    def __init__(self, name, up=.5):
        self.span, side = SPANS[name]
        super().__init__(side, side)
        self.k, self.x, self.y = side / self.span, side / 2, side * up

    def at(self, a, r):
        return self.x + math.cos(a) * r * self.k, self.y + math.sin(a) * r * self.k

    def round(self, r, n=60):
        return [self.at(i / n * math.tau, r) for i in range(n)]

    def band(self, out, hole, color, w, light=None):
        """Anneau évidé, cerné d'encre des deux côtés."""
        def path(r):
            return 'M' + 'L'.join('%.1f %.1f' % self.at(i / 120 * math.tau, r) for i in range(120)) + 'Z'
        self.raw(f'<path d="{path(out)}{path(hole)}" fill="{color}" fill-rule="evenodd"/>')
        if light:
            middle = (out + hole) / 2
            self.line([self.at(a / 20 * math.pi + math.pi * .95, middle + (out - hole) * .22) for a in range(1, 22)], (out - hole) * .22 * self.k, light)
        for r in (out, hole):
            self.raw(f'<path d="{path(r)}" fill="none" stroke="{INK}" stroke-width="{w}"/>')


def sun(t, a, r, size, w):
    x, y = t.at(a, r)
    s = size * t.k
    for i in range(12):
        t.form([((px - 256) / 232 * s + x, (py - 256) / 232 * s + y, *rest) for px, py, *rest in ray(math.tau * i / 12, 120, 232 if i % 2 == 0 else 196, .25)], GOLD if i % 2 == 0 else RED, ink=INK, w=w * .7, cast=(2, 2), rim=1)
    t.form([(x + math.cos(i / 20 * math.tau) * s * .6, y + math.sin(i / 20 * math.tau) * s * .6) for i in range(20)], GOLD, ink=INK, w=w, cast=(4, 5), rim=3)


def case():
    t = Piece('case', 1.44 / 2.5)
    # Plumes d'ara de part et d'autre du soleil.
    for side in (-1, 1):
        for k, c in ((3, '#2f6fd0'), (2, GOLD), (1, RED)):
            a = -math.pi / 2 + side * (.1 + .1 * k)
            tip, foot, turn = t.at(a, 1.36 - k * .04), t.at(a, .94), a + math.pi / 2
            dx, dy = math.cos(turn) * 15, math.sin(turn) * 15
            mid = t.at(a, 1.18)
            t.form([(*foot, 1), (mid[0] - dx, mid[1] - dy), (*tip, 1), (mid[0] + dx, mid[1] + dy)], c, ink=INK, w=5, cast=(4, 4), rim=2)
            t.line([foot, t.at(a, 1.27 - k * .04)], 3, INK)
    t.band(1.03, .94, WOOD, 6, mix(WOOD, '#ffe2ae', .4))
    t.band(.94, .815, JADE, 5)
    n = 72
    for i in range(n):
        a = math.tau * i / n
        t.flat([(*t.at(a - .037, .928), 1), (*t.at(a, .845), 1), (*t.at(a + .037, .928), 1)], SAND if i % 2 else RED)
    # Ligatures de corde.
    for q in range(4):
        for d in (-.045, 0, .045):
            a = math.pi / 4 + q * math.pi / 2 + d
            t.line([t.at(a, .825), t.at(a, 1.05)], 15, INK)
            t.line([t.at(a, .833), t.at(a, 1.042)], 9, ROPE)
    sun(t, -math.pi / 2, 1.07, .22, 6)
    return t


def ring():
    """La lunette, qui tourne avec la vue : graduations, et une pointe à chaque point cardinal."""
    t = Piece('ring')
    t.band(.83, .735, SAND, 5)
    for i in range(72):
        a = math.tau * i / 72
        if i % 18:
            t.line([t.at(a, .752), t.at(a, .775 if i % 6 else .8)], 3, '#8a5a2e')
    for i in range(4):
        a = i * math.pi / 2
        t.form([(*t.at(a - .1, .8), 1), (*t.at(a, .945), 1), (*t.at(a + .1, .8), 1), (*t.at(a, .7), 1)], RED if i == 3 else GOLD, ink=INK, w=4, cast=(2, 2), rim=1)
    return t


def hand():
    """L'aiguille du vent : une flèche empennée, qui pointe vers +x."""
    t = Piece('hand')
    x, y, k = t.x, t.y, t.k
    t.line([(x - .66 * k, y), (x + .6 * k, y)], 9, INK)
    t.line([(x - .66 * k, y), (x + .6 * k, y)], 4, RED)
    t.form([(x + .57 * k, y - 15, 1), (x + .72 * k, y, 1), (x + .57 * k, y + 15, 1), (x + .6 * k, y, 1)], RED, ink=INK, w=4, cast=(0, 3), rim=0)
    for side in (-1, 1):
        t.form([(x - .56 * k, y, 1), (x - .62 * k, y + side * 14, 1), (x - .72 * k, y + side * 14, 1), (x - .67 * k, y, 1)], GOLD, ink=INK, w=3.5, cast=(0, 0), rim=0)
    t.raw(f'<circle cx="{x}" cy="{y}" r="8" fill="{GOLD}" stroke="{INK}" stroke-width="4"/>')
    return t


def dial():
    t = Piece('dial')
    t.band(.262, .195, WOOD, 6, mix(WOOD, '#ffe2ae', .4))
    for i in range(16):
        a = math.tau * i / 16
        t.line([t.at(a - .05, .2), t.at(a + .05, .257)], 11, INK)
        t.line([t.at(a - .045, .205), t.at(a + .045, .252)], 6, ROPE)
    return t


def cardinal(letter):
    t = Piece(letter)
    t.form([t.at(i / 24 * math.tau, .082) for i in range(24)], SAND if letter == 'n' else GOLD, ink=INK, w=7, cast=(4, 5), rim=3)
    t.raw(f'<text x="{t.x}" y="{t.y + 21}" font-family="DejaVu Serif" font-weight="bold" font-size="58" text-anchor="middle" fill="{"#b3261c" if letter == "n" else INK}">{letter.upper()}</text>')
    return t


if __name__ == '__main__':
    for name in SPANS:
        piece = cardinal(name) if len(name) == 1 else globals()[name]()
        (Path(sys.argv[1]) / f'islander_{name}.svg').write_text(piece.svg())

"""Toiles des Indigènes : voile à leur écu, voile unie, pavillon et flamme, d'après
`docs/concepts/indigenes/sails.py`. La toile, sa saleté et ses coutures viennent de `cloth.png`.

Usage, depuis la racine du dépôt (Pillow et numpy suffisent) :
    python3 tools/models/islander_cloth.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

FOLDER = Path('assets/models')
CELL, FINE = 512, 4
JADE, RED, GOLD, BONE, INK = '#1fa58a', '#d9432b', '#ffc22e', '#f6e8c0', '#3a2312'


class Sheet:
    """Dessin en grand, réduit à la fin : bords lisses. Mesures en parts de case."""

    def __init__(self, high=CELL):
        self.size = CELL, high
        self.image = Image.new('RGBA', (CELL * FINE, high * FINE))
        self.draw = ImageDraw.Draw(self.image)

    def shape(self, points, color):
        self.draw.polygon([(x * CELL * FINE, y * CELL * FINE) for x, y in points], fill=color)

    def band(self, low, high, color):
        self.shape([(0, low), (1, low), (1, high), (0, high)], color)

    def disc(self, x, y, r, color):
        self.shape([(x + math.cos(a) * r, y + math.sin(a) * r) for a in np.linspace(0, math.tau, 60)], color)

    def sun(self, x, y, r):
        for i in range(8):
            a = i / 8 * math.tau
            self.shape([(x + math.cos(a + t) * r * k, y + math.sin(a + t) * r * k) for t, k in ((-.24, 1.25), (0, 2), (.24, 1.25))], GOLD)
        self.disc(x, y, r, GOLD)
        self.disc(x - r * .12, y - r * .15, r * .52, '#ffeb96')

    def shield(self, x, y, s):
        """L'écu des villages : un œuf jade cerné de brun."""
        edge = [(math.cos(a) * (.9 + .1 * math.sin(-a)), math.sin(a) * 1.08) for a in np.linspace(0, math.tau, 60)]
        for k, color in ((1, INK), (.86, JADE)):
            self.shape([(x + a * s * k, y + b * s * k) for a, b in edge], color)
        self.sun(x, y, s * .32)

    def layer(self):
        return np.asarray(self.image.resize(self.size, Image.LANCZOS), float) / 255


def painted(cloth, sheet, strength):
    """La peinture prend le grain de la toile, sans la cacher tout à fait."""
    paint = sheet.layer()
    grain = cloth[..., :3].mean(2, keepdims=True)
    grain = grain / np.median(grain)
    cover = paint[..., 3:] * strength
    out = cloth.copy()
    out[..., :3] = cloth[..., :3] * (1 - cover) + (paint[..., :3] * grain).clip(0, 1) * cover
    return out


def sail(has_shield):
    sheet = Sheet()
    sheet.band(.03, .135, JADE)
    for i in range(12):
        sheet.shape([((i + a) / 12, b) for a, b in ((.08, .125), (.5, .045), (.92, .125))], BONE)
    sheet.band(.15, .18, RED)
    sheet.band(.88, .905, RED)
    sheet.band(.92, .985, JADE)
    if has_shield:
        sheet.shield(.5, .53, .2)
    return sheet


def flag(high):
    sheet, part = Sheet(high), high / CELL
    sheet.band(0, 1, JADE)
    for low, band, color in ((0, .16, RED), (.16, .2, BONE), (.8, .84, BONE), (.84, 1, RED)):
        sheet.band(low * part, band * part, color)
    sheet.sun(.5, part / 2, .092)
    return sheet


def main():
    source = np.asarray(Image.open(FOLDER / 'cloth.png').convert('RGBA'), float) / 255
    # La colonne anglaise : une toile claire, sans trou.
    out = source[:, :CELL].copy()
    plain = out[CELL:2 * CELL].copy()
    out[:CELL] = painted(plain, sail(True), .9)
    out[CELL:2 * CELL] = painted(plain, sail(False), .9)
    top, end = 2 * CELL, 2 * CELL + 338
    # Le pavillon garde le cordage et l'ourlet usé ; sa croix disparaît sous la peinture.
    rope = 23
    worn = out[top:end].copy()
    fresh = source[top:end, 2 * CELL:3 * CELL]
    grain = np.asarray(Image.fromarray((plain[:338, :, 0] * 255).astype('u1')), float) / 255
    grain = 1 + (grain / np.median(grain) - 1) * .35
    colors = flag(338).layer()[..., :3] * grain[..., None]
    worn[:, rope:, :3] = colors.clip(0, 1)[:, rope:]
    worn[..., 3] = fresh[..., 3]
    out[top:end] = worn
    streamer = out[1372:1466]
    third = len(streamer) // 3
    for i, color in enumerate((JADE, GOLD, RED)):
        streamer[i * third:(i + 1) * third + 2, :, :3] = [int(color[k:k + 2], 16) / 255 for k in (1, 3, 5)]
    Image.fromarray((out * 255).round().astype('u1'), 'RGBA').save(FOLDER / 'cloth_islander.png', optimize=True)


if __name__ == '__main__':
    main()

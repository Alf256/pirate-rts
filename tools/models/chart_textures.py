"""Dessins de la carte au trésor, qui sert de brouillard de guerre.

    python3 tools/models/chart_textures.py

assets/world/chart.webp : motif qui se répète. Rouge : vagues qui s'enroulent. Vert :
vaguelettes. Bleu : grain et taches du papier.
assets/world/chart_marks.webp : quatre dessins à l'encre, de gauche à droite puis de haut
en bas : l'emblème du jeu, « Terre inconnue », un serpent de mer, une rose des vents.
"""

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).parents[2]
FONT = ROOT / "assets/fonts/im_fell_english_sc.woff2"
EMBLEM = ROOT / "assets/icon.png"
SIZE = 2048
MARK = 768
# Tout est dessiné plus grand, puis réduit, pour des traits lisses.
FINE = 2


class Pen:
    """Trace à l'encre. `repeat` : ce qui dépasse d'un bord revient par l'autre."""

    def __init__(self, size, repeat):
        self.size = size
        self.image = Image.new("L", (size * FINE, size * FINE), 0)
        self.draw = ImageDraw.Draw(self.image)
        shifts = (-size, 0, size) if repeat else (0,)
        self.shifts = [(across, down) for across in shifts for down in shifts]

    def line(self, points, width):
        for across, down in self.shifts:
            path = [((x + across) * FINE, (y + down) * FINE) for x, y in points]
            self.draw.line(path, fill=255, width=max(round(width * FINE), 1), joint="curve")
            for x, y in (path[0], path[-1]):
                reach = width * FINE / 2
                self.draw.ellipse([x - reach, y - reach, x + reach, y + reach], fill=255)

    def dot(self, x, y, radius):
        for across, down in self.shifts:
            box = [x + across - radius, y + down - radius, x + across + radius, y + down + radius]
            self.draw.ellipse([side * FINE for side in box], fill=255)

    def pixels(self):
        small = self.image.resize((self.size, self.size), Image.Resampling.LANCZOS)
        return np.asarray(small) / 255.0


def curve(*corners):
    share = np.linspace(0, 1, 18)[:, None]
    a, b, c, d = np.array(corners, float)
    rest = 1 - share
    return rest**3 * a + 3 * rest**2 * share * b + 3 * rest * share**2 * c + share**3 * d


def breaker(pen, x, y, size):
    """Une vague qui s'enroule : dos creux, volute, griffes d'écume, lignes de fond."""
    place = lambda points: [(x + size * u, y + size * v) for u, v in points]
    back = curve((-2.1, 0.62), (-1.0, 0.55), (-0.55, -0.75), (0.25, -0.85))
    top = curve((0.25, -0.85), (0.85, -0.9), (1.25, -0.45), (1.0, -0.05))
    turns = [(0.24 * (1 - a / 9), a) for a in np.linspace(0, -4.6, 22)]
    curl = np.array([(0.8 + r * math.cos(a), -0.1 - r * math.sin(a)) for r, a in turns])
    width = size / 12
    pen.line(place(np.vstack([back, top, curl])), width)
    pen.line(place(curve((0.62, -0.42), (0.3, -0.05), (0.45, 0.45), (1.35, 0.62))), width * 0.8)
    for index in range(1, 5):
        o = index * 0.19
        inner = curve((1.5 * o - 2, 0.62), (1.1 * o - 0.95, 0.55), (0.6 * o - 0.5, 0.55 * o - 0.55),
                      (0.12 * o + 0.35, 0.35 * o - 0.66))
        pen.line(place(inner), width * 0.5)
    for index, share in enumerate(np.linspace(0.12, 1, 7)):
        u, v = top[int(share * 17)]
        reach = 0.16 + 0.05 * math.sin(index * 2.1)
        claw = [(u + reach * t * (1 + 0.4 * share),
                 v - 0.1 * math.sin(t * 2.6) + 0.1 * t * t * (1 + share)) for t in np.linspace(0, 1, 8)]
        pen.line(place(claw), width * 0.75)
    for u, v, radius in ((1.35, -0.75, 0.05), (1.55, -0.45, 0.04), (1.05, -1.08, 0.045),
                         (1.5, -0.1, 0.05), (0.6, -1.12, 0.03), (1.75, -0.7, 0.03)):
        pen.dot(x + size * u, y + size * v, size * radius)


def breakers(rng):
    """Vagues posées par bouquets, jamais en rangs."""
    pen = Pen(SIZE, True)
    hubs = rng.random((9, 2)) * SIZE
    placed = []
    apart = lambda gap: abs((gap + SIZE / 2) % SIZE - SIZE / 2)
    for _ in range(6000):
        x, y = (hubs[rng.integers(9)] + rng.normal(size=2) * SIZE * (0.13, 0.085)) % SIZE
        size = SIZE * rng.uniform(0.022, 0.042)
        if all(apart(x - a) > 1.84 * (size + c) or apart(y - b) > 0.95 * (size + c) for a, b, c in placed):
            placed.append((x, y, size))
            breaker(pen, x, y, size)
        if len(placed) == 46:
            break
    return pen.pixels()


def ripples(rng):
    """Petites vagues de cartographe, par une, deux ou trois."""
    pen = Pen(SIZE, True)
    columns, rows = 36, 64
    for column in range(columns):
        for row in range(rows):
            if rng.random() > 0.72:
                continue
            x = (column + rng.uniform(0, 0.9)) * SIZE / columns
            y = (row + rng.uniform(0.2, 0.8)) * SIZE / rows
            size = SIZE / 4 * rng.uniform(0.016, 0.026)
            for index in range(rng.integers(1, 4)):
                arc = [(x + index * size * 1.9 + size * math.cos(a), y - size * 0.55 * math.sin(a))
                       for a in np.linspace(math.pi, 0, 12)]
                pen.line(arc, 1.6)
    return pen.pixels()


def paper(rng):
    cloud = lambda cell: ndimage.gaussian_filter(rng.standard_normal((SIZE, SIZE)), cell, mode="wrap")
    layers = [(cloud(1.2), 0.05), (cloud((0.8, 5)), 0.05), (cloud(90), 0.06), (cloud(30), 0.03)]
    return 0.5 + sum(layer / layer.std() * share for layer, share in layers)


def emblem():
    """L'emblème du jeu, en gravure."""
    margin = MARK // 32
    drawn = MARK - 2 * margin
    picture = Image.open(EMBLEM).convert("RGBA").resize((drawn, drawn), Image.Resampling.LANCZOS)
    pixels = np.pad(np.asarray(picture) / 255.0, ((margin, margin), (margin, margin), (0, 0)))
    light = pixels[..., :3] @ (0.299, 0.587, 0.114)
    light = np.clip((light - ndimage.gaussian_filter(light, MARK / 18)) * 3.2 + 0.62, 0, 1)
    return (1 - light) * pixels[..., 3]


def words(text, size, tilt=0.0, height=0.5):
    image = Image.new("L", (MARK, MARK), 0)
    font = ImageFont.truetype(str(FONT), size)
    ImageDraw.Draw(image).text((MARK / 2, MARK * height), text, fill=255, font=font, anchor="mm")
    return np.asarray(image.rotate(tilt, resample=Image.Resampling.BICUBIC)) / 255.0


def serpent():
    """Trois bosses, une tête, une queue, et la mention qui va avec."""
    pen = Pen(MARK, False)
    size = MARK * 0.165
    place = lambda points: [(MARK * 0.44 + x * size, MARK * 0.5 + y * size) for x, y in points]
    line = lambda points, width: pen.line(place(points), width * 1.5)
    for left, height in ((-0.1, 0.62), (0.75, 0.5), (1.45, 0.34)):
        for share, width in ((1, 2.4), (0.72, 1.5)):
            line([(left + 0.36 * share * math.cos(a), -height * share * math.sin(a))
                  for a in np.linspace(math.pi, 0, 24)], width)
        for a in np.linspace(0.5, 2.6, 8):
            line([(left + 0.36 * math.cos(a), -height * math.sin(a)),
                  (left + 0.42 * math.cos(a), -(height + 0.09) * math.sin(a))], 1.6)
        line([(left - 0.55 + t * 1.1, 0.05 + 0.03 * math.sin(t * 18)) for t in np.linspace(0, 1, 30)], 1.6)
    neck = [(-1.0 + 0.12 * math.sin(t * 3.1) - 0.05 * t, -1.05 * t) for t in np.linspace(0, 1, 18)]
    line(neck, 2.4)
    line([(x + 0.24 - 0.06 * index / 18, y) for index, (x, y) in enumerate(neck)], 2.4)
    line([(-1.06, -1.05), (-1.35, -1.12), (-1.62, -1.02), (-1.68, -0.93), (-1.4, -0.9),
          (-1.62, -0.8), (-1.3, -0.78), (-1.0, -0.8)], 2.4)
    line([(-1.06, -1.05), (-0.95, -1.2), (-0.86, -1.02), (-0.8, -1.0)], 2.2)
    pen.dot(*place([(-1.23, -1.02)])[0], 3.5)
    for share in (0.2, 0.4, 0.6, 0.8):
        x, y = neck[int(share * 17)]
        line([(x + 0.24, y), (x + 0.34, y - 0.07)], 1.6)
    line([(2.05, 0), (2.15, -0.3), (2.05, -0.5), (2.2, -0.42), (2.38, -0.5), (2.25, -0.28), (2.2, 0)], 2.2)
    line([(-1.45, 0.05), (-0.5, 0.05)], 1.6)
    line([(1.85, 0.05), (2.45, 0.05)], 1.6)
    return np.maximum(pen.pixels(), words("Ici sont les monstres", 66, -4, 0.66))


def compass_rose():
    pen = Pen(MARK, False)
    middle, reach = MARK / 2, MARK * 0.4
    at = lambda angle, share: (middle + reach * share * math.sin(angle), middle - reach * share * math.cos(angle))
    for share, width in ((0.62, 3), (0.58, 1.5), (0.2, 2)):
        pen.line([at(a, share) for a in np.linspace(0, 2 * math.pi, 90)], width)
    for index in range(32):
        pen.line([at(index * math.pi / 16, 0.58), at(index * math.pi / 16, 0.62)], 2)
    for index in (1, 3, 5, 7, 0, 2, 4, 6):
        angle = index * math.pi / 4
        length = 0.95 if index % 2 == 0 else 0.55
        tip, center = at(angle, length), (middle, middle)
        for side in (-1, 1):
            corner = at(angle + side * math.pi / 8, 0.16)
            pen.line([center, corner, tip, center], 2)
            if side > 0:
                pen.draw.polygon([(x * FINE, y * FINE) for x, y in (center, corner, tip)], fill=255)
    return pen.pixels()


def save(name, pixels, quality):
    path = ROOT / "assets/world" / name
    image = Image.fromarray((np.clip(pixels, 0, 1) * 255 + 0.5).astype(np.uint8)).convert("RGB")
    image.save(path, quality=quality, method=6)
    print(path.name, path.stat().st_size // 1024, "Kio")


def main():
    rng = np.random.default_rng(1720)
    save("chart.webp", np.stack([breakers(rng), ripples(rng), paper(rng)], axis=-1), 84)
    top = np.hstack([emblem(), words("Terre inconnue", 100)])
    save("chart_marks.webp", np.vstack([top, np.hstack([serpent(), compass_rose()])]), 84)


if __name__ == "__main__":
    main()

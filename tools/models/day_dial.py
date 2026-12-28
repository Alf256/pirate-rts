"""Images du cadran du jour et de la nuit, peintes à l'huile : soleil, lunes, ciels et mers.
`DayDial` les assemble.

`python tools/models/day_dial.py assets/hud/minimap`, avec `numpy` et `pillow`. Des noms à la
suite ne refont que ces images-là. Chaque image part d'une esquisse floue, couverte de touches
de pinceau de plus en plus fines, dont les poils accrochent la lumière.
"""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

SIZE = 512
OUT = 256
Y, X = np.mgrid[0:SIZE, 0:SIZE] / (SIZE / 2) - 1.0
AWAY = np.hypot(X, Y)


def step(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mix(a, b, share):
    share = np.asarray(share, float)
    if share.ndim == 2:
        share = share[..., None]
    return np.asarray(a, float) * (1 - share) + np.asarray(b, float) * share


def noise(seed, cells, octaves=4):
    dice = np.random.default_rng(seed)
    total = np.zeros((SIZE, SIZE))
    for octave in range(octaves):
        side = cells * 2 ** octave + 3
        grid = Image.fromarray(dice.random((side, side)).astype(np.float32))
        total += np.asarray(grid.resize((SIZE, SIZE), Image.BICUBIC)) * 0.5 ** octave
    return (total - total.min()) / (total.max() - total.min())


def brush(length, width, dice):
    """Une touche : des poils qui se séparent vers la fin. Rend l'opacité et le relief."""
    side = int(math.hypot(length, width)) + 4
    y, x = np.mgrid[0:side, 0:side] - side / 2
    along, across = x / (length / 2), y / (width / 2)
    hairs = np.interp(across, np.linspace(-1, 1, 12), dice.random(12))
    end = 0.72 + 0.28 * hairs
    alpha = step(1.0, 0.82, np.abs(across)) * step(end, end - 0.22, np.abs(along))
    relief = (hairs - 0.5) * 0.9 - across * 0.55
    return alpha * (0.72 + 0.28 * hairs), relief


def paint(sketch, flow, layers, seed, mask=None, jitter=0.035):
    """`flow` : sens des touches, en radians. `mask` : où poser le milieu des touches."""
    dice = np.random.default_rng(seed)
    canvas = np.asarray(sketch, float).copy()
    cover = np.zeros((SIZE, SIZE))
    height = np.zeros((SIZE, SIZE))
    for length, width, count in layers:
        stamps = []
        for turn in range(36):
            alpha, relief = brush(length, width, dice)
            angle = -math.degrees(turn * math.pi / 36)
            stamps.append([
                np.asarray(Image.fromarray(part.astype(np.float32)).rotate(angle, Image.BICUBIC))
                for part in (alpha, relief)
            ])
        for _ in range(count):
            cx, cy = dice.integers(0, SIZE, 2)
            if mask is not None and mask[cy, cx] < 0.5:
                continue
            turn = int(round((flow[cy, cx] + dice.normal(0, 0.12)) / (math.pi / 36))) % 36
            alpha, relief = stamps[turn]
            side = alpha.shape[0]
            left, top = cx - side // 2, cy - side // 2
            x0, y0, x1, y1 = max(left, 0), max(top, 0), min(left + side, SIZE), min(top + side, SIZE)
            a = alpha[y0 - top:y1 - top, x0 - left:x1 - left].clip(0, 1)
            r = relief[y0 - top:y1 - top, x0 - left:x1 - left]
            colour = sketch[cy, cx] + dice.normal(0, jitter) + dice.normal(0, jitter * 0.5, 3)
            area = np.s_[y0:y1, x0:x1]
            canvas[area] = mix(canvas[area], colour, a)
            height[area] = height[area] * (1 - a) + r * a
            cover[area] = np.maximum(cover[area], a)
    # La lumière rase accroche l'épaisseur de la pâte.
    light = np.gradient(height, axis=0) * -0.5 + np.gradient(height, axis=1) * -0.3 + height * 0.06
    return canvas + light.clip(-0.14, 0.2)[..., None], cover


def rgb(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def save(path, colour, alpha=None):
    if alpha is None:
        alpha = np.ones((SIZE, SIZE))
    image = np.dstack([colour, alpha]).clip(0, 1)
    image = Image.fromarray((image * 255).astype(np.uint8), "RGBA").resize((OUT, OUT), Image.LANCZOS)
    image.save(path, quality=93, method=6)


def sky(path, high, low, cloud_low, cloud_high, stars):
    rise = step(-1, 0.6, Y)
    base = mix(rgb(high), rgb(low), rise)
    base = base + (noise(3, 3)[..., None] - 0.5) * 0.16
    puffs = np.zeros((SIZE, SIZE))
    top = np.zeros((SIZE, SIZE))
    for x, y, r in (
        (-0.86, -0.18, 0.2), (-0.66, -0.24, 0.17), (-0.5, -0.13, 0.13), (0.84, 0.02, 0.21), (0.63, 0.05, 0.16),
        (0.47, 0.12, 0.1), (0.42, -0.72, 0.13), (0.6, -0.7, 0.16), (0.78, -0.62, 0.12),
    ):
        far = np.hypot((X - x) * 0.85, (Y - y) * 1.35) + (noise(8, 14) - 0.5) * 0.12
        body = step(r, r * 0.55, far)
        lit = step(0.6, -0.9, (Y - y) / r)
        top = np.where(body > puffs, lit, top)
        puffs = np.maximum(puffs, body)
    strength = 0.45 if stars else 0.92
    base = mix(base, mix(rgb(cloud_low), rgb(cloud_high), top), puffs * strength)
    flow = 0.25 * np.sin(X * 2.4 + 1) + 0.9 * (noise(5, 3) - 0.5)
    if stars:
        flow = flow + 0.5 * np.sin(Y * 4)
    done, _ = paint(base, flow, [(120, 30, 700), (74, 17, 1500), (40, 10, 1800)], 11)
    if stars:
        for x, y, r in ((-0.6, -0.36, 0.085), (0.6, -0.4, 0.1), (-0.26, -0.72, 0.07), (0.3, -0.76, 0.06), (0.72, 0.08, 0.06), (-0.74, 0.12, 0.06)):
            far = np.hypot(X - x, Y - y) + (noise(6, 40, 2) - 0.5) * 0.02
            done = mix(done, rgb("8fb0d8"), step(r * 2.1, 0, far) * 0.55)
            done = mix(done, rgb("ffeeb0"), step(r * 0.8, r * 0.35, far))
    save(path, done)


def sun(path):
    """Un disque d'or en pâte épaisse, et sa lueur en touches qui tournent autour."""
    rays = 0.5 + 0.5 * np.sin(np.arctan2(Y, X) * 14 + noise(2, 6) * 5)
    glow = step(0.98, 0.5, AWAY + 0.16 * rays)
    base = mix(rgb("f2872c"), rgb("ffd45c"), step(0.95, 0.52, AWAY))
    disc = AWAY < 0.5
    face = mix(rgb("fff3b4"), rgb("ffbb2e"), step(0.0, 0.8, np.hypot(X + 0.15, Y + 0.17)))
    face = mix(face, rgb("ee8420"), step(0.36, 0.5, AWAY) * 0.75)
    around = np.arctan2(Y, X)
    halo, _ = paint(base, around, [(80, 17, 1100), (54, 11, 1500)], 21, AWAY < 0.8, 0.05)
    done, cover = paint(face, around + math.pi / 2, [(66, 19, 900), (40, 11, 1500)], 22, AWAY < 0.42, 0.03)
    solid = step(0.2, 0.7, cover)
    save(path, mix(halo, done, solid), np.maximum(glow * 0.92, solid))


def moon(path, phase):
    """`phase` : largeur éclairée, 1 pleine, 0,5 demie, 0,25 croissant."""
    radius = 0.86
    edge = AWAY + (noise(9, 30, 2) - 0.5) * 0.02
    solid = step(radius, radius - 0.03, edge)
    face = mix(rgb("fffbe6"), rgb("d9cda4"), step(0.0, 1.2, np.hypot(X + 0.25, Y + 0.3)))
    seas = np.zeros((SIZE, SIZE))
    for x, y, r in ((-0.3, -0.34, 0.27), (0.12, -0.42, 0.2), (0.36, -0.12, 0.22), (-0.46, 0.06, 0.2), (0.5, 0.26, 0.13), (-0.1, 0.12, 0.13)):
        far = np.hypot(X - x, Y - y) + (noise(14, 9) - 0.5) * 0.18
        seas = np.maximum(seas, step(r, r * 0.45, far))
    face = mix(face, rgb("a3a59b"), seas * 0.72)
    for x, y, r in ((-0.06, 0.6, 0.09), (0.3, 0.5, 0.06), (-0.42, 0.44, 0.06)):
        far = np.hypot(X - x, Y - y)
        face = mix(face, rgb("fffef4"), step(r * 1.6, r, far) * 0.8)
        face = mix(face, rgb("b9b092"), step(r * 0.8, r * 0.5, far) * 0.7)
    face = mix(face, rgb("b99f72"), step(0.62, radius, AWAY) * 0.45)
    if phase < 1:
        limit = (1 - 2 * phase) * np.sqrt(np.clip(radius ** 2 - Y ** 2, 0, None))
        lit = step(-0.045, 0.045, X - limit + (noise(17, 18, 3) - 0.5) * 0.05)
        face = mix(mix(rgb("22345f"), rgb("2f4674"), seas * 0.6), face, lit)
    flow = np.arctan2(Y, X) + math.pi / 2 + (noise(4, 4) - 0.5) * 1.6
    done, _ = paint(face, flow, [(60, 17, 1100), (36, 10, 2400), (22, 7, 2600)], 31, None, 0.022)
    save(path, done, solid)


def sea(path, far, near, foam, crest_light):
    crest = 0.44 + 0.03 * np.sin(X * 7 + 0.6) + 0.016 * np.sin(X * 17)
    down = step(0.44, 1.0, Y)
    base = mix(rgb(far), rgb(near), down) + (noise(23, 5)[..., None] - 0.5) * 0.12
    for k, (y, deep) in enumerate(((0.47, 0.045), (0.63, 0.05), (0.8, 0.06))):
        line = y + 0.03 * np.sin(X * (7 - k) + 0.6 + k * 2.2) + 0.014 * np.sin(X * 17 + k)
        broken = step(0.36, 0.6, noise(40 + k, 7))
        base = mix(base, rgb(crest_light), step(deep * 2.4, 0, np.abs(Y - line - deep)) * 0.5)
        base = mix(base, rgb(foam), step(deep * 0.75, 0, np.abs(Y - line)) * broken * 0.9)
    flow = 0.22 * np.cos(X * 7 + 0.6)
    done, _ = paint(base, flow, [(90, 20, 700), (54, 11, 1800), (32, 7, 2600)], 41, Y > 0.36)
    save(path, done, step(-0.012, 0.012, Y - crest + (noise(29, 26, 2) - 0.5) * 0.03))


PICTURES = {
    "sun": lambda path: sun(path),
    "moon_full": lambda path: moon(path, 1.0),
    "moon_half": lambda path: moon(path, 0.5),
    "moon_crescent": lambda path: moon(path, 0.22),
    "sky_day": lambda path: sky(path, "2f8fc4", "bfe6e2", "a9c3cf", "fffaf0", False),
    "sky_night": lambda path: sky(path, "0c1740", "35589a", "2a3f74", "5674ab", True),
    "sea_day": lambda path: sea(path, "2fb4b4", "0c6f8c", "f6fbef", "6fdccb"),
    "sea_night": lambda path: sea(path, "254f86", "0c1f4c", "c4d8ec", "4a7cb4"),
}

if __name__ == "__main__":
    for name, picture in PICTURES.items():
        if len(sys.argv) == 2 or name in sys.argv[2:]:
            picture(Path(sys.argv[1]) / f"{name}.webp")

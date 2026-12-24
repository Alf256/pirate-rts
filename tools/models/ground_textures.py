"""Fabrique assets/world/ground.webp : six sols qui se répètent sans bord, l'un sous l'autre.

Usage, depuis la racine du dépôt : python3 tools/models/ground_textures.py
"""
import colorsys

import numpy as np
from PIL import Image, ImageDraw

SIZE = 1024
SUPER = 2 * SIZE
rng = np.random.default_rng(12)


def noise(first, octaves, slope=1.6, size=SIZE):
    """Bruit sans raccord, centré sur 0."""
    freq = np.fft.fftfreq(size) * size
    radius = np.hypot(*np.meshgrid(freq, freq))
    radius[0, 0] = 1
    band = np.where((radius >= first) & (radius <= first * 2**octaves), radius**-slope, 0)
    values = np.fft.ifft2(band * np.exp(2j * np.pi * rng.random((size, size)))).real
    return (values - values.mean()) / values.std()


def rgb(hue, saturation, lightness):
    red, green, blue = colorsys.hls_to_rgb(hue / 360, np.clip(lightness, 0, 100) / 100, saturation / 100)
    return int(red * 255), int(green * 255), int(blue * 255)


def shaded(color, light):
    """Couleur unie multipliée par une image de lumière."""
    return np.clip(np.array(color)[None, None] * light[..., None], 0, 255)


def canvas(base):
    return Image.fromarray(base.astype('uint8')).resize((SUPER, SUPER), Image.BICUBIC)


def draw_wrapped(draw, points, fill, reach):
    """Dessine une forme, et ses copies quand elle dépasse un bord."""
    points = np.asarray(points)
    low, high = points.min(0), points.max(0)
    for dx in (0, SUPER, -SUPER):
        for dy in (0, SUPER, -SUPER):
            if (low + (dx, dy) < SUPER).all() and (high + (dx, dy) > 0).all():
                draw.polygon([tuple(p) for p in points + (dx, dy)], fill=fill)


def blades(image, count, length, width, colors, lean=1.2):
    """Brins d'herbe, des plus sombres aux plus clairs."""
    draw = ImageDraw.Draw(image)
    for i in range(count):
        foot = rng.random(2) * SUPER
        angle = -np.pi / 2 + rng.normal(0, lean)
        size = length * rng.uniform(0.6, 1.3)
        tip = foot + size * np.array([np.cos(angle), np.sin(angle)])
        side = width * np.array([-np.sin(angle), np.cos(angle)])
        middle = (foot + tip) / 2 + side * rng.uniform(-1.5, 1.5)
        hue, saturation, light = colors[rng.integers(len(colors))]
        light += -11 + 20 * i / count + rng.normal(0, 3)
        draw_wrapped(draw, [foot - side, middle - side * 0.8, tip, middle + side * 0.8, foot + side],
                     rgb(hue, saturation, light), size)


def leaves(image, count, length, colors, light=0):
    draw = ImageDraw.Draw(image)
    turns = np.linspace(0, 2 * np.pi, 11)[:-1]
    for i in range(count):
        center = rng.random(2) * SUPER
        angle = rng.random() * np.pi * 2
        size = length * rng.uniform(0.5, 1.2)
        shape = np.stack([np.cos(turns) * size, np.sin(turns) * size * 0.34 * (1 - 0.35 * np.cos(turns))], 1)
        turn = np.array([[np.cos(angle), np.sin(angle)], [-np.sin(angle), np.cos(angle)]])
        hue, saturation, tone = colors[rng.integers(len(colors))]
        tone += light - 7 + 12 * i / count + rng.normal(0, 3)
        shape = shape @ turn + center
        draw_wrapped(draw, shape + (3, 5), (24, 18, 11), size)
        draw_wrapped(draw, shape, rgb(hue, saturation, tone), size)
        draw_wrapped(draw, shape[:6], rgb(hue, saturation, tone + 5), size)


def pebbles(image, count, sizes, color, spread=9):
    draw = ImageDraw.Draw(image)
    turns = np.linspace(0, 2 * np.pi, 13)[:-1]
    for _ in range(count):
        center = rng.random(2) * SUPER
        size = rng.uniform(*sizes)
        shape = np.stack([np.cos(turns), np.sin(turns) * 0.75], 1) * size * rng.uniform(0.8, 1.15, (12, 1))
        hue, saturation, light = color
        light += rng.normal(0, spread)
        draw_wrapped(draw, center + shape + size * 0.22, (52, 40, 26), size)
        draw_wrapped(draw, center + shape, rgb(hue, saturation, light - 5), size)
        draw_wrapped(draw, center + shape * 0.72 - size * 0.14, rgb(hue, saturation, light + 6), size)


def sand():
    ripples = np.sin((np.mgrid[0:SIZE, 0:SIZE][0] / SIZE * 2 * np.pi * 14) + noise(2, 2) * 1.6)
    light = 1 + 0.028 * ripples + 0.035 * noise(6, 4) + 0.045 * noise(140, 1, 0.5)
    image = canvas(shaded((226, 199, 146), light))
    pebbles(image, 90, (5, 13), (38, 28, 66))
    pebbles(image, 26, (8, 16), (34, 40, 84), 4)
    return image


def lush_grass():
    image = canvas(shaded((62, 78, 28), 1 + 0.16 * noise(4, 4)))
    blades(image, 30000, 64, 5, [(82, 48, 33), (76, 46, 36), (90, 44, 30), (68, 44, 39)])
    leaves(image, 260, 13, [(94, 42, 38), (100, 40, 34)])
    return image


def jungle_floor():
    image = canvas(shaded((58, 45, 27), 1 + 0.2 * noise(5, 5)))
    leaves(image, 5200, 40, [(30, 42, 25), (38, 44, 29), (24, 40, 22), (88, 40, 23), (96, 42, 20), (54, 38, 26)])
    blades(image, 2600, 58, 5, [(98, 44, 24), (88, 46, 27)])
    return image


def dry_grass():
    image = canvas(shaded((166, 132, 80), 1 + 0.12 * noise(4, 4) + 0.05 * noise(120, 1, 0.5)))
    blades(image, 17000, 58, 4, [(44, 46, 54), (48, 44, 50), (40, 42, 58), (60, 36, 45)])
    pebbles(image, 120, (5, 14), (32, 20, 55))
    return image


def rock():
    """Blocs séparés par des fissures : distance aux deux points les plus proches."""
    points = rng.random((46, 2)) * SIZE
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype('float32')
    x += noise(3, 4) * 13
    y += noise(3, 4) * 13
    nearest = np.full((2, SIZE, SIZE), 1e9, 'float32')
    owner = np.zeros((SIZE, SIZE), int)
    for index, (px, py) in enumerate(points):
        dx = np.abs(x - px)
        dy = np.abs(y - py) * 1.5
        distance = np.hypot(np.minimum(dx, SIZE - dx), np.minimum(dy, 1.5 * SIZE - dy))
        closer = distance < nearest[0]
        nearest[1] = np.where(closer, nearest[0], np.minimum(nearest[1], distance))
        nearest[0] = np.where(closer, distance, nearest[0])
        owner = np.where(closer, index, owner)
    crack = np.clip((nearest[1] - nearest[0]) / 15, 0, 1) ** 0.6
    tone = rng.uniform(0.88, 1.12, len(points))[owner]
    strata = 0.045 * np.sin(y / SIZE * 2 * np.pi * 17 + noise(2, 3) * 2)
    light = tone * (0.45 + 0.55 * crack) * (1 + strata + 0.07 * noise(8, 5) + 0.05 * noise(120, 1, 0.5))
    return canvas(shaded((150, 135, 112), light))


def earth():
    image = canvas(shaded((118, 88, 56), 1 + 0.1 * noise(4, 5) + 0.05 * noise(120, 1, 0.5)))
    pebbles(image, 420, (4, 15), (30, 18, 48))
    leaves(image, 160, 20, [(32, 40, 28), (44, 42, 34)])
    return image


# Dans l'ordre des constantes de island.gdshader.
grounds = [sand(), lush_grass(), jungle_floor(), dry_grass(), rock(), earth()]
sheet = Image.new('RGB', (SIZE, SIZE * len(grounds)))
for index, ground in enumerate(grounds):
    sheet.paste(ground.resize((SIZE, SIZE), Image.LANCZOS), (0, index * SIZE))
sheet.save('assets/world/ground.webp', quality=88, method=4)

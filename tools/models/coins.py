"""Vieilles pièces frappées à la main, posées près du livre de bord.

    python3 tools/models/coins.py

Demande `numpy`, `scipy` et `pillow`, et ne télécharge rien. Chaque pièce est un relief dessiné
ici : flan irrégulier, cercle de perles, légende et blason inventés pour le jeu, puis usure.
Le script écrit `assets/skills/coins.webp`.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, map_coordinates, zoom

ROOT = Path(__file__).resolve().parents[2]
SKILLS = ROOT / 'assets' / 'skills'
FONT = ROOT / 'assets' / 'fonts' / 'im_fell_english_sc.woff2'
SIZE = 1200
CENTER = SIZE / 2
RADIUS = SIZE * 0.45
# Teinte des creux, du métal et des reflets.
GOLD = ((38, 22, 7), (228, 168, 60), (255, 236, 160))
SILVER = ((24, 26, 28), (172, 179, 182), (246, 248, 244))


def smooth(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def noise(rng, cells):
    grid = rng.random((cells + 3, cells + 3))
    return zoom(grid, SIZE / cells, order=3)[:SIZE, :SIZE]


def canvas():
    image = Image.new('L', (SIZE, SIZE), 0)
    return image, ImageDraw.Draw(image)


def scaled(points, x, y, size):
    return [(x + a * size, y + b * size) for a, b in points]


def anchor(draw, x, y, s):
    draw.ellipse((x - 0.13 * s, y - 0.98 * s, x + 0.13 * s, y - 0.72 * s), outline=255, width=int(0.07 * s))
    draw.line((x, y - 0.74 * s, x, y + 0.8 * s), fill=255, width=int(0.13 * s))
    draw.line((x - 0.4 * s, y - 0.48 * s, x + 0.4 * s, y - 0.48 * s), fill=255, width=int(0.11 * s))
    draw.arc((x - 0.62 * s, y - 0.45 * s, x + 0.62 * s, y + 0.85 * s), 15, 165, fill=255, width=int(0.14 * s))
    for side in (-1, 1):
        draw.polygon(scaled([(side * 0.78, 0.18), (side * 0.42, 0.34), (side * 0.7, 0.56)], x, y, s), fill=255)


def ship(draw, x, y, s):
    draw.polygon(scaled([(-0.85, 0.3), (0.95, 0.2), (0.66, 0.68), (-0.62, 0.68)], x, y, s), fill=255)
    for at, top, wide in ((-0.42, -0.6, 0.27), (0.1, -0.9, 0.34), (0.55, -0.5, 0.22)):
        draw.line((x + at * s, y + top * s, x + at * s, y + 0.35 * s), fill=255, width=int(0.06 * s))
        for row in (0, 1):
            low = top + 0.12 + row * 0.44
            draw.chord((x + (at - wide) * s, y + (low - 0.1) * s, x + (at + wide) * s, y + (low + 0.5) * s), 180, 360, fill=255)
    for row in range(2):
        for i in range(4):
            left = x + (-0.95 + i * 0.48) * s
            draw.arc((left, y + (0.68 + row * 0.18) * s, left + 0.5 * s, y + (0.95 + row * 0.18) * s), 180, 360, fill=255, width=int(0.07 * s))


def sabres(draw, x, y, s):
    for side in (-1, 1):
        blade = [(side * (-0.7 + 1.35 * t), 0.68 - 1.4 * t + 0.3 * np.sin(np.pi * t)) for t in np.linspace(0, 1, 12)]
        draw.line(scaled(blade, x, y, s), fill=255, width=int(0.13 * s), joint='curve')
        draw.line(scaled([(side * -0.78, 0.38), (side * -0.4, 0.74)], x, y, s), fill=255, width=int(0.1 * s))
    draw.ellipse((x - 0.16 * s, y - 0.95 * s, x + 0.16 * s, y - 0.63 * s), fill=255)


def star(draw, x, y, s, points=8):
    draw.polygon([
        (x + np.sin(np.pi * i / points) * s * (1 if i % 4 == 0 else 0.72 if i % 2 == 0 else 0.24),
         y - np.cos(np.pi * i / points) * s * (1 if i % 4 == 0 else 0.72 if i % 2 == 0 else 0.24))
        for i in range(points * 2)], fill=255)


def shield(size, middle, grow=0.0):
    """Écu à la française, un peu bombé."""
    half, top, low = 0.66 + grow, -0.72 - grow, 0.86 + grow
    side = [(half, top + (0.95 - top) * 0.62 * t) for t in np.linspace(0, 1, 6)]
    foot = [(half * np.cos(a), side[-1][1] + (low - side[-1][1]) * np.sin(a)) for a in np.linspace(0, np.pi / 2, 14)]
    right = [(-half, top), (half, top)] + side + foot
    left = [(-a, b) for a, b in reversed(side + foot)]
    return scaled(right + left, CENTER, middle, size)


def arms(kind):
    """Blason en trois hauteurs : champ de l'écu, bordure, meubles."""
    field, pen = canvas()
    figure, draw = canvas()
    size = RADIUS * (0.6 if kind == 'crown' else 0.66)
    middle = CENTER + (size * 0.17 if kind == 'crown' else 0)
    if kind == 'rose':
        for reach, width in ((0.98, 0.05), (0.88, 0.02)):
            draw.ellipse((CENTER - reach * size, CENTER - reach * size, CENTER + reach * size, CENTER + reach * size), outline=255, width=int(width * size))
        star(draw, CENTER, CENTER, size * 0.88)
        for i in range(4):
            angle = np.pi / 4 + i * np.pi / 2
            draw.ellipse([v for at in (-1, 1) for v in (CENTER + np.cos(angle) * size * 0.62 + at * size * 0.09, CENTER + np.sin(angle) * size * 0.62 + at * size * 0.09)], fill=255)
        return np.asarray(field, np.float32) / 255, np.asarray(figure, np.float32) / 255
    pen.polygon(shield(size, middle, 0.08), fill=255)
    draw.line(shield(size, middle, 0.08) + shield(size, middle, 0.08)[:1], fill=255, width=int(size * 0.075), joint='curve')
    draw.line((CENTER, middle - size * 0.8, CENTER, middle + size * 0.9), fill=255, width=int(size * 0.05))
    draw.line((CENTER - size * 0.7, middle, CENTER + size * 0.7, middle), fill=255, width=int(size * 0.05))
    quarters = {'crown': (ship, anchor, sabres, ship), 'plain': (anchor, sabres, star, anchor)}[kind]
    for i, charge in enumerate(quarters):
        x, y = CENTER + (-0.35 if i % 2 == 0 else 0.35) * size, middle + (-0.39 if i < 2 else 0.36) * size
        charge(draw, x, y, size * (0.33 if charge is ship else 0.31))
    if kind == 'crown':
        top = middle - size * 0.84
        draw.rectangle((CENTER - size * 0.62, top - size * 0.12, CENTER + size * 0.62, top - size * 0.03), fill=255)
        for i in range(5):
            x = CENTER + (i - 2) * size * 0.27
            draw.polygon([(x - size * 0.11, top - size * 0.12), (x + size * 0.11, top - size * 0.12), (x, top - size * 0.34)], fill=255)
            draw.ellipse((x - size * 0.06, top - size * 0.42, x + size * 0.06, top - size * 0.3), fill=255)
    return np.asarray(field, np.float32) / 255, np.asarray(figure, np.float32) / 255


def rim(legend):
    """Cercle de perles, filet et légende tout autour."""
    image, draw = canvas()
    beads = 72
    for i in range(beads):
        angle = 2 * np.pi * i / beads
        x, y = CENTER + np.cos(angle) * RADIUS * 0.71, CENTER + np.sin(angle) * RADIUS * 0.71
        draw.ellipse((x - 11, y - 11, x + 11, y + 11), fill=255)
    font = ImageFont.truetype(str(FONT), int(RADIUS * 0.17))
    for i, letter in enumerate(legend):
        angle = 2 * np.pi * i / len(legend)
        tile = Image.new('L', (160, 160), 0)
        ImageDraw.Draw(tile).text((80, 80), letter, font=font, fill=255, anchor='mm', stroke_width=3, stroke_fill=255)
        tile = tile.rotate(-np.degrees(angle), Image.Resampling.BICUBIC)
        at = (CENTER + np.sin(angle) * RADIUS * 0.84, CENTER - np.cos(angle) * RADIUS * 0.84)
        image.paste(255, (int(at[0] - 80), int(at[1] - 80)), tile)
    return np.asarray(image, np.float32) / 255


def coin(kind, legend, metal, seed, turn):
    """Pièce vue de dessus, éclairée par la bougie en haut à gauche, sur fond transparent."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[:SIZE, :SIZE].astype(np.float32) - CENTER
    angle, reach = np.arctan2(y, x), np.hypot(x, y) / RADIUS
    # Flan coupé à la cisaille : des bosses, et quelques pans presque droits.
    edge = np.ones_like(angle)
    for wave in range(2, 9):
        edge += rng.normal(0, 0.028 / wave ** 0.6) * np.cos(wave * angle + rng.uniform(0, 6.28))
    for _ in range(3):
        cut = rng.uniform(0, 6.28)
        edge = np.minimum(edge, rng.uniform(0.9, 0.96) / np.maximum(np.cos(angle - cut), 0.2))
    edge += (noise(rng, 60) - 0.5) * 0.016
    inside = (edge - reach) * RADIUS

    field, figure = arms(kind)
    border = rim(legend)
    # Le coin a frappé un peu de travers.
    shift = rng.uniform(-0.035, 0.035, 2) * RADIUS
    struck = [map_coordinates(layer, [y + CENTER + shift[1], x + CENTER + shift[0]], order=1) for layer in (field, figure, border)]
    struck = [gaussian_filter(layer, blur) for layer, blur in zip(struck, (5, 3.2, 3.2))]
    wear = 0.62 + 0.38 * smooth(0.3, 0.62, noise(rng, 5) * 0.65 + noise(rng, 14) * 0.35)
    height = struck[0] * 8 + (struck[1] * 24 + struck[2] * 18) * wear
    height += gaussian_filter(noise(rng, 7), 6) * 26 + noise(rng, 60) * 3 + noise(rng, 240) * 0.5
    height -= 4 * smooth(0.8, 0.95, noise(rng, 60)) * noise(rng, 9)
    height += 26 * (smooth(0, 38, inside) - 1)
    scratches, draw = canvas()
    for _ in range(26):
        a, b = rng.uniform(0, SIZE, 2)
        t, length = rng.uniform(0, 6.28), rng.uniform(40, 260)
        draw.line((a, b, a + np.cos(t) * length, b + np.sin(t) * length), fill=int(rng.uniform(60, 200)), width=2)
    height -= gaussian_filter(np.asarray(scratches, np.float32) / 255, 1) * 3

    slope_y, slope_x = np.gradient(gaussian_filter(height, 1.1))
    normal = np.stack([-slope_x, -slope_y, np.full_like(height, 0.85)], -1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    # La pièce sera tournée : la lumière tourne à l'envers pour rester en haut à gauche.
    spin = np.radians(turn)
    base = np.array([-0.6, -0.62])
    light = np.array([base[0] * np.cos(spin) - base[1] * np.sin(spin), base[0] * np.sin(spin) + base[1] * np.cos(spin), 0.62])
    light /= np.linalg.norm(light)
    facing = np.clip(normal @ light, 0, 1)
    half = light + np.array([0, 0, 1])
    shine = np.clip(normal @ (half / np.linalg.norm(half)), 0, 1) ** 18
    hollow = np.clip((gaussian_filter(height, 14) - height) / 9 + 0.1, 0, 1)
    stain = 0.78 + 0.34 * noise(rng, 6)
    dark, body, bright = (np.array(tone, np.float32) for tone in metal)
    color = body * (0.2 + 1.05 * facing[..., None]) * stain[..., None]
    color += (dark - color) * (hollow[..., None] ** 0.8 * 0.88)
    color += (bright - color) * (shine * (1 - hollow) * 0.95)[..., None]
    alpha = smooth(-1.5, 1.5, inside)
    rgba = np.dstack([np.clip(color, 0, 255), alpha * 255]).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA').rotate(turn, Image.Resampling.BICUBIC)


def coins():
    return {
        'gold_arms': coin('crown', 'FRERES·DE·LA·COTE·1671·', GOLD, 4, 14),
        'silver_arms': coin('plain', 'MARE·NOSTRUM·LIBERUM·', SILVER, 12, -19),
        'gold_rose': coin('rose', 'VENTIS·SECUNDIS·1668·', GOLD, 27, 33),
    }


# Image finale : `game/skills/coins.tscn` la pose à 182 sur 206, en unités d'écran.
SCALE = 3
SHEET = (182, 206)
# Centre et diamètre de chaque pièce, en unités d'écran, de dessous en dessus.
PLACES = (('silver_arms', 51, 47, 88), ('gold_rose', 131, 80, 90), ('gold_arms', 76, 151, 100))


def lay():
    """Pose les pièces les unes contre les autres, chacune avec son ombre, sur fond transparent."""
    struck = coins()
    image = Image.new('RGBA', [int(side * SCALE) for side in SHEET], (10, 5, 2, 0))
    for name, x, y, across in PLACES:
        side = int(across * SCALE)
        corner = (int(x * SCALE) - side // 2, int(y * SCALE) - side // 2)
        small = struck[name].resize((side, side), Image.Resampling.LANCZOS)
        # Reliefs renforcés : la pièce se lit à 130 pixels d'écran.
        small = small.filter(ImageFilter.UnsharpMask(5, 70, 0)).filter(ImageFilter.UnsharpMask(1.5, 40, 0))
        shadow = Image.new('RGBA', image.size, (10, 5, 2, 0))
        shadow.paste((10, 5, 2, 215), (corner[0] + 13, corner[1] + 17), small.getchannel('A'))
        image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(9)))
        image.alpha_composite(small, corner)
    return image


if __name__ == '__main__':
    lay().save(SKILLS / 'coins.webp', quality=94, method=6)

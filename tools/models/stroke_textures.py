"""Coups de pinceau du rendu peint : assets/world/strokes.webp.

    python3 tools/models/stroke_textures.py

Neuf images carrées, l'une sous l'autre, qui se répètent sans raccord. Les huit premières
sont des touches dans huit directions, de 0 à 157,5 degrés. La dernière, pour la mer,
ondule. Rouge : relief de la peinture, éclairé d'en haut à gauche. Vert : teinte de la
touche. Bleu : grandes taches douces, pour varier les couleurs.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 512
DIRECTIONS = 8
# Demi-longueur d'une touche, en pixels.
REACH = 15
OUTPUT = Path(__file__).parents[2] / "assets/world/strokes.webp"


def cloud(rng, cell):
    """Bruit doux qui se répète, d'écart-type 1."""
    blurred = ndimage.gaussian_filter(rng.standard_normal((SIZE, SIZE)), cell, mode="wrap")
    return blurred / blurred.std()


def smear(grain, angle):
    """Étire le grain le long de `angle`, un nombre ou une image d'angles."""
    rows, columns = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    total = np.zeros_like(grain)
    for step in range(-REACH, REACH + 1):
        spot = [rows + step * np.sin(angle), columns + step * np.cos(angle)]
        total += ndimage.map_coordinates(grain, spot, order=1, mode="grid-wrap")
    return ndimage.gaussian_filter(total / total.std(), 0.9, mode="wrap")


def layer(rng, angle):
    # Des touches larges, puis les poils du pinceau.
    paint = smear(cloud(rng, 1.6), angle) * 0.8 + smear(cloud(rng, 0.7), angle) * 0.45
    relief = -ndimage.sobel(paint, 0, mode="wrap") - ndimage.sobel(paint, 1, mode="wrap")
    channels = [relief / relief.std() * 0.2, paint / paint.std() * 0.2, cloud(rng, 26) * 0.2]
    return np.stack([np.clip(channel + 0.5, 0.0, 1.0) for channel in channels], axis=-1)


def main():
    rng = np.random.default_rng(1720)
    rows, columns = np.mgrid[0:SIZE, 0:SIZE] / SIZE * 2.0 * np.pi
    ripple = 0.32 * np.sin(columns * 2.0 + np.sin(rows * 3.0) * 1.3) + 0.2 * np.sin(rows * 5.0)
    layers = [layer(rng, np.pi * index / DIRECTIONS) for index in range(DIRECTIONS)]
    layers.append(layer(rng, ripple))
    image = Image.fromarray((np.concatenate(layers) * 255.0 + 0.5).astype(np.uint8))
    image.save(OUTPUT, quality=88, method=6)
    print(OUTPUT, OUTPUT.stat().st_size // 1024, "Kio")


if __name__ == "__main__":
    main()

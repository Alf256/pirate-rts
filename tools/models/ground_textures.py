"""Sols des îles, d'après des images libres de Poly Haven (CC0).

    python3 tools/models/ground_textures.py dossier_des_images

Le dossier contient, pour chaque nom de SOILS, `<nom>_diff_1k.jpg` et `<nom>_disp_1k.jpg`.
La roche, faite par quarry.py, est gardée telle quelle.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter

SIZE = 1024
SURFACE = 512
LAYERS = 6
OUT = Path(__file__).resolve().parents[2] / 'assets' / 'world'
# Place dans les images, couleur moyenne peinte, contraste et part des couleurs d'origine.
SOILS = {
    'coast_sand_01': (0, (197, 175, 136), 17, 0.6),
    'leafy_grass': (1, (91, 113, 49), 25, 0.8),
    'brown_mud_leaves_01': (2, (73, 88, 39), 24, 0.6),
    'withered_grass': (3, (160, 143, 88), 24, 0.7),
    'dirt_floor': (5, (127, 96, 61), 19, 0.8),
}


def blur(image, sigma):
    axes = (sigma, sigma) + (0,) * (image.ndim - 2)
    return gaussian_filter(image, axes, mode='wrap')


def even(image):
    """Retire les grandes taches, qui trahiraient la répétition de l'image."""
    return image - blur(image, SIZE / 14) + image.mean(axis=(0, 1))


def painted(image, color, contrast, hue):
    """Une photo simplifiée en touches, puis ramenée à la palette du jeu."""
    flat = even(np.asarray(image.filter(ImageFilter.MedianFilter(3)), np.float32))
    light = flat @ np.array([0.3, 0.59, 0.11], np.float32)
    tint = flat - light[..., None]
    tint -= tint.mean(axis=(0, 1))
    spread = np.clip((light - light.mean()) / light.std(), -2.4, 2.6) * contrast
    color = np.array(color, np.float32)
    return np.clip(color * (1 + spread / color.mean())[..., None] + tint * hue, 0, 255)


def relief(image):
    """Hauteur, rugosité et ombre des creux : des mesures, pas des couleurs."""
    height = even(np.asarray(image.convert('F')))
    height = np.clip(0.45 + 0.13 * (height - height.mean()) / height.std(), 0, 1)
    hollow = np.maximum(0, blur(height, 3) - height)
    rough = np.full_like(height, 0.9)
    return np.stack([height, rough, np.clip(1 - hollow * 1.5, 0, 1)], axis=-1) * 255


def main(folder):
    grounds = Image.open(OUT / 'ground.webp').convert('RGB')
    surfaces = Image.open(OUT / 'ground_surface.webp').convert('RGB')
    assert grounds.size == (SIZE, SIZE * LAYERS) and surfaces.size == (SURFACE, SURFACE * LAYERS)
    for name, (layer, color, contrast, hue) in SOILS.items():
        image = Image.open(folder / f'{name}_diff_1k.jpg').convert('RGB')
        soil = painted(image, color, contrast, hue).round().astype(np.uint8)
        grounds.paste(Image.fromarray(soil), (0, layer * SIZE))
        bumps = relief(Image.open(folder / f'{name}_disp_1k.jpg').convert('L')).round().astype(np.uint8)
        surfaces.paste(
            Image.fromarray(bumps).resize((SURFACE, SURFACE), Image.Resampling.BOX), (0, layer * SURFACE)
        )
        print(name)
    grounds.save(OUT / 'ground.webp', quality=91, method=4)
    surfaces.save(OUT / 'ground_surface.webp', lossless=True, method=4)


if __name__ == '__main__':
    main(Path(sys.argv[1]))

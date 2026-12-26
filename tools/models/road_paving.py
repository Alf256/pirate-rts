"""Revêtement des routes de chaque camp : pavés, dalles claires et terre battue.

Usage, depuis la racine du dépôt, avec numpy et pillow :
    python3 tools/models/road_paving.py dossier_des_images

Les images viennent de Poly Haven (CC0), en 1K : `<nom>_diff.jpg`, `<nom>_nor_gl.jpg`, et
`<nom>_rough.jpg` ou `<nom>_arm.jpg`. La terre battue est celle des îles.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 1024
# Le relief se contente de la moitié.
SURFACE_SIZE = 512
# Rang de la terre dans les images de sols.
EARTH_LAYER = 5
EARTH_DEPTH = 6.0
WORLD = Path('assets/world')
OUT = Path('assets/roads')

# Par revêtement : couleur moyenne, contraste et saturation.
COBBLES = ('cobblestone_floor_08', (0.56, 0.55, 0.53), 1.25, 1.1)
SLABS = ('rock_tile_floor', (0.66, 0.56, 0.42), 1.45, 0.75)
EARTH = ((0.52, 0.38, 0.25), 1.1, 1.0)


def read(path):
    return np.asarray(Image.open(path).convert('RGB'), dtype='float32') / 255


def tint(image, mean, contrast, saturation):
    """Ramène l'image à cette couleur moyenne."""
    image = (image - image.mean((0, 1))) * contrast + np.array(mean)
    grey = image.mean(2, keepdims=True)
    return np.clip(grey + (image - grey) * saturation, 0, 1)


def stone(folder, name):
    """Rouge et vert : relief. Bleu : rugosité."""
    relief = read(folder / f'{name}_nor_gl.jpg')
    if (folder / f'{name}_rough.jpg').exists():
        rough = read(folder / f'{name}_rough.jpg')[..., 0]
    else:
        rough = read(folder / f'{name}_arm.jpg')[..., 1]
    return np.stack([relief[..., 0], relief[..., 1], rough], -1)


def layer(path, size, rank):
    return Image.open(path).convert('RGB').crop((0, rank * size, size, (rank + 1) * size))


def earth_surface():
    """Relief tiré de la hauteur des sols."""
    surface = layer(WORLD / 'ground_surface.webp', 512, EARTH_LAYER).resize((SIZE, SIZE), Image.BICUBIC)
    surface = np.asarray(surface, dtype='float32') / 255
    height = surface[..., 0] * EARTH_DEPTH
    across = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    down = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    return np.clip(np.stack([0.5 - 0.5 * across, 0.5 + 0.5 * down, surface[..., 1]], -1), 0, 1)


def stack(layers, size):
    images = [Image.fromarray((image * 255).round().astype('uint8')) for image in layers]
    return Image.fromarray(np.concatenate(
        [np.asarray(image.resize((size, size), Image.BOX)) for image in images]
    ))


def main(folder):
    ground = np.asarray(layer(WORLD / 'ground.webp', SIZE, EARTH_LAYER), dtype='float32') / 255
    colors = [tint(read(folder / f'{name}_diff.jpg'), *look) for name, *look in (COBBLES, SLABS)]
    colors.append(tint(ground, *EARTH))
    surfaces = [stone(folder, name) for name, *_look in (COBBLES, SLABS)] + [earth_surface()]
    OUT.mkdir(exist_ok=True)
    stack(colors, SIZE).save(OUT / 'paving.webp', quality=88, method=4)
    stack(surfaces, SURFACE_SIZE).save(OUT / 'paving_surface.webp', quality=94, method=4)


if __name__ == '__main__':
    main(Path(sys.argv[1]))

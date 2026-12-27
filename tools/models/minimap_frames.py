"""Évide le centre des trois cadres de minimap dessinés par ChatGPT pour Alf.

`python3 tools/models/minimap_frames.py dossier_des_images`, depuis la racine du dépôt, avec
`numpy` et `pillow`. Le dossier contient `french.png`, `spanish.png` et `pirate.png`.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1254
KEPT_SIZE = 640
# Bord intérieur du jonc doré, commun aux trois dessins.
CENTER = (625.5, 644.0)
RADIUS = 376.0
# Les pointes des quatre points cardinaux dépassent sur la carte.
POINTS = [
    [(545, 262), (712, 262), (712, 318), (668, 345), (627, 378), (586, 345), (545, 318)],
    [(627, 960), (646, 1008), (680, 1024), (574, 1024), (608, 1008)],
    [(236, 612), (270, 635), (236, 658)],
    [(1018, 612), (979, 635), (1018, 658)],
]

# Du parchemin nu, près de chaque pointe.
SEEDS = [(627, 420), (560, 340), (700, 340), (600, 980), (290, 640), (960, 640), (680, 900)]


def hollowed(path):
    image = Image.open(path).convert("RGBA")
    assert image.size == (SIZE, SIZE)
    pixels = np.asarray(image).astype(np.float32)
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    outside = np.clip(np.hypot(x - CENTER[0], y - CENTER[1]) - RADIUS, 0, 1)
    mask = Image.new("L", (SIZE, SIZE))
    draw = ImageDraw.Draw(mask)
    for polygon in POINTS:
        draw.polygon(polygon, fill=255)
    # Le parchemin est ce que l'on atteint depuis le centre : les dorures claires restent.
    # À l'ombre d'une dorure, il fonce sans devenir plus vif qu'elle.
    brightest = pixels[..., :3].max(axis=2)
    vividness = 1 - pixels[..., :3].min(axis=2) / np.maximum(brightest, 1)
    paper = Image.fromarray(((vividness < 0.52) & (brightest > 95) & (outside == 0)).astype(np.uint8) * 255).copy()
    for seed in SEEDS:
        ImageDraw.floodfill(paper, seed, 128)
    ornament = (np.asarray(paper) != 128) & (np.asarray(mask) > 0)
    ornament = Image.fromarray(ornament.astype(np.uint8) * 255).filter(ImageFilter.MedianFilter(5))
    ornament = np.asarray(ornament.filter(ImageFilter.GaussianBlur(0.8))) / 255
    pixels[..., 3] *= np.maximum(outside, ornament)
    # Réduit sans que la couleur des pixels effacés bave sur le bord.
    pixels[..., :3] *= pixels[..., 3:] / 255
    small = Image.fromarray(pixels.round().astype(np.uint8), "RGBa").resize((KEPT_SIZE, KEPT_SIZE), Image.LANCZOS)
    return small.convert("RGBA")


if __name__ == "__main__":
    for name in ("french", "spanish", "pirate"):
        hollowed(Path(sys.argv[1]) / f"{name}.png").save(f"assets/hud/minimap/{name}.webp", lossless=False, quality=92)

"""Baleine à bosse, baleine bleue et cachalot : des modèles libres, remodelés et repeints.

Usage, depuis la racine du dépôt, avec les modules de `free_models.py` :
    python3 tools/models/free_whales.py dossier_des_modeles [humpback blue sperm]

Le dossier contient les fichiers `<identifiant Sketchfab>.glb` de `MODELS`. Une baleine regarde
+X. La transparence de son image marque ses cicatrices, et le coin de l'image peint de vieux
harpons : `animal.gdshader` ne montre les deux que sur une baleine expérimentée.
"""
import math
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from scipy import ndimage

from free_models import (
    FORWARD, bounds, frozen, joined, layers_of, lit, mixed, paint_images, saved, start, step, thin,
)

MODELS = {
    'humpback': '5a6a09f1c27e4d0f890f2a30c10d7a81',
    'blue': '99b1a34bcde94d94a432d257c405dab9',
    'sperm': '68ae06c65d65410f87b0c50347c7898d',
}
SIZE = 1024
LENGTH = 12.9
NOSE = 5.5
# Part de l'image laissée au modèle : le reste, à droite, peint les harpons.
BODY_SHARE = 0.96
BACKWARD = Matrix.Rotation(math.pi, 4, 'Z')
# Cambrure à retirer à la baleine à bosse, de la queue au museau.
ARCH = (
    (-7.4, -7, -6, -5, -4, -3, -2, -1, 0, 5.5),
    (-1.1, -0.85, -0.2, 0.42, 0.85, 0.95, 0.88, 0.78, 0.7, 0.7),
)


def whale(name, folder, faces, turn=FORWARD, without=(), action=None):
    """Le modèle entier, le museau à `NOSE`, le milieu du corps à la hauteur zéro.

    `without` : matières laissées de côté, comme l'intérieur d'une bouche fermée.
    """
    start(folder / f'{MODELS[name]}.glb')

    def is_kept(o):
        names = [slot.material.name for slot in o.material_slots if slot.material]
        return len(o.data.polygons) > 90 and names and not any(word in names[0] for word in without)

    part = joined(frozen(is_kept, action))
    paint_images(2)
    thin(part, faces)
    part.data.transform(turn)
    low, high = bounds(part)
    size = LENGTH / (high[0] - low[0])
    part.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation(-Vector((high[0], (low[1] + high[1]) / 2, 0))))
    part.data.transform(Matrix.Translation((NOSE, 0, 0)))
    return part


def reshaped(part, change):
    points = np.array([v.co for v in part.data.vertices])
    part.data.vertices.foreach_set('co', change(points).astype('float32').ravel())
    part.data.update()


def centered(part):
    points = np.array([v.co for v in part.data.vertices])
    trunk = points[(np.abs(points[:, 0]) < 2) & (np.abs(points[:, 1]) < 0.4)]
    part.data.transform(Matrix.Translation((0, 0, -(trunk[:, 2].min() + trunk[:, 2].max()) / 2)))


def noise(shape, grain, seed):
    """De 0 à 1, en taches de `grain` points."""
    field = ndimage.gaussian_filter(np.random.default_rng(seed).random(shape), grain, mode='wrap')
    return (field - field.min()) / (field.max() - field.min())


def speckles(place, spots, seed, inside):
    """Petites taches rondes, réparties sur les points de la peau où `inside` est vrai."""
    random = np.random.default_rng(seed)
    rows, columns = np.nonzero(inside)
    mask = np.zeros(place.shape[:2])
    for pick in random.integers(0, len(rows), spots):
        middle = place[rows[pick], columns[pick]]
        radius = random.uniform(0.02, 0.07)
        mask = np.maximum(mask, step(radius, radius * 0.5, np.linalg.norm(place - middle, axis=2)))
    return mask


def scars(place, normal, seed, count, rings=0):
    """Longues balafres sur le dos, et marques rondes de ventouses pour un cachalot."""
    random = np.random.default_rng(seed)
    mask = np.zeros(place.shape[:2])
    for _ in range(count):
        middle = np.array((random.uniform(-3.5, 4.2), random.uniform(-1.1, 1.1)))
        angle = random.uniform(-0.9, 0.9)
        along = np.array((math.cos(angle), math.sin(angle)))
        gap = place[..., :2] - middle
        reach = gap @ along
        bend = 0.12 * np.sin(reach * 2.2 + random.uniform(0, 6))
        across = np.abs(gap @ np.array((-along[1], along[0])) - bend)
        half = random.uniform(0.5, 1.3)
        width = 0.055 * np.sqrt(np.clip(1 - (reach / half) ** 2, 0, 1)) + 1e-4
        mask = np.maximum(mask, step(1.0, 0.4, across / width) * (np.abs(reach) < half))
    for _ in range(rings):
        middle = np.array((random.uniform(2.8, 5.2), random.uniform(-1.3, 1.3)))
        radius = random.uniform(0.09, 0.17)
        gap = np.abs(np.linalg.norm(place[..., :2] - middle, axis=2) - radius)
        mask = np.maximum(mask, step(0.04, 0.015, gap))
    return mask * step(0.0, 0.35, normal[..., 2])


def harpoons(part, places):
    """Hampes brisées et leur bout de filin, plantées dans le dos."""
    shafts = []
    for x, y, lean, turn in places:
        points = np.array([v.co for v in part.data.vertices])
        near = points[np.hypot(points[:, 0] - x, points[:, 1] - y) < 0.45]
        root = Vector((x, y, near[:, 2].max() - 0.12))
        way = Matrix.Rotation(turn, 3, 'Z') @ Matrix.Rotation(-lean, 3, 'Y') @ Vector((0, 0, 1))
        side = way.cross(Vector((0, 1, 0))).normalized()
        other = way.cross(side)
        for low, high, wide, thin_end, column in ((0, 0.42, 0.045, 0.04, 0), (0.40, 1.3, 0.065, 0.055, 1)):
            corners, sheets = [], []
            for reach, radius in ((low, wide), (high, thin_end)):
                for i in range(5):
                    angle = i / 5 * math.tau
                    corners.append(root + way * reach + (side * math.cos(angle) + other * math.sin(angle)) * radius)
            for i in range(5):
                j = (i + 1) % 5
                sheets.append((i, j, 5 + j, 5 + i))
            sheets.append(tuple(range(5, 10)))
            mesh = bpy.data.meshes.new('harpoon')
            mesh.from_pydata(corners, [], sheets)
            layer = mesh.uv_layers.new(name='atlas')
            for corner in layer.data:
                corner.uv = (0.98, 0.25 + 0.5 * column)
            shaft = bpy.data.objects.new('harpoon', mesh)
            bpy.context.collection.objects.link(shaft)
            shafts.append(shaft)
    return joined([part, *shafts])


def finished(part, name, color, layers, marks, relics, target, lowest=0.5):
    color = np.clip(lit(color, layers, lowest), 0, 1)
    # L'image laisse sa bordure droite aux harpons : fer en bas, bois en haut.
    height, width = color.shape[:2]
    kept = int(width * BODY_SHARE)
    columns = np.linspace(0, width - 1, kept).astype(int)
    image = np.ones((height, width, 4))
    image[:, :kept, :3] = color[:, columns]
    image[:, :kept, 3] = 1 - 0.75 * marks[:, columns]
    image[: height // 2, kept:, :3] = (0.20, 0.19, 0.19)
    image[height // 2:, kept:, :3] = (0.36, 0.24, 0.13)
    for corner in part.data.uv_layers[0].data:
        corner.uv = (corner.uv[0] * BODY_SHARE, corner.uv[1])
    part = harpoons(part, relics)
    saved(part, image, f'whale_{name}', target)


def humpback(folder, target):
    # Ses bernacles sont peintes : en relief, elles pèseraient plus que son corps.
    part = whale('humpback', folder, 8000, BACKWARD, ('hujitubo',))

    def change(points):
        # Le modèle est cambré : son dos se redresse, et sa queue affleure.
        points[:, 2] -= np.interp(points[:, 0], *ARCH) - 0.7
        # Ses nageoires pendent : elles se relèvent, plus longues, un tiers du corps. Leurs
        # bouts blancs sortent de l'eau.
        side = np.sign(points[:, 1])
        out, up = np.abs(points[:, 1]) - 0.95, points[:, 2] + 0.55
        along = out * 0.42 - up * 0.91
        is_fin = (along > 0) & (points[:, 0] > -2.2) & (points[:, 0] < 3)
        angle = math.radians(84) * step(-0.3, 1.0, along[is_fin])
        out, up = out[is_fin], up[is_fin]
        longer = 1 + 0.35 * step(0.2, 1.5, along[is_fin])
        points[is_fin, 1] = side[is_fin] * (0.95 + longer * (out * np.cos(angle) - up * np.sin(angle)))
        points[is_fin, 2] = -0.55 + longer * (out * np.sin(angle) + up * np.cos(angle))
        return points

    reshaped(part, change)
    centered(part)
    layers = layers_of(part, SIZE)
    color, place, up = layers['color'], layers['place'], layers['normal'][..., 2]
    dark = step(0.45, 0.25, color.mean(2))
    color = mixed(color, (0, 0, 0), dark) + (color * (1.0, 1.10, 1.22) + (0.075, 0.11, 0.15)) * dark[..., None]
    grain = noise(dark.shape, 5, 3)
    fin = step(1.2, 1.5, np.abs(place[..., 1])) * step(-2.2, -1.6, place[..., 0])
    color = mixed(color, (0.88, 0.91, 0.92), fin * (0.72 + 0.28 * step(0.3, 0.55, grain)))
    # Tubercules et bernacles, sur la tête et le bord des nageoires.
    crust = speckles(place, 150, 5, (place[..., 0] > 3.2) & (up > -0.2))
    color = mixed(color, (0.80, 0.80, 0.74), crust * 0.75)
    fluke = step(-5.6, -6.6, place[..., 0]) * step(0.0, -0.4, up)
    color = mixed(color, (0.86, 0.89, 0.90), fluke * 0.8)
    marks = scars(place, layers['normal'], 11, 16)
    finished(part, 'humpback', color, layers, marks, ((0.6, 0.35, 0.5, 2.6), (-0.7, -0.3, 0.7, -2.4)), target)


def blue(folder, target):
    part = whale(
        'blue', folder, 8000, BACKWARD, ('mouth', 'baleen', 'tongue', 'cornea'), 'idle_drift'
    )

    def change(points):
        # La plus fine, avec de petites nageoires et la queue à fleur d'eau.
        out = np.abs(points[:, 1]) - 1.05
        is_fin = (out > 0) & (points[:, 0] > -3)
        points[is_fin, 1] = np.sign(points[is_fin, 1]) * (1.05 + out[is_fin] * 0.7)
        points[:, 1] *= np.where(points[:, 0] > -5.2, 0.88, 0.88 + 0.12 * step(-5.2, -6.0, points[:, 0]))
        points[:, 2] = points[:, 2] * 0.88 + 0.35 * step(-3.0, -7.0, points[:, 0])
        return points

    centered(part)
    reshaped(part, change)
    layers = layers_of(part, SIZE)
    color, place, up = layers['color'], layers['place'], layers['normal'][..., 2]
    grey = color.mean(2)
    # Sa propre peau tachetée, en plus bleu. La tête du modèle est unie : elle reçoit
    # quelques taches elle aussi.
    mottled = 0.6 * noise(grey.shape, 7, 7) + 0.4 * noise(grey.shape, 2.5, 8)
    head = step(2.0, 3.4, place[..., 0]) * step(-0.3, 0.3, up)
    color = np.clip((color - 0.42) * 1.25 + 0.42, 0, 1) * (0.84, 1.0, 1.12)
    color = mixed(color, (0.62, 0.74, 0.82), step(0.52, 0.64, mottled) * head * 0.45)
    color = mixed(color, (0.20, 0.32, 0.43), step(0.42, 0.32, mottled) * head * 0.4)
    marks = scars(place, layers['normal'], 23, 16)
    finished(part, 'blue', color, layers, marks, ((0.9, 0.3, 0.5, 2.6), (-0.5, -0.3, 0.7, -2.5)), target)


def sperm(folder, target):
    part = whale('sperm', folder, 9000)

    def change(points):
        # Le modèle plonge déjà : son dos se redresse, et sa queue revient à plat.
        behind = np.clip(1.0 - points[:, 0], 0, None)
        points[:, 2] += 0.060 * behind ** 2 - 0.0018 * behind ** 3
        ahead = np.clip(points[:, 0] - 1.0, 0, None)
        points[:, 2] += 0.045 * ahead ** 1.6
        return points

    part.data.transform(Matrix.Rotation(-0.09, 4, 'Y'))
    centered(part)
    reshaped(part, change)
    centered(part)
    layers = layers_of(part, SIZE)
    place, up = layers['place'], layers['normal'][..., 2]
    shape = up.shape
    # Une peau de pruneau : rides serrées, brisées, qui s'effacent sur la tête lisse.
    around = np.arctan2(place[..., 1], place[..., 2])
    trunk = step(2.4, 0.9, place[..., 0]) * step(-5.6, -4.6, place[..., 0])
    drift = 1.6 * np.sin(place[..., 0] * 2.3) + 10 * noise(shape, 26, 31)
    folds = step(0.25, 0.95, np.sin(around * 46 + drift)) * step(0.32, 0.55, noise(shape, 9, 32))
    ridges = step(0.45, 1.0, np.sin(around * 46 + drift + 2.2)) * step(0.40, 0.60, noise(shape, 9, 35))
    mottled = 0.55 * noise(shape, 6, 33) + 0.45 * noise(shape, 2, 34)
    color = np.ones(shape + (3,)) * (0.34, 0.30, 0.29)
    color = mixed(color, (0.47, 0.43, 0.41), step(0.50, 0.62, mottled) * 0.6)
    color = mixed(color, (0.22, 0.19, 0.19), step(0.45, 0.33, mottled) * 0.7)
    color = mixed(color, (0.13, 0.11, 0.12), folds * trunk * 0.75)
    color = mixed(color, (0.56, 0.52, 0.49), ridges * trunk * 0.35)
    # Le dos est plus sombre que les flancs.
    color = color * (1.06 - 0.22 * step(0.2, 0.9, up))[..., None]
    # Le front des vieux mâles est griffé de traits clairs par les calmars.
    random = np.random.default_rng(47)
    rakes = np.zeros(shape)
    for _ in range(46):
        middle = np.array((random.uniform(3.0, 5.5), random.uniform(-1.4, 1.4), random.uniform(-0.6, 1.6)))
        way = random.normal(size=3)
        way /= np.linalg.norm(way)
        gap = place - middle
        reach = gap @ way
        apart = np.linalg.norm(gap - reach[..., None] * way, axis=2)
        rakes = np.maximum(rakes, step(0.030, 0.010, apart) * (np.abs(reach) < random.uniform(0.25, 0.7)))
    color = mixed(color, (0.66, 0.62, 0.59), rakes * 0.55)
    # Mâchoire et lèvres blanches, qui s'effrangent, et taches pâles sous le ventre.
    frayed = place[..., 2] + 0.35 * (noise(shape, 5, 36) - 0.5)
    jaw = step(2.2, 3.2, place[..., 0]) * step(-0.55, -0.80, frayed)
    color = mixed(color, (0.84, 0.81, 0.76), jaw * 0.85)
    belly = step(-0.2, -0.7, up) * step(0.55, 0.66, noise(shape, 12, 37)) * trunk
    color = mixed(color, (0.70, 0.67, 0.63), belly * 0.7)
    marks = scars(place, layers['normal'], 41, 18, rings=16)
    finished(part, 'sperm', color, layers, marks, ((0.8, 0.4, 0.5, 2.6), (-0.8, -0.35, 0.7, -2.4)), target)


if __name__ == '__main__':
    source = Path(sys.argv[1])
    with tempfile.TemporaryDirectory() as scratch:
        for name in sys.argv[2:] or ['humpback', 'blue', 'sperm']:
            {'humpback': humpback, 'blue': blue, 'sperm': sperm}[name](source, Path(scratch))

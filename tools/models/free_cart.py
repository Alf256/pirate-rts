"""Charrette et sa mule : deux modèles libres, allégés, harnachés et repeints pour le jeu.

Usage, depuis la racine du dépôt, avec les modules de `free_models.py` :
    python3 tools/models/free_cart.py dossier_des_modeles [mule cart]

Le dossier contient les fichiers `<identifiant Sketchfab>.glb` de `MODELS`. Cotes en mètres,
l'avant vers +X, le sol à zéro. La mule a son milieu à l'origine ; la charrette, son essieu.
`cart.gdshader` fait marcher l'une et rouler l'autre d'après ces cotes, et teint la couverture
aux couleurs du camp : elle est en creux dans la transparence de l'image.
"""
import math
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

from free_models import (
    FORWARD, bounds, frozen, joined, layers_of, lit, mixed, paint_images, saved, start, step, thin,
)
from free_whaleboat import plain, pole

MODELS = {
    'mule': '725065392aad4b04b7a172f8cd965497',
    'cart': '8485da6530904916bdc99cef8d58f95c',
}
MULE_LENGTH = 2.35
CART_LENGTH = 3.5
LEATHER = (0.085, 0.04, 0.02)
HAIR = (0.028, 0.02, 0.016)
CLOTH = (0.5, 0.5, 0.5)
# La même, une fois dans l'image.
CLOTH_TINT = 0.735


def on_ground(part, turn, length):
    """Tourne le modèle vers +X, à cette longueur, posé sur le sol."""
    part.data.transform(turn)
    low, high = bounds(part)
    size = length / (high[0] - low[0])
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]))
    part.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation(-middle))


def points_of(part):
    return np.array([v.co for v in part.data.vertices])


def moved(part, points):
    part.data.vertices.foreach_set('co', points.astype('float32').ravel())
    part.data.update()


def longer_ears(part):
    """Une mule a de longues oreilles."""
    points = points_of(part)
    top = points[:, 2].max()
    ears = np.clip((points[:, 2] - (top - 0.13)) / 0.13, 0, 1)
    points[:, 2] += ears * 0.16
    points[:, 0] -= ears * 0.03
    points[:, 1] += ears * np.sign(points[:, 1]) * 0.03
    moved(part, points)


def crest(part, share):
    """Haut de l'encolure à cette part du chemin, de l'épaule à la nuque."""
    points = points_of(part)
    x = 0.36 + 0.5 * share
    near = points[np.abs(points[:, 0] - x) < 0.05]
    return Vector((x, 0, near[:, 2].max()))


def mane(part):
    """Crinière courte et droite."""
    ridge = [crest(part, i / 9) for i in range(10)]
    corners, faces = [], []
    for i, place in enumerate(ridge):
        rise = 0.03 + 0.085 * math.sin(math.pi * (0.12 + 0.8 * i / 9))
        corners += [place + Vector((0, -0.035, -0.05)), place + Vector((-0.02, 0, rise)), place + Vector((0, 0.035, -0.05))]
        if i:
            first = i * 3
            faces += [(first - 3, first, first + 1, first - 2), (first - 2, first + 1, first + 2, first - 1)]
    return plain('mane', HAIR, corners, faces)


def tail(part):
    points = points_of(part)
    root = Vector((points[:, 0].min() + 0.05, 0, 1.12))
    bend = root + Vector((-0.13, 0, -0.28))
    return [
        pole(HAIR, root, bend, 0.045, 0.06, 7), pole(HAIR, bend, bend + Vector((-0.03, 0, -0.3)), 0.06, 0.075, 7),
        pole(HAIR, bend + Vector((-0.03, 0, -0.3)), bend + Vector((0.01, 0, -0.55)), 0.075, 0.015, 7),
    ]


def girth(part, x, width, lift, low=-1.0, color=LEATHER, name='strap'):
    """Sangle ou couverture qui épouse le corps ici. `low` : jusqu'où elle descend, de -1 à 1."""
    points = points_of(part)
    turns, rings = 20, max(2, round(width / 0.08))
    corners, faces = [], []
    for ring in range(rings):
        place = x + width * (ring / (rings - 1) - 0.5)
        # Sans les pattes, qui sont plus bas.
        near = points[(np.abs(points[:, 0] - place) < 0.09) & (points[:, 2] > 0.8)]
        middle = (near[:, 2].min() + near[:, 2].max()) / 2
        radii = []
        for i in range(turns + 1):
            angle = math.acos(low) * (2 * i / turns - 1)
            way = np.array((math.sin(angle), math.cos(angle)))
            flat = near[:, 1:] - np.array((0, middle))
            aside = np.abs(flat @ np.array((way[1], -way[0])))
            radii.append(((flat @ way)[aside < 0.12].max(initial=0.2), way))
        for i, (radius, way) in enumerate(radii):
            radius = max(radius, (radii[max(i - 1, 0)][0] + radii[min(i + 1, turns)][0]) / 2) + lift
            corners.append(Vector((place, way[0] * radius, middle + way[1] * radius)))
    for ring in range(rings - 1):
        for i in range(turns):
            first = ring * (turns + 1) + i
            faces.append((first, first + 1, first + turns + 2, first + turns + 1))
    return plain(name, color, corners, faces)


def collar():
    """Collier d'épaules, un anneau de cuir penché."""
    corners, faces = [], []
    turns, sides = 18, 6
    for i in range(turns):
        angle = i / turns * math.tau
        way = Vector((-0.2 * math.cos(angle), 0.26 * math.sin(angle), 0.37 * math.cos(angle)))
        for k in range(sides):
            tilt = k / sides * math.tau
            corners.append(Vector((0.43, 0, 1.24)) + way * (1 + 0.15 * math.cos(tilt)) + Vector((0.055 * math.sin(tilt), 0, 0)))
            j, m = (i + 1) % turns, (k + 1) % sides
            faces.append((i * sides + k, j * sides + k, j * sides + m, i * sides + m))
    return plain('collar', LEATHER, corners, faces)


def mule(folder, target):
    start(folder / f'{MODELS["mule"]}.glb')
    body = joined(frozen(lambda o: o.name.startswith('BASE')))
    paint_images(3)
    thin(body, 3000)
    on_ground(body, Matrix.Rotation(math.pi, 4, 'Z') @ FORWARD, MULE_LENGTH)
    longer_ears(body)
    parts = [
        mane(body), *tail(body),
        collar(), girth(body, -0.08, 0.5, 0.025, 0.05, CLOTH, 'cloth'), girth(body, -0.02, 0.06, 0.045),
        girth(body, -0.62, 0.06, 0.02, -0.15),
    ]
    for side in (-1, 1):
        parts.append(pole(LEATHER, (0.5, side * 0.33, 1.05), (-0.62, side * 0.36, 0.98), 0.016, 0.016, 4))
    part = joined([body, *parts])
    layers = layers_of(part)
    color, place = layers['color'], layers['place']
    cloth = (
        step(0.03, 0.015, np.abs(color - CLOTH_TINT).max(2))
        * step(0.34, 0.31, np.abs(place[..., 0] + 0.08)) * step(0.85, 0.9, place[..., 2])
    )
    # Robe plus chaude que la vraie, museau clair.
    grey = color.mean(2)
    coat = step(0.12, 0.25, grey) * step(0.75, 0.55, grey)
    color = mixed(color, (0, 0, 0), coat) + color * np.array((1.12, 1.02, 0.92)) * coat[..., None]
    muzzle = step(1.02, 1.14, place[..., 0])
    color = mixed(color, (0.72, 0.64, 0.55), muzzle * 0.55)
    painted = lit(color, layers, 0.4)
    saved(part, np.concatenate((painted, 1 - cloth[..., None]), 2), 'mule', target)


def cart(folder, target):
    start(folder / f'{MODELS["cart"]}.glb')
    part = joined(frozen(lambda _o: True))
    paint_images(3)
    on_ground(part, FORWARD, CART_LENGTH)
    points = points_of(part)
    # Les moyeux sont ce qui dépasse le plus sur les côtés.
    hubs = points[np.abs(points[:, 1]) > np.abs(points[:, 1]).max() * 0.97]
    axle = Vector((hubs[:, 0].mean(), 0, 0))
    part.data.transform(Matrix.Translation(-axle))
    points = points_of(part)
    outer = points[np.abs(points[:, 1]) > np.abs(points[:, 1]).max() * 0.8]
    print('essieu', axle, 'roue', outer.min(0), outer.max(0), 'charrette', *bounds(part))
    layers = layers_of(part)
    color = layers['color'] * np.array((1.12, 0.98, 0.82))
    saved(part, lit(color, layers, 0.4), 'cart', target)


if __name__ == '__main__':
    source = Path(sys.argv[1])
    with tempfile.TemporaryDirectory() as scratch:
        for model in sys.argv[2:] or ['mule', 'cart']:
            {'mule': mule, 'cart': cart}[model](source, Path(scratch))

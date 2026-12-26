"""Baleinière : un canot libre, allongé, effilé des deux bouts et garni pour la chasse.

Usage, depuis la racine du dépôt, avec les modules de `free_models.py` :
    python3 tools/models/free_whaleboat.py dossier_des_modeles

Cotes en mètres, l'avant vers +X, la hauteur zéro sur l'eau. `Whaleboat` y assied ses rameurs :
garder les bancs à `THWARTS`.
"""
import math
import sys
import tempfile
from pathlib import Path

import bpy
import bmesh  # après bpy, qui le fournit
import numpy as np
from mathutils import Matrix, Vector

from free_models import (
    FORWARD, bounds, frozen, joined, layers_of, lit, mixed, paint_images, saved, start, step,
)

MODEL = '3e9093b6f0ce474da4d8cfea7e01f420'
# Morceaux du canot gardés, d'après leur nom : ni fanal, ni barre, ni coffre.
KEPT = ('trim', 'rearbraces', 'bottomboards', 'boatfoundation', 'bracefront')
LENGTH = 8.6
BREADTH = 2.0
DEPTH = 1.15
DRAUGHT = 0.42
THWARTS = (1.9, 0.7, -0.5, -1.7)
SEAT = 0.28


def named(part):
    while part and not part.name.endswith(tuple('0123456789')) and '_low' not in part.name:
        part = part.parent
    while part and '_low' not in part.name:
        part = part.parent
    return part.name if part else ''


def plain(name, color, vertices, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.uv_layers.new(name='UVMap')
    shell = bmesh.new()
    shell.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(shell, faces=shell.faces)
    shell.to_mesh(mesh)
    shell.free()
    paint = bpy.data.materials.new(name)
    paint.use_nodes = True
    next(n for n in paint.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (*color, 1)
    mesh.materials.append(paint)
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    return part


WOOD = (0.13, 0.07, 0.035)
PALE = (0.27, 0.165, 0.085)
IRON = (0.10, 0.10, 0.11)
ROPE = (0.42, 0.30, 0.15)


def box(color, size, middle):
    x, y, z = (s / 2 for s in size)
    corners = [Vector(middle) + Vector((a * x, b * y, c * z)) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    return plain('box', color, corners, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])


def pole(color, start_at, end_at, wide, narrow, sides=6):
    begin, end = Vector(start_at), Vector(end_at)
    way = (end - begin).normalized()
    side = way.cross(Vector((0.1, 0.2, 1))).normalized()
    other = way.cross(side)
    corners = [
        middle + (side * math.cos(i / sides * math.tau) + other * math.sin(i / sides * math.tau)) * radius
        for middle, radius in ((begin, wide), (end, narrow)) for i in range(sides)
    ]
    faces = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    return plain('pole', color, corners, faces + [tuple(range(sides)), tuple(range(2 * sides - 1, sides - 1, -1))])


def ring(color, middle, radius, thick, turns=14):
    corners, faces = [], []
    for i in range(turns):
        angle = i / turns * math.tau
        for k in range(4):
            tilt = k / 4 * math.tau
            reach = radius + thick * math.cos(tilt)
            corners.append(Vector(middle) + Vector((reach * math.cos(angle), reach * math.sin(angle), thick * math.sin(tilt))))
            j, m = (i + 1) % turns, (k + 1) % 4
            faces.append((i * 4 + k, j * 4 + k, j * 4 + m, i * 4 + m))
    return plain('ring', color, corners, faces)


def harpoon(root, tip):
    root, tip = Vector(root), Vector(tip)
    neck = root.lerp(tip, 0.68)
    return [
        pole(PALE, root, neck, 0.035, 0.035), pole(IRON, neck, root.lerp(tip, 0.94), 0.02, 0.018),
        pole(IRON, root.lerp(tip, 0.91), tip, 0.075, 0.005, 4),
    ]


def hull():
    part = joined(frozen(lambda o: named(o).startswith(KEPT)))
    paint_images(3)
    part.data.transform(FORWARD)
    low, high = bounds(part)
    middle = (low + high) / 2
    part.data.transform(Matrix.Diagonal((
        LENGTH / (high[0] - low[0]), BREADTH / (high[1] - low[1]), DEPTH / (high[2] - low[2]), 1,
    )) @ Matrix.Translation(-Vector((middle[0], middle[1], low[2]))))
    points = np.array([v.co for v in part.data.vertices])
    # L'arrière devient une seconde pointe, relevée comme l'avant.
    share = np.clip((-points[:, 0] - 0.4) / (LENGTH / 2 - 0.4), 0, 1)
    points[:, 1] *= 1 - 0.93 * share ** 2.6
    points[:, 2] += 0.34 * share ** 3 * step(0.0, 0.8, points[:, 2]) + 0.30 * share ** 5
    ahead = np.clip((points[:, 0] - 1.0) / (LENGTH / 2 - 1.0), 0, 1)
    points[:, 2] += 0.22 * ahead ** 3
    points[:, 2] -= DRAUGHT
    part.data.vertices.foreach_set('co', points.astype('float32').ravel())
    part.data.update()
    return part


def gear():
    parts = [box(PALE, (0.30, 1.66 - 0.13 * x ** 2, 0.06), (x, 0, SEAT)) for x in THWARTS]
    parts.append(box(PALE, (0.6, 0.62, 0.06), (2.95, 0, SEAT + 0.06)))
    parts.append(box(PALE, (0.5, 0.42, 0.06), (-3.2, 0, SEAT + 0.1)))
    # Bitte où file le filin, et ses baquets.
    parts.append(pole(WOOD, (-3.7, 0, 0.3), (-3.7, 0, 1.12), 0.08, 0.07))
    for x in (-2.4, 1.32):
        parts.append(pole(WOOD, (x, 0, 0.0), (x, 0, 0.32), 0.26, 0.31, 12))
        for level, radius in ((0.34, 0.23), (0.38, 0.17), (0.36, 0.10)):
            parts.append(ring(ROPE, (x, 0, level), radius, 0.045))
    # Harpons et lances de rechange, le fer vers l'avant.
    for y, rise in ((-0.42, 0.0), (-0.30, 0.05), (0.40, 0.02)):
        parts += harpoon((0.9, y * 1.5, 0.52 + rise), (3.75, y * 0.55, 0.92 + rise))
    # Long aviron de queue.
    parts.append(pole(PALE, (-2.75, 0.16, 1.32), (-5.6, 0.30, 0.02), 0.045, 0.04))
    parts.append(pole(PALE, (-5.5, 0.30, 0.06), (-6.7, 0.36, -0.42), 0.13, 0.10, 4))
    return parts


if __name__ == '__main__':
    start(Path(sys.argv[1]) / f'{MODEL}.glb')
    boat = joined([hull(), *gear()])
    layers = layers_of(boat, 1024)
    color, place, normal = layers['color'], layers['place'], layers['normal']
    # Le nom peint sur l'avant disparaît sous la couleur du bordé.
    outside = step(0.25, 0.5, np.abs(normal[..., 1])) * step(0.55, 0.8, np.abs(place[..., 1]) + 0.25 * np.abs(place[..., 0]) - 0.2)
    lettered = outside * step(1.5, 1.8, place[..., 0]) * step(0.15, 0.25, place[..., 2]) * step(0.62, 0.52, place[..., 2])
    color = mixed(color, (0.70, 0.67, 0.62), lettered)
    with tempfile.TemporaryDirectory() as scratch:
        saved(boat, lit(np.clip(color * 1.1, 0, 1), layers, 0.4), 'whaleboat', Path(scratch))

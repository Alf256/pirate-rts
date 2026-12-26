"""Aras, blaireau et mouette : des modèles libres, allégés et repeints pour le jeu.

Usage, depuis la racine du dépôt, avec le module `bpy` de Blender 5, numpy, scipy et pillow :
    python3 tools/models/free_animals.py dossier_des_modeles [parrots badger gull]

Le dossier contient les fichiers `<identifiant Sketchfab>.glb` de `MODELS`. Un animal regarde
+X. Un ara a deux corps dans le même modèle : la moitié gauche de l'image peint celui qui
vole, la moitié droite celui qui est posé.
"""
import math
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

from free_models import (
    FORWARD, bounds, drop_vertices, frozen, joined, layers_of, lit, mixed, paint_images, pitched,
    saved, start, step, thin,
)

MODELS = {
    'macaw_flying': '0bb61160866b4811bd79b6d11e3d8907',
    'macaw_perched': '92e36afa506e492eabc12b6fd34c45c9',
    'badger': '0e3e6cf6a7ee41e9af1f398da518c5ef',
    'gull': 'f3fa166ff6bd4ffe8133f6f6eed74d64',
}
# Le jeu redresse un ara posé de cet angle, et ses pattes sont à cette distance du milieu
# (`Parrots.PERCHED_PITCH` et `Parrots.FEET`).
PERCHED_PITCH = 0.95
FEET = 0.36


def tail_feathers(root):
    """Longues plumes en éventail derrière `root`, la plus longue au milieu."""
    feathers = []
    for rank in range(-3, 4):
        length = 1.55 - 0.24 * abs(rank)
        turn = Matrix.Rotation(rank * 0.075, 4, 'Z')
        points, faces = [], []
        for along, width in ((0, 0.05), (0.35, 0.085), (0.75, 0.075), (0.93, 0.045), (1, 0.006)):
            for side, height in ((-1, 0), (0, 0.022), (1, 0)):
                place = turn @ Vector((-along * length, side * width, height - 0.03 * abs(rank) - 0.10 * along ** 2))
                points.append(Vector(root) + place)
        for ring in range(4):
            for side in range(2):
                first = ring * 3 + side
                faces.append((first, first + 1, first + 4, first + 3))
        mesh = bpy.data.meshes.new('tail')
        mesh.from_pydata(points, [], faces)
        mesh.uv_layers.new(name='UVMap')
        paint = bpy.data.materials.new('tail')
        paint.use_nodes = True
        principled = next(n for n in paint.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        principled.inputs['Base Color'].default_value = (
            (0.55, 0.02, 0.015, 1) if abs(rank) < 2 else (0.01, 0.12, 0.5, 1)
        )
        mesh.materials.append(paint)
        feather = bpy.data.objects.new('tail', mesh)
        bpy.context.collection.objects.link(feather)
        feathers.append(feather)
    return feathers


def feathered(color, place):
    """Plumes des ailes : de grandes rémiges derrière, des rangs d'écailles devant."""
    out = np.abs(place[..., 1])
    wing = step(0.30, 0.45, out)
    # Bord d'attaque de l'aile, qui recule vers le bout.
    behind = 0.42 - 0.10 * out - place[..., 0]
    quill = np.abs((out / 0.15 + behind * 0.55) % 1 - 0.5) * 2
    quills = step(0.80, 0.98, quill) * step(0.24, 0.32, behind)
    row = np.floor(behind / 0.13)
    across = (out / 0.13 + (row % 2) * 0.5) % 1 - 0.5
    scale = np.abs(behind / 0.13 - row - 0.72 + across ** 2 * 1.6)
    scales = step(0.22, 0.05, scale) * step(0.30, 0.22, behind)
    sheen = 1 + 0.16 * (0.5 - quill) * step(0.24, 0.32, behind) * wing
    return np.clip(color * (sheen * (1 - 0.42 * np.maximum(quills, scales) * wing))[..., None], 0, 1)


def flying_macaw(folder):
    start(folder / f'{MODELS["macaw_flying"]}.glb')
    part = frozen(lambda o: len(o.data.polygons) > 500, 'Fly01', 3)[0]
    # En vol, les pattes sont rentrées ; la queue du modèle est une image, celle-ci est en relief.
    unwanted = ('Thigh', 'Calf', 'Feet', 'Claw', 'Tail2', 'Tail3')
    drop_vertices(part, lambda _co, group, names: names.get(group, '').startswith(unwanted))
    paint_images(3)
    low, high = bounds(part)
    size = 3.96 / (high[0] - low[0])
    part.data.transform(pitched(-0.42) @ FORWARD @ Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, -40)))
    points = np.array([v.co for v in part.data.vertices])
    rear = points[points[:, 0] < points[:, 0].min() + 0.12].mean(0)
    part = joined([part, *tail_feathers((rear[0] + 0.18, 0, rear[2]))])
    layers = layers_of(part)
    color = layers['color']
    # Le dos vert du modèle prend la couleur de l'espèce, et le bleu s'avive.
    green = step(0.08, 0.25, color[..., 1] - np.maximum(color[..., 0], color[..., 2]))
    color = mixed(color, (0.86, 0.14, 0.09), green)
    cold = step(0.03, 0.15, color[..., 2] - color[..., 0])
    color = mixed(color, (0.07, 0.36, 0.76), cold * 0.8)
    # Le bout du croupion était caché sous l'image de la queue.
    place = layers['place']
    hidden = step(0.40, 0.25, color.max(2)) * step(rear[0] + 0.45, rear[0] + 0.3, place[..., 0])
    color = mixed(color, (0.07, 0.36, 0.76), hidden)
    layers['color'] = feathered(color, layers['place'])
    return part, layers


def perched_macaw(folder):
    start(folder / f'{MODELS["macaw_perched"]}.glb')
    part = joined(frozen(lambda _o: True))
    paint_images(4)
    thin(part, 2600)
    low, high = bounds(part)
    size = 2.75 / math.hypot(high[1] - low[1], high[2] - low[2])
    part.data.transform(FORWARD @ Matrix.Scale(size, 4) @ Matrix.Translation(-Vector(((low[0] + high[0]) / 2, 0, 0))))
    return part, layers_of(part)


def perched_down(part):
    """Pose les pattes sous le perchoir, puis couche l'ara : le jeu le redresse."""
    points = np.array([v.co for v in part.data.vertices])
    front = points[points[:, 0] > np.quantile(points[:, 0], 0.55)]
    feet = front[front[:, 2] < front[:, 2].min() + 0.12].mean(0)
    part.data.transform(
        pitched(-PERCHED_PITCH) @ Matrix.Translation(Vector((-feet[0], 0, -FEET - feet[2])))
    )


def plumages(layers, along, up):
    """Trois espèces : ara rouge, ara bleu et jaune, ara vert. `along` va de la queue au bec."""
    color = layers['color']
    red, green, blue = color[..., 0], color[..., 1], color[..., 2]
    light = color.max(2)
    flame = step(0.12, 0.35, red - np.maximum(green, blue))
    gold = step(0.1, 0.3, np.minimum(red, green) - blue) * (1 - flame)
    grain = (0.35 + 0.65 * step(0.05, 0.95, light))[..., None]
    back = step(-0.15, 0.35, up)
    head = step(0.80, 0.86, along)
    scarlet = np.clip((color - color.mean(2, keepdims=True)) * 1.12 + color.mean(2, keepdims=True), 0, 1)
    azure = mixed(np.ones_like(color) * (1.0, 0.70, 0.08), (0.05, 0.36, 0.80), back) * grain
    azure = mixed(azure, (0.16, 0.50, 0.28), head * back * 0.8)
    azure = mixed(mixed(color, (0.05, 0.42, 0.84), gold * 0.9), (0, 0, 0), flame) + azure * flame[..., None]
    leaf = mixed(np.ones_like(color) * (0.42, 0.72, 0.16), (0.16, 0.55, 0.17), back) * grain
    leaf = mixed(leaf, (0.85, 0.12, 0.08), step(0.93, 0.97, along) * back)
    leaf = mixed(mixed(color, (0.30, 0.66, 0.20), gold), (0, 0, 0), flame) + leaf * flame[..., None]
    return {'red': scarlet, 'blue': azure, 'green': leaf}


def parrots(folder, target):
    halves = {}
    for index, (name, body) in enumerate((('flying', flying_macaw), ('perched', perched_macaw))):
        part, layers = body(folder)
        place = layers['place']
        low, high = bounds(part)
        along = (place[..., 0] - low[0]) / (high[0] - low[0])
        # Chaque corps occupe une moitié de l'image.
        for corner in part.data.uv_layers[0].data:
            corner.uv = ((corner.uv[0] + index) / 2, corner.uv[1])
        if name == 'perched':
            perched_down(part)
        coats = plumages(layers, along, layers['normal'][..., 2])
        halves[name] = {coat: lit(coats[coat], layers, 0.45) for coat in coats}
        path = target / f'{name}.blend'
        part.name = name
        bpy.data.libraries.write(str(path), {part}, fake_user=True)
    for coat in ('red', 'blue', 'green'):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bodies = []
        for name in halves:
            with bpy.data.libraries.load(str(target / f'{name}.blend')) as (found, wanted):
                wanted.objects = list(found.objects)
            bpy.context.collection.objects.link(wanted.objects[0])
            bodies.append(wanted.objects[0])
        color = np.concatenate([halves[name][coat] for name in halves], 1)
        saved(joined(bodies), color, f'parrot_{coat}', target)


def badger(folder, target):
    start(folder / f'{MODELS["badger"]}.glb')
    part = joined(frozen(lambda _o: True))
    paint_images(3)
    thin(part, 3200)
    part.data.transform(FORWARD)
    low, high = bounds(part)
    size = 3.43 / (high[0] - low[0])
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]))
    part.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation(-middle))
    layers = layers_of(part)
    color = layers['color']
    # Poils plus chauds sur le dos, et plus de contraste que dans la vraie fourrure.
    grey = color.mean(2)
    fur = step(0.10, 0.22, grey) * step(0.62, 0.45, grey)
    color = mixed(color, (0, 0, 0), fur) + (color * (1.32, 1.24, 1.12) + 0.03) * fur[..., None]
    saved(part, lit(color, layers, 0.4), 'badger', target)


def gull(folder, target):
    start(folder / f'{MODELS["gull"]}.glb')
    faces = {'feeathers': 2000, 'wing': 420, 'body1_body': 420, 'head': 420, 'eye': 60}
    # Les pattes sont rentrées en vol.
    parts = frozen(lambda o: 'feet' not in o.name)
    paint_images(3)
    for part in parts:
        thin(part, next(faces[key] for key in faces if key in part.name))
    part = joined(parts)
    part.data.transform(FORWARD)
    low, high = bounds(part)
    size = 3.9 / (high[1] - low[1])
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2] * 0.6 + high[2] * 0.4))
    part.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation(-middle))
    layers = layers_of(part)
    color, place = layers['color'], layers['place']
    out = np.abs(place[..., 1]) / 1.95
    above = step(-0.2, 0.3, layers['normal'][..., 2])
    white = step(0.35, 0.6, color.min(2))
    grain = 0.75 + 0.25 * color.mean(2, keepdims=True)
    mantle = step(0.10, 0.20, out) * above * white
    color = color * (1 - mantle[..., None]) + np.array((0.80, 0.85, 0.92)) * grain * mantle[..., None]
    tip = step(0.70, 0.80, out)
    pearl = step(0.955, 0.975, out)
    color = mixed(color, (0.07, 0.07, 0.09), tip * (1 - pearl))
    saved(part, lit(color * 1.06, layers, 0.8), 'gull', target)


if __name__ == '__main__':
    source = Path(sys.argv[1])
    asked = sys.argv[2:] or ['parrots', 'badger', 'gull']
    with tempfile.TemporaryDirectory() as scratch:
        for animal in asked:
            {'parrots': parrots, 'badger': badger, 'gull': gull}[animal](source, Path(scratch))

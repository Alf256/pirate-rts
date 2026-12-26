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
from PIL import Image
from scipy import ndimage

OUT = Path('assets/models')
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
SIZE = 512


def start(name, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    bpy.ops.import_scene.gltf(filepath=str(folder / f'{MODELS[name]}.glb'))
    return scene


def frozen(keep, action=None, frame=0):
    """Un seul maillage, dans la pose demandée, sans squelette."""
    scene = bpy.context.scene
    if action:
        armature = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
        data = armature.animation_data
        for track in list(data.nla_tracks):
            data.nla_tracks.remove(track)
        data.action = next(a for a in bpy.data.actions if a.name.endswith(action))
        data.action_slot = data.action.slots[0]
        scene.frame_set(frame)
    graph = bpy.context.evaluated_depsgraph_get()
    parts = []
    imported = list(bpy.data.objects)
    for source in [o for o in bpy.data.objects if o.type == 'MESH' and keep(o)]:
        evaluated = source.evaluated_get(graph)
        mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=graph)
        mesh.transform(evaluated.matrix_world)
        part = bpy.data.objects.new(source.name, mesh)
        for group in source.vertex_groups:
            part.vertex_groups.new(name=group.name)
        parts.append(part)
    for other in imported:
        bpy.data.objects.remove(other)
    for part in parts:
        bpy.context.collection.objects.link(part)
    return parts


def thin(part, faces):
    share = faces / len(part.data.polygons)
    if share < 1:
        select(part)
        modifier = part.modifiers.new('thin', 'DECIMATE')
        modifier.ratio = share
        bpy.ops.object.modifier_apply(modifier='thin')


def select(*parts):
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]


def joined(parts):
    select(*parts)
    if len(parts) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def drop_vertices(part, is_unwanted):
    import bmesh
    mesh = bmesh.new()
    mesh.from_mesh(part.data)
    layer = mesh.verts.layers.deform.active
    names = {group.index: group.name for group in part.vertex_groups}
    unwanted = [
        v for v in mesh.verts
        if is_unwanted(v.co, max(v[layer].items(), key=lambda pair: pair[1], default=(None, 0))[0] if layer else None, names)
    ]
    bmesh.ops.delete(mesh, geom=unwanted, context='VERTS')
    mesh.to_mesh(part.data)
    mesh.free()


def bounds(part):
    points = np.array([v.co for v in part.data.vertices])
    return points.min(0), points.max(0)


def brushed(pixels, radius=3):
    """Touches de pinceau : chaque point prend la couleur du voisinage le plus uni."""
    rgb = pixels[..., :3]
    side = radius + 1
    grey = rgb.mean(2)
    best = np.full(grey.shape, np.inf)
    painted = rgb.copy()
    mean = np.stack([ndimage.uniform_filter(rgb[..., c], side, mode='nearest') for c in range(3)], 2)
    spread = ndimage.uniform_filter(grey ** 2, side, mode='nearest') - ndimage.uniform_filter(grey, side, mode='nearest') ** 2
    half = side // 2
    for down in (-half, half):
        for right in (-half, half):
            near = np.roll(spread, (down, right), (0, 1))
            chosen = near < best
            best = np.where(chosen, near, best)
            painted[chosen] = np.roll(mean, (down, right), (0, 1))[chosen]
    # Un trait plus sombre au creux des plumes et des poils.
    hollow = np.clip(ndimage.gaussian_filter(painted.mean(2), 4) - painted.mean(2), 0, 1)
    painted *= (1 - np.clip(hollow * 3.2, 0, 0.45))[..., None]
    return painted


def paint_images(radius):
    for image in bpy.data.images:
        if image.size[0] and image.colorspace_settings.name == 'sRGB':
            pixels = np.array(image.pixels[:], dtype='float32').reshape(image.size[1], image.size[0], 4)
            pixels[..., :3] = brushed(pixels, radius)
            image.pixels[:] = pixels.ravel()
            image.update()


def unwrapped(part):
    layers = part.data.uv_layers
    original = layers[0].name
    atlas = layers.new(name='atlas')
    layers.active = atlas
    atlas.active_render = True
    select(part)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.008)
    bpy.ops.object.mode_set(mode='OBJECT')
    return original


def baked(part, original, kind, samples=1):
    """Image de la couleur, de l'ombre des creux, de la place ou de l'orientation."""
    image = bpy.data.images.new(kind, SIZE, SIZE, float_buffer=True)
    image.colorspace_settings.name = 'Non-Color'
    for slot in part.material_slots:
        tree = slot.material.node_tree
        pictures = [
            n for n in tree.nodes
            if n.type == 'TEX_IMAGE' and n.image and n.image.colorspace_settings.name == 'sRGB'
        ]
        emission = tree.nodes.new('ShaderNodeEmission')
        if kind == 'color' and pictures:
            place = tree.nodes.new('ShaderNodeUVMap')
            place.uv_map = original
            tree.links.new(place.outputs[0], pictures[0].inputs[0])
            tree.links.new(pictures[0].outputs[0], emission.inputs[0])
        elif kind == 'color':
            plain = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
            emission.inputs[0].default_value = plain.inputs['Base Color'].default_value
        elif kind == 'shade':
            shade = tree.nodes.new('ShaderNodeAmbientOcclusion')
            shade.inputs['Distance'].default_value = 0.35
            shade.samples = 8
            tree.links.new(shade.outputs['AO'], emission.inputs[0])
        else:
            geometry = tree.nodes.new('ShaderNodeNewGeometry')
            tree.links.new(geometry.outputs['Position' if kind == 'place' else 'Normal'], emission.inputs[0])
        output = next(n for n in tree.nodes if n.type == 'OUTPUT_MATERIAL')
        tree.links.new(emission.outputs[0], output.inputs[0])
        target = tree.nodes.new('ShaderNodeTexImage')
        target.image = image
        tree.nodes.active = target
    bpy.context.scene.cycles.samples = samples
    select(part)
    bpy.ops.object.bake(type='EMIT', margin=6)
    pixels = np.array(image.pixels[:], dtype='float32').reshape(SIZE, SIZE, 4)[..., :3]
    return np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * np.maximum(pixels, 1e-6) ** (1 / 2.4) - 0.055) if kind == 'color' else pixels


def layers_of(part):
    original = unwrapped(part)
    layers = {kind: baked(part, original, kind, 8 if kind == 'shade' else 1) for kind in ('color', 'shade', 'place', 'normal')}
    for name in [layer.name for layer in part.data.uv_layers if layer.name != 'atlas']:
        part.data.uv_layers.remove(part.data.uv_layers[name])
    return layers


def step(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mixed(color, other, share):
    return color * (1 - share[..., None]) + np.array(other) * share[..., None]


def lit(color, layers, lowest):
    """Ombre des creux et lumière d'en haut, peintes dans la couleur."""
    shade = lowest + (1 - lowest) * layers['shade'].mean(2)
    sky = 0.86 + 0.14 * step(-0.8, 0.7, layers['normal'][..., 2])
    return np.clip(color * (shade * sky)[..., None], 0, 1)


def saved(part, color, name, folder):
    """Le modèle fini, avec son image. `color` : celle de l'atlas."""
    (folder / name).mkdir()
    path = folder / name / 'paint.png'
    Image.fromarray((np.clip(color[::-1], 0, 1) * 255).astype('uint8')).save(path)
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    picture = material.node_tree.nodes.new('ShaderNodeTexImage')
    picture.image = bpy.data.images.load(str(path))
    picture.image.name = 'paint'
    principled = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    principled.inputs['Roughness'].default_value = 0.9
    material.node_tree.links.new(picture.outputs[0], principled.inputs['Base Color'])
    part.data.materials.clear()
    part.data.materials.append(material)
    for polygon in part.data.polygons:
        polygon.material_index = 0
        polygon.use_smooth = True
    part.name = part.data.name = name
    select(part)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / f'{name}.glb'), use_selection=True, export_image_format='WEBP',
        export_image_quality=88, export_animations=False, export_tangents=False,
    )


FORWARD = Matrix.Rotation(math.pi / 2, 4, 'Z')


def pitched(angle):
    """Rotation qui lève le bec de `angle`."""
    return Matrix.Rotation(-angle, 4, 'Y')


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
    start('macaw_flying', folder)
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
    start('macaw_perched', folder)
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
    start('badger', folder)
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
    start('gull', folder)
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

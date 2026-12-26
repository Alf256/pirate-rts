"""Outils communs aux modèles libres : les charger, les alléger, les repeindre et les écrire.

Avec le module `bpy` de Blender 5, numpy, scipy et pillow.
"""
import math
from pathlib import Path

import bpy
import bmesh  # après bpy, qui le fournit
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy import ndimage

OUT = Path('assets/models')
SIZE = 512


def start(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    bpy.ops.import_scene.gltf(filepath=str(path))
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


def shows_its_color(material, uv):
    """La matière n'émet plus que sa couleur, lue avec les UV `uv`."""
    tree = material.node_tree
    pictures = [
        n for n in tree.nodes
        if n.type == 'TEX_IMAGE' and n.image and n.image.colorspace_settings.name == 'sRGB'
    ]
    plain = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
    link = next(iter(plain.inputs['Base Color'].links), None)
    mixed_color = link and link.from_socket
    # L'image qui donne la couleur, et non celle de l'éclat ou du relief.
    while link and link.from_node.type != 'TEX_IMAGE' and any(entry.links for entry in link.from_node.inputs):
        link = next(entry.links[0] for entry in link.from_node.inputs if entry.links)
    if link and link.from_node.type == 'TEX_IMAGE':
        pictures = [link.from_node]
    emission = tree.nodes.new('ShaderNodeEmission')
    if pictures:
        place = tree.nodes.new('ShaderNodeUVMap')
        place.uv_map = uv
        tree.links.new(place.outputs[0], pictures[0].inputs[0])
        tree.links.new(pictures[0].outputs[0], emission.inputs[0])
    elif mixed_color:
        tree.links.new(mixed_color, emission.inputs[0])
    else:
        emission.inputs[0].default_value = plain.inputs['Base Color'].default_value
    output = next(n for n in tree.nodes if n.type == 'OUTPUT_MATERIAL')
    tree.links.new(emission.outputs[0], output.inputs[0])


def encoded(pixels):
    """De la lumière aux couleurs d'une image."""
    return np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * np.maximum(pixels, 1e-6) ** (1 / 2.4) - 0.055)


def baked(part, original, kind, size, samples=1):
    """Image de la couleur, de l'ombre des creux, de la place ou de l'orientation."""
    image = bpy.data.images.new(kind, size, size, float_buffer=True)
    image.colorspace_settings.name = 'Non-Color'
    for slot in part.material_slots:
        tree = slot.material.node_tree
        if kind == 'color':
            shows_its_color(slot.material, original)
        else:
            emission = tree.nodes.new('ShaderNodeEmission')
            if kind == 'shade':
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
    pixels = np.array(image.pixels[:], dtype='float32').reshape(size, size, 4)[..., :3]
    return encoded(pixels) if kind == 'color' else pixels


def layers_of(part, size=SIZE):
    original = unwrapped(part)
    layers = {kind: baked(part, original, kind, size, 8 if kind == 'shade' else 1) for kind in ('color', 'shade', 'place', 'normal')}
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

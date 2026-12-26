"""Pièces posées au bord des routes : bordure, galet, planche, bornes et lanternes.

Usage, depuis la racine du dépôt, avec le module `bpy` de Blender 5, numpy et pillow :
    python3 tools/models/road_pieces.py dossier_des_images

Une pièce regarde +X. Le repère `lantern_*` marque la flamme de chaque lanterne. Les images
viennent de Poly Haven (CC0) : `<nom>_diff.jpg` et `<nom>_nor_gl.jpg`.
"""
import math
import random
import sys
import tempfile
from pathlib import Path

# `bpy` d'abord : il apporte les deux autres modules de Blender.
import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector, noise
from PIL import Image

OUT = Path('assets/roads/roadside.glb')
ROCK = 'coast_land_rocks_02'
WOOD = 'old_planks_02'
CELL = 512
# Coin de chaque matière dans l'atlas, en coordonnées de texture.
CELLS = {'grey': (0, 0.5), 'pale': (0.5, 0.5), 'wood': (0, 0), 'iron': (0.5, 0)}
FLAME = (1, 0.62, 0.22, 1)
GLASS = 1


def tint(image, mean, contrast, saturation):
    pixels = np.asarray(image, dtype='float32') / 255
    pixels = (pixels - pixels.mean((0, 1))) * contrast + np.array(mean)
    grey = pixels.mean(2, keepdims=True)
    return Image.fromarray((np.clip(grey + (pixels - grey) * saturation, 0, 1) * 255).astype('uint8'))


def atlas(folder, target):
    """Quatre matières dans une image, et leur relief dans une autre."""
    def part(name, kind, first, last):
        image = Image.open(folder / f'{name}_{kind}.jpg').convert('RGB')
        side = image.size[0]
        box = tuple(int(side * edge) for edge in (first, first, last, last))
        return image.crop(box).resize((CELL, CELL), Image.LANCZOS)

    colors = Image.new('RGB', (CELL * 2, CELL * 2))
    relief = Image.new('RGB', (CELL * 2, CELL * 2), (128, 128, 255))
    rock = part(ROCK, 'diff', 0.25, 0.75)
    colors.paste(tint(rock, (0.62, 0.61, 0.58), 0.8, 0.5), (0, 0))
    colors.paste(tint(rock, (0.80, 0.73, 0.61), 0.7, 0.6), (CELL, 0))
    colors.paste(tint(part(WOOD, 'diff', 0, 0.5), (0.42, 0.30, 0.20), 1, 1), (0, CELL))
    colors.paste((38, 36, 36), (CELL, CELL, CELL * 2, CELL * 2))
    for column in range(2):
        relief.paste(part(ROCK, 'nor_gl', 0.25, 0.75), (column * CELL, 0))
    relief.paste(part(WOOD, 'nor_gl', 0, 0.5), (0, CELL))
    colors.save(target / 'road_atlas.jpg', quality=90)
    relief.save(target / 'road_normal.jpg', quality=92)


def solid(target):
    material = bpy.data.materials.new('roadside')
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes['Principled BSDF']
    shader.inputs['Roughness'].default_value = 0.9
    color = nodes.new('ShaderNodeTexImage')
    color.image = bpy.data.images.load(str(target / 'road_atlas.jpg'))
    links.new(color.outputs[0], shader.inputs['Base Color'])
    relief = nodes.new('ShaderNodeTexImage')
    relief.image = bpy.data.images.load(str(target / 'road_normal.jpg'))
    relief.image.colorspace_settings.name = 'Non-Color'
    normal = nodes.new('ShaderNodeNormalMap')
    links.new(relief.outputs[0], normal.inputs['Color'])
    links.new(normal.outputs[0], shader.inputs['Normal'])
    return material


def glass():
    material = bpy.data.materials.new('glass')
    material.use_nodes = True
    shader = material.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = FLAME
    shader.inputs['Roughness'].default_value = 0.3
    shader.inputs['Emission Color'].default_value = (1, 0.5, 0.15, 1)
    shader.inputs['Emission Strength'].default_value = 0.6
    return material


def turned(mesh, angles, place):
    if angles:
        bmesh.ops.rotate(mesh, verts=mesh.verts, matrix=Euler(angles).to_matrix())
    bmesh.ops.translate(mesh, verts=mesh.verts, vec=place)
    return mesh


def box(size, place=(0, 0, 0), bevel=0.02, rough=0.0, angles=None):
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1)
    bmesh.ops.scale(mesh, vec=size, verts=mesh.verts)
    if bevel:
        bmesh.ops.bevel(mesh, geom=list(mesh.edges), offset=bevel, segments=1, affect='EDGES')
    if rough:
        shift = random.random() * 50
        for corner in mesh.verts:
            corner.co += noise.noise_vector(corner.co * 6 + Vector((shift,) * 3)) * rough
    return turned(mesh, angles, place)


def post(bottom, top, height, place=(0, 0, 0), sides=8, angles=None, rough=0.0):
    mesh = bmesh.new()
    bmesh.ops.create_cone(
        mesh, cap_ends=True, segments=sides, radius1=bottom, radius2=top, depth=height
    )
    bmesh.ops.translate(mesh, verts=mesh.verts, vec=(0, 0, height / 2))
    if rough:
        for corner in mesh.verts:
            corner.co += noise.noise_vector(corner.co * 5 + Vector((3, 9, 1))) * rough
    return turned(mesh, angles, place)


def ball(radius, size, place=(0, 0, 0), rough=0.0):
    mesh = bmesh.new()
    bmesh.ops.create_icosphere(mesh, subdivisions=2, radius=radius)
    for corner in mesh.verts:
        corner.co = Vector(a * b for a, b in zip(corner.co, size))
        corner.co += noise.noise_vector(corner.co * 9) * rough
    return turned(mesh, None, place)


class Piece:
    """Un modèle fait de morceaux, chacun déplié en boîte dans la case de sa matière."""

    def __init__(self, name):
        self.name = name
        self.mesh = bmesh.new()
        self.mesh.loops.layers.uv.new('UVMap')

    def add(self, part, cell, tile=1.6, slot=0):
        layer = part.loops.layers.uv.verify()
        shift = (random.random(), random.random())
        left, bottom = CELLS[cell]
        part.normal_update()
        for face in part.faces:
            face.smooth = True
            face.material_index = slot
            side = max(range(3), key=lambda axis: abs(face.normal[axis]))
            axes = ((1, 2), (0, 2), (0, 1))[side]
            middle = face.calc_center_median()
            base = [math.floor(middle[axis] / tile + shift[i]) for i, axis in enumerate(axes)]
            for loop in face.loops:
                u, v = (
                    min(max(loop.vert.co[axis] / tile + shift[i] - base[i], 0.01), 0.99)
                    for i, axis in enumerate(axes)
                )
                loop[layer].uv = (left + u * 0.5, bottom + v * 0.5)
        data = bpy.data.meshes.new('part')
        part.to_mesh(data)
        part.free()
        self.mesh.from_mesh(data)
        return self

    def cage(self, place, size):
        """Lanterne : fond, verre, quatre montants et toit."""
        x, y, z = place
        self.add(box((0.2 * size, 0.2 * size, 0.03 * size), place, 0.006), 'iron')
        self.add(box((0.14 * size, 0.14 * size, 0.2 * size), (x, y, z + 0.12 * size), 0), 'iron', slot=GLASS)
        for i in (-0.08, 0.08):
            for j in (-0.08, 0.08):
                self.add(box((0.022 * size, 0.022 * size, 0.22 * size), (x + i * size, y + j * size, z + 0.12 * size), 0), 'iron')
        self.add(post(0.155 * size, 0.03 * size, 0.11 * size, (x, y, z + 0.23 * size), 4, (0, 0, math.pi / 4)), 'iron')
        self.add(post(0.02 * size, 0.02 * size, 0.05 * size, (x, y, z + 0.33 * size), 6), 'iron')
        self.flame = (x, y, z + 0.12 * size)
        return self

    def finish(self, materials):
        data = bpy.data.meshes.new(self.name)
        self.mesh.to_mesh(data)
        for material in materials:
            data.materials.append(material)
        model = bpy.data.objects.new(self.name, data)
        bpy.context.collection.objects.link(model)
        if hasattr(self, 'flame'):
            mark = bpy.data.objects.new(self.name.replace('lamp', 'lantern'), None)
            mark.location = self.flame
            mark.parent = model
            bpy.context.collection.objects.link(mark)


def borne(name, stone):
    return (
        Piece(name)
        .add(box((0.3, 0.3, 0.12), (0, 0, 0.04), 0.02, 0.006), stone)
        .add(post(0.115, 0.095, 0.42, (0, 0, 0.08), 10, rough=0.004), stone)
        .add(ball(0.105, (1, 1, 0.7), (0, 0, 0.5)), stone)
    )


def pieces():
    # Pierre taillée, longue dans le sens de la route ; galet ; planche en travers.
    yield Piece('kerb').add(box((0.44, 0.16, 0.24), (0, 0, 0.03), 0.03, 0.01), 'grey')
    yield Piece('pebble').add(ball(0.1, (1.25, 1, 0.75), rough=0.018), 'pale')
    yield Piece('plank').add(box((0.27, 1.0, 0.08), (0, 0, 0.045), 0.012, 0.006), 'wood', 1.1)
    yield borne('borne_french', 'grey')
    yield borne('borne_spanish', 'pale')
    yield (
        Piece('borne_pirate')
        .add(post(0.075, 0.06, 0.62, (0, 0, -0.05), 7, (0.06, 0.03, 0), 0.012), 'wood')
        .add(post(0.085, 0.085, 0.05, (0.01, -0.02, 0.36), 8, (0.06, 0.03, 0)), 'iron')
        .add(post(0.05, 0.045, 0.42, (0.16, 0.05, -0.05), 7, (-0.1, 0.09, 0), 0.01), 'wood')
    )
    # Colonne de fer sur un dé de pierre.
    yield (
        Piece('lamp_french')
        .add(box((0.3, 0.3, 0.3), (0, 0, 0.1), 0.025, 0.006), 'grey')
        .add(post(0.05, 0.035, 1.25, (0, 0, 0.22)), 'iron')
        .add(post(0.075, 0.055, 0.08, (0, 0, 0.24)), 'iron')
        .add(post(0.05, 0.075, 0.06, (0, 0, 1.42)), 'iron')
        .add(box((0.34, 0.022, 0.022), (0, 0, 1.28), 0), 'iron')
        .cage((0, 0, 1.49), 1.25)
    )
    # Pilier de pierre claire et potence.
    yield (
        Piece('lamp_spanish')
        .add(box((0.3, 0.3, 0.2), (0, 0, 0.06), 0.025, 0.006), 'pale')
        .add(box((0.17, 0.17, 1.35), (0, 0, 0.78), 0.025, 0.005), 'pale')
        .add(box((0.24, 0.24, 0.08), (0, 0, 1.47)), 'pale')
        .add(box((0.5, 0.03, 0.035), (0.2, 0, 1.36), 0), 'iron')
        .add(box((0.26, 0.022, 0.022), (0.17, 0, 1.24), 0), 'iron')
        .add(box((0.012, 0.012, 0.1), (0.4, 0, 1.3), 0), 'iron')
        .cage((0.4, 0, 0.9), 1.15)
    )
    # Espar tordu, lanterne pendue au bout d'une branche.
    yield (
        Piece('lamp_pirate')
        .add(post(0.075, 0.055, 1.6, (0, 0, -0.05), 7, (0.05, 0.07, 0), 0.02), 'wood')
        .add(post(0.04, 0.03, 0.55, (0.02, -0.02, 1.32), 6, (0, 1.35, 0.1), 0.008), 'wood')
        .add(post(0.03, 0.03, 0.34, (0.07, -0.04, 1.14), 6, (0, 0.75, 0)), 'wood')
        .add(post(0.07, 0.07, 0.07, (0.09, -0.07, 1.32), 8, (0.05, 0.07, 0)), 'wood')
        .add(box((0.012, 0.012, 0.16), (0.5, 0.02, 1.36), 0), 'iron')
        .cage((0.5, 0.02, 0.93), 1.1)
    )


def main(folder):
    random.seed(4)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with tempfile.TemporaryDirectory() as target:
        atlas(folder, Path(target))
        materials = [solid(Path(target)), glass()]
        for piece in pieces():
            piece.finish(materials)
        OUT.parent.mkdir(exist_ok=True)
        bpy.ops.export_scene.gltf(
            filepath=str(OUT.resolve()), export_format='GLB', export_image_format='WEBP',
            export_image_quality=85, export_yup=True,
        )


if __name__ == '__main__':
    main(Path(sys.argv[1]))

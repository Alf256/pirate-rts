"""Personnages : modèles libres mis dans la pose du jeu, habillés aux couleurs de leur camp.

Usage, depuis la racine du dépôt, avec les modules de `free_models.py` :
    python3 tools/models/free_soldiers.py dossier_des_modeles
    python3 tools/models/free_townsfolk.py dossier_des_modeles
    python3 tools/models/free_captains.py dossier_des_modeles

Repère de travail : l'avant vers +X, la gauche vers +Y, le haut vers +Z, un homme haut de 1.
`soldiers.gdshader` plie les membres autour des mêmes articulations : garder `JOINTS` pareil.
"""
import math
import tempfile
from pathlib import Path

import bpy
import bmesh  # après bpy, qui le fournit
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

from PIL import Image
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

from free_models import OUT, baked, encoded, joined, lit, select, shows_its_color, step, thin, unwrapped

HEIGHT = 2.9
LARGEST_PICTURE = 1024
LIMB = {'body': 0, 'leftLeg': 1, 'rightLeg': 2, 'leftArm': 3, 'rightArm': 4, 'gun': 6, 'blade': 7, 'grenade': 8, 'head': 9, 'coat': 10, 'pike': 11}


def game(x, y, z):
    """Un point du shader, où le haut est Y et la droite Z."""
    return Vector((x, -z, y))


# Épaule, coude, poignet ; hanche, genou, cheville.
JOINTS = {
    'rightArm': [game(0.009, 0.777, 0.107), game(-0.005, 0.645, 0.140), game(0.123, 0.592, 0.111)],
    'leftArm': [game(0.009, 0.777, -0.107), game(0.012, 0.644, -0.137), game(0.055, 0.509, -0.140)],
    'rightLeg': [game(0.008, 0.505, 0.07), game(0.015, 0.265, 0.081), game(-0.002, 0.066, 0.088)],
    'leftLeg': [game(0.008, 0.505, -0.07), game(0.015, 0.265, -0.081), game(-0.002, 0.066, -0.088)],
}
# Direction des doigts, puis du pouce, pour chaque main.
HANDS = {
    'rightArm': (game(0.80, -0.58, -0.10), game(0.55, 0.80, -0.1)),
    'leftArm': (game(0.26, -0.96, 0.0), game(0.95, 0.25, 0.15)),
}
CURL = {'rightArm': 0.95, 'leftArm': 0.35}


# Ouvriers, marins et habitants : bras le long du corps, articulations de `people_joints`.
PLAIN_JOINTS = {
    'rightArm': [game(0, 0.752, 0.112), game(0.006, 0.612, 0.146), game(0.052, 0.488, 0.158)],
    'leftArm': [game(0, 0.752, -0.112), game(0.006, 0.612, -0.146), game(0.052, 0.488, -0.158)],
    'rightLeg': [game(0, 0.475, 0.058), game(0.008, 0.245, 0.066), game(-0.012, 0.062, 0.068)],
    'leftLeg': [game(0, 0.475, -0.058), game(0.008, 0.245, -0.066), game(-0.012, 0.062, -0.068)],
}
PLAIN_HANDS = {
    'rightArm': (game(0.30, -0.95, 0.0), game(0.95, 0.30, -0.1)),
    'leftArm': (game(0.30, -0.95, 0.0), game(0.95, 0.30, 0.1)),
}
PLAIN_CURL = {'rightArm': 0.9, 'leftArm': 0.6}
PLAIN_HEIGHTS = ([0, 0.317, 0.562, 0.812, 0.846, 1], [0, 0.245, 0.475, 0.752, 0.792, 1])


class Skeleton:
    """Squelette d'un modèle libre : ses os, rangés par membre du jeu."""

    def __init__(self, bones, sole, crown, heights, is_turned=False):
        """`heights` : hauteurs du modèle libre, puis celles du jeu, pour un homme haut de 1.
        `is_turned` : il regarde déjà vers +X."""
        self.is_turned = is_turned
        self.size = crown - sole
        self.sole = sole
        self.heights = heights
        self.bones = {name.rsplit('_', 1)[0]: self.place(place[None])[0] for name, place in bones.items()}

    def place(self, points):
        """Du repère du modèle à celui du jeu."""
        forward, left = (points[:, 0], points[:, 1]) if self.is_turned else (-points[:, 1], points[:, 0])
        turned = np.stack([forward, left, points[:, 2] - self.sole], 1) / self.size
        turned[:, 2] = np.interp(turned[:, 2], *self.heights)
        return turned

    def at(self, name):
        return Vector(self.bones[name])


def swing(start, end):
    return start.rotation_difference(end).to_matrix()


def frame(forward, side):
    forward = forward.normalized()
    side = (side - forward * side.dot(forward)).normalized()
    return Matrix((forward, side, forward.cross(side))).transposed()


def stretched(way, amount):
    """Allonge le long de `way`."""
    return Matrix.Identity(3) + (amount - 1) * Matrix([[a * b for b in way] for a in way])


def moved(pivot, turn, place):
    return Matrix.Translation(place) @ turn.to_4x4() @ Matrix.Translation(-pivot)


def bone_moves(skeleton, joints, hands, curl):
    """Déplacement de chaque os vers la pose du jeu, avec son membre."""
    moves = {}
    for limb, side in (('rightArm', 'r'), ('leftArm', 'l')):
        source = [skeleton.at(f'{name}_{side}') for name in ('upperarm', 'lowerarm', 'hand')]
        target = joints[limb]
        for index, names in enumerate((('upperarm', 'upperarm_twist_01'), ('lowerarm', 'lowerarm_twist_01'))):
            old, new = source[index + 1] - source[index], target[index + 1] - target[index]
            turn = swing(old, new) @ stretched(old.normalized(), new.length / old.length)
            for name in names:
                moves[f'{name}_{side}'] = (limb, moved(source[index], turn, target[index]))
        fingers = skeleton.at(f'middle_01_{side}') - source[2]
        thumb = skeleton.at(f'index_01_{side}') - skeleton.at(f'pinky_01_{side}')
        hand = moved(source[2], frame(*hands[limb]) @ frame(fingers, thumb).transposed(), target[2])
        moves[f'hand_{side}'] = (limb, hand)
        for finger in ('index', 'middle', 'ring', 'pinky', 'thumb'):
            chain = hand
            for joint in ('01', '02', '03') if f'thumb_01_{side}' in skeleton.bones else ():
                name = f'{finger}_{joint}_{side}'
                pivot = skeleton.at(name)
                axis = thumb if finger != 'thumb' else fingers
                bend = curl[limb] * (1 if finger != 'thumb' else 0.35)
                sign = -1 if side == 'l' else 1
                chain = chain @ moved(pivot, Matrix.Rotation(sign * bend, 3, axis.normalized()), pivot)
                moves[name] = (limb, chain.copy())
    for limb, side in (('rightLeg', 'r'), ('leftLeg', 'l')):
        source = [skeleton.at(f'{name}_{side}') for name in ('thigh', 'calf', 'foot')]
        target = joints[limb]
        for index, names in enumerate((('thigh', 'thigh_twist_01'), ('calf', 'calf_twist_01'))):
            old, new = source[index + 1] - source[index], target[index + 1] - target[index]
            turn = swing(old, new) @ stretched(old.normalized(), new.length / old.length)
            for name in names:
                moves[f'{name}_{side}'] = (limb, moved(source[index], turn, target[index]))
        toes = Matrix.Identity(3)
        for name in ('foot', 'ball'):
            moves[f'{name}_{side}'] = (limb, moved(source[2], toes, target[2]))
    for name in ('neck_01', 'head'):
        moves[name] = ('head', Matrix.Identity(4))
    return moves


def along(points, joints):
    """Avancée le long du membre : 0 à l'épaule, 0.5 au coude, 1 au poignet."""
    result = None
    for index in (0, 1):
        begin, end = np.array(joints[index]), np.array(joints[index + 1])
        way = end - begin
        share = np.clip(((points - begin) @ way) / (way @ way), 0, 1)
        gap = np.linalg.norm(points - begin - share[:, None] * way, axis=1)
        value = (index + share) / 2
        result = (gap, value) if result is None else (np.minimum(gap, result[0]), np.where(gap < result[0], value, result[1]))
    return np.clip(result[1], 0, 0.98)


def points_of(part):
    points = np.zeros(len(part.data.vertices) * 3, dtype='float32')
    part.data.vertices.foreach_get('co', points)
    return points.reshape(-1, 3).astype('float64')


def put(part, points):
    part.data.vertices.foreach_set('co', points.astype('float32').ravel())
    part.data.update()


def welded(part):
    """Les coutures de l'image coupent le maillage : il faut le recoudre avant de l'alléger."""
    mesh = bmesh.new()
    mesh.from_mesh(part.data)
    size = max(part.dimensions)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=size * 1e-5)
    mesh.to_mesh(part.data)
    mesh.free()


def pieces(part):
    """Numéro du morceau d'un seul tenant auquel appartient chaque point."""
    parent = np.arange(len(part.data.vertices))
    edges = np.zeros(len(part.data.edges) * 2, dtype='int32')
    part.data.edges.foreach_get('vertices', edges)
    first, second = edges.reshape(-1, 2).T
    graph = coo_matrix((np.ones(len(first)), (first, second)), shape=(len(parent), len(parent)))
    return connected_components(graph, directed=False)[1]


def kept(part, mask):
    """Ne garde que ces points."""
    mesh = bmesh.new()
    mesh.from_mesh(part.data)
    mesh.verts.ensure_lookup_table()
    bmesh.ops.delete(mesh, geom=[v for v in mesh.verts if not mask[v.index]], context='VERTS')
    mesh.to_mesh(part.data)
    mesh.free()


def loaded(path, keep=lambda name: True):
    """Les maillages d'un modèle, dans sa pose, et son squelette s'il en a un."""
    before, seen = set(bpy.data.objects), set(bpy.data.images)
    bpy.ops.import_scene.gltf(filepath=str(path))
    for image in set(bpy.data.images) - seen:
        # Un personnage tient dans 512 points : repeindre des images de 4096 prendrait des minutes.
        if image.colorspace_settings.name == 'sRGB' and max(image.size) > LARGEST_PICTURE:
            image.scale(LARGEST_PICTURE, LARGEST_PICTURE)
    imported = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    armature = next((o for o in imported if o.type == 'ARMATURE'), None)
    graph = bpy.context.evaluated_depsgraph_get()
    parts = {}
    for source in imported:
        name = source.name.split('.')[0]
        if source.type != 'MESH' or not keep(name) or name == 'Icosphere':
            continue
        evaluated = source.evaluated_get(graph)
        mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=graph)
        mesh.transform(evaluated.matrix_world)
        part = bpy.data.objects.new(name, mesh)
        for group in source.vertex_groups:
            part.vertex_groups.new(name=group.name)
        bpy.context.collection.objects.link(part)
        parts[name if name not in parts else source.name] = part
    skeleton = {bone.name: np.array((armature.matrix_world @ bone.matrix).translation) for bone in armature.pose.bones} if armature else None
    for other in imported:
        bpy.data.objects.remove(other)
    return parts, skeleton


def weights_of(part):
    """Attache de chaque point à chaque os."""
    names = [group.name.rsplit('_', 1)[0] for group in part.vertex_groups]
    weights = np.zeros((len(part.data.vertices), len(names)))
    for vertex in part.data.vertices:
        for group in vertex.groups:
            weights[vertex.index, group.group] = group.weight
    return names, weights / np.maximum(weights.sum(1, keepdims=True), 1e-6)


def remember(part, number, follow):
    """Le membre de chaque point, et combien il le suit : le shader les lit dans UV2."""
    for name, values in (('member', number), ('follow', follow)):
        layer = part.data.attributes.get(name) or part.data.attributes.new(name, 'FLOAT', 'POINT')
        layer.data.foreach_set('value', np.broadcast_to(np.asarray(values, dtype='float32'), len(part.data.vertices)).copy())


def recalled(part, name):
    values = np.zeros(len(part.data.vertices), dtype='float32')
    part.data.attributes[name].data.foreach_get('value', values)
    return values


ARMS_AND_LEGS = ('leftArm', 'rightArm', 'leftLeg', 'rightLeg')


def posed(part, names, weights, moves, joints):
    """Met le morceau dans la pose du jeu."""
    points = points_of(part)
    count = len(points)
    ones = np.concatenate([points, np.ones((count, 1))], 1)
    total = np.zeros((count, 3))
    limbs = ('body', 'head', *ARMS_AND_LEGS)
    shares = np.zeros((count, len(limbs)))
    for index, name in enumerate(names):
        weight = weights[:, index]
        if weight.any():
            limb, move = moves.get(name, ('body', Matrix.Identity(4)))
            total += weight[:, None] * (ones @ np.array(move).T)[:, :3]
            shares[:, limbs.index(limb)] += weight
    put(part, total)
    # Un point qui suit un peu un membre lui appartient : le reste va au buste.
    shares[:, 0] = 0.02
    chosen = shares.argmax(1)
    number = np.array([LIMB[limb] for limb in limbs], dtype='float64')[chosen]
    for limb in ARMS_AND_LEGS:
        mask = chosen == limbs.index(limb)
        number[mask] += along(total[mask], joints[limb])
    remember(part, number, np.where(chosen == 0, 1.0, shares[np.arange(count), chosen]))


def nearest_weights(points, bodies, count=6):
    """Attache un vêtement comme le corps qu'il couvre. `bodies` : points, os et attaches."""
    names = bodies[0][1]
    tree = cKDTree(np.concatenate([body[0] for body in bodies]))
    table = np.concatenate([body[2] for body in bodies])
    gaps, found = tree.query(points, k=count)
    share = 1 / np.maximum(gaps, 1e-4)
    share /= share.sum(1, keepdims=True)
    return names, (table[found] * share[..., None]).sum(1)


def repainted(part, change, only=None):
    """Change la couleur des images et des matières du morceau."""
    for slot in part.material_slots:
        if not only or any(word in slot.material.name for word in only):
            repainted_material(slot.material, change)


def repainted_material(material, change):
    for node in material.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image and node.image.colorspace_settings.name == 'sRGB':
            pixels = np.empty(len(node.image.pixels), dtype='float32')
            node.image.pixels.foreach_get(pixels)
            pixels = pixels.reshape(-1, 4)
            pixels[:, :3] = np.clip(change(pixels[:, :3]), 0, 1)
            node.image.pixels.foreach_set(pixels.astype('float32').ravel())
            node.image.update()
        elif node.type == 'BSDF_PRINCIPLED' and not node.inputs['Base Color'].is_linked:
            color = np.maximum(np.array([node.inputs['Base Color'].default_value[:3]]), 1e-5) ** (1 / 2.2)
            node.inputs['Base Color'].default_value = (*(np.clip(change(color), 0, 1)[0] ** 2.2), 1)


def own_images(material):
    """Des images à elle seule : la repeindre ne change plus les autres matières."""
    for node in material.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image:
            node.image = node.image.copy()


def dyed(color, contrast=1.5, test=None):
    """Teint une étoffe en gardant ses plis. `test` : seulement ces couleurs."""
    def change(pixels):
        grey = pixels.mean(1, keepdims=True)
        middle = grey.mean() if test is None else (grey[test(pixels)].mean() if test(pixels).any() else 0.5)
        cloth = np.array(color) * np.clip(1 + (grey - middle) * contrast, 0.3, 1.8)
        return cloth if test is None else np.where(test(pixels)[:, None], cloth, pixels)
    return change


def striped(part, first, second, height=0.026):
    """Tricot à rayures : en travers du buste, et en travers des bras."""
    points, member = points_of(part), recalled(part, 'member')
    limb = np.floor(member + 0.001)
    is_arm = np.isin(limb, (LIMB['leftArm'], LIMB['rightArm'])) & (recalled(part, 'follow') > 0.5)
    way = np.where(is_arm, (member - limb) * 0.28, 0.83 - points[:, 2]) / height
    layer = part.data.attributes.new('stripe', 'FLOAT', 'POINT')
    layer.data.foreach_set('value', way.astype('float32'))
    paint = bpy.data.materials.new('stripes')
    paint.use_nodes = True
    nodes, links = paint.node_tree.nodes, paint.node_tree.links
    value, part_of, ramp = nodes.new('ShaderNodeAttribute'), nodes.new('ShaderNodeMath'), nodes.new('ShaderNodeValToRGB')
    value.attribute_name = 'stripe'
    part_of.operation = 'FRACT'
    ramp.color_ramp.interpolation = 'CONSTANT'
    for element, color, place in zip(ramp.color_ramp.elements, (first, second), (0, 0.5)):
        element.position = place
        element.color = (*(c ** 2.2 for c in color), 1)
    links.new(value.outputs['Fac'], part_of.inputs[0])
    links.new(part_of.outputs[0], ramp.inputs[0])
    links.new(ramp.outputs[0], next(n for n in nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'])
    part.data.materials.clear()
    part.data.materials.append(paint)
    for polygon in part.data.polygons:
        polygon.material_index = 0


def warm(pixels):
    """Peau un peu plus hâlée."""
    return pixels * np.array([1.06, 0.97, 0.88])


def is_blue(pixels):
    return (pixels[:, 2] > pixels[:, 0] * 1.5) & (pixels[:, 2] > 0.12)


def with_scarf(color):
    """Peau hâlée ; le foulard bleu du soldat libre prend cette couleur."""
    scarf = dyed(color, 1.2, is_blue)
    return lambda pixels: np.where(is_blue(pixels)[:, None], scarf(pixels), warm(pixels))


def is_red(pixels):
    return (pixels[:, 0] > pixels[:, 2] * 1.6) & (pixels[:, 0] > pixels[:, 1] * 2)


def plain(name, color, points, faces):
    """Pièce unie faite pour le jeu. `color` : telle qu'on la voit."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], faces)
    mesh.uv_layers.new(name='UVMap')
    paint = bpy.data.materials.new(name)
    paint.use_nodes = True
    shade = next(n for n in paint.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shade.inputs['Base Color'].default_value = (*(c ** 2.2 for c in color), 1)
    mesh.materials.append(paint)
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    return part


def studs(part, color, keep=lambda middle: True):
    """Remplace chaque bouton par une petite tête de clou."""
    points, number = points_of(part), pieces(part)
    corners, faces = [], []
    for piece in range(number.max() + 1):
        cloud = points[number == piece]
        middle = cloud.mean(0)
        if len(cloud) < 8 or not keep(middle):
            continue
        reach = np.linalg.norm(cloud - middle, axis=1).max()
        axes = np.linalg.svd(cloud - middle, full_matrices=False)[2]
        out = axes[2] if axes[2][:2] @ middle[:2] > 0 else -axes[2]
        first = len(corners)
        for i in range(5):
            angle = i / 5 * math.tau
            corners.append(middle + (axes[0] * math.cos(angle) + axes[1] * math.sin(angle)) * reach * 0.9)
        corners.append(middle + out * reach * 0.6)
        faces += [(first + i, first + (i + 1) % 5, first + 5) for i in range(5)]
    return plain('studs', color, corners, faces)


def tabs(part, color):
    """Remplace chaque bouton et chaque galon par une petite plaque de sa longueur."""
    points, number = points_of(part), pieces(part)
    corners, faces = [], []
    for piece in range(number.max() + 1):
        cloud = points[number == piece]
        if len(cloud) < 4:
            continue
        middle = cloud.mean(0)
        axes = np.linalg.svd(cloud - middle, full_matrices=False)[2]
        reach = np.abs((cloud - middle) @ axes.T).max(0)
        long, wide = axes[0] * max(reach[0], 0.0055), axes[1] * max(reach[1], 0.0042)
        out = np.cross(long, wide)
        out *= (1 if out[:2] @ middle[:2] > 0 else -1) / max(np.linalg.norm(out), 1e-9)
        first = len(corners)
        corners += [middle - long - wide, middle + long - wide, middle + long + wide, middle - long + wide, middle + out * 0.006]
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    return plain('tabs', color, corners, faces)


def tidied(part):
    """Un maillage n'a que huit places pour ses UV : une seule par morceau, du même nom."""
    for other in [layer.name for layer in part.data.uv_layers][1:]:
        part.data.uv_layers.remove(part.data.uv_layers[other])
    part.data.uv_layers[0].name = 'UVMap'


def duplicate(part):
    copy = part.copy()
    copy.data = part.data.copy()
    bpy.context.collection.objects.link(copy)
    return copy


def lightened(part):
    """Copie allégée, qui garde les membres du modèle détaillé."""
    light = duplicate(part)
    thin(light, part.get('faces', len(part.data.polygons)))
    near = cKDTree(points_of(part)).query(points_of(light))[1]
    remember(light, recalled(part, 'member')[near], recalled(part, 'follow')[near])
    return light


def shown_only(*parts):
    for other in bpy.data.objects:
        other.hide_render = other not in parts


def projected(source, part, size):
    """Couleur du modèle détaillé, relevée sur la surface du modèle allégé ; `nan` là où rien n'est trouvé."""
    image = bpy.data.images.new('projected', size, size, alpha=True, float_buffer=True)
    image.colorspace_settings.name = 'Non-Color'
    image.pixels.foreach_set(np.zeros(size * size * 4, dtype='float32'))
    for slot in source.material_slots:
        shows_its_color(slot.material, 'UVMap')
    target = bpy.data.materials.new('target')
    target.use_nodes = True
    node = target.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = image
    target.node_tree.nodes.active = node
    part.data.materials.clear()
    part.data.materials.append(target)
    for polygon in part.data.polygons:
        polygon.material_index = 0
    shown_only(source, part)
    bpy.context.scene.cycles.samples = 1
    select(source, part)
    bpy.context.view_layer.objects.active = part
    bpy.ops.object.bake(
        type='EMIT', use_selected_to_active=True, cage_extrusion=0.03, max_ray_distance=0.06, margin=0,
    )
    pixels = np.array(image.pixels[:], dtype='float32').reshape(size, size, 4)
    # Un rayon perdu laisse du noir pur.
    is_found = (pixels[..., 3:] > 0.5) & (pixels[..., :3].sum(2, keepdims=True) > 1e-4)
    return np.where(is_found, encoded(pixels[..., :3]), np.nan)


def filled(color, place, is_inside):
    """Bouche les trous : sur la surface, avec le point le plus proche du corps ; autour, avec le bord de l'image."""
    color = color.copy()
    is_found = ~np.isnan(color[..., 0])
    is_hole = is_inside & ~is_found
    if is_hole.any():
        near = cKDTree(place[is_found]).query(place[is_hole])[1]
        color[is_hole] = color[is_found][near]
    outside = ndimage.distance_transform_edt(~(is_inside | is_found), return_distances=False, return_indices=True)
    return color[tuple(outside)]


def finished(parts, kits, name, size):
    """Le corps allégé et son image peinte, puis les outils, qui gardent les matières du jeu."""
    for part in (*parts, *kits):
        tidied(part)
    for kit in kits:
        kit.data.uv_layers[0].name = 'atlas'
    if not parts:
        return None, joined(kits), None
    lights = [lightened(part) for part in parts]
    print(name, *(f'{part.name}:{len(part.data.polygons)}' for part in (*lights, *kits)))
    ends = np.cumsum([0] + [len(part.data.vertices) for part in lights])
    body = joined(lights)
    body.data.normals_split_custom_set_from_vertices([(0, 0, 0)] * len(body.data.vertices))
    original = unwrapped(body)
    index = np.arange(len(body.data.vertices))
    color = np.full((size, size, 3), np.nan, dtype='float32')
    for source, start, end in zip(parts, ends, ends[1:]):
        piece = duplicate(body)
        kept(piece, (index >= start) & (index < end))
        found = projected(source, piece, size)
        color = np.where(np.isnan(found), color, found)
        bpy.data.objects.remove(piece)
        bpy.data.objects.remove(source)
    shown_only(body)
    shade, normal, place = (baked(body, original, kind, size, samples) for kind, samples in (('shade', 8), ('normal', 1), ('place', 1)))
    layers = {'shade': np.where(shade.sum(2, keepdims=True) > 0, shade, 1.0), 'normal': normal}
    color = lit(filled(color, place, np.abs(normal).sum(2) > 0), layers, 0.45)
    body.data.uv_layers.remove(body.data.uv_layers[original])
    return body, joined(kits) if kits else None, color


ATLAS = Path('assets/models/atlas.jpg')

# Modèles repris ; auteurs et licences dans le README.
REDCOAT = '98747e8ba0e547eaba65136919734bf2'
OFFICER = '434122d1a2ea47eaae83bd1efb01391f'
BEARDED = '60947a1819a1407685cb4332e894e585'
BREASTPLATE = 'bac83c715d48430c812f154100908095'
MORION = 'd16ade982443485b8e39235e12316770'
DRESS = '24db154842a84717bfecea3ace0f7cfa'
BUCCANEER = 'b622dfc0f0614080b5ea6a6ba0981db6'
LONG_COAT = '6572722ee4e545f0b3e35d19938c9e1f'

# Morceaux du soldat d'Andy Woodhead.
JACKET, TROUSERS, SHOES, HANDS_PART, HEAD, WEBBING, BUTTONS = (
    'Object_9', 'Object_11', 'Object_13', 'Object_17', 'Object_21', 'Object_23', 'Object_7',
)
HEIGHTS = ([0, 0.317, 0.562, 0.812, 0.846, 1], [0, 0.265, 0.505, 0.777, 0.814, 1])
FACES = {JACKET: 1300, TROUSERS: 800, SHOES: 360, HANDS_PART: 800, HEAD: 1300, WEBBING: 700}
GOLD = (0.86, 0.66, 0.25)
# Part des triangles qu'il faut laisser au grand habit : ses mille petits galons en prennent beaucoup.
COAT_DETAIL = 0.8
WAIST = 0.6


def smooth_turn(points, shoulder, angle, longer=1.0):
    """Baisse les manches de `angle` autour de l'épaule, sans casser le tissu."""
    turned = points.copy()
    for side in (-1, 1):
        away, high = points[:, 1] * side - shoulder[0], points[:, 2] - shoulder[1]
        share = step(-0.03, 0.05, away) * (points[:, 2] > 0.55)
        way = -angle * share
        away = away * (1 + (longer - 1) * share)
        mask = points[:, 1] * side > 0
        turned[mask, 1] = (side * (shoulder[0] + away * np.cos(way) - high * np.sin(way)))[mask]
        turned[mask, 2] = (shoulder[1] + away * np.sin(way) + high * np.cos(way))[mask]
    return turned


class Dresser:
    """Habille un personnage, morceau par morceau, puis le met dans la pose du jeu."""

    def __init__(self, folder, is_soldier=True, detail=1.0):
        """`detail` : part des triangles gardés, pour ceux qu'on voit de plus loin."""
        self.folder = folder
        self.is_soldier = is_soldier
        self.detail = detail
        self.heights = HEIGHTS if is_soldier else PLAIN_HEIGHTS
        self.joints = JOINTS if is_soldier else PLAIN_JOINTS
        self.parts, self.kits = [], []
        found, bones = loaded(folder / f'{REDCOAT}.glb')
        self.skeleton = Skeleton(bones, 0.05, 1.921, self.heights)
        self.moves = bone_moves(self.skeleton, self.joints, *((HANDS, CURL) if is_soldier else (PLAIN_HANDS, PLAIN_CURL)))
        self.found = found
        self.bodies = {}
        for name in FACES:
            put(found[name], self.skeleton.place(points_of(found[name])))
            self.bodies[name] = (points_of(found[name]), *weights_of(found[name]))
        put(found[BUTTONS], self.skeleton.place(points_of(found[BUTTONS])))

    def lighten(self, part, faces):
        """Nombre de triangles gardés à la fin. Avant, tout se fait sur le modèle détaillé."""
        part['faces'] = max(faces * self.detail, 40)

    def pose(self, part, over=(JACKET, TROUSERS, SHOES, HANDS_PART)):
        """Le vêtement suit le corps qu'il couvre."""
        names, weights = nearest_weights(points_of(part), [self.bodies[name] for name in over])
        posed(part, names, weights, self.moves, self.joints)
        self.parts.append(part)

    def lowered(self, points):
        """Des proportions du modèle libre à celles du jeu."""
        points = points.copy()
        points[:, 2] = np.interp(points[:, 2], *self.heights)
        return points

    def wear(self, name, faces=None, change=None, only=None):
        """Un morceau du soldat libre."""
        part = self.found.pop(name)
        welded(part)
        self.lighten(part, faces or FACES[name])
        if change:
            repainted(part, change, only)
        names, weights = weights_of(part)
        posed(part, names, weights, self.moves, self.joints)
        self.parts.append(part)
        return part

    def buttons(self, color=GOLD, lowest=0.6):
        part = self.found.pop(BUTTONS)
        welded(part)
        heads = studs(part, color, lambda middle: middle[2] > lowest)
        bpy.data.objects.remove(part)
        self.pose(heads, (JACKET,))

    def model(self, name, faces, keep=lambda name: True, without=()):
        """Un vêtement libre : un seul maillage, centré, haut de 1, dans l'orientation du jeu."""
        found, _ = loaded(self.folder / f'{name}.glb', keep)
        for label, part in list(found.items()):
            if any(slot.material.name.split('.')[0] in without for slot in part.material_slots):
                bpy.data.objects.remove(found.pop(label))
        part = joined(list(found.values()))
        welded(part)
        self.lighten(part, faces)
        points = points_of(part)
        low, high = points.min(0), points.max(0)
        points = (points - [(low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]]) / (high[2] - low[2])
        put(part, np.stack([-points[:, 1], points[:, 0], points[:, 2]], 1))
        return part

    def on_head(self, part, scale, place):
        put(part, points_of(part) * scale + np.array(place))
        remember(part, LIMB['head'], 1.0)
        self.parts.append(part)

    def kerchief(self, color):
        """Fichu noué sur la nuque."""
        profile = [(0.056, -0.075), (0.061, -0.04), (0.0615, -0.005), (0.054, 0.028), (0.036, 0.050), (0.001, 0.058)]
        part = turned_shape('kerchief', color, profile, 18, 1.2)
        points = points_of(part)
        # Dégage le visage, et descend sur la nuque.
        front = step(-0.02, 0.05, points[:, 0])
        points[:, 2] = np.where(front > 0, np.maximum(points[:, 2], front * 0.012 - 0.075 * (1 - front)), points[:, 2])
        put(part, points + np.array([-0.004, 0, 0.946]))
        remember(part, LIMB['head'], 1.0)
        self.parts.append(part)

    def dress(self, bodice, apron, skirt):
        """Robe de paysanne et son tablier. La jupe suit un peu chaque jambe."""
        found, _ = loaded(self.folder / f'{DRESS}.glb', lambda name: name.startswith('CLOTHES'))
        part = next(iter(found.values()))
        welded(part)
        number, points = pieces(part), points_of(part)
        low, high = (np.array([points[number == piece, 2].min() for piece in range(3)]), np.array([points[number == piece, 2].max() for piece in range(3)]))
        cloth = part.data.materials[0]
        part.data.materials.clear()
        order = [int(high.argmax()), int(np.argsort(low)[1]), int(low.argmin())]
        for color in (bodice, apron, skirt):
            part.data.materials.append(cloth.copy())
        for slot, color in zip(part.material_slots, (bodice, apron, skirt)):
            for node in slot.material.node_tree.nodes:
                if node.type == 'TEX_IMAGE' and node.image:
                    node.image = node.image.copy()
            repainted_material(slot.material, dyed(color, 0.7))
        for polygon in part.data.polygons:
            polygon.material_index = order.index(int(number[polygon.vertices[0]]))
        self.lighten(part, 2400)
        points = (points_of(part) - [0.007, -0.027, 0]) * 0.985 / 1.584
        points = np.stack([-points[:, 1], points[:, 0] * 0.92, points[:, 2]], 1)
        put(part, self.lowered(smooth_turn(points, (0.100, 0.790), 0.74)))
        self.pose(part, (JACKET, HANDS_PART))
        points, member = points_of(part), recalled(part, 'member')
        is_skirt = (points[:, 2] < 0.56) & (np.abs(points[:, 1]) < 0.19)
        share = 0.62 * step(0.46, 0.12, points[:, 2]) * step(0.0, 0.05, np.abs(points[:, 1]))
        leg = np.where(points[:, 1] > 0, LIMB['leftLeg'], LIMB['rightLeg'])
        remember(part, np.where(is_skirt, leg, member), np.where(is_skirt, share, recalled(part, 'follow')))

    def chemise(self, color):
        """Manches de la chemise, sous une robe à manches courtes."""
        part = self.wear(JACKET, 420, dyed(color, 0.5))
        limb = np.floor(recalled(part, 'member') + 0.001)
        kept(part, np.isin(limb, (LIMB['leftArm'], LIMB['rightArm'])) & (recalled(part, 'follow') > 0.9))

    def under_shirt(self, color):
        """Chemise entière, resserrée au buste pour tenir sous un gilet."""
        part = self.wear(JACKET, 900, dyed(color, 0.5))
        limb = np.floor(recalled(part, 'member') + 0.001)
        points = points_of(part)
        away = step(0.115, 0.085, np.abs(points[:, 1])) * ~np.isin(limb, (LIMB['leftArm'], LIMB['rightArm'])) * step(0.80, 0.77, points[:, 2])
        points[:, 0] *= 1 - 0.28 * away
        points[:, 1] *= 1 - 0.10 * away
        # Dans le dos, elle passe derrière le gilet, épaules comprises.
        points[:, 0] += 0.040 * step(0.122, 0.098, np.abs(points[:, 1])) * step(0.0, -0.03, points[:, 0]) * step(0.86, 0.82, points[:, 2])
        put(part, points)
        # Son pan sortirait de la culotte.
        kept(part, (points[:, 2] > 0.555) | (np.abs(points[:, 1]) > 0.105))

    def under_skirt(self):
        """Sous une jupe on ne voit que le bas des jambes, et les pas sont plus courts."""
        for part in self.parts:
            member, follow = recalled(part, 'member'), recalled(part, 'follow')
            is_leg = np.isin(np.floor(member + 0.001), (LIMB['leftLeg'], LIMB['rightLeg']))
            remember(part, member, np.where(is_leg, follow * 0.55, follow))
            kept(part, ~is_leg | (points_of(part)[:, 2] < 0.27))

    def cowl(self, color):
        """Capuchon rabattu autour du cou."""
        part = turned_shape('cowl', color, [(0.125, 0.742), (0.118, 0.775), (0.096, 0.808), (0.080, 0.832), (0.066, 0.826), (0.058, 0.795)], 12)
        points = points_of(part)
        points[:, 0] = points[:, 0] * 0.85 - 0.022 - 0.02 * step(0.0, -0.08, points[:, 0])
        put(part, points)
        remember(part, 0, 0.0)
        self.parts.append(part)

    def finer_face(self, hair):
        """Visage plus étroit du bas, et cheveux ramenés sur la nuque sous la coiffe."""
        for part in self.parts:
            is_head = np.floor(recalled(part, 'member') + 0.001) == LIMB['head']
            points = points_of(part)
            low = step(0.915, 0.845, points[:, 2]) * step(0.800, 0.830, points[:, 2]) * is_head
            points[:, 1] *= 1 - 0.17 * low
            points[:, 0] -= 0.006 * low * step(0.03, 0.06, points[:, 0])
            put(part, points)
        self.kerchief(hair)
        bun = turned_shape('bun', hair, [(0.002, -0.026), (0.020, -0.016), (0.026, 0.0), (0.020, 0.016), (0.002, 0.026)], 9)
        put(bun, points_of(bun) + np.array([-0.082, 0, 0.900]))
        remember(bun, LIMB['head'], 1.0)
        self.parts.append(bun)

    def beard(self, skin=None):
        """Tête barbue, à la place de celle du soldat."""
        # Sans les mèches transparentes, que le jeu ne sait pas montrer.
        part = self.model(BEARDED, 1500, lambda name: True, ('Head_Hair_blinn1',))
        points = points_of(part)
        kept(part, (points[:, 2] > 0.2) & (np.abs(points[:, 1]) < 0.27))
        if skin:
            repainted(part, skin)
        self.on_head(part, 0.236, (-0.004, 0, 0.764))

    def morion(self):
        self.under_hat()
        part = self.model(MORION, 700)
        repainted(part, lambda pixels: pixels * 0 + np.array((0.60, 0.61, 0.62)))
        self.on_head(part, (0.150, 0.150, 0.150), (-0.004, 0, 0.905))

    def under_hat(self, line=0.925):
        """Tasse le haut du crâne et les cheveux, qui perceraient la coiffe."""
        for part in self.parts:
            points = points_of(part)
            is_over = (np.floor(recalled(part, 'member') + 0.001) == LIMB['head']) & (points[:, 2] > line)
            points[is_over] = [0, 0, line] + (points[is_over] - [0, 0, line]) * [0.92, 0.92, 0.7]
            put(part, points)

    def tricorne(self, size=0.215, high=0.95, **colors):
        self.under_hat()
        for part in tricorne(size, (0.0, 0, high), **colors):
            remember(part, LIMB['head'], 1.0)
            self.parts.append(part)

    def plume(self, color, high=0.985):
        """Plume d'autruche piquée à gauche du tricorne, qui retombe vers l'arrière."""
        part = plume(color)
        put(part, points_of(part) + np.array([0.035, 0.068, high]))
        remember(part, LIMB['head'], 1.0)
        self.parts.append(part)

    def cape(self, color, lining, length=0.52, is_ragged=False):
        """Cape jetée sur les épaules, ouverte devant."""
        for part in cape(color, lining, length, is_ragged):
            remember(part, LIMB['body'], 1.0)
            self.parts.append(part)

    def straw_hat(self, high=0.945, color=(0.86, 0.72, 0.45), band=(0.45, 0.2, 0.12)):
        self.under_hat()
        for part in straw_hat(high, color, band):
            remember(part, LIMB['head'], 1.0)
            self.parts.append(part)

    def breastplate(self, size=1.0):
        part = self.model(BREASTPLATE, 1700)
        repainted(part, lambda pixels: pixels * 1.35 + 0.08)
        put(part, self.lowered(points_of(part) * [0.4 * 1.2 * size, 0.4 * 1.04 * size, 0.4] + [-0.014, 0, 0.485]))
        remember(part, 0, 1.0)
        self.parts.append(part)

    def skirted(self, part, below=WAIST, is_leg=None):
        """Les pans suivent la jambe qui les pousse, au lieu de se coller à elle."""
        high = points_of(part)[:, 2]
        self.pose(part)
        member, follow = recalled(part, 'member'), recalled(part, 'follow')
        arms = np.isin(np.floor(member + 0.001), (LIMB['leftArm'], LIMB['rightArm']))
        pans = (high < below) & ~arms
        if is_leg is not None:
            pans &= ~is_leg
        points = points_of(part)
        remember(part, np.where(pans, LIMB['coat'], np.where(~arms & (is_leg is None or ~is_leg), 0, member)), np.where(pans, 1.0, follow))
        put(part, points)

    def officer(self, coat, white=(0.88, 0.84, 0.76), gold=GOLD, has_epaulettes=True, boots=None, faces=3200):
        """Grand habit galonné, culotte et bottes."""
        keep = {'Object_4', 'Object_5', 'Object_6'} | ({'Object_8', 'Object_9', 'Object_10'} if has_epaulettes else set())
        found, _ = loaded(self.folder / f'{OFFICER}.glb', keep.__contains__)
        faces_of = {'Object_4': 1100, 'Object_5': 1300, 'Object_6': 600, 'Object_8': 500, 'Object_9': 200, 'Object_10': 60}
        for name, part in found.items():
            welded(part)
            number = pieces(part)
            points = points_of(part)
            points = (points - [0.023, -0.2155, -0.046]) / 14.434
            points = np.stack([-points[:, 1], points[:, 0], points[:, 2]], 1)
            top = np.full(number.max() + 1, -1.0)
            np.maximum.at(top, number, points[:, 2])
            is_boot = top[number] < 0.30
            if name == 'Object_8':
                # Des épaulettes, seules la frange et la plaque se voient en jeu.
                large = np.isin(number, np.argsort(-np.bincount(number))[[0, 1, -1, -2]])
                kept(part, large)
                points, is_boot = points[large], is_boot[large]
            points *= [0.98, 0.95, 1.035]
            points = smooth_turn(points, (0.105, 0.755), 0.44, 1.13)
            put(part, points)
            repainted(part, dyed(coat, 1), ('Black',))
            repainted(part, dyed(gold, 1), ('Gold', 'Badge'))
            repainted(part, dyed(white, 1), ('White',))
            layer = part.data.attributes.new('boot', 'FLOAT', 'POINT')
            layer.data.foreach_set('value', is_boot.astype('float32'))
            if boots:
                self.split_boots(part, boots if name == 'Object_5' else None)
            self.lighten(part, faces_of[name] * max(COAT_DETAIL / self.detail, 1))
            is_boot = recalled(part, 'boot') > 0.5
            part.data.attributes.remove(part.data.attributes['boot'])
            if name == 'Object_6':
                self.pose(part, (JACKET, TROUSERS))
            else:
                self.skirted(part, WAIST, is_boot)

    def long_coat(self, coat, facing, waistcoat, breeches=(0.86, 0.83, 0.75), cravat=(0.90, 0.88, 0.82), gold=GOLD, without=()):
        """Justaucorps ouvert sur un gilet, à larges parements, et culotte serrée au genou.
        `without` : pièces laissées de côté, comme la chemise sous une cuirasse ; sans habit,
        la chemise devient un gilet, à passer sur `under_shirt`.

        Son modèle n'a pas de squelette : on lui en donne un.
        """
        found, _ = loaded(self.folder / f'{LONG_COAT}.glb')
        parts = {}
        for part in found.values():
            points = points_of(part)
            put(part, np.stack([-points[:, 1], points[:, 0], points[:, 2]], 1) / LONG_COAT_HEIGHT)
            kind = part.data.materials[0].name.split('.')[0].removeprefix('mat_')
            if kind == 'trim':
                low, high = points[:, 2].min(), points[:, 2].max()
                # Son tricorne laisse la place à celui du jeu.
                kind = 'hat' if low > 175 else 'cravat' if low > 140 else 'tabs'
            parts.setdefault(kind, []).append(part)
        for hat in parts.pop('hat'):
            bpy.data.objects.remove(hat)
        trims = joined(parts['tabs'])
        welded(trims)
        parts['tabs'] = [tabs(trims, gold)]
        bpy.data.objects.remove(trims)
        skeleton = Skeleton(LONG_COAT_BONES, 0, 1, LONG_COAT_HEIGHTS, is_turned=True)
        moves = bone_moves(skeleton, self.joints, HANDS if self.is_soldier else PLAIN_HANDS, {'rightArm': 0, 'leftArm': 0})
        colors = {'coat': (coat, 1.0), 'shirt': (cravat, 0.8), 'breeches': (breeches, 0.8), 'cravat': (cravat, 0.3)}
        for kind, faces in (('breeches', 400), ('shirt', 430), ('coat', 1700), ('cravat', 160), ('tabs', None)):
            part = parts[kind][0]
            if kind in without:
                bpy.data.objects.remove(part)
                continue
            if kind in colors:
                welded(part)
                material = part.data.materials[0] = part.data.materials[0].copy()
                own_images(material)
                plain_cloth = material.copy()
                own_images(plain_cloth)
                repainted_material(material, dyed(*colors[kind]))
            # Trop allégée, la culotte finit en pointe au-dessus du genou.
            least = 0.8 if kind == 'breeches' else 0
            self.lighten(part, faces * max(1, least / self.detail) if faces else len(part.data.polygons) / self.detail)
            if kind == 'shirt' and 'coat' not in without:
                # Sous l'habit, la chemise ne montre que son devant, son col et ses manchettes.
                x, y, z = points_of(part).T
                kept(part, (x > 0.012) & (np.abs(y) < 0.085) | (z > 0.885) & (np.abs(y) < 0.045) | (forearm(points_of(part)) > 0.62))
            elif kind == 'shirt':
                # Ses manches sont vides entre l'épaule et le poignet : il n'en reste qu'un gilet.
                kept(part, np.abs(points_of(part)[:, 1]) < 0.092)
            names, weights = rigged(points_of(part), LONG_COAT_BONES)
            is_cuff = forearm(points_of(part)) > 0.30
            put(part, skeleton.place(points_of(part)))
            posed(part, names, weights, moves, self.joints)
            member, follow = recalled(part, 'member'), recalled(part, 'follow')
            limb = np.floor(member + 0.001)
            is_arm = np.isin(limb, (LIMB['leftArm'], LIMB['rightArm']))
            if kind == 'coat':
                self.second_color(part, plain_cloth, facing, is_arm & is_cuff)
            elif kind == 'shirt':
                self.second_color(part, plain_cloth, waistcoat, ~is_arm | ('coat' in without))
            if kind != 'breeches':
                # Les pans se balancent d'une pièce, sans se coller aux jambes.
                is_pan = ~is_arm & (points_of(part)[:, 2] < WAIST)
                remember(part, np.where(is_arm, member, np.where(is_pan, LIMB['coat'], 0)), np.where(is_arm, follow, 1.0))
            self.parts.append(part)

    def headscarf(self, color):
        """Foulard serré sur le crâne, noué sur la nuque, dont les deux bouts pendent."""
        self.under_hat(0.915)
        profile = [(0.0625, -0.022), (0.0645, -0.012), (0.0635, 0.004), (0.057, 0.021), (0.043, 0.034), (0.022, 0.041), (0.001, 0.043)]
        cloth = turned_shape('headscarf', color, profile, 18, 1.12)
        points = points_of(cloth)
        # Plus bas sur la nuque que sur le front, avec un pli ou deux.
        points[:, 2] += (0.016 * step(0.0, 0.05, points[:, 0]) - 0.034 * step(0.02, -0.06, points[:, 0])) * step(0.015, -0.015, points[:, 2])
        points[:, 2] += 0.0035 * np.sin(np.arctan2(points[:, 1], points[:, 0]) * 7)
        put(cloth, points)
        knot = turned_shape('knot', color, [(0.004, -0.012), (0.014, 0.0), (0.004, 0.012)], 7)
        put(knot, points_of(knot) + np.array([-0.076, 0, -0.045]))
        ends, faces = [], []
        for side in (-1, 1):
            first = len(ends)
            ends += [(-0.080, side * 0.004, -0.043), (-0.100, side * 0.034, -0.082), (-0.106, side * 0.016, -0.118), (-0.092, side * 0.004, -0.088)]
            faces += [(first, first + 1, first + 2, first + 3), (first + 3, first + 2, first + 1, first)]
        for part in (cloth, knot, plain('ends', color, ends, faces)):
            put(part, points_of(part) + np.array([-0.004, 0, 0.937]))
            remember(part, LIMB['head'], 1.0)
            self.parts.append(part)

    def bonnet(self, color, profile, slouch=0.0, frills=0.0):
        """Coiffe d'une pièce, plus basse sur la nuque. `slouch` : son fond retombe vers l'arrière ;
        `frills` : son bord est froncé."""
        self.under_hat(0.915)
        part = turned_shape('bonnet', color, profile, 18, 1.12)
        points = points_of(part)
        angle = np.arctan2(points[:, 1], points[:, 0])
        edge = step(0.0, -0.012, points[:, 2])
        points[:, :2] *= (1 + frills * edge * np.sin(angle * 9))[:, None]
        points[:, 2] -= 0.034 * step(0.03, -0.06, points[:, 0]) * step(0.020, -0.015, points[:, 2])
        if frills:
            # Dégage le visage.
            points[:, 2] += 0.022 * step(0.02, 0.05, points[:, 0]) * step(0.030, -0.010, points[:, 2])
        fall = step(0.010, 0.060, points[:, 2])
        points[:, 0] -= slouch * fall
        points[:, 1] += slouch * 0.35 * fall
        points[:, 2] -= slouch * 0.55 * fall * step(0.0, -0.06, points[:, 0])
        put(part, points + np.array([-0.004, 0, 0.937]))
        remember(part, LIMB['head'], 1.0)
        self.parts.append(part)

    def apron(self, color, high=0.70, low=0.33):
        """Tablier tendu sur le devant, de la poitrine aux genoux. Son bas suit un peu chaque jambe."""
        skin, across, points = self.skin(), 9, []
        hips = 0.53
        heights = [high, (high + hips) / 2, hips, (hips + low) / 2, low]
        for row, height in enumerate(heights):
            spread = (0.55, 0.85, 1.05, 0.92, 0.85)[row]
            for i in range(across):
                angle = (i / (across - 1) * 2 - 1) * spread
                way = Vector((math.cos(angle), math.sin(angle), 0))
                place = skin.ray_cast(Vector((0, 0, max(height, hips))) + way * 0.5, -way)[0]
                reach = Vector((place.x, place.y, 0)).length if place else 0.10
                # Tendu d'un bord à l'autre : les revers du gilet ne le percent pas.
                reach = max(reach, 0.098 * math.cos(angle) ** 0.5)
                points.append(way * (reach + 0.018 + 0.16 * max(hips - height, 0)) + Vector((0, 0, height)))
        faces = [
            (r * across + i, (r + 1) * across + i, (r + 1) * across + i + 1, r * across + i + 1)
            for r in range(len(heights) - 1) for i in range(across - 1)
        ]
        part = plain('apron', color, points, faces)
        middle = part.data.polygons[0]
        if middle.normal.x < 0:
            part.data.flip_normals()
        points = points_of(part)
        share = 0.62 * step(0.50, 0.30, points[:, 2]) * step(0.0, 0.05, np.abs(points[:, 1]))
        leg = np.where(points[:, 1] > 0, LIMB['leftLeg'], LIMB['rightLeg'])
        is_low = points[:, 2] < 0.50
        remember(part, np.where(is_low, leg, 0), np.where(is_low, share, 1.0))
        self.parts.append(part)

    def sash(self, color, high=None, wide=0.024):
        """Ceinture d'étoffe nouée sur la hanche."""
        high = high or (0.530 if self.is_soldier else 0.565)
        skin, around, points = self.skin(), 26, []
        for edge in (-wide, -wide * 0.3, wide * 0.4, wide):
            for i in range(around):
                way = Vector((math.cos(i / around * math.tau), math.sin(i / around * math.tau), 0))
                place = skin.ray_cast(Vector((0, 0, high + edge)) + way * 0.5, -way)[0]
                reach = min(Vector((place.x, place.y, 0)).length if place else 0.10, 0.15)
                points.append(way * (reach + 0.008 - 0.004 * abs(edge) / wide) + Vector((0, 0, high + edge)))
        part = plain('sash', color, points, rings(around, 3))
        loose = plain('sash_end', color, [(0.060, 0.105, high), (0.085, 0.080, high), (0.092, 0.088, high - 0.13), (0.068, 0.118, high - 0.15)], [(0, 1, 2, 3), (3, 2, 1, 0)])
        for piece, member in ((part, 0), (loose, LIMB['coat'])):
            remember(piece, member, 1.0)
            self.parts.append(piece)

    def stock(self, color=(0.90, 0.88, 0.82)):
        """Col de toile noué haut, qui ferme l'encolure de l'habit."""
        part = turned_shape('stock', color, [(0.066, -0.030), (0.054, -0.012), (0.050, 0.014), (0.044, 0.018)], 14, 1.05)
        put(part, points_of(part) + np.array([-0.010, 0, 0.815]))
        remember(part, 0, 1.0)
        self.parts.append(part)

    def second_color(self, part, material, color, where):
        """Teint autrement les faces dont tous les points sont dans `where`."""
        repainted_material(material, dyed(color, 1.0))
        part.data.materials.append(material)
        for polygon in part.data.polygons:
            if all(where[v] for v in polygon.vertices):
                polygon.material_index = 1

    def stockings(self, color=(0.88, 0.86, 0.80)):
        """Bas tendus, du genou à la cheville."""
        around, profile = 9, ((0.0, 0.034), (0.18, 0.037), (0.38, 0.039), (0.62, 0.031), (0.85, 0.023), (1.05, 0.022))
        for limb in ('leftLeg', 'rightLeg'):
            knee, ankle = (np.array(joint) for joint in self.joints[limb][1:])
            points = [
                knee + (ankle - knee) * share + np.array([math.cos(i / around * math.tau) * wide * 1.08 - 0.004, math.sin(i / around * math.tau) * wide, 0])
                for share, wide in profile for i in range(around)
            ]
            part = plain('stocking', color, points, [face[::-1] for face in rings(around, len(profile) - 1)])
            remember(part, LIMB[limb] + along(points_of(part), self.joints[limb]), 1.0)
            self.parts.append(part)

    def baldric(self, color, side=1, wide=0.015):
        """Baudrier de buffle tendu sur l'habit, de l'épaule `side` à la hanche opposée."""
        skin = self.skin()
        high, low = Vector((0, side * 0.075, 0.80)), Vector((0, -side * 0.125, 0.545))
        up, front = (high - low).normalized(), Vector((1, 0, 0))
        across, middle = up.cross(front), (high + low) / 2
        around, points = 30, []
        for edge in (-wide, wide):
            reach = []
            for i in range(around):
                angle = i / around * math.tau
                way = up * math.cos(angle) + front * math.sin(angle)
                place = skin.ray_cast(middle + across * edge + way * 0.5, -way)[0]
                reach.append((place - middle - across * edge).dot(way) if place else 0.12)
            # Tendu : il passe d'une bosse à l'autre sans suivre les plis.
            reach = np.maximum(reach, ndimage.uniform_filter1d(ndimage.maximum_filter1d(reach, 3, mode='wrap'), 3, mode='wrap')) + 0.005
            for i in range(around):
                angle = i / around * math.tau
                points.append(middle + across * edge + (up * math.cos(angle) + front * math.sin(angle)) * reach[i])
        faces = [(i, (i + 1) % around, around + (i + 1) % around, around + i) for i in range(around)]
        part = plain('baldric', color, points, faces)
        # Côté visible vers l'extérieur.
        face = part.data.polygons[0]
        if face.normal.dot(face.center - middle) < 0:
            part.data.flip_normals()
        remember(part, 0, 1.0)
        self.parts.append(part)

    def split_boots(self, part, color):
        """Des bottes d'une autre couleur que l'habit."""
        if color is None:
            return
        is_boot = recalled(part, 'boot') > 0.5
        material = part.data.materials[0].copy()
        shade = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        shade.inputs['Base Color'].default_value = (*(c ** 2.2 for c in color), 1)
        part.data.materials.append(material)
        for polygon in part.data.polygons:
            if is_boot[polygon.vertices[0]]:
                polygon.material_index = len(part.data.materials) - 1

    def buccaneer(self, faces=4200):
        """Colosse torse nu et tatoué. Son modèle n'a pas de squelette : on lui en donne un."""
        found, _ = loaded(self.folder / f'{BUCCANEER}.glb', lambda name: name != 'Object_4')
        size, low, middle = 20.867, -0.653, (0.403, 0.968)
        for part in found.values():
            welded(part)
            points = (points_of(part) - [middle[0], middle[1], low]) / size
            put(part, points)
        clothes = found['Object_6']
        points, number = points_of(clothes), pieces(clothes)
        top = np.full(number.max() + 1, -1.0)
        np.maximum.at(top, number, points[:, 2])
        near_fist = np.linalg.norm(points - BUCCANEER_BONES['fist_r'], axis=1)
        gap = np.full(number.max() + 1, 9.0)
        np.minimum.at(gap, number, near_fist)
        # Le sabre part : ceux du jeu le remplacent.
        kept(clothes, ~((top[number] > 0.74) | (gap[number] < 0.05)))
        part = joined(list(found.values()))
        self.lighten(part, faces)
        names, weights = rigged(points_of(part), BUCCANEER_BONES)
        # Ceinture et foulard pendent près de la main gauche : ils ne la suivent pas.
        number = pieces(part)
        is_arm = np.array([name.startswith(('upperarm', 'lowerarm', 'hand')) for name in names])
        pull = np.bincount(number, weights[:, is_arm].sum(1)) / np.bincount(number)
        is_loose = (pull[number] < 0.5) & (np.bincount(number)[number] < len(number) / 4)
        weights[np.ix_(is_loose, is_arm)] = 0
        weights /= weights.sum(1, keepdims=True)
        skeleton = Skeleton(BUCCANEER_BONES, 0.055, 0.731, BUCCANEER_HEIGHTS)
        put(part, skeleton.place(points_of(part)))
        joints = {limb: list(points) for limb, points in self.joints.items()}
        for limb, side in (('rightArm', -1), ('leftArm', 1)):
            for index, wider in ((0, 0.062), (1, 0.045)):
                joints[limb][index] = joints[limb][index] + Vector((0, side * wider, 0))
        for limb, side in (('rightLeg', -1), ('leftLeg', 1)):
            joints[limb][0] = joints[limb][0] + Vector((0, side * 0.02, -0.065))
        moves = bone_moves(skeleton, joints, {
            'rightArm': (game(0.80, -0.58, -0.10), game(0.55, 0.80, -0.1)),
            'leftArm': (game(0.26, -0.96, 0.0), game(0.95, 0.25, 0.15)),
        }, CURL)
        posed(part, names, weights, moves, joints)
        self.parts.append(part)

    def kit(self, path, name):
        """Armes et outils faits pour le jeu, pris dans le modèle de `kits.js`."""
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path))
        found = [o for o in bpy.data.objects if o not in before]
        part = next(o for o in found if o.type == 'MESH' and o.name.split('.')[0] == name)
        part.parent = None
        for other in found:
            if other is not part:
                bpy.data.objects.remove(other)
        part.matrix_world = Matrix.Identity(4)
        mesh = part.data
        corners = np.zeros(len(mesh.loops), dtype='int32')
        mesh.loops.foreach_get('vertex_index', corners)
        second = np.zeros(len(mesh.loops) * 2, dtype='float32')
        mesh.uv_layers[1].data.foreach_get('uv', second)
        member = np.zeros(len(mesh.vertices))
        member[corners] = np.round(1 - second[1::2], 3)
        put(part, points_of(part) / HEIGHT)
        remember(part, member, 1.0)
        mesh.uv_layers.remove(mesh.uv_layers[1])
        self.kits.append(part)

    def skin(self):
        """Surface du buste habillé, sans les bras ni la tête."""
        points, faces = [], []
        for part in self.parts:
            is_arm = np.isin(np.floor(recalled(part, 'member') + 0.001), (LIMB['leftArm'], LIMB['rightArm'], LIMB['head']))
            faces += [[v + len(points) for v in f.vertices] for f in part.data.polygons if not any(is_arm[v] for v in f.vertices)]
            points += points_of(part).tolist()
        return BVHTree.FromPolygons(points, faces)

    def straps(self, depth, color=(0.55, 0.45, 0.30)):
        """Bretelles de corde qui tiennent une charge à `depth` derrière le dos, tendues sur le buste."""
        skin = self.skin()

        def touched(start, way):
            place = skin.ray_cast(Vector(start), Vector(way))[0]
            return place - Vector(way) * 0.008 if place else None
        for side in (-1, 1):
            line = [Vector((depth + 0.06, side * 0.05, 0.63)), Vector((depth + 0.06, side * 0.05, 0.79))]
            line.append(touched((-0.01, side * 0.062, 1.2), (0, 0, -1)))
            line += [touched((0.6, side * (0.066 + 0.03 * share), 0.785 - 0.15 * share), (-1, 0, 0)) for share in (0, 0.25, 0.5, 0.75, 1)]
            line.append(touched((0.0, side * 0.5, 0.62), (0, -side, 0)))
            part = rope([place for place in line if place], 0.0065, color)
            remember(part, 0, 1.0)
            self.parts.append(part)

    def sit(self, joints):
        """À appeler avant d'habiller : tout prendra cette pose."""
        self.joints = joints
        self.moves = bone_moves(self.skeleton, joints, HANDS, {'rightArm': 0.95, 'leftArm': 0.95})

    def seated(self, depth):
        """Assis au bord d'un quai : les jambes ne marchent plus, les hanches descendent de `depth`."""
        for part in self.parts:
            member = recalled(part, 'member')
            is_leg = np.isin(np.floor(member + 0.001), (LIMB['leftLeg'], LIMB['rightLeg']))
            remember(part, np.where(is_leg, 0, member), np.where(is_leg, 1, recalled(part, 'follow')))
            put(part, points_of(part) - [0, 0, depth])

    def done(self, name, size):
        if not self.is_soldier:
            # Ouvriers et marins n'ont ni tête ni pans à part : leurs numéros sont ceux d'outils.
            for part in self.parts:
                member = recalled(part, 'member')
                is_apart = member >= LIMB['head'] - 0.001
                remember(part, np.where(is_apart, 0, member), np.where(is_apart, 1, recalled(part, 'follow')))
        for unused in self.found.values():
            bpy.data.objects.remove(unused)
        return finished(self.parts, self.kits, name, size)


# Articulations du boucanier, relevées sur son modèle haut de 1 avec son sabre levé.
BUCCANEER_BONES = {name: np.array(place) for name, place in {
    'spine_01_0': (0, 0, 0.31), 'spine_02_0': (0, 0, 0.45), 'neck_01_0': (-0.01, -0.03, 0.575), 'head_0': (-0.015, -0.04, 0.61), 'crown_0': (-0.015, -0.04, 0.73),
    'upperarm_r_0': (-0.115, -0.02, 0.56), 'lowerarm_r_0': (-0.180, -0.130, 0.560), 'hand_r_0': (-0.205, -0.195, 0.600), 'fist_r': (-0.212, -0.225, 0.625),
    'upperarm_l_0': (0.126, 0.01, 0.56), 'lowerarm_l_0': (0.195, 0.035, 0.455), 'hand_l_0': (0.250, 0.005, 0.385), 'fist_l': (0.275, -0.012, 0.345),
    'thigh_r_0': (-0.050, -0.01, 0.287), 'calf_r_0': (-0.118, -0.085, 0.225), 'foot_r_0': (-0.145, -0.085, 0.095), 'toe_r': (-0.16, -0.15, 0.065),
    'thigh_l_0': (0.050, 0.0, 0.287), 'calf_l_0': (0.080, 0.015, 0.205), 'foot_l_0': (0.093, 0.075, 0.095), 'toe_l': (0.12, 0.02, 0.065),
    'middle_01_r_0': (-0.212, -0.225, 0.625), 'index_01_r_0': (-0.205, -0.22, 0.655), 'pinky_01_r_0': (-0.205, -0.22, 0.595),
    'middle_01_l_0': (0.275, -0.012, 0.345), 'index_01_l_0': (0.262, -0.035, 0.36), 'pinky_01_l_0': (0.275, 0.02, 0.345),
}.items()}
BUCCANEER_HEIGHTS = ([0, 0.06, 0.25, 0.345, 0.75, 0.8, 1], [0, 0.066, 0.265, 0.44, 0.777, 0.82, 1])


# Articulations du justaucorps, relevées sur son modèle, bras écartés, tourné vers +X.
LONG_COAT_HEIGHT = 183.0
LONG_COAT_BONES = {name: np.array(place) / LONG_COAT_HEIGHT for name, place in {
    'spine_01_0': (0, 0, 92), 'spine_02_0': (0, 0, 120), 'neck_01_0': (-3, 0, 163), 'head_0': (-1, 0, 171), 'crown_0': (0, 0, 183),
    'upperarm_r_0': (-3, -17, 155), 'lowerarm_r_0': (-2, -26.5, 135), 'hand_r_0': (8, -35.5, 111), 'fist_r': (12, -38, 102),
    'upperarm_l_0': (-3, 17, 155), 'lowerarm_l_0': (-2, 26.5, 135), 'hand_l_0': (8, 35.5, 111), 'fist_l': (12, 38, 102),
    'thigh_r_0': (0, -9, 92), 'calf_r_0': (0, -9, 53), 'foot_r_0': (-2, -9, 9), 'toe_r': (12, -10, 3),
    'thigh_l_0': (0, 9, 92), 'calf_l_0': (0, 9, 53), 'foot_l_0': (-2, 9, 9), 'toe_l': (12, 10, 3),
    'middle_01_r_0': (12, -38, 102), 'index_01_r_0': (15, -36, 104), 'pinky_01_r_0': (9, -39, 103),
    'middle_01_l_0': (12, 38, 102), 'index_01_l_0': (15, 36, 104), 'pinky_01_l_0': (9, 39, 103),
}.items()}
LONG_COAT_HEIGHTS = ([0, 0.29, 0.503, 0.847, 0.89, 1], [0, 0.265, 0.505, 0.777, 0.814, 1])


def forearm(points):
    """Avancée du coude, 0, au poignet, 1, d'un point du justaucorps ; -1 loin des bras."""
    result = np.full(len(points), -1.0)
    for side, sign in (('r', -1), ('l', 1)):
        elbow, wrist = LONG_COAT_BONES[f'lowerarm_{side}_0'], LONG_COAT_BONES[f'hand_{side}_0']
        way = wrist - elbow
        share = ((points - elbow) @ way) / (way @ way)
        gap = np.linalg.norm(points - elbow - share[:, None] * way, axis=1)
        near = (gap < 0.085) & (points[:, 1] * sign > 0.12)
        result[near] = share[near]
    return result


def rigged(points, bones):
    """Attache chaque point aux os les plus proches, comptés selon leur épaisseur."""
    chains = [
        ('spine_01', 'spine_01_0', 'spine_02_0', 0.13), ('spine_02', 'spine_02_0', 'neck_01_0', 0.14),
        ('neck_01', 'neck_01_0', 'head_0', 0.05), ('head', 'head_0', 'crown_0', 0.07),
    ]
    for side in 'rl':
        chains += [
            (f'upperarm_{side}', f'upperarm_{side}_0', f'lowerarm_{side}_0', 0.050), (f'lowerarm_{side}', f'lowerarm_{side}_0', f'hand_{side}_0', 0.045),
            (f'hand_{side}', f'hand_{side}_0', f'fist_{side}', 0.045), (f'thigh_{side}', f'thigh_{side}_0', f'calf_{side}_0', 0.065),
            (f'calf_{side}', f'calf_{side}_0', f'foot_{side}_0', 0.05), (f'foot_{side}', f'foot_{side}_0', f'toe_{side}', 0.045),
        ]
    weights = []
    for _, begin, end, thick in chains:
        way = bones[end] - bones[begin]
        share = np.clip(((points - bones[begin]) @ way) / (way @ way), 0, 1)
        gap = np.linalg.norm(points - bones[begin] - share[:, None] * way, axis=1)
        weights.append((thick / np.maximum(gap, thick * 0.3)) ** 7)
    weights = np.stack(weights, 1)
    return [chain[0] for chain in chains], weights / weights.sum(1, keepdims=True)


def tricorne(size, place, felt=(0.10, 0.11, 0.14), trim=(0.88, 0.85, 0.75), cockade=((0.9, 0.88, 0.8), (0.12, 0.2, 0.55))):
    """Une pointe vers l'avant, trois bords relevés, un galon et une cocarde."""
    def edge(angle, share):
        lobe = (0.5 - 0.5 * math.cos(3 * angle)) ** 0.75
        front = 1 + 0.10 * max(0, math.cos(angle))
        reach = 0.5 + share * 0.66 * front * (1 - lobe) + lobe * (0.17 * math.sin(min(1, share * 1.35) * math.pi / 2) + 0.05 * share)
        high = (1 - lobe) * (0.02 + 0.10 * share ** 2) + lobe * (0.46 * share ** 1.25 - 0.03 * math.sin(share * math.pi))
        return Vector((reach * math.cos(angle), reach * math.sin(angle), high))

    around, rows = 42, 4
    brim = [edge(i / around * math.tau, j / rows) for j in range(rows + 1) for i in range(around)]
    parts = [plain('brim', felt, brim, rings(around, rows))]
    profile = [(0.51, 0), (0.50, 0.12), (0.475, 0.26), (0.41, 0.36), (0.28, 0.42), (0.02, 0.45)]
    parts.append(turned_shape('crown', felt, profile, 20, 1.06))
    if trim:
        parts.append(rope([edge(i / around * math.tau, 1) for i in range(around)], 0.032, trim))
    at = edge(math.radians(62), 0.55)
    out = Vector((at.x, at.y, -0.10)).normalized()
    turn = out.to_track_quat('Z', 'Y')
    for radius, color, lift in ((0.13, cockade[0], 0.05), (0.08, cockade[1], 0.065)):
        disc = [at + out * lift + turn @ Vector((radius * math.cos(i / 9 * math.tau), radius * math.sin(i / 9 * math.tau), 0)) for i in range(9)]
        parts.append(plain('cockade', color, [*disc, at + out * (lift + 0.02)], [(i, (i + 1) % 9, 9) for i in range(9)]))
    for part in parts:
        put(part, points_of(part) * size / 2 + np.array(place))
    return parts


def plume(color):
    """Deux lames croisées, dentelées, le long d'une courbe."""
    count = 13
    points, faces = [], []
    for blade in range(2):
        first = len(points)
        for i in range(count):
            share = i / (count - 1)
            angle = 0.35 + share * 2.5
            middle = np.array([-0.012 + 0.105 * (math.cos(angle) - 1), 0.010 + 0.03 * share, 0.085 * math.sin(angle)])
            wide = 0.030 * math.sin(math.pi * min(1, 0.12 + share * 0.95)) * (1 if i % 2 else 0.72)
            out = np.array([math.cos(angle), 0, math.sin(angle)]) if blade else np.array([0, 1, 0])
            points += [middle - out * wide, middle + out * wide]
        faces += [(first + 2 * i, first + 2 * i + 1, first + 2 * i + 3, first + 2 * i + 2) for i in range(count - 1)]
    return plain('plume', color, points, faces)


def cape(color, lining, length, is_ragged):
    """L'étoffe et sa doublure, un peu en dessous. De l'épaule droite à la gauche, par le dos."""
    around, rows, top = 26, 9, 0.822
    parts = []
    for name, paint, inside in (('cape', color, 0.0), ('lining', lining, 0.006)):
        points = []
        for j in range(rows + 1):
            down = j / rows
            for i in range(around + 1):
                turn = i / around * 2 - 1
                angle = math.pi + turn * math.radians(104 - 22 * down)
                fold = 0.013 * down * math.cos(turn * 15)
                deep, wide = 0.096 + 0.175 * down + fold - inside, 0.150 + 0.115 * down ** 0.8 + fold - inside
                # Le col tombe des épaules, puis l'étoffe pend.
                slope = 0.045 * abs(math.sin(angle)) ** 2 * (1 - down)
                hem = 0.05 * (math.sin(i * 2.4) * math.sin(i * 1.1 + 1)) * down ** 4 if is_ragged else 0
                points.append((deep * math.cos(angle) - 0.004, wide * math.sin(angle), top - slope - length * down + hem))
        width = around + 1
        faces = [
            (j * width + i, j * width + i + 1, (j + 1) * width + i + 1, (j + 1) * width + i) for j in range(rows) for i in range(around)
        ]
        parts.append(plain(name, paint, points, faces))
    return parts


def rings(around, rows):
    return [
        (j * around + i, j * around + (i + 1) % around, (j + 1) * around + (i + 1) % around, (j + 1) * around + i)
        for j in range(rows) for i in range(around)
    ]


def turned_shape(name, color, profile, around, long=1.0):
    points = [
        (radius * math.cos(i / around * math.tau) * long, radius * math.sin(i / around * math.tau), high)
        for radius, high in profile for i in range(around)
    ]
    return plain(name, color, points, rings(around, len(profile) - 1))


def rope(line, radius, color, sides=4):
    """Cordon fermé qui suit `line`."""
    count = len(line)
    corners = []
    for i in range(count):
        way = (line[(i + 1) % count] - line[i - 1]).normalized()
        side = way.cross(Vector((0, 0, 1))).normalized()
        other = way.cross(side)
        corners += [line[i] + (side * math.cos(k / sides * math.tau) + other * math.sin(k / sides * math.tau)) * radius for k in range(sides)]
    faces = [
        (i * sides + k, i * sides + (k + 1) % sides, (i + 1) % count * sides + (k + 1) % sides, (i + 1) % count * sides + k)
        for i in range(count) for k in range(sides)
    ]
    return plain('rope', color, corners, faces)


def straw_hat(high, color, band):
    profile = [(0.126, -0.012), (0.123, -0.004), (0.092, 0.002), (0.062, 0.004), (0.060, 0.045), (0.046, 0.058), (0.001, 0.061)]
    crown = turned_shape('straw', color, profile, 22, 1.08)
    points = points_of(crown)
    points[:, 2] += 0.007 * np.sin(np.arctan2(points[:, 1], points[:, 0]) * 2 + 0.6) * step(0.09, 0.126, np.hypot(points[:, 0], points[:, 1]))
    put(crown, points)
    ribbon = turned_shape('ribbon', band, [(0.0625, 0.006), (0.0622, 0.020)], 22, 1.08)
    for part in (crown, ribbon):
        put(part, points_of(part) + np.array([-0.002, 0, high]))
    return [crown, ribbon]


def packed(part, place, size):
    """Range les UV d'un morceau dans sa case de l'image."""
    layer = part.data.uv_layers['atlas'].data
    flat = np.zeros(len(layer) * 2, dtype='float32')
    layer.foreach_get('uv', flat)
    flat = (flat.reshape(-1, 2) * size + place).astype('float32')
    layer.foreach_set('uv', flat.ravel())


def exported(figures, name, side, out, material_name):
    """Écrit les personnages dans un seul fichier : leurs images côte à côte, celle des outils au-dessus."""
    columns = math.ceil(math.sqrt(len(figures)))
    rows = math.ceil(len(figures) / columns)
    wide, high = columns * side, rows * side
    tools = min(wide, 512)
    size = np.array([wide, high + tools])
    picture = np.zeros((high + tools, wide, 3))
    sheet = Image.open(ATLAS).convert('RGB').resize((tools, tools), Image.LANCZOS)
    picture[high:, :tools] = np.asarray(sheet)[::-1] / 255
    parts = []
    for index, (part, kit, color, places) in enumerate(figures):
        row, column = divmod(index, columns)
        if color is not None:
            picture[row * side:(row + 1) * side, column * side:(column + 1) * side] = color
            packed(part, np.array([column, row]) * side / size, side / size)
        if kit:
            packed(kit, np.array([0, high]) / size, tools / size)
            part = joined([part, kit] if part else [kit])
        corners = np.zeros(len(part.data.loops), dtype='int32')
        part.data.loops.foreach_get('vertex_index', corners)
        member, follow = recalled(part, 'member'), recalled(part, 'follow')
        # L'export retourne l'axe vertical des UV.
        limb = part.data.uv_layers.new(name='limb')
        limb.data.foreach_set('uv', np.stack([follow[corners], 1 - member[corners]], 1).ravel())
        for other in ('member', 'follow', 'stripe'):
            if other in part.data.attributes:
                part.data.attributes.remove(part.data.attributes[other])
        for other in list(part.data.color_attributes):
            part.data.color_attributes.remove(other)
        part.data.materials.clear()
        put(part, points_of(part) * HEIGHT)
        part.data.validate(clean_customdata=False)
        for number, (label, x, z) in enumerate(places):
            # Deux personnages pareils partagent leur maillage.
            copy = part.copy() if number else part
            if number:
                bpy.context.collection.objects.link(copy)
            copy.name = label
            copy.location = game(x, 0, z)
            parts.append(copy)
        part.data.name = places[0][0]
    path = out / 'paint.png'
    Image.fromarray((np.clip(picture[::-1], 0, 1) * 255).astype('uint8')).save(path)
    material = bpy.data.materials.new(material_name)
    material.use_nodes = True
    node = material.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = bpy.data.images.load(str(path))
    node.image.name = 'paint'
    shade = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    material.node_tree.links.new(node.outputs[0], shade.inputs['Base Color'])
    for part in parts:
        if part.data.materials:
            continue
        part.data.materials.append(material)
        for polygon in part.data.polygons:
            polygon.material_index = 0
            polygon.use_smooth = True
    select(*parts)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / f'{name}.glb'), use_selection=True, export_image_format='WEBP',
        export_image_quality=88, export_animations=False, export_tangents=False,
    )


def build(name, figures, folder, kits, side, material_name, **options):
    """Un fichier de personnages. `figures` : pour chacun, sa tenue, ses outils et ses places [nom, x, z]."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    finished_figures = []
    for index, (dress, tool, places) in enumerate(figures):
        dresser = Dresser(folder, **options)
        dress(dresser)
        if tool:
            dresser.kit(kits, tool)
        finished_figures.append((*dresser.done(f'{name}_{index}', side), places))
        # Sinon les images de tous les modèles libres s'accumulent : 3 Go pour huit personnages.
        del dresser
        bpy.data.orphans_purge(do_recursive=True)
    with tempfile.TemporaryDirectory() as made:
        exported(finished_figures, name, side, Path(made), material_name)

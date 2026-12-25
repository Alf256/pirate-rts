"""Refait la pierre, sauvage et en carrière, et la roche des montagnes en vrai calcaire.

Usage, depuis la racine du dépôt, avec numpy et pillow :
    python3 tools/models/quarry.py modeles_de_chatgpt dossier_des_images

La carrière garde la grue, les outils et le sol du modèle de ChatGPT (PR 158) : ses
gradins et sa dalle sont remplacés par une paroi taillée bloc par bloc, à poser contre
la montagne. La pierre sauvage perd aussi sa dalle, contre des rochers éboulés. Les images viennent de Poly Haven (CC0), en 1K : `<nom>_Diffuse.jpg`,
`<nom>_nor_gl.jpg`, `<nom>_arm.jpg` et `<nom>_Displacement.jpg`.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

QUARRY_ROCK = 'marble_cliff_04'
MOUNTAIN_ROCK = 'marble_cliff_01'
# Unités de modèle couvertes par une image.
TILE = 13.0
# Cases de l'atlas de ChatGPT qui montrent de la pierre : gradins, blocs et gravats.
STONE_CELLS = {(0, 1), (1, 1)}
# Une pièce de pierre plus haute que cela est un gradin.
LARGEST_BLOCK = 0.9
# Avancée et hauteur de chaque gradin, du sol vers la montagne.
BENCHES = [(0.4, 1.7), (-1.5, 3.6), (-3.5, 5.7), (-5.4, 7.9)]
BACK = -9.5
BEVEL = 0.09
# Rang de la roche dans les images de sols.
ROCK_LAYER = 4


def read_model(path):
    data = open(path, 'rb').read()
    length = struct.unpack('<I', data[12:16])[0]
    model = json.loads(data[20:20 + length])
    binary = data[28 + length:]
    kinds = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
    widths = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}

    def view(index):
        chunk = model['bufferViews'][index]
        start = chunk.get('byteOffset', 0)
        return binary[start:start + chunk['byteLength']]

    def values(index):
        accessor = model['accessors'][index]
        width = widths[accessor['type']]
        return np.frombuffer(
            view(accessor['bufferView']), kinds[accessor['componentType']],
            accessor['count'] * width, accessor.get('byteOffset', 0),
        ).reshape(-1, width)

    return model, view, values


def pieces_of(points, faces):
    """Numéro de la pièce de chaque triangle : ceux qui se touchent vont ensemble."""
    _, welded = np.unique(np.round(points, 4), axis=0, return_inverse=True)
    corners = welded.ravel()[faces]
    label = np.arange(corners.max() + 1)
    while True:
        lowest = label[corners].min(axis=1)
        before = label.copy()
        for side in range(3):
            np.minimum.at(label, corners[:, side], lowest)
        if (label == before).all():
            return label[corners[:, 0]]


def box_uv(points, normals):
    """Projection par la face la plus proche : la roche n'est jamais étirée."""
    side = np.abs(normals).argmax(axis=1)
    x, y, z = points.T
    u = np.where(side == 0, z, x)
    v = np.where(side == 1, z, -y)
    return np.stack([u, v], axis=1) / TILE


def cut_block(low, high):
    """Bloc aux arêtes cassées, en triangles séparés pour garder des faces nettes."""
    low, high = np.array(low), np.array(high)
    middle, half = (low + high) / 2, (high - low) / 2
    bevel = min(BEVEL, half.min() * 0.5)
    corners = {}
    for sign in np.ndindex(2, 2, 2):
        way = np.array(sign) * 2 - 1
        for axis in range(3):
            inner = half - bevel
            inner[axis] = half[axis]
            corners[(*sign, axis)] = middle + way * inner
    triangles = []

    def add(*ring):
        for i in range(1, len(ring) - 1):
            triangle = np.array([ring[0], ring[i], ring[i + 1]])
            normal = np.cross(triangle[1] - triangle[0], triangle[2] - triangle[0])
            if normal @ (triangle.mean(axis=0) - middle) < 0:
                triangle = triangle[::-1]
            triangles.append(triangle)

    for axis in range(3):
        a, b = [other for other in range(3) if other != axis]
        for end in range(2):
            def at(i, j, face=axis, side=end):
                sign = [0, 0, 0]
                sign[face], sign[a], sign[b] = side, i, j
                return corners[(*sign, axis)]
            add(at(0, 0), at(1, 0), at(1, 1), at(0, 1))
        # Arêtes parallèles à cet axe.
        for i, j in np.ndindex(2, 2):
            def edge(along, face):
                sign = [0, 0, 0]
                sign[axis], sign[a], sign[b] = along, i, j
                return corners[(*sign, face)]
            add(edge(0, a), edge(1, a), edge(1, b), edge(0, b))
    for sign in np.ndindex(2, 2, 2):
        add(*[corners[(*sign, axis)] for axis in range(3)])
    return triangles


def carved_wall():
    """Gradins taillés bloc par bloc, plus étroits en montant, avec des blocs déjà partis."""
    chance = np.random.default_rng(154)
    triangles = []
    for rank, (front, top) in enumerate(BENCHES):
        floor = -1.0 if rank == 0 else BENCHES[rank - 1][1] - 0.6
        left, right = -7.6 + rank * 0.25, 7.6 - rank * 0.2
        x = left
        while x < right - 0.4:
            width = min(chance.uniform(1.6, 3.0), right - x)
            if right - x - width < 0.9:
                width = right - x
            face = front - chance.uniform(0.0, 0.45)
            height = top + chance.uniform(-0.12, 0.12)
            if chance.random() < 0.3:
                # Le bloc du haut a été emporté : il reste une marche.
                step = height - chance.uniform(0.7, 1.0)
                triangles += cut_block((x, floor, face - 1.1), (x + width, step, face))
                face -= 1.1
            triangles += cut_block((x, floor, BACK), (x + width, height, face))
            x += width
    # Blocs détachés, posés sur les gradins.
    for x, y, z, size in [(3.6, 1.7, -0.6, 0.8), (-5.6, 3.6, -2.5, 0.7), (0.9, 5.7, -4.6, 0.7)]:
        triangles += cut_block((x, y - 0.1, z), (x + size * 1.3, y + size * 0.8, z + size * 0.8))
    return flat(triangles)


def flat(triangles):
    """Points et normales de triangles séparés : chaque face garde ses arêtes."""
    points = np.array(triangles).reshape(-1, 3)
    normals = np.cross(points[1::3] - points[::3], points[2::3] - points[::3])
    normals /= np.linalg.norm(normals, axis=1, keepdims=True)
    return points, np.repeat(normals, 3, axis=0)


def boulder(chance, center, size):
    """Rocher anguleux : une sphère coupée par des plans tirés au hasard."""
    rings, sides = 9, 14
    ways = np.array([
        [np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)]
        for a in np.linspace(0.0, np.pi, rings) for b in np.linspace(0.0, 2 * np.pi, sides + 1)
    ])
    cuts = chance.normal(size=(16, 3))
    cuts /= np.linalg.norm(cuts, axis=1, keepdims=True)
    depths = chance.uniform(0.62, 0.95, 16)
    reach = np.min(np.where(ways @ cuts.T > 0.05, depths / np.maximum(ways @ cuts.T, 0.05), 1.0), axis=1)
    points = (center + ways * reach[:, None] * size).reshape(rings, sides + 1, 3)
    points[:, -1] = points[:, 0]
    triangles = []
    for i, j in np.ndindex(rings - 1, sides):
        a, b, c, d = points[i, j], points[i, j + 1], points[i + 1, j + 1], points[i + 1, j]
        triangles += [ring for ring, is_open in (((a, b, c), i > 0), ((a, c, d), i < rings - 2)) if is_open]
    return triangles


def fallen_rocks():
    """Éboulis au pied de la paroi, des plus gros rochers aux plus petits."""
    chance = np.random.default_rng(161)
    triangles = []
    for x, z, size in [
        (-1.6, -4.6, 3.4), (2.6, -4.4, 2.9), (-5.2, -4.0, 2.3), (5.6, -3.4, 1.9), (0.4, -1.9, 1.7),
        (-3.4, -1.3, 1.3), (3.4, -0.9, 1.1), (-5.9, -0.6, 0.9), (5.4, 0.3, 0.8), (1.6, 1.0, 0.7),
    ]:
        stretch = np.array([1.15, chance.uniform(0.85, 1.15), 0.95]) * size
        triangles += boulder(chance, np.array([x, size * 0.35, z]), stretch)
    return flat(triangles)


def limestone(image, warmth, light=1.0):
    """Moins d'ocre : la même roche claire pour la carrière et la montagne."""
    color = np.asarray(image.convert('RGB'), np.float32)
    grey = color.mean(axis=2, keepdims=True)
    color = (grey + (color - grey) * warmth) * light
    return Image.fromarray(np.clip(color, 0, 255).astype(np.uint8))


def jpeg(image, quality=88):
    stream = io.BytesIO()
    image.save(stream, 'JPEG', quality=quality)
    return stream.getvalue()


def write_model(path, name, parts, materials, images):
    """`parts` : positions, normales, UV et indices, un groupe par matière."""
    binary, views, accessors, primitives = b'', [], [], []

    def store(data):
        nonlocal binary
        views.append({'buffer': 0, 'byteOffset': len(binary), 'byteLength': len(data)})
        binary += data + b'\0' * (-len(data) % 4)
        return len(views) - 1

    for rank, (points, normals, uv, index) in enumerate(parts):
        attributes = {}
        for key, values in (('POSITION', points), ('NORMAL', normals), ('TEXCOORD_0', uv)):
            accessors.append({
                'bufferView': store(values.astype(np.float32).tobytes()), 'componentType': 5126,
                'count': len(values), 'type': 'VEC%d' % values.shape[1],
            })
            if key == 'POSITION':
                accessors[-1]['min'] = points.min(axis=0).astype(float).tolist()
                accessors[-1]['max'] = points.max(axis=0).astype(float).tolist()
            attributes[key] = len(accessors) - 1
        accessors.append({
            'bufferView': store(index.astype(np.uint32).tobytes()), 'componentType': 5125,
            'count': index.size, 'type': 'SCALAR',
        })
        primitives.append({
            'attributes': attributes, 'indices': len(accessors) - 1, 'material': rank,
        })
    model = {
        'asset': {'version': '2.0', 'generator': 'quarry.py'},
        'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': name}],
        'meshes': [{'name': name, 'primitives': primitives}],
        'materials': materials,
        'samplers': [{'magFilter': 9729, 'minFilter': 9987}],
        'textures': [{'sampler': 0, 'source': rank} for rank in range(len(images))],
        'images': [
            {'name': key, 'mimeType': kind, 'bufferView': store(data)} for key, kind, data in images
        ],
        'bufferViews': views, 'accessors': accessors,
    }
    model['buffers'] = [{'byteLength': len(binary)}]
    text = json.dumps(model, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    with open(path, 'wb') as file:
        file.write(struct.pack('<III', 0x46546C67, 2, 28 + len(text) + len(binary)))
        file.write(struct.pack('<II', len(text), 0x4E4F534A) + text)
        file.write(struct.pack('<II', len(binary), 0x004E4942) + binary)


def rebuild(name, source, folder, rock, shape, tone):
    """Garde ce qui n'est pas de la pierre, et remplace le reste par `shape`."""
    model, view, values = read_model(f'{source}/{name}.glb')
    atlas = model['meshes'][0]['primitives'][0]
    points, normals, uv = (
        values(atlas['attributes'][key]) for key in ('POSITION', 'NORMAL', 'TEXCOORD_0')
    )
    faces = values(atlas['indices']).reshape(-1, 3)
    piece = pieces_of(points, faces)
    kept, stones = [], []
    for number in np.unique(piece):
        mine = faces[piece == number]
        cell = tuple(np.floor(uv[mine].reshape(-1, 2).mean(axis=0) * 4).astype(int))
        size = np.ptp(points[mine].reshape(-1, 3), axis=0)
        if cell not in STONE_CELLS:
            kept.append(mine)
        elif size.max() <= LARGEST_BLOCK * 1.4 and not (size[0] > 1.25 and points[mine][..., 0].min() > 4.0):
            stones.append(mine)
    kept, stones = np.concatenate(kept).ravel(), np.concatenate(stones).ravel()
    rock_points = np.concatenate([shape[0], points[stones]])
    rock_normals = np.concatenate([shape[1], normals[stones]])
    used, order = np.unique(kept, return_inverse=True)
    parts = [
        (points[used], normals[used], uv[used], order.ravel()),
        (rock_points, rock_normals, box_uv(rock_points, rock_normals), np.arange(len(rock_points))),
    ]
    old = model['materials'][0]
    maps = [
        old['normalTexture']['index'], old['pbrMetallicRoughness']['baseColorTexture']['index'],
        old['pbrMetallicRoughness']['metallicRoughnessTexture']['index'],
    ]
    images = []
    for key, index in zip(('resource_normal', 'resource_atlas', 'resource_orm'), maps):
        image = model['images'][model['textures'][index]['source']]
        images.append((key, image['mimeType'], view(image['bufferView'])))
    rock = f'{folder}/{rock}'
    images += [
        ('quarry_normal', 'image/jpeg', jpeg(Image.open(f'{rock}_nor_gl.jpg').convert('RGB'))),
        ('quarry_albedo', 'image/jpeg', jpeg(limestone(Image.open(f'{rock}_Diffuse.jpg'), *tone))),
        ('quarry_orm', 'image/jpeg', jpeg(Image.open(f'{rock}_arm.jpg').convert('RGB'))),
    ]
    materials = [{
        'name': name, 'doubleSided': first == 0,
        'normalTexture': {'index': first, 'scale': 0.5 if first == 0 else 1.0},
        'pbrMetallicRoughness': {
            'baseColorTexture': {'index': first + 1},
            'metallicRoughnessTexture': {'index': first + 2},
        },
    } for name, first in (('Resource atlas', 0), ('Quarry limestone', 3))]
    write_model(f'assets/v3/models/{name}.glb', name, parts, materials, images)
    print(name, sum(part[3].size for part in parts) // 3, 'triangles')


def paint_mountains(folder):
    """La roche des montagnes : couleur, puis hauteur, rugosité et occlusion."""
    rock = f'{folder}/{MOUNTAIN_ROCK}'
    color = limestone(Image.open(f'{rock}_Diffuse.jpg'), 0.45)
    height = np.asarray(Image.open(f'{rock}_Displacement.jpg').convert('L'), np.float32)
    height = (height - height.min()) / np.ptp(height) * 255
    occlusion, roughness, _ = Image.open(f'{rock}_arm.jpg').convert('RGB').split()
    surface = Image.merge('RGB', (Image.fromarray(height.astype(np.uint8)), roughness, occlusion))
    # Les données sont enregistrées sans perte, comme avant.
    for name, layer, lossless in (('ground', color, False), ('ground_surface', surface, True)):
        path = f'assets/world/{name}.webp'
        sheet = Image.open(path).convert('RGB')
        size = sheet.width
        sheet.paste(layer.resize((size, size), Image.LANCZOS), (0, ROCK_LAYER * size))
        sheet.save(path, quality=92, lossless=lossless)


if __name__ == '__main__':
    models, images_folder = sys.argv[1:]
    rebuild('stone_built', models, images_folder, QUARRY_ROCK, carved_wall(), (0.9, 0.84))
    rebuild('stone_wild', models, images_folder, MOUNTAIN_ROCK, fallen_rocks(), (0.45, 1.0))
    paint_mountains(images_folder)

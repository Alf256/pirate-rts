"""Plants des champs en vraie géométrie : maïs, blé et gerbe. numpy seul.

    python3 tools/models/field_plants.py

Écrit `assets/models/corn_plants.glb` et `wheat_plants.glb`, trois plants chacun, et
`wheat_sheaf.glb`. `FieldPlants` les plante dans les rangs. COLOR : la teinte mûre, et 0,75 en
transparence pour un épi, qui vient en dernier. UV2.x : la hauteur dans le plant, pour le vent.
"""
import json, math, os, struct
import numpy as np

FOLDER = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'models')
RANDOM = np.random.default_rng(5)
between = lambda low, high: RANDOM.uniform(low, high)


def ink(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


class Plant:
    def __init__(self):
        self.points, self.colors, self.marks = [], [], []

    def tri(self, a, b, c, ca, cb, cc, mark=1.0):
        self.points += [a, b, c]
        self.colors += [ca, cb, cc]
        self.marks += [mark] * 3

    def leaf(self, root, yaw, length, width, lift, droop, dark, light, parts=3, peak=0.35):
        """Feuille qui monte puis retombe, en ruban."""
        along = np.array([math.cos(yaw), 0, math.sin(yaw)])
        side = np.array([-along[2], 0.25, along[0]])
        spot, angle, before = np.array(root, float), lift, None
        for i in range(parts + 1):
            t = i / parts
            wide = width * (min(1, t / peak) ** 0.6 if t < peak else (1 - (t - peak) / (1 - peak)) ** 0.8) + 0.003
            if i == 0:
                wide = width * 0.35
            color = dark + (light - dark) * t
            now = (spot + side * wide, spot - side * wide, np.minimum(color * 1.12, 1), color * 0.8)
            if before:
                a, b, ca, cb = before
                self.tri(a, b, now[1], ca, cb, now[3])
                if i < parts:
                    self.tri(a, now[1], now[0], ca, now[3], now[2])
            before = now
            spot = spot + (along * math.cos(angle) + np.array([0, math.sin(angle), 0])) * length / parts
            angle -= droop / parts

    def rod(self, a, b, thick, thin, low, high, sides=3):
        a, b = np.array(a, float), np.array(b, float)
        axis = (b - a) / np.linalg.norm(b - a)
        u = np.cross(axis, [0.3, 0.1, 1])
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        ring = [u * math.cos(i * math.tau / sides) + v * math.sin(i * math.tau / sides) for i in range(sides + 1)]
        for i in range(sides):
            shade = 0.8 + 0.2 * math.sin(i * 2.0)
            p, q = ring[i], ring[i + 1]
            self.tri(a + p * thick, a + q * thick, b + q * thin, low * shade, low, high)
            self.tri(a + p * thick, b + q * thin, b + p * thin, low * shade, high, high * shade)

    def ear(self, a, b, radius, low, high, sides=3):
        """Épi : deux pointes, renflé au premier tiers."""
        a, b = np.array(a, float), np.array(b, float)
        axis = (b - a) / np.linalg.norm(b - a)
        u = np.cross(axis, [0.3, 0.1, 1])
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        middle, tip = a + (b - a) * 0.36, np.minimum(high * 1.12, 1)
        ring = [middle + (u * math.cos(i * math.tau / sides) + v * math.sin(i * math.tau / sides)) * radius for i in range(sides + 1)]
        for i in range(sides):
            self.tri(a, ring[i + 1], ring[i], low, high * 0.94, high, 0.75)
            self.tri(ring[i], ring[i + 1], b, high, high * 0.94, tip, 0.75)


def corn():
    plant = Plant()
    dark, light, height = ink('1d4512'), ink('5f9426'), between(0.88, 1.0)
    plant.rod((0, 0, 0), (between(-0.03, 0.03), height, between(-0.03, 0.03)), 0.022, 0.012, ink('5c7a2c'), ink('a7b552'))
    turn = between(0, 6)
    for i in range(7):
        u = i / 6
        plant.leaf((0, height * (0.12 + 0.78 * u), 0), turn + i * math.pi + between(-0.35, 0.35),
                   between(0.42, 0.5) * (1 - 0.35 * abs(u - 0.45)), 0.07, 1.05 + 0.15 * u, 2.2 - 0.5 * u, dark * (0.85 + 0.3 * u), light)
    for i in range(2):
        angle = turn + i * 2.6
        out, low = np.array([math.cos(angle), 0, math.sin(angle)]), np.array([0, height * (0.42 + 0.14 * i), 0])
        plant.ear(low + out * 0.02, low + out * 0.09 + [0, 0.24, 0], 0.055, ink('7a9030'), ink('f2b420'), 5)
        plant.leaf(low, angle + 0.5, 0.2, 0.035, 1.3, 0.5, ink('86a440'), ink('c9cf74'), 2)
    for i in range(5):
        plant.leaf((0, height - 0.03, 0), i * 1.26, 0.2, 0.014, 1.15, 0.3, ink('c89b45'), ink('ecd07a'), 1)
    return plant


def wheat():
    plant = Plant()
    foot, stem, low, high = ink('8a7434'), ink('b98a34'), ink('c98a1e'), ink('eeb23c')
    for i in range(6):
        angle = i * math.tau / 6 + between(-0.4, 0.4)
        out, side = np.array([math.cos(angle), 0, math.sin(angle)]), np.array([-math.sin(angle), 0, math.cos(angle)]) * 0.012
        root = out * between(0.01, 0.06)
        top = root + out * 0.11 * between(0.3, 0.9) + [0, between(0.86, 1.06) * 0.6, 0]
        plant.tri(root - side, root + side, top + side, foot * 0.7, foot * 0.7, stem)
        plant.tri(root - side, top + side, top - side, foot * 0.7, stem, stem)
        tone = between(0.88, 1.08)
        plant.ear(top - [0, 0.01, 0], top + out * 0.0475 + [0, 0.166, 0], 0.036, np.minimum(low * tone, 1), np.minimum(high * tone, 1))
    plant.leaf((0, 0.05, 0), between(0, 6), 0.3, 0.012, 1.3, 1.8, foot, stem, 2)
    return plant


def sheaf():
    """Moyette : les gerbes debout que laissent les moissonneurs."""
    plant = Plant()
    low, high = ink('bd8a2a'), ink('eab84a')
    for i in range(16):
        angle, reach = i * 2.4, 0.17 * math.sqrt((i + 1) / 16)
        out = np.array([math.cos(angle), 0, math.sin(angle)])
        plant.rod(out * reach * 1.1, out * reach * 0.35 + [0, 0.33, 0], 0.03, 0.022, low * 0.8, low)
        plant.ear(out * reach * 0.35 + [0, 0.32, 0], out * reach * 1.5 + [0, 0.56, 0], 0.036, low, high)
    plant.rod((0, 0.3, 0), (0, 0.35, 0), 0.1, 0.1, ink('9a6a2a'), ink('b98536'), 7)
    return plant


def save(name, plants):
    data, views, accessors, meshes = b'', [], [], []
    for plant in plants:
        points = np.array(plant.points, np.float32)
        normals = np.cross(points[1::3] - points[0::3], points[2::3] - points[0::3])
        normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-9
        normals *= np.where(normals[:, 1:2] < 0, -1, 1)
        normals = np.repeat(normals, 3, 0) * 0.55 + np.array([0, 0.75, 0])
        normals /= np.linalg.norm(normals, axis=1, keepdims=True)
        colors = np.concatenate([np.clip(np.array(plant.colors), 0, 1) ** 2.2, np.array(plant.marks)[:, None]], 1)
        tall = np.clip(points[:, 1], 0, 1.5)
        first = len(accessors)
        for values, kind in ((points, 'VEC3'), (normals, 'VEC3'), (colors, 'VEC4'), (np.zeros((len(points), 2)), 'VEC2'), (np.stack([tall, tall], 1), 'VEC2')):
            raw = values.astype(np.float32).tobytes()
            views.append({'buffer': 0, 'byteOffset': len(data), 'byteLength': len(raw), 'target': 34962})
            accessors.append({'bufferView': len(views) - 1, 'componentType': 5126, 'count': len(points), 'type': kind})
            data += raw
        accessors[first].update(min=points.min(0).tolist(), max=points.max(0).tolist())
        meshes.append({'name': f'{name}_{len(meshes)}', 'primitives': [{'material': 0, 'attributes': dict(zip(
            ('POSITION', 'NORMAL', 'COLOR_0', 'TEXCOORD_0', 'TEXCOORD_1'), range(first, first + 5)))}]})
        print(name, len(points) // 3, 'triangles')
    text = json.dumps({
        'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(meshes)))}],
        'nodes': [{'mesh': i, 'name': mesh['name']} for i, mesh in enumerate(meshes)], 'meshes': meshes,
        'buffers': [{'byteLength': len(data)}], 'bufferViews': views, 'accessors': accessors, 'materials': [{'name': 'field_plants'}],
    }).encode()
    text += b' ' * (-len(text) % 4)
    with open(os.path.join(FOLDER, name + '.glb'), 'wb') as file:
        file.write(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(data)))
        file.write(struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(data), b'BIN\0') + data)


if __name__ == '__main__':
    save('corn_plants', [corn() for _ in range(3)])
    save('wheat_plants', [wheat() for _ in range(3)])
    save('wheat_sheaf', [sheaf()])

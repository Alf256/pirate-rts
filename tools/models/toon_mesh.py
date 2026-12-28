"""Formes de la faction indigène : aplats de couleur par sommet et contour d'encre inclus.

Repère de fabrication : x à droite, y en haut, z vers l'avant. À l'écriture, l'avant devient +X, comme
les autres modèles. Chaque forme fermée reçoit une coque d'encre retournée : c'est le gros contour.
"""
import json
import math
import struct
from contextlib import contextmanager

import numpy as np

INK = '#24160d'


def rgb(color):
    return np.array([int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def mix(a, b, t):
    return '#' + ''.join(f'{round(255 * v):02x}' for v in rgb(a) * (1 - t) + rgb(b) * t)


def turn(yaw=0, pitch=0, roll=0):
    a, b, c = (math.radians(v) for v in (yaw, pitch, roll))
    ry = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    rx = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def quaternion(m):
    """Rotation glTF (x, y, z, w) d'une matrice."""
    w = math.sqrt(max(1 + m[0, 0] + m[1, 1] + m[2, 2], 1e-9)) / 2
    return np.array([(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w])


def smooth(points, steps=6, closed=False):
    """Catmull-Rom par ces points."""
    p = np.array(points, float)
    n, out = len(p), []
    at = (lambda k: p[k % n]) if closed else (lambda k: p[min(max(k, 0), n - 1)])
    for i in range(n if closed else n - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for k in range(steps):
            t = k / steps
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return np.array(out)


def area(poly):
    x, y = poly[:, 0], poly[:, 1]
    return .5 * float(np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y))


def ears(poly):
    """Triangles d'un polygone simple tourné dans le sens direct."""
    left, out = list(range(len(poly))), []
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(left) > 3:
        for k in range(len(left)):
            i, j, m = left[k - 1], left[k], left[(k + 1) % len(left)]
            a, b, c = poly[i], poly[j], poly[m]
            if cross(a, b, c) <= 1e-12:
                continue
            if any(cross(a, b, poly[q]) >= 0 and cross(b, c, poly[q]) >= 0 and cross(c, a, poly[q]) >= 0 for q in left if q not in (i, j, m)):
                continue
            out.append((i, j, m))
            left.pop(k)
            break
        else:
            left.pop(0)
    return out + [tuple(left)]


def grid(rows, closed=True, caps=(True, True)):
    """Peau tendue sur des rangées de points, fermée aux deux bouts."""
    rows = np.array(rows, float)
    k, n = rows.shape[:2]
    pts, tri = list(rows.reshape(-1, 3)), []
    for i in range(k - 1):
        for j in range(n if closed else n - 1):
            a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j
            tri += [(a, b, c), (a, c, d)]
    for end, wanted in ((0, caps[0]), (k - 1, caps[1])):
        if wanted:
            pts.append(rows[end].mean(0))
            for j in range(n):
                a, b = end * n + j, end * n + (j + 1) % n
                tri.append((len(pts) - 1, b, a) if end == 0 else (len(pts) - 1, a, b))
    return np.array(pts), np.array(tri)


class Body:
    """Volume rond empilé le long de y : demi-largeurs a (x) et c (z), centre z0."""

    def __init__(self, keys, power=2.4, steps=3):
        self.rows = smooth([k if len(k) == 4 else (*k, 0) for k in keys], steps)
        self.rows[:, 1:3] = np.maximum(self.rows[:, 1:3], .001)
        self.power = power

    @classmethod
    def ball(cls, a, b, c, power=2.3, count=14):
        self = cls.__new__(cls)
        t = np.linspace(-math.pi / 2, math.pi / 2, count)
        e = 2 / power
        y = np.sign(np.sin(t)) * np.abs(np.sin(t)) ** e
        r = np.maximum(np.abs(np.cos(t)) ** e, .01)
        self.rows, self.power = np.stack([y * b, r * a, r * c, 0 * y], 1), power
        return self

    def mesh(self, n=20):
        t = np.arange(n) / n * math.tau
        e = 2 / self.power
        cx, cz = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** e, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** e
        return grid([np.stack([cx * a, np.full(n, y), z + cz * c], 1) for y, a, c, z in self.rows])

    def front(self, x, y, side=1):
        ys = self.rows[:, 0]
        a, c, z = (np.interp(y, ys, self.rows[:, i]) for i in (1, 2, 3))
        return z + side * c * np.maximum(1 - np.minimum(np.abs(x) / a, 1) ** self.power, 0) ** (1 / self.power)


class Model:
    def __init__(self, ink=.06, seed=3):
        self.ink, self.parts = ink, []
        self.turned, self.moved = np.eye(3), np.zeros(3)
        self.rnd = np.random.default_rng(seed)
        self.limbs, self.limb, self.clips = {'': (None, np.zeros(3))}, '', {}

    @contextmanager
    def joint(self, name, x=0, y=0, z=0):
        """Membre articulé en ce point ; ce qui s'y ajoute le suit. Il suit lui-même le membre où on le crée."""
        kept = self.limb
        if name not in self.limbs:
            self.limbs[name] = kept, self.moved + self.turned @ np.array([x, y, z], float)
        self.limb = name
        yield
        self.limb = kept

    def clip(self, name, long, moves, frames=16):
        """Geste : pour chaque membre, une fonction de l'avancement (0 à 1) vers (lacet, tangage, roulis[, déplacement])."""
        self.clips[name] = long, moves, frames

    @contextmanager
    def at(self, x=0, y=0, z=0, yaw=0, pitch=0, roll=0, s=1.0):
        kept = self.turned, self.moved
        self.moved = self.moved + self.turned @ np.array([x, y, z], float)
        self.turned = self.turned @ turn(yaw, pitch, roll) * s
        yield
        self.turned, self.moved = kept

    def add(self, pts, tri, color, ink=None, crease=50, is_open=False):
        """`color` : une couleur, ou une par triangle. `ink` à 0 : pas de contour. `is_open` : couche de peinture, déjà bien tournée."""
        pts, tri = np.asarray(pts, float), np.asarray(tri, int)
        colors = np.tile(rgb(color), (len(tri), 1)) if isinstance(color, str) else np.array([rgb(c) for c in color])
        ink = self.ink if ink is None else ink
        if not is_open:
            a, b, c = (pts[tri[:, i]] for i in range(3))
            if np.sum(a * np.cross(b, c)) < 0:
                tri = tri[:, ::-1]
        pts = pts @ self.turned.T + self.moved
        self.parts.append((pts, tri, colors, ink * np.cbrt(abs(np.linalg.det(self.turned))) if ink else 0, crease, self.limb))

    # Volumes.
    def body(self, body, color, ink=None, n=20, crease=60):
        self.add(*body.mesh(n), color, ink, crease)
        return body

    def ball(self, x, y, z, a, b=None, c=None, color='#ffffff', power=2.0, n=14, ink=None, count=9):
        with self.at(x, y, z):
            return self.body(Body.ball(a, b or a, c or a, power, count), color, ink, n)

    def lathe(self, profile, color, n=16, ink=None, crease=40, x=0, y=0, z=0):
        """Profil (rayon, hauteur) tourné autour de y ; une couleur par tranche si c'est une liste."""
        t = np.arange(n) / n * math.tau
        pts, tri = grid([np.stack([r * np.cos(t), np.full(n, h), r * np.sin(t)], 1) for r, h in profile])
        if not isinstance(color, str):
            bands = [c for c in color for _ in range(2 * n)]
            color = bands + [color[0]] * n + [color[-1]] * n
        with self.at(x, y, z):
            self.add(pts, tri, color, ink, crease)

    def tube(self, points, radius, color, n=9, steps=3, ink=None, round_ends=True, crease=60, caps=None):
        path = smooth(points, steps) if steps > 1 else np.array(points, float)
        r = np.interp(np.linspace(0, 1, len(path)), np.linspace(0, 1, np.size(radius)), np.atleast_1d(radius)) if np.size(radius) > 1 else np.full(len(path), float(radius))
        way = np.gradient(path, axis=0)
        way /= np.linalg.norm(way, axis=1)[:, None]
        side = np.cross(way[0], [.13, .31, .94])
        side /= np.linalg.norm(side)
        t, rows = np.arange(n) / n * math.tau, []

        def ring(middle, along, radius):
            up = np.cross(along, side)
            return middle + radius * (np.cos(t)[:, None] * side + np.sin(t)[:, None] * up)
        for i, (p, w) in enumerate(zip(path, way)):
            side = side - w * (side @ w)
            side /= np.linalg.norm(side)
            if i == 0 and round_ends:
                rows += [ring(p - w * r[0] * math.sin(a), w, r[0] * math.cos(a)) for a in (1.35, .9, .45)]
            rows.append(ring(p, w, r[i]))
            if i == len(path) - 1 and round_ends:
                rows += [ring(p + w * r[-1] * math.sin(a), w, r[-1] * math.cos(a)) for a in (.45, .9, 1.35)]
        pts, tri = grid(rows)
        self.add(pts, tri, color if caps is None else [color] * (len(tri) - 2 * n) + [caps] * 2 * n, ink, crease)

    def log(self, a, b, r, color='#94603a', n=7, ink=None):
        a, b = np.array(a, float), np.array(b, float)
        self.tube([a, a * .6 + b * .4, b], [r, r * .9, r * .97], color, n, 1, ink, False, 30, mix(color, '#ffe6b0', .45))

    def rope(self, x, y, z, r, turns=3, thick=.07, color='#e3c98d', yaw=0, pitch=0, roll=0):
        """Tours de corde autour de y."""
        with self.at(x, y, z, yaw, pitch, roll):
            for i in range(turns):
                h = (i - (turns - 1) / 2) * thick * 1.7
                self.lathe([(r - thick, h - thick * .8), (r + thick * .6, h - thick * .8), (r + thick, h), (r + thick * .6, h + thick * .8), (r - thick, h + thick * .8)], color, 12, self.ink * .55)

    def slab(self, poly, thick, color, ink=None, side=None, edge=None):
        """Polygone du plan xy, épais selon z."""
        poly = np.array([p[:2] for p in poly], float)
        if area(poly) < 0:
            poly = poly[::-1]
        n, cut = len(poly), ears(poly)
        pts = np.concatenate([np.column_stack([poly, np.full(n, z)]) for z in (thick / 2, -thick / 2)])
        tri = cut + [(c + n, b + n, a + n) for a, b, c in cut] + [q for i in range(n) for q in ((i, i + n, (i + 1) % n + n), (i, (i + 1) % n + n, (i + 1) % n))]
        colors = [color] * len(cut) + [side or color] * len(cut) + [edge or color] * 2 * n
        self.add(pts, tri, colors, ink, 30)

    def leaf(self, rows, thick, left, right, ink=None, place=None):
        """Lame à nervure : rangées (hauteur, demi-largeur, bombé), moitié gauche et moitié droite."""
        place = place or (lambda x, y, z: (x, y, z))
        pts, tri, colors = [], [], []
        for y, w, up in rows:
            pts += [place(-w, y, 0), place(0, y, up + thick * .4), place(w, y, 0), place(w, y, -thick), place(-w, y, -thick)]
        for i in range(len(rows) - 1):
            for j, c in enumerate((left, right, right, right, left)):
                a, b = i * 5 + j, i * 5 + (j + 1) % 5
                tri += [(a, b, b + 5), (a, b + 5, a + 5)]
                colors += [c, c]
        for k in (0, (len(rows) - 1) * 5):
            for a, b in ((1, 2), (2, 3), (3, 4)):
                tri.append((k, k + b, k + a) if k == 0 else (k, k + a, k + b))
                colors.append(right)
        self.add(pts, tri, colors, ink, 25)

    def feather(self, long, wide, color, ink=None):
        """Plume dressée selon +y, depuis l'origine."""
        w = wide / 2
        rows = [(0, w * .16), (long * .2, w * .72), (long * .46, w), (long * .55, w * .92), (long * .575, w * .5), (long * .76, w * .8), (long * .8, w * .74), (long, w * .02)]
        self.leaf([(y, b, 0) for y, b in rows], w * .3, color, mix(color, '#2a1030', .34), ink)
        self.tube([(0, -w * .3, 0), (0, long * .8, w * .06)], w * .13, mix(color, '#120a06', .6), 5, 1, 0, False)

    # Peinture posée sur un volume.
    def paint(self, body, poly, color, lift=.012, side=1, fine=.42):
        poly = np.array([p[:2] for p in poly], float)
        if area(poly) < 0:
            poly = poly[::-1]
        pts, tri = list(poly), [tuple(t) for t in ears(poly)]
        for _ in range(5):
            if max(np.linalg.norm(pts[t[i]] - pts[t[i - 1]]) for t in tri for i in range(3)) < fine:
                break
            seen, cut = {}, []

            def half(a, b):
                key = (min(a, b), max(a, b))
                if key not in seen:
                    seen[key] = len(pts)
                    pts.append((pts[a] + pts[b]) / 2)
                return seen[key]
            for a, b, c in tri:
                p, q, r = half(a, b), half(b, c), half(c, a)
                cut += [(a, p, r), (p, b, q), (r, q, c), (p, q, r)]
            tri = cut
        flat = np.array(pts)
        z = body.front(flat[:, 0], flat[:, 1], side) + side * lift
        self.add(np.column_stack([flat, z]), np.array(tri)[:, ::side], color, 0, 80, True)

    def stroke(self, body, points, width, color=INK, lift=.016, side=1, steps=4):
        p = smooth(points, steps) if steps > 1 else np.array(points, float)
        way = np.gradient(p, axis=0)
        way /= np.linalg.norm(way, axis=1)[:, None]
        out = np.column_stack([-way[:, 1], way[:, 0]]) * width / 2
        p[0] -= way[0] * width * .4
        p[-1] += way[-1] * width * .4
        flat = np.concatenate([p + out, p - out])
        n = len(p)
        tri = [q for i in range(n - 1) for q in ((i, i + n, i + n + 1), (i, i + n + 1, i + 1))]
        z = body.front(flat[:, 0], flat[:, 1], side) + side * lift
        self.add(np.column_stack([flat, z]), np.array(tri)[:, ::side], color, 0, 80, True)

    # Écriture.
    def _shape(self, scale, yaw):
        """Les triangles de chaque membre, peints puis encrés, et la place de son articulation."""
        spin = turn(yaw)
        stacks = {name: ([], []) for name in self.limbs}
        places = {name: spin @ place * scale for name, (_, place) in self.limbs.items()}
        for pts, tri, colors, ink, crease, limb in self.parts:
            solid, hull = stacks[limb]
            pts = pts @ spin.T * scale - places[limb]
            face = np.cross(pts[tri[:, 1]] - pts[tri[:, 0]], pts[tri[:, 2]] - pts[tri[:, 0]])
            size = np.linalg.norm(face, axis=1)
            keep = size > 1e-10
            tri, colors, face, size = tri[keep], colors[keep], face[keep], size[keep]
            unit = face / size[:, None]
            _, weld = np.unique(np.round(pts, 5), axis=0, return_inverse=True)
            weld = weld.reshape(-1)[tri]
            around = {}
            for f, corners in enumerate(weld):
                for v in corners:
                    around.setdefault(int(v), []).append(f)
            limit = math.cos(math.radians(crease))
            normals, push = np.empty((len(tri), 3, 3)), np.empty((len(tri), 3, 3))
            for v, faces in around.items():
                near = unit[faces]
                same = near @ near.T > limit
                soft = same.astype(float) @ face[faces]
                soft /= np.maximum(np.linalg.norm(soft, axis=1), 1e-9)[:, None]
                out = np.unique(np.round(near, 2), axis=0).sum(0)
                out /= max(np.linalg.norm(out), 1e-9)
                out *= min(1 / max(float((near @ out).min()), .3), 1.7)
                for i, f in enumerate(faces):
                    k = weld[f] == v
                    normals[f, k], push[f, k] = soft[i], out
            corners = pts[tri]
            linear = np.where(colors <= .04045, colors / 12.92, ((colors + .055) / 1.055) ** 2.4)
            solid.append(np.concatenate([corners, normals, np.repeat(linear[:, None], 3, 1)], 2).reshape(-1, 9))
            if ink:
                grown = (corners + push * ink * scale)[:, ::-1]
                hull.append(np.concatenate([grown, -push[:, ::-1]], 2).reshape(-1, 6))
        return spin, stacks, places

    def write_figures(self, path, title, spots, numbers):
        """Un personnage d'un seul maillage, répété à chaque place : `UV` et `UV2` donnent à un shader le
        numéro du membre de chaque point et son articulation (numéro, y, puis x et z). Matières `toon_limbs` et
        `ink_limbs`."""
        nodes = [{'name': f'{title}_{k}', 'mesh': 0, 'translation': [x, 0, z]} for k, (x, z) in enumerate(spots)]
        self._save_figures(path, {title: self}, nodes, 'limbs', lambda name, place: (numbers[name], place[1], place[0], place[2]))

    @classmethod
    def write_crew(cls, path, crew, numbers):
        """Plusieurs personnages, un maillage chacun, aux gestes des marins : `UV2` vaut 1 puis le numéro du
        membre. Dessinés en série, ils perdraient leur couleur par sommet : `UV` la porte. Matières
        `toon_sailors` et `ink_sailors`."""
        nodes = [{'name': name, 'mesh': k, 'translation': [0, 0, k * 1.6]} for k, name in enumerate(crew)]
        cls._save_figures(path, crew, nodes, 'sailors', lambda name, _: (0, 0, 1, numbers[name]))

    @classmethod
    def _save_figures(cls, path, figures, nodes, kind, tag):
        blob, views, access, meshes = b'', [], [], []

        def store(data, kind, code, target, bounds=False):
            nonlocal blob
            raw = data.tobytes()
            views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(raw), 'target': target})
            blob += raw + b'\0' * (-len(raw) % 4)
            entry = {'bufferView': len(views) - 1, 'componentType': code, 'count': len(data), 'type': kind}
            if bounds:
                entry |= {'min': data.min(0).tolist(), 'max': data.max(0).tolist()}
            if code == 5123:
                entry['normalized'] = True
            access.append(entry)
            return len(access) - 1
        for title, figure in figures.items():
            _, stacks, places = figure._shape(1.0, 90)
            count, prims = 0, []
            for i in (0, 1):
                rows = []
                for name, stack in stacks.items():
                    for part in stack[i]:
                        part = part.copy()
                        part[:, :3] += places[name]
                        rows.append(np.column_stack([part, np.tile(tag(name, places[name]), (len(part), 1))]))
                data, index = np.unique(np.round(np.concatenate(rows), 4), axis=0, return_inverse=True)
                count += len(index) // 3
                size = np.maximum(np.linalg.norm(data[:, 3:6], axis=1), 1e-9)[:, None]
                attributes = {
                    'POSITION': store(data[:, :3].astype('<f4'), 'VEC3', 5126, 34962, True), 'NORMAL': store((data[:, 3:6] / size).astype('<f4'), 'VEC3', 5126, 34962),
                    'TEXCOORD_0': store(data[:, -4:-2].astype('<f4'), 'VEC2', 5126, 34962), 'TEXCOORD_1': store(data[:, -2:].astype('<f4'), 'VEC2', 5126, 34962),
                }
                if i == 0:
                    tint = data[:, 6:9].clip(0, 1)
                    if kind == 'sailors':
                        # Rouge, puis vert et bleu dans un même nombre ; en racine, pour garder les tons sombres.
                        tint = np.sqrt(tint)
                        packed = np.column_stack([tint[:, 0], np.round(tint[:, 1] * 255) + .05 + tint[:, 2] * .9])
                        attributes['TEXCOORD_0'] = store(packed.astype('<f4'), 'VEC2', 5126, 34962)
                    else:
                        attributes['COLOR_0'] = store((np.column_stack([tint, np.ones(len(data))]) * 65535).round().astype('<u2'), 'VEC4', 5123, 34962)
                prims.append({'attributes': attributes, 'indices': store(index.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963), 'material': i})
            meshes.append({'primitives': prims, 'name': title})
            print(f'{path.name}, {title} : {count} triangles')
        nodes = [{'name': path.stem, 'children': [k + 1 for k in range(len(nodes))]}] + nodes
        cls._save(path, {
            'asset': {'version': '2.0', 'generator': 'islanders.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': nodes,
            'meshes': meshes, 'buffers': [{'byteLength': len(blob)}], 'bufferViews': views, 'accessors': access,
            'materials': [{'name': f'toon_{kind}', 'pbrMetallicRoughness': {'metallicFactor': 0}}, {'name': f'ink_{kind}', 'pbrMetallicRoughness': {'baseColorFactor': [.018, .008, .004, 1], 'metallicFactor': 0}}],
        }, blob)

    @staticmethod
    def _save(path, tree, blob):
        text = json.dumps(tree, separators=(',', ':')).encode()
        text += b' ' * (-len(text) % 4)
        path.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(blob)) + struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(blob), b'BIN\0') + blob)

    def write(self, path, scale=1.0, yaw=90):
        """Un fichier .glb à deux matières : `toon`, peinte, et `ink`, le contour."""
        spin, stacks, places = self._shape(scale, yaw)
        blob, views, access, meshes, nodes, order = b'', [], [], [], [], list(self.limbs)

        def store(data, kind, code, target=None, bounds=False):
            nonlocal blob
            raw = data.tobytes()
            views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(raw)} | ({'target': target} if target else {}))
            blob += raw + b'\0' * (-len(raw) % 4)
            entry = {'bufferView': len(views) - 1, 'componentType': code, 'count': len(data), 'type': kind}
            if bounds:
                entry |= {'min': np.atleast_1d(data.min(0)).tolist(), 'max': np.atleast_1d(data.max(0)).tolist()}
            if code == 5123:
                entry['normalized'] = True
            access.append(entry)
            return len(access) - 1
        for name in order:
            parent, _ = self.limbs[name]
            node = {'name': name or path.stem, 'translation': (places[name] - (places[parent] if parent is not None else 0)).tolist()}
            children = [k for k, other in enumerate(order) if self.limbs[other][0] == name]
            if children:
                node['children'] = children
            prims = []
            for i, stack in enumerate(stacks[name]):
                if not stack:
                    continue
                data, index = np.unique(np.round(np.concatenate(stack), 4), axis=0, return_inverse=True)
                size = np.maximum(np.linalg.norm(data[:, 3:6], axis=1), 1e-9)[:, None]
                attributes = {'POSITION': store(data[:, :3].astype('<f4'), 'VEC3', 5126, 34962, True), 'NORMAL': store((data[:, 3:6] / size).astype('<f4'), 'VEC3', 5126, 34962)}
                if i == 0:
                    tint = np.column_stack([data[:, 6:9], np.ones(len(data))])
                    attributes['COLOR_0'] = store((tint.clip(0, 1) * 65535).round().astype('<u2'), 'VEC4', 5123, 34962)
                prims.append({'attributes': attributes, 'indices': store(index.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963), 'material': i})
            if prims:
                node['mesh'] = len(meshes)
                meshes.append({'primitives': prims, 'name': name or path.stem})
            nodes.append(node)
        animations = []
        for name, (long, moves, frames) in self.clips.items():
            shares = np.linspace(0, 1, frames + 1)
            clock = store((shares * long).astype('<f4'), 'SCALAR', 5126, None, True)
            samplers, channels = [], []
            for limb, move in moves.items():
                k = order.index(limb)
                poses = [tuple(move(t)) for t in shares]
                turns = np.array([quaternion(spin @ turn(*p[:3]) @ spin.T) for p in poses])
                for q in range(1, len(turns)):
                    if turns[q] @ turns[q - 1] < 0:
                        turns[q] *= -1
                shifts = np.array([np.array(nodes[k]['translation']) + spin @ np.array(p[3] if len(p) > 3 else (0, 0, 0), float) * scale for p in poses])
                # Godot retire une piste immobile, puis remet le membre à zéro : il lui faut un souffle.
                shifts[frames // 2, 1] += .002
                for what, data, kind in (('rotation', turns, 'VEC4'), ('translation', shifts, 'VEC3')):
                    channels.append({'sampler': len(samplers), 'target': {'node': k, 'path': what}})
                    samplers.append({'input': clock, 'output': store(data.astype('<f4'), kind, 5126), 'interpolation': 'LINEAR'})
            animations.append({'name': name, 'samplers': samplers, 'channels': channels})
        tree = {
            'asset': {'version': '2.0', 'generator': 'islanders.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': nodes,
            'meshes': meshes, 'buffers': [{'byteLength': len(blob)}], 'bufferViews': views, 'accessors': access,
            'materials': [{'name': 'toon', 'pbrMetallicRoughness': {'metallicFactor': 0}}, {'name': 'ink', 'pbrMetallicRoughness': {'baseColorFactor': [.018, .008, .004, 1], 'metallicFactor': 0}}],
        }
        if animations:
            tree['animations'] = animations
        self._save(path, tree, blob)
        every = np.concatenate([np.concatenate(stack[0])[:, :3] + places[name] for name, stack in stacks.items() if stack[0]])
        count = sum(len(part) for stack in stacks.values() for side in stack for part in side) // 3
        print(f'{path.name}: {count} triangles, {path.stat().st_size // 1024} ko, de {every.min(0).round(1)} à {every.max(0).round(1)}, {len(order)} membres, gestes {list(self.clips)}')

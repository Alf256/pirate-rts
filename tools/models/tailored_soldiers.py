"""Habits des soldats, coupés pour le jeu : des formes nettes à la place des habits numérisés.

Usage, depuis la racine du dépôt, avec `numpy`, `scipy` et `pillow` :
    python3 tools/models/tailored_soldiers.py [soldiers_french ...]

Têtes, chapeaux, armes et mains viennent des fichiers faits par `free_soldiers.py`, lus dans
l'historique (`SOURCE`). Tout le reste est modelé ici, autour des articulations de
`soldiers.gdshader`. Repère : l'avant vers +X, le haut vers +Y, la droite vers +Z, un homme haut de 1.
"""
import io
import json
import struct
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator

SOURCE = '98683317'
HEIGHT = 2.9
BODY, LEFT_LEG, RIGHT_LEG, LEFT_ARM, RIGHT_ARM, GUN, GRENADE, HEAD, COAT, RAMROD = 0, 1, 2, 3, 4, 6, 8, 9, 10, 12
HIP, KNEE, ANKLE = np.array([0.008, 0.505, 0.07]), np.array([0.015, 0.265, 0.081]), np.array([-0.002, 0.066, 0.088])
ARMS = {
    RIGHT_ARM: np.array([[0.009, 0.777, 0.107], [-0.005, 0.645, 0.140], [0.123, 0.592, 0.111]]),
    LEFT_ARM: np.array([[0.009, 0.777, -0.107], [0.012, 0.644, -0.137], [0.055, 0.509, -0.140]]),
}
WAIST = 0.6

# Buste : hauteur, demi-largeur, profondeur devant et derrière.
TRUNK = np.array([
    [0.46, 0.098, 0.064, 0.072], [0.52, 0.101, 0.068, 0.074], [0.56, 0.095, 0.067, 0.064],
    [0.60, 0.091, 0.067, 0.058], [0.65, 0.099, 0.074, 0.063], [0.71, 0.112, 0.081, 0.071],
    [0.755, 0.114, 0.074, 0.070], [0.785, 0.092, 0.058, 0.058], [0.805, 0.060, 0.044, 0.046], [0.82, 0.045, 0.040, 0.042],
])
trunk = PchipInterpolator(TRUNK[:, 0], TRUNK[:, 1:], extrapolate=True)

# Couleurs, rangées dans le quart vide de l'image : chaque case va du sombre, en bas, au clair.
ROYAL, RED, SCARLET = (0.13, 0.22, 0.50), (0.52, 0.10, 0.09), (0.58, 0.11, 0.10)
CREAM, BUFF, SAFFRON = (0.72, 0.67, 0.56), (0.68, 0.56, 0.36), (0.66, 0.44, 0.15)
WHITE, GOLD, STEEL = (0.76, 0.74, 0.69), (0.74, 0.54, 0.18), (0.52, 0.56, 0.61)
SHOE, LEATHER, INK = (0.13, 0.11, 0.10), (0.36, 0.22, 0.13), (0.12, 0.12, 0.14)
CRIMSON, BROWN, OLIVE = (0.42, 0.08, 0.10), (0.36, 0.24, 0.15), (0.32, 0.31, 0.22)
TEAL, SKIN = (0.16, 0.25, 0.25), (0.62, 0.42, 0.31)
CELLS = 8
PALETTE = []


def swatch(color):
    if color not in PALETTE:
        PALETTE.append(color)
    return PALETTE.index(color)


def smooth(low, high, value):
    share = np.clip((value - low) / (high - low), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def unit(vectors):
    return vectors / np.maximum(np.linalg.norm(vectors, axis=-1, keepdims=True), 1e-9)


def around(y, angle, puff=0.0, power=2.5):
    """Un point du buste. `angle` : 0 devant, un quart de tour vers la droite."""
    wide, front, back = np.moveaxis(trunk(y), -1, 0)
    c, s = np.cos(angle), np.sin(angle)
    deep = np.where(c > 0.0, front, back)
    radius = (np.abs(c) ** power + np.abs(s) ** power) ** (-1.0 / power)
    return np.stack([(deep + puff) * c * radius, y + 0.0 * c, (wide + puff) * s * radius], -1)


class Figure:
    def __init__(self):
        self.places, self.normals, self.uv, self.limbs, self.faces = [], [], [], [], []
        self.count = 0

    def add(self, places, normals, uv, limbs, faces):
        faces = np.asarray(faces).reshape(-1, 3)
        # Un tissu se voit des deux côtés, mais son endroit doit regarder dehors.
        a, b, c = (places[faces[:, k]] for k in range(3))
        inside = np.einsum('ij,ij->i', np.cross(b - a, c - a), normals[faces].sum(1)) < 0.0
        faces = faces.copy()
        faces[inside] = faces[inside][:, ::-1]
        self.places.append(places)
        self.normals.append(normals)
        self.uv.append(uv)
        self.limbs.append(limbs)
        self.faces.append(faces + self.count)
        self.count += len(places)

    def sheet(self, grid, color, limb, shade=0.75, follow=1.0, along=0.0, is_closed=True, out=None):
        """Une étoffe : `grid` (rangs, points par rang). `shade` : 0 sombre, 1 clair. `out` : le dehors."""
        grid = np.asarray(grid, float)
        rows, points = grid.shape[:2]
        down = np.gradient(grid, axis=0)
        if is_closed:
            side = (np.roll(grid, -1, 1) - np.roll(grid, 1, 1)) / 2.0
        else:
            side = np.gradient(grid, axis=1)
        normals = unit(np.cross(down, side))
        if out is None:
            out = grid - grid.mean(1, keepdims=True)
        if np.sum(normals * out) < 0.0:
            normals = -normals
        shade = np.broadcast_to(np.asarray(shade, float), (rows, points))
        follow = np.broadcast_to(np.asarray(follow, float), (rows, points))
        along = np.broadcast_to(np.asarray(along, float), (rows, points))
        cell = swatch(color)
        u = (np.arange(points) * 0.37 + np.arange(rows)[:, None] * 0.23) % 1.0
        # Pas de saut d'un bout à l'autre de la case entre deux points voisins.
        u = 1.0 - np.abs(2.0 * u - 1.0) if points < 4 else 0.5 + 0.0 * u
        uv = np.stack([
            0.5 + 0.5 * (cell % CELLS + 0.2 + 0.6 * u) / CELLS,
            (cell // CELLS + 0.86 - 0.72 * np.clip(shade, 0.0, 1.0)) / CELLS / 3.0,
        ], -1)
        number = limb + np.clip(along, 0.0, 0.985)
        index = np.arange(rows * points).reshape(rows, points)
        right = np.roll(index, -1, 1) if is_closed else index[:, 1:]
        left = index if is_closed else index[:, :-1]
        a, b, c, d = left[:-1], right[:-1], right[1:], left[1:]
        faces = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
        self.add(
            grid.reshape(-1, 3), normals.reshape(-1, 3), uv.reshape(-1, 2),
            np.stack([follow, number], -1).reshape(-1, 2), faces,
        )

    def tube(self, path, radii, color, limb, points=12, flat=1.0, fold=None, **kept):
        """Un tuyau le long de `path`. `radii` : un rayon par étape. `flat` : largeur sur épaisseur."""
        path, radii = np.asarray(path, float), np.broadcast_to(np.asarray(radii, float), len(path))
        way = unit(np.gradient(path, axis=0))
        side = np.array([0.0, 0.0, 1.0])
        first = unit(np.cross(side, way))
        second = np.cross(way, first)
        angle = np.arange(points) * 2.0 * np.pi / points
        swell = 1.0 if fold is None else 1.0 + fold(np.linspace(0, 1, len(path))[:, None], angle[None])
        ring = first[:, None] * np.cos(angle)[None, :, None] + flat * second[:, None] * np.sin(angle)[None, :, None]
        self.sheet(path[:, None] + ring * (radii[:, None] * swell)[..., None], color, limb, out=ring, **kept)

    def bead(self, place, size, color, limb, way=(1.0, 0.0, 0.0), shade=0.9, follow=1.0, along=0.0, points=5):
        """Un bouton."""
        way = unit(np.asarray(way, float))
        first = unit(np.cross(way, [0.0, 1.0, 0.02]))
        second = np.cross(way, first)
        angle = np.arange(points) * 2.0 * np.pi / points
        ring = first * np.cos(angle)[:, None] + second * np.sin(angle)[:, None]
        grid = np.stack([place + ring * size, place + ring * 0.001 + way * size * 0.6])
        self.sheet(grid, color, limb, shade, follow, along, out=ring[None] * 0.5 + way)

    # Corps -----------------------------------------------------------------------------------

    def torso(self, color, shade=0.7):
        """Gilet ou chemise, fermé, jusqu'au cou."""
        y = np.linspace(0.47, 0.82, 9)[:, None]
        angle = np.arange(16)[None] * 2.0 * np.pi / 16
        self.sheet(around(y, angle + 0.0 * y, -0.012 * smooth(0.74, 0.79, y)), color, BODY, shade + 0.12 * np.cos(angle) - 0.2 * smooth(0.6, 0.47, y))

    def coat(self, color, facing, trim=None, opening=0.5, length=0.30, folds=9, buttons=GOLD, has_lapels=True, flare=1.0):
        """Justaucorps ouvert : le haut suit le buste, les basques suivent les jambes."""
        y = np.linspace(0.815, WAIST - 0.012, 9)[:, None]
        share = np.linspace(0.0, 1.0, 21)[None]
        gap = opening * smooth(0.55, 0.70, y) * 0.75 + 0.16 + 0.25 * smooth(0.775, 0.815, y)
        angle = gap + share * (2.0 * np.pi - 2.0 * gap)
        body = around(y, angle, 0.012)
        arm = np.exp(-((np.abs(np.sin(angle)) - 1.0) / 0.12) ** 2) * smooth(0.60, 0.74, y)
        crease = 0.05 * np.cos(angle * 7.0 + y * 40.0) * smooth(0.72, 0.62, y)
        self.sheet(body, color, BODY, 0.74 - 0.28 * arm + crease - 0.12 * smooth(0.66, 0.59, y), is_closed=False)
        # Revers : une bande de couleur le long de l'ouverture, rabattue vers l'extérieur.
        for side in (1, -1):
            edge = gap[:, 0]
            wide = 0.30 * smooth(0.60, 0.74, y[:, 0]) + 0.10 if has_lapels else 0.06 + 0.0 * edge
            band = np.stack([
                around(y[:, 0], side * edge, 0.006), around(y[:, 0], side * (edge + 0.01), 0.020),
                around(y[:, 0], side * (edge + wide), 0.0175),
            ], 1)
            self.sheet(band[1:], facing if has_lapels else trim or facing, BODY, [0.55, 0.85, 0.7], is_closed=False, out=around(y[1:, 0], side * edge[1:])[:, None])
            for k in range(4):
                at = 0.760 - k * 0.042
                turn = float(np.interp(-at, -y[:, 0], edge + wide * 0.62))
                spot = around(np.array(at), np.array(side * turn), 0.0185)
                self.bead(spot, 0.0062, buttons, BODY, way=spot * [1, 0, 1])
        self.skirt(color, facing, trim, length, folds, flare)

    def skirt(self, color, facing, trim=None, length=0.30, folds=9, flare=1.0):
        rows = np.linspace(0.0, 1.0, 7)[:, None]
        y = WAIST + 0.006 - rows * (WAIST + 0.006 - length)
        for side in (1, -1):
            # Chaque pan va de l'ouverture de devant à la fente du dos.
            first, last = 0.20 + 0.34 * rows, np.pi - 0.04 - 0.06 * rows
            # Le coin de devant montre la doublure, comme sur les habits de troupe retroussés.
            turned = first + 0.07 + 0.62 * rows ** 1.6
            for low, high, columns, tint in ((first, turned, 4, facing), (turned, last, 12, color)):
                angle = low + (high - low) * np.linspace(0.0, 1.0, columns)[None]
                wave = np.cos(angle * folds) * rows ** 1.2
                spread = rows * flare
                deep = np.where(np.cos(angle) > 0.0, 0.074 + 0.034 * spread, 0.068 + 0.062 * spread)
                wide = 0.106 + 0.054 * spread ** 0.7
                c, s = np.cos(angle), np.sin(angle)
                grid = np.stack([(deep + 0.009 * wave) * c, y + 0.0 * angle, side * (wide + 0.009 * wave) * s], -1)
                shade = 0.62 + 0.30 * wave - 0.20 * (1.0 - rows) ** 2
                out = grid * [1.0, 0.0, 1.0]
                self.sheet(grid, tint, COAT, shade, is_closed=False, out=out)
                lift = unit(out) * 0.0045
                self.hem(grid, lift, out, trim)

    def hem(self, grid, lift, out, trim):
        """Un galon au bas de l'habit."""
        if trim:
            band = np.stack([grid[-1] + lift[-1], grid[-1] * 0.93 + grid[-2] * 0.07 + lift[-1] + [0, 0.008, 0]])
            self.sheet(band, trim, COAT, 0.8, is_closed=False, out=out[-2:])

    def belt(self, color, y=WAIST, high=0.026, puff=0.020, buckle=GOLD):
        rows = np.array([1.0, 0.7, -0.7, -1.0])[:, None]
        angle = np.arange(16)[None] * 2.0 * np.pi / 16
        swell = puff + np.array([-0.012, 0.0, 0.0, -0.012])[:, None]
        self.sheet(around(y + rows * high / 2.0, angle + 0.0 * rows, swell), color, BODY, [[0.5], [0.8], [0.7], [0.4]])
        if buckle:
            self.plate(around(np.array(y), np.array(0.0), puff + 0.002), 0.019, 0.017, buckle)

    def plate(self, place, wide, high, color, limb=BODY, deep=0.006, shade=0.85):
        """Une petite plaque, face à l'avant."""
        grid = []
        for size, out in ((1.0, 0.0), (1.0, deep * 0.7), (0.75, deep), (0.0, deep)):
            grid.append([[place[0] + out, place[1] + b * high * size, place[2] + a * wide * size] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        self.sheet(np.array(grid), color, limb, shade, out=np.array(grid) - place + [0.01, 0, 0])

    def baldric(self, color, side=1, wide=0.015, puff=0.021, has_pouch=True):
        """Une bande de l'épaule à la hanche opposée, devant et derrière."""
        turn = np.linspace(0.0, 2.0 * np.pi, 25)
        # Au plus haut sur une épaule, au plus bas sur l'autre hanche.
        high = 0.690 - 0.098 * np.sin(turn) * side - 0.0 * turn
        way = np.gradient(high)
        rows = []
        for edge in (-1.0, -0.8, 0.8, 1.0):
            thick = puff if abs(edge) < 1.0 else puff - 0.010
            rows.append(around(np.clip(high + edge * wide, 0.5, 0.80), turn + edge * way * -1.2, thick))
        self.sheet(np.array(rows), color, BODY, [[0.5], [0.85], [0.8], [0.45]], is_closed=False, out=np.array(rows) * [1, 0, 1])
        if has_pouch:
            self.pouch(np.array([-0.045, 0.555, 0.118 * side]))

    def pouch(self, place, color=SHOE):
        x, y, z = np.meshgrid([-1, 1], [-1, 1], [-1, 1], indexing='ij')
        size = np.array([0.036, 0.028, 0.015])
        ring = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]])
        side = np.sign(place[2])
        grid = []
        for deep, scale in ((-1.0, 0.95), (0.6, 1.0), (1.0, 0.86), (1.0, 0.0)):
            grid.append([place + [a * size[0] * scale, b * size[1] * scale, side * deep * size[2]] for a, b in ring])
        grid = np.array(grid)
        self.sheet(grid, color, BODY, 0.7, out=grid - place)

    def stock(self, color=WHITE, jabot=True):
        """Col et cravate."""
        y = np.array([0.795, 0.812, 0.826, 0.838, 0.842])
        self.tube([[0.0, v, 0.0] for v in y], [0.052, 0.052, 0.050, 0.046, 0.036], color, BODY, points=14, shade=[[0.5], [0.75], [0.8], [0.85], [0.6]])
        if jabot:
            rows = np.linspace(0.0, 1.0, 6)[:, None]
            across = np.linspace(-1.0, 1.0, 5)[None]
            y = 0.822 - 0.085 * rows + 0.0 * across
            wide = 0.012 + 0.018 * np.sin(np.pi * np.clip(rows * 0.8 + 0.2, 0, 1))
            base = around(y, across * 0.0, 0.016)
            grid = base + np.stack([0.006 * np.cos(across * 6.0) - 0.008 * across ** 2, 0.0 * across - 0.006 * across ** 2, across], -1) * np.stack([np.ones_like(wide), np.ones_like(wide), wide], -1)
            self.sheet(grid, color, BODY, 0.75 + 0.2 * np.cos(across * 6.0), is_closed=False, out=np.broadcast_to([1.0, 0, 0], grid.shape))

    def neck(self, skin, shirt):
        """Cou nu et col de chemise ouvert."""
        y = np.array([0.785, 0.81, 0.835, 0.865])
        self.tube([[-0.004, v, 0.0] for v in y], [0.050, 0.045, 0.042, 0.040], skin, BODY, points=12, shade=[[0.6], [0.7], [0.65], [0.5]])
        rows = np.linspace(0.0, 1.0, 4)[:, None]
        angle = 0.45 + np.linspace(0.0, 1.0, 15)[None] * (2.0 * np.pi - 0.9)
        size = np.array([0.047, 0.052, 0.061, 0.068])[:, None]
        high = np.array([0.808, 0.836, 0.832, 0.812])[:, None]
        grid = np.stack([size * np.cos(angle), high + 0.0 * angle, size * np.sin(angle)], -1)
        self.sheet(grid, shirt, BODY, 0.6 + 0.3 * rows, is_closed=False, out=grid * [1, 0, 1] + [0, 0.05, 0])

    # Membres ---------------------------------------------------------------------------------

    def leg(self, limb, breeches, stockings, boots=None, garter=GOLD, shoes=SHOE, loose=0.0):
        side = np.array([1.0, 1.0, 1.0 if limb == RIGHT_LEG else -1.0])
        hip, knee, ankle = HIP * side, KNEE * side, ANKLE * side
        bent = PchipInterpolator([0.0, 0.5, 1.0], [hip + [0, 0.03, -0.022 * side[2]], knee, ankle])
        share = np.array([0.0, 0.10, 0.22, 0.34, 0.43, 0.48, 0.53, 0.57])
        size = PchipInterpolator([0.0, 0.15, 0.3, 0.45, 0.52, 0.57], [0.046, 0.053, 0.053, 0.046, 0.044, 0.040])(share) + loose * smooth(0.1, 0.4, share)
        crease = lambda t, a: 0.03 * np.cos(4.0 * a + 9.0 * t) * smooth(0.5, 1.0, t)
        follow = smooth(-0.005, 0.10, share)[:, None]
        self.tube(bent(share), size, breeches, limb, points=10, fold=crease, shade=0.72 - 0.35 * smooth(0.2, 0.0, share)[:, None], follow=follow, along=share[:, None])
        if boots:
            share = np.array([0.50, 0.505, 0.55, 0.60, 0.70, 0.82, 0.92, 1.0])
            size = [0.046, 0.057, 0.055, 0.047, 0.046, 0.040, 0.036, 0.037]
            self.tube(bent(share), size, boots, limb, points=12, shade=np.array([0.3, 0.9, 0.75, 0.55, 0.7, 0.65, 0.5, 0.55])[:, None], along=share[:, None], fold=lambda t, a: 0.02 * np.cos(3 * a + 14 * t) * smooth(0.6, 1.0, t))
        else:
            share = np.array([0.53, 0.60, 0.68, 0.76, 0.86, 0.94, 1.0])
            size = [0.038, 0.041, 0.044, 0.040, 0.031, 0.026, 0.027]
            self.tube(bent(share), size, stockings, limb, points=10, shade=0.78, along=share[:, None])
            share = np.array([0.545, 0.55, 0.575, 0.58])
            self.tube(bent(share), [0.038, 0.0445, 0.0435, 0.038], garter or breeches, limb, points=10, shade=0.75, along=share[:, None])
        self.shoe(limb, ankle, boots or shoes, None if boots else GOLD)

    def shoe(self, limb, ankle, color, buckle):
        # Du talon à la pointe : place, demi-largeur, hauteur.
        profile = np.array([
            [-0.040, 0.012, 0.030], [-0.036, 0.022, 0.056], [-0.018, 0.027, 0.074], [0.008, 0.028, 0.076], [0.034, 0.029, 0.060],
            [0.062, 0.031, 0.043], [0.088, 0.027, 0.034], [0.104, 0.016, 0.026], [0.108, 0.004, 0.018],
        ])
        angle = np.arange(8) * 2.0 * np.pi / 8
        grid = []
        for x, wide, high in profile:
            c, s = np.cos(angle), np.sin(angle)
            y = np.where(s > 0.0, 0.014 + (high - 0.014) * np.abs(s) ** 0.9, 0.014 - 0.013 * np.abs(s) ** 0.4)
            grid.append(np.stack([ankle[0] + x * 0.86 + 0.0 * c, y, ankle[2] + wide * np.sign(c) * np.abs(c) ** 0.8], -1))
        self.sheet(np.array(grid), color, limb, 0.55 + 0.3 * np.sin(angle)[None], along=0.985)
        if buckle:
            place = np.array([ankle[0] + 0.038, 0.056, ankle[2]])
            self.bead(place, 0.0125, buckle, limb, way=(0.6, 0.8, 0.0), along=0.985, points=4)

    def arm(self, limb, sleeve, cuff=None, trim=None, frill=WHITE, buttons=GOLD, loose=0.0, bare=None, epaulette=None):
        shoulder, elbow, wrist = ARMS[limb]
        side = 1.0 if limb == RIGHT_ARM else -1.0
        # Le coude s'arrondit : trois points de contrôle autour de l'articulation.
        near = elbow + (shoulder - elbow) * 0.22
        far = elbow + (wrist - elbow) * 0.22
        middle = (near + 2.0 * elbow + far) / 4.0
        start = shoulder + np.array([0.0, 0.022, -0.030 * side])
        bent = PchipInterpolator([-0.10, 0.0, 0.42, 0.5, 0.58, 1.0], [start, shoulder, near, middle, far, wrist])
        last = 0.70 if bare else 0.93
        share = np.concatenate([[-0.10, -0.05, 0.02, 0.12, 0.27], np.linspace(0.42, 0.58, 4), np.linspace(0.68, last, 2)])
        size = PchipInterpolator([-0.1, -0.05, 0.02, 0.12, 0.3, 0.5, 0.7, 1.0], [0.018, 0.036, 0.047, 0.047, 0.042, 0.038, 0.037, 0.034])(share) + loose * smooth(0.1, 0.8, share)
        crease = lambda t, a: 0.05 * np.cos(2.0 * a + 26.0 * t) * smooth(0.25, 0.5, t) * smooth(1.0, 0.7, t)
        follow = smooth(-0.10, 0.10, share)[:, None]
        self.tube(bent(share), size, sleeve, limb, points=10, fold=crease, shade=0.76 - 0.2 * smooth(0.05, -0.1, share)[:, None], follow=follow, along=share[:, None])
        if bare:
            share = np.linspace(0.66, 1.0, 5)
            self.tube(bent(share), [0.031, 0.032, 0.030, 0.026, 0.022], bare, limb, points=10, shade=0.7, along=share[:, None])
            share = np.array([0.655, 0.66, 0.71, 0.72])
            self.tube(bent(share), np.array([0.036, 0.046, 0.045, 0.034]) + loose, sleeve, limb, points=12, shade=0.85, along=share[:, None])
        if cuff:
            share = np.array([0.66, 0.665, 0.75, 0.88, 0.94, 0.945])
            self.tube(bent(share), np.array([0.034, 0.049, 0.051, 0.054, 0.055, 0.034]), cuff, limb, points=12, shade=np.array([0.4, 0.9, 0.75, 0.75, 0.8, 0.3])[:, None], along=share[:, None])
            if trim:
                share = np.array([0.668, 0.67, 0.695, 0.70])
                self.tube(bent(share), [0.049, 0.0525, 0.0535, 0.050], trim, limb, points=12, shade=0.85, along=share[:, None])
            for k in range(3):
                at = bent(0.73 + 0.075 * k)
                self.bead(at + [0.0, 0.012, 0.050 * side], 0.006, buttons, limb, way=(0.0, 0.2, side), along=0.8)
        if frill:
            share = np.array([0.93, 0.97, 1.01])
            self.tube(bent(share), [0.030, 0.034, 0.038], frill, limb, points=12, fold=lambda t, a: 0.12 * np.cos(6.0 * a) * t, shade=np.array([0.6, 0.8, 0.95])[:, None], along=share[:, None])
        if epaulette:
            ring = np.arange(12) * 2.0 * np.pi / 12
            top = shoulder + np.array([0.0, 0.040, 0.010 * side])
            grid = [np.stack([top[0] + r * np.cos(ring), top[1] + h - 0.35 * side * r * np.sin(ring), top[2] + 1.15 * r * np.sin(ring)], -1) for r, h in ((0.002, 0.006), (0.030, 0.004), (0.041, -0.002), (0.043, -0.008), (0.046, -0.030))]
            self.sheet(np.array(grid), epaulette, limb, np.array([0.8, 0.85, 0.95, 0.35, 0.75])[:, None], follow=0.5, along=0.05, out=np.array(grid) - top + [0, 0.03, 0])

    def vest(self, color, buttons=GOLD):
        """Un gilet sans manches, ouvert sur la chemise."""
        self.coat(color, color, opening=0.55, length=0.535, folds=5, buttons=buttons, has_lapels=False, flare=0.12)

    def cuirass(self, color=STEEL, trim=GOLD):
        """Plastron et dossière lisses, une arête au milieu, puis les tassettes."""
        y = np.linspace(0.80, 0.555, 10)[:, None]
        angle = np.arange(28)[None] * 2.0 * np.pi / 28
        ridge = 0.016 * np.exp(-(np.angle(np.exp(1j * angle)) / 0.22) ** 2) * smooth(0.80, 0.70, y)
        belly = 0.010 * np.maximum(np.cos(angle), 0.0) * np.exp(-((y - 0.67) / 0.06) ** 2)
        lip = 0.010 * smooth(0.585, 0.555, y)
        shine = 0.62 + 0.30 * np.cos(angle - 0.7) ** 3 - 0.25 * smooth(0.62, 0.56, y)
        self.sheet(around(y, angle, 0.017 + ridge + belly + lip), color, BODY, shine)
        for at in (0.795, 0.560):
            rows = np.array([1.0, 0.6, -0.6, -1.0])[:, None]
            self.sheet(around(at + rows * 0.006, angle, 0.028 + np.array([-0.01, 0, 0, -0.01])[:, None] + (0.012 if at < 0.6 else -0.004)), trim, BODY, 0.8)
        for side in (1, -1):
            rows = np.linspace(0.0, 1.0, 5)[:, None]
            across = np.linspace(0.12, 1.30, 8)[None]
            y = 0.560 - 0.115 * rows
            grid = around(y, across, 0.026 + 0.020 * rows) * [1, 1, side]
            self.sheet(grid, color, COAT, 0.55 + 0.35 * (rows * 4 % 1.0 < 0.5) + 0.1 * np.cos(across), is_closed=False, out=grid * [1, 0, 1])

    # Parties gardées -------------------------------------------------------------------------

    def ramrod(self):
        """La baguette du fusil, le bout vers le haut à l'origine : le shader la met en place."""
        self.tube([[0, 0.012, 0], [0, 0.0, 0], [0, -0.004, 0], [0, -0.6, 0]], [0.005, 0.013, 0.008, 0.008], STEEL, RAMROD, points=6, shade=0.6)

    def ball(self):
        """Un boulet, au creux de la main droite."""
        turn = np.linspace(0.05, np.pi - 0.05, 7)
        place = ARMS[RIGHT_ARM][2] + [0.05, 0.0, -0.035]
        self.tube([place + [0, 0.036 * np.cos(t), 0] for t in turn], 0.036 * np.sin(turn), INK, GRENADE, points=10, shade=0.5)

    def keep(self, old, mask):
        """Des triangles du modèle d'origine."""
        faces = old['faces'][mask]
        used, faces = np.unique(faces, return_inverse=True)
        self.add(old['places'][used] / HEIGHT, old['normals'][used], old['uv'][used], old['limbs'][used], faces.reshape(-1, 3))


def hands_of(old, picture):
    """Vrai pour les triangles de peau, au bout des bras."""
    limb = np.floor(old['limbs'][:, 1] + 1e-3).astype(int)
    mask = np.zeros(len(old['faces']), bool)
    pixels = np.asarray(picture.convert('RGB'), float)
    high, wide = pixels.shape[:2]
    middle = old['uv'][old['faces']].mean(1)
    color = pixels[np.clip((middle[:, 1] * high).astype(int), 0, high - 1), np.clip((middle[:, 0] * wide).astype(int), 0, wide - 1)]
    for number, (_, elbow, wrist) in ARMS.items():
        way = unit(wrist - elbow)
        reach = (old['places'] / HEIGHT - wrist) @ way
        of_arm = (limb[old['faces']] == number).all(1)
        mask |= of_arm & (reach[old['faces']].min(1) > -0.012) & (color[:, 0] > color[:, 2] * 1.2) & (color[:, 1] > color[:, 0] * 0.52) & (color[:, 0] > 60)
    return mask


# Fichiers ------------------------------------------------------------------------------------

TYPES = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1', 5122: '<i2', 5120: 'i1'}


def read(name):
    raw = subprocess.run(['git', 'show', f'{SOURCE}:assets/models/{name}.glb'], capture_output=True, check=True).stdout
    size = struct.unpack('<I', raw[12:16])[0]
    scene, data = json.loads(raw[20:20 + size]), raw[28 + size:]

    def values(index):
        entry = scene['accessors'][index]
        view = scene['bufferViews'][entry['bufferView']]
        wide = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[entry['type']]
        kind = np.dtype(TYPES[entry['componentType']])
        start = view.get('byteOffset', 0) + entry.get('byteOffset', 0)
        stride = view.get('byteStride', kind.itemsize * wide)
        block = np.frombuffer(data, 'u1', stride * (entry['count'] - 1) + kind.itemsize * wide, start)
        rows = np.lib.stride_tricks.as_strided(block, (entry['count'], kind.itemsize * wide), (stride, 1))
        return np.frombuffer(rows.tobytes(), kind).reshape(-1, wide)

    meshes = []
    for mesh in scene['meshes']:
        part = mesh['primitives'][0]
        marks = part['attributes']
        meshes.append({
            'places': values(marks['POSITION']).astype(float), 'normals': values(marks['NORMAL']).astype(float),
            'uv': values(marks['TEXCOORD_0']).astype(float), 'limbs': values(marks['TEXCOORD_1']).astype(float),
            'faces': values(part['indices']).reshape(-1, 3).astype(int),
        })
    view = scene['bufferViews'][scene['images'][0]['bufferView']]
    start = view.get('byteOffset', 0)
    picture = Image.open(io.BytesIO(data[start:start + view['byteLength']])).convert('RGB')
    return meshes, scene['nodes'], picture


def painted(picture):
    """Range les couleurs des habits dans le quart vide de l'image."""
    wide, high = picture.size
    pixels = np.asarray(picture).copy()
    cell = wide // 2 // CELLS
    noise = np.random.default_rng(4)
    for index, color in enumerate(PALETTE):
        row, column = index // CELLS, index % CELLS
        light = np.interp(np.linspace(0, 1, cell), [0.0, 0.14, 0.86, 1.0], [1.20, 1.20, 0.30, 0.30])[:, None]
        weave = 1.0 + 0.02 * noise.standard_normal((cell, cell))
        # Une ombre tire vers le froid, une lumière vers le chaud.
        tint = np.array([1.04, 1.0, 0.93]) * (light[..., None] > 1.0) + np.array([0.95, 0.98, 1.08]) * (light[..., None] <= 1.0)
        block = np.clip(np.asarray(color) * (light * weave)[..., None] * (0.5 + 0.5 * tint), 0.0, 1.0)
        top, left = row * cell, wide // 2 + column * cell
        pixels[top:top + cell, left:left + cell] = (block * 255.0).astype(np.uint8)
    return Image.fromarray(pixels)


def write(name, figures, nodes, picture):
    data, views, entries, meshes = bytearray(), [], [], []

    def store(values, kind, target=None):
        while len(data) % 4:
            data.append(0)
        blob = values.tobytes()
        view = {'buffer': 0, 'byteOffset': len(data), 'byteLength': len(blob)}
        if target:
            view['target'] = target
        views.append(view)
        data.extend(blob)
        if kind:
            entry = {'bufferView': len(views) - 1, 'componentType': 5126 if values.dtype == np.float32 else 5125, 'count': len(values), 'type': kind}
            if kind == 'VEC3':
                entry['min'], entry['max'] = values.min(0).tolist(), values.max(0).tolist()
            entries.append(entry)
        return len(entries) - 1

    for number, figure in enumerate(figures):
        places = np.concatenate(figure.places).astype(np.float32) * np.float32(HEIGHT)
        normals = unit(np.concatenate(figure.normals)).astype(np.float32)
        marks = {
            'POSITION': store(places, 'VEC3', 34962), 'NORMAL': store(normals, 'VEC3', 34962),
            'TEXCOORD_0': store(np.concatenate(figure.uv).astype(np.float32), 'VEC2', 34962),
            'TEXCOORD_1': store(np.concatenate(figure.limbs).astype(np.float32), 'VEC2', 34962),
        }
        faces = np.concatenate(figure.faces).astype(np.uint32)
        print(f'{name} {number} : {len(faces)} triangles')
        meshes.append({'name': f'soldier_{number}', 'primitives': [{'attributes': marks, 'indices': store(faces.reshape(-1), 'SCALAR', 34963), 'material': 0}]})
    image = io.BytesIO()
    picture.save(image, 'WEBP', quality=92)
    store(np.frombuffer(image.getvalue(), 'u1'), None)
    scene = {
        'asset': {'version': '2.0', 'generator': 'tailored_soldiers.py'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}],
        'extensionsUsed': ['EXT_texture_webp'], 'extensionsRequired': ['EXT_texture_webp'],
        'nodes': nodes, 'meshes': meshes, 'accessors': entries, 'bufferViews': views,
        'materials': [{'name': 'soldiers', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0, 'roughnessFactor': 0.85}}],
        'textures': [{'extensions': {'EXT_texture_webp': {'source': 0}}, 'sampler': 0}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987}],
        'images': [{'bufferView': len(views) - 1, 'mimeType': 'image/webp', 'name': 'paint'}],
        'buffers': [{'byteLength': len(data)}],
    }
    text = json.dumps(scene, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    data.extend(b'\0' * (-len(data) % 4))
    with open(f'assets/models/{name}.glb', 'wb') as file:
        file.write(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(data)))
        file.write(struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(data), b'BIN\0') + data)


# Tenues --------------------------------------------------------------------------------------

def guardsman(f, coat, facing, waistcoat, breeches=CREAM, stockings=WHITE, belt=CREAM):
    f.torso(waistcoat)
    f.coat(coat, facing)
    f.stock()
    f.belt(belt)
    f.baldric(belt)
    for limb in (LEFT_LEG, RIGHT_LEG):
        f.leg(limb, breeches, stockings)
    for limb in (LEFT_ARM, RIGHT_ARM):
        f.arm(limb, coat, facing)


def officer(f, coat, facing, waistcoat, sash, breeches=CREAM, boots=SHOE):
    f.torso(waistcoat)
    f.coat(coat, facing, trim=GOLD, length=0.27, flare=1.1)
    f.stock()
    f.belt(sash, high=0.04, puff=0.024)
    for limb in (LEFT_LEG, RIGHT_LEG):
        f.leg(limb, breeches, WHITE, boots=boots)
    for limb in (LEFT_ARM, RIGHT_ARM):
        f.arm(limb, coat, facing, trim=GOLD, epaulette=GOLD)


def halberdier(f, sleeves, hose, stockings, trim=GOLD):
    """Cuirasse, manches et chausses bouffantes."""
    f.torso(sleeves)
    f.cuirass()
    f.stock(jabot=False)
    for limb in (LEFT_LEG, RIGHT_LEG):
        f.leg(limb, hose, stockings, loose=0.012)
    for limb in (LEFT_ARM, RIGHT_ARM):
        f.arm(limb, sleeves, trim, loose=0.004, buttons=hose)


def pikeman(f, coat, facing, breeches, stockings):
    """Cuirasse par-dessus le justaucorps."""
    f.torso(facing)
    f.skirt(coat, facing)
    f.cuirass()
    f.stock(jabot=False)
    for limb in (LEFT_LEG, RIGHT_LEG):
        f.leg(limb, breeches, stockings)
    for limb in (LEFT_ARM, RIGHT_ARM):
        f.arm(limb, coat, facing)


def shirtsleeves(f, shirt, waistcoat, breeches, stockings, sash, belts=0, skin=SKIN, boots=None):
    """En manches de chemise retroussées : gilet ouvert, large ceinture d'étoffe."""
    f.torso(shirt)
    f.neck(skin, shirt)
    f.vest(waistcoat)
    f.belt(sash, high=0.05, puff=0.022, buckle=None)
    for side in (1, -1)[:belts]:
        f.baldric(LEATHER, side, has_pouch=side == 1)
    for limb in (LEFT_LEG, RIGHT_LEG):
        f.leg(limb, breeches, stockings, loose=0.005, garter=None, boots=boots)
    for limb in (LEFT_ARM, RIGHT_ARM):
        f.arm(limb, shirt, loose=0.007, bare=skin, frill=None)


FRENCH_GUARD = lambda f: guardsman(f, ROYAL, RED, RED)
ENGLISH_GUARD = lambda f: guardsman(f, SCARLET, BUFF, BUFF)
HALBERDIER = lambda f: halberdier(f, CRIMSON, SAFFRON, CREAM)
PIKEMAN = lambda f: pikeman(f, SAFFRON, CRIMSON, CRIMSON, CREAM)
SERVANT = lambda f: shirtsleeves(f, CREAM, ROYAL, CREAM, WHITE, RED)
FREEBOOTER = lambda f: shirtsleeves(f, CREAM, BROWN, OLIVE, CREAM, CRIMSON, 1)
ROVER = lambda f: shirtsleeves(f, BUFF, TEAL, BROWN, BUFF, SAFFRON, 2, boots=LEATHER)

# De la crosse à la bouche du fusil. Rangé, la moitié, après la virgule du numéro de membre.
BARRELS = {'soldiers_french': 0.92, 'soldiers_english': 0.92, 'soldiers_spanish': 0.88, 'soldiers_pirate': 1.04}

# Une tenue par modèle, dans l'ordre du fichier ; `None` garde celle d'origine.
TROOPS = {
    'soldiers_french': [FRENCH_GUARD, lambda f: officer(f, ROYAL, RED, CREAM, WHITE), FRENCH_GUARD, lambda f: guardsman(f, ROYAL, CREAM, CREAM)],
    'soldiers_english': [ENGLISH_GUARD, lambda f: officer(f, SCARLET, BUFF, CREAM, CRIMSON), ENGLISH_GUARD],
    'soldiers_spanish': [
        HALBERDIER, lambda f: officer(f, CRIMSON, SAFFRON, BUFF, SAFFRON, breeches=BUFF, boots=LEATHER), HALBERDIER,
        lambda f: guardsman(f, SAFFRON, CRIMSON, CRIMSON, breeches=CRIMSON),
    ],
    'soldiers_pirate': [
        None, lambda f: officer(f, INK, CRIMSON, CRIMSON, SAFFRON, breeches=OLIVE, boots=LEATHER), FREEBOOTER, ROVER,
    ],
    'pikemen': [PIKEMAN, PIKEMAN],
    'gunners': [FRENCH_GUARD, SERVANT, SERVANT],
}


if __name__ == '__main__':
    for wanted in sys.argv[1:] or TROOPS:
        PALETTE.clear()
        sources, places, image = read(wanted)
        for source in sources:
            of_gun = np.floor(source['limbs'][:, 1] + 1e-3) == GUN
            source['limbs'][of_gun, 1] = GUN + BARRELS.get(wanted, 0.0) / 2.0
        made = []
        for source, dress in zip(sources, TROOPS[wanted]):
            soldier = Figure()
            if wanted in BARRELS:
                soldier.ramrod()
            elif wanted == 'gunners':
                soldier.ball()
            if dress is None:
                soldier.keep(source, slice(None))
                made.append(soldier)
                continue
            limbs = np.floor(source['limbs'][:, 1] + 1e-3).astype(int)[source['faces'][:, 0]]
            corners = source['places'][source['faces']] / HEIGHT
            # Du cou, seulement ce qui dépasse de la cravate.
            neck = np.where(corners[:, :, 0].mean(1) < 0.0, 0.852, 0.822)
            is_kept = np.isin(limbs, (6, 7, 8, 11)) | (limbs == HEAD) & (corners[:, :, 1].min(1) > neck)
            soldier.keep(source, is_kept | hands_of(source, image))
            dress(soldier)
            made.append(soldier)
        write(wanted, made, places, painted(image))

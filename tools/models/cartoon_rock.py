"""Roche dessinée du style cartoon : blocs à facettes en trois tons, fissures à l'encre. L'image se répète
sans raccord.

Usage, depuis la racine du dépôt : python3 tools/models/cartoon_rock.py assets/world/cartoon_rock.webp
"""
import sys

import numpy as np
from PIL import Image

SIZE, OVER = 1024, 2
INK = np.array([0x3a, 0x2b, 0x22])
STONES = [np.array(c) for c in ([0xb6, 0xaa, 0x92], [0xa9, 0x9c, 0x86], [0xc2, 0xb6, 0x9b], [0x9f, 0x95, 0x84])]
# Colonnes et rangées de blocs, plus hauts que larges.
ACROSS, DOWN = 7, 4
rnd = np.random.default_rng(12)


def waves(x, y, seed, count=5, top=5):
    """Ondulation douce, qui se répète avec l'image."""
    r = np.random.default_rng(seed)
    out = 0
    for _ in range(count):
        a, b = r.integers(-top, top + 1, 2)
        out = out + np.sin(2 * np.pi * (a * x + b * y) + r.uniform(0, 6.3))
    return out / count


def cells(x, y, seeds):
    """Les deux germes les plus proches de chaque point, l'écart au bord et la place dans le bloc."""
    stretch = np.array([ACROSS, DOWN * .8])
    best = np.full((2,) + x.shape, 9e9)
    who = np.zeros((2,) + x.shape, int)
    place = np.zeros((2, 2) + x.shape)
    for i, (sx, sy) in enumerate(seeds):
        dx = (x - sx + .5) % 1 - .5
        dy = (y - sy + .5) % 1 - .5
        d = np.hypot(dx * stretch[0], dy * stretch[1])
        first = d < best[0]
        second = ~first & (d < best[1])
        for k in (0, 1):
            place[1, k] = np.where(first, place[0, k], np.where(second, (dx, dy)[k] * stretch[k], place[1, k]))
            place[0, k] = np.where(first, (dx, dy)[k] * stretch[k], place[0, k])
        best[1] = np.where(first, best[0], np.where(second, d, best[1]))
        who[1] = np.where(first, who[0], np.where(second, i, who[1]))
        best[0] = np.where(first, d, best[0])
        who[0] = np.where(first, i, who[0])
    way = place[0] - place[1]
    long = np.maximum(np.hypot(*way), 1e-6)
    gap = (best[1] ** 2 - best[0] ** 2) / (2 * long)
    # `way` va de notre germe vers le voisin : il dit de quel côté est ce bord.
    return who, gap, place[0], way / long


def draw():
    n = SIZE * OVER
    x, y = np.meshgrid((np.arange(n) + .5) / n, (np.arange(n) + .5) / n)
    # Les bords tremblent un peu, comme tracés à la main.
    u, v = x + .008 * waves(x, y, 1, 6, 9), y + .008 * waves(x, y, 2, 6, 9)
    seeds = [((i + .5 * (j % 2) + rnd.uniform(-.42, .42)) / ACROSS, (j + rnd.uniform(-.42, .42)) / DOWN) for j in range(DOWN) for i in range(ACROSS)]
    who, gap, place, side = cells(u, v, seeds)
    tones = np.array([STONES[k] for k in rnd.integers(0, len(STONES), len(seeds))])
    color = tones[who[0]].astype(float)
    # Des blocs voisins forment une même roche : entre eux, une simple arête, sans encre.
    rocks = np.arange(len(seeds))
    for j in range(DOWN):
        for i in range(ACROSS):
            if rnd.random() < .62:
                other = (j * ACROSS + (i + 1) % ACROSS) if rnd.random() < .45 else ((j + 1) % DOWN * ACROSS + i)
                rocks[rocks == rocks[other]] = rocks[j * ACROSS + i]
    same = rocks[who[0]] == rocks[who[1]]
    # Lumière en haut à gauche, ombre en bas à droite, au bord de chaque bloc.
    sun = -side[0] * .75 - side[1] * .8
    wide = .15 + .05 * waves(x, y, 3, 5, 7)
    color = np.where(((sun > .35) & (gap < wide))[..., None], color * .55 + np.array([0xf0, 0xe4, 0xc2]) * .45, color)
    color = np.where(((sun < -.3) & (gap < wide * np.where(same, .9, 1.55)))[..., None], color * np.array([.72, .68, .72]), color)
    # Une cassure plus sombre traverse un bloc sur deux.
    slope = rnd.uniform(-.8, .8, len(seeds))[who[0]]
    cross = place[0] + slope * place[1] + .05 * waves(x, y, 4, 5, 9)
    odd = (who[0] % 2 == 0) & (gap > .1)
    color = np.where((odd & (cross > .06) & (sun > -.3))[..., None], color * np.array([.88, .86, .88]), color)
    crack = odd & (np.abs(cross - .06) < .016 * np.clip(1.4 - np.abs(place[1]) * 2.4, 0, 1))
    # Le trait s'épaissit et s'affine ; par endroits il s'interrompt.
    pen = .036 + .024 * waves(x, y, 5, 6, 6)
    ink = ((gap < np.maximum(pen, .012)) & ~same) | crack
    color = np.where(ink[..., None], INK, color)
    small = color.reshape(SIZE, OVER, SIZE, OVER, 3).mean((1, 3))
    return Image.fromarray(small.round().clip(0, 255).astype(np.uint8))


if __name__ == '__main__':
    draw().save(sys.argv[1], quality=92, method=6)

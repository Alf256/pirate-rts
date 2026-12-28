"""Icône du bonheur : le soleil de la faction, souriant. Image de `assets/hud/happiness.png`."""
from pathlib import Path

from toon import *

INK, GOLD, RED = '#1d1408', '#ffc22e', '#e8542b'


def ray(a, r0, r1, half):
    at = lambda t, r: (256 + math.cos(a + t) * r, 256 + math.sin(a + t) * r)
    return [(*at(-half, r0), 1), at(-half * .55, (r0 + r1) / 2), (*at(0, r1), 1), at(half * .55, (r0 + r1) / 2), (*at(half, r0), 1)]


def happiness():
    t = Toon(512, 512)
    rays = [(math.tau * i / 16, 238 if i % 2 == 0 else 196, .21 if i % 2 == 0 else .17, GOLD if i % 2 == 0 else RED) for i in range(16)]
    for a, r, half, c in sorted(rays, key=lambda q: q[1]):
        t.form(ray(a, 120, r, half), c, ink=INK, w=15, cast=(5, 6), rim=5)
    disc = [(256 + math.cos(i / 20 * math.tau) * 142, 256 + math.sin(i / 20 * math.tau) * 142) for i in range(20)]
    t.form(disc, GOLD, light=[[(150, 210), (186, 156), (250, 136), (256, 156), (204, 178), (174, 226)]], ink=INK, w=17, cast=(16, 18), rim=9)
    # Visage gravé : paupières closes, nez droit, sourire calme, peintures aux joues.
    for side in (-1, 1):
        x = 256 + side * 56
        t.line([(x - 31, 226), (x, 246), (x + 31, 226)], 17, INK)
        t.line([(256 + side * 24, 196), (x, 184), (x + side * 38, 200)], 14, INK)
        for y in (276, 300):
            t.line([(256 + side * 84, y), (256 + side * 116, y - 8)], 14, RED)
    t.line([(256, 204), (256, 272), (238, 280)], 13, INK)
    t.line([(194, 308), (222, 328), (256, 334), (290, 328), (318, 308)], 17, INK)
    t.line([(238, 358), (274, 358)], 11, INK)
    return t


if __name__ == '__main__':
    (Path(__file__).parent / 'bonheur.svg').write_text(happiness().svg())

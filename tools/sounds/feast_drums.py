"""Tambours de la fête d'un village, calculés de toutes pièces : `assets/sounds/feast_drums.wav`.

Usage, depuis la racine du dépôt (Python et numpy suffisent) :
    python3 tools/sounds/feast_drums.py

Une boucle de 4 secondes, à deux coups par seconde comme les pas des danseurs.
"""
import math
import wave
from pathlib import Path

import numpy as np

RATE, LONG = 22050, 4.0
rnd = np.random.default_rng(7)
track = np.zeros(int(RATE * LONG))


def hit(at, high, low, fall, loud, skin):
    """Une peau frappée : sa note descend et s'éteint, avec le claquement de la main."""
    n = int(RATE * fall * 6)
    t = np.arange(n) / RATE
    note = low + (high - low) * np.exp(-t * 28)
    sound = np.sin(math.tau * np.cumsum(note) / RATE) * np.exp(-t / fall)
    sound += .35 * np.sin(math.tau * np.cumsum(note * 1.59) / RATE) * np.exp(-t / fall * 2.2)
    noise = np.convolve(rnd.normal(0, 1, n), np.ones(5) / 5, 'same') * np.exp(-t * 90)
    # Ce qui dépasse la fin revient au début : la boucle ne s'entend pas.
    np.add.at(track, (int(at * RATE) + np.arange(n)) % len(track), loud * (sound + skin * noise))


for beat in range(8):
    hit(beat * .5, 130, 62, .16, 1.0 if beat % 4 == 0 else .72, .3)
for at in (.25, .375, .75, 1.25, 1.375, 1.625, 1.75, 2.25, 2.375, 2.75, 3.125, 3.25, 3.375, 3.625, 3.75, 3.875):
    hit(at + rnd.normal(0, .004), 300, 205, .07, .34 + .1 * rnd.random(), .7)
track = np.tanh(track * .9)
track *= .85 / abs(track).max()
path = Path('assets/sounds/feast_drums.wav')
with wave.open(str(path), 'wb') as out:
    out.setparams((1, 2, RATE, 0, 'NONE', ''))
    out.writeframes((track * 32767).astype('<i2').tobytes())
print(path, path.stat().st_size // 1024, 'ko')

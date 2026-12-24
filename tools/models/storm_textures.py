# Fabrique les nuages et la pluie des tempêtes. Usage, depuis la racine du dépôt :
# python3 tools/models/storm_textures.py
#
# storm_clouds.webp : quatre nuages d'orage, faits de centaines de boules éclairées par le haut.
# Rouge : lumière reçue ; vert : épaisseur, que l'éclair traverse ; transparence : contour.
# rain.webp : rouge, gouttes proches ; vert, rideau lointain ; bleu, voiles de pluie.
import numpy as np
from PIL import Image

CLOUD = 320
RAIN = 256


def smooth_noise(random, size, first, octaves):
    """Bruit qui se répète, de moyenne nulle et d'écart un."""
    k = np.fft.fftfreq(size) * size
    far = np.hypot(*np.meshgrid(k, k))
    far[0, 0] = 1
    power = np.where((far >= first) & (far <= first * 2 ** octaves), far ** -1.7, 0)
    value = np.fft.ifft2(power * np.exp(2j * np.pi * random.random((size, size)))).real
    return (value - value.mean()) / value.std()


def cloud(random):
    y, x = np.mgrid[0:CLOUD, 0:CLOUD] / (CLOUD - 1) * 2 - 1
    x = x + smooth_noise(random, CLOUD, 5, 3) * 0.016
    y = y + smooth_noise(random, CLOUD, 5, 3) * 0.016
    top = np.full((CLOUD, CLOUD), -9.0)
    light = np.zeros((CLOUD, CLOUD))
    cover = np.zeros((CLOUD, CLOUD))
    towers = [(random.uniform(-0.42, 0.42), random.uniform(0.25, 0.62)) for _ in range(4)]
    sun = np.array([-0.42, -0.74, 0.52])
    for index in range(230):
        # Une base large et plate, puis des tours qui bourgeonnent.
        if index < 90:
            u, v = random.normal(0, 0.36), 0.3 + random.normal(0, 0.09)
            size = random.uniform(0.1, 0.2)
        else:
            middle, height = towers[index % 4]
            climb = random.random()
            u = middle + random.normal(0, 0.17) * (1.1 - 0.5 * climb)
            v = 0.3 - climb * height * 1.25
            size = random.uniform(0.07, 0.19) * (1.15 - 0.45 * climb)
        reach = np.hypot(u, v)
        if reach + size > 0.93:
            continue
        a, b = (x - u) / size, (y - v) / size
        inside = 1 - a * a - b * b
        dome = np.sqrt(np.clip(inside, 0, 1))
        height = dome * size + random.uniform(0, 0.3)
        lit = np.clip(a * sun[0] + b * sun[1] + dome * sun[2], -0.35, 1)
        shade = 0.42 + 0.5 * lit - 0.38 * (v + 0.35)
        seen = (inside > 0) & (height > top)
        light = np.where(seen, shade, light)
        top = np.where(seen, height, top)
        cover = np.maximum(cover, np.clip(inside * 2.4, 0, 1))
    light += smooth_noise(random, CLOUD, 10, 3) * 0.035
    # Un léger flou marie les boules entre elles.
    for _ in range(3):
        light = (light + np.roll(light, 1, 0) + np.roll(light, -1, 0)
                 + np.roll(light, 1, 1) + np.roll(light, -1, 1)) / 5
        cover = (cover + np.roll(cover, 1, 0) + np.roll(cover, -1, 0)
                 + np.roll(cover, 1, 1) + np.roll(cover, -1, 1)) / 5
    thick = np.clip(1.1 - np.hypot(x * 1.1, (y - 0.05) * 1.3), 0, 1)
    ragged = np.clip(cover * 1.15 - 0.12 + smooth_noise(random, CLOUD, 7, 3) * 0.1 * (cover < 0.95), 0, 1)
    return np.stack([light, thick, np.zeros_like(light), ragged], -1)


def bake_clouds():
    random = np.random.default_rng(21)
    sprites = [cloud(random) for _ in range(4)]
    sheet = np.concatenate([np.concatenate(sprites[:2], 1), np.concatenate(sprites[2:], 1)], 0)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).round().astype('uint8')).save(
        'assets/world/storm_clouds.webp', quality=90, method=6, exact=True)


def streaks(random, count, longest, width):
    """Traits verticaux qui s'effilent, sur une image qui se répète."""
    y, x = np.mgrid[0:RAIN, 0:RAIN]
    image = np.zeros((RAIN, RAIN))
    for _ in range(count):
        u, v = random.random(2) * RAIN
        length = random.uniform(0.45, 1) * longest
        across = np.abs((x - u + RAIN / 2) % RAIN - RAIN / 2)
        along = ((y - v) % RAIN) / length
        drop = np.clip(1 - across / width, 0, 1) * np.where(along < 1, along ** 1.5, 0)
        image = np.maximum(image, drop * random.uniform(0.5, 1))
    return image


def bake_rain():
    random = np.random.default_rng(5)
    veils = np.clip(0.5 + smooth_noise(random, RAIN, 2, 3) * 0.22, 0, 1)
    sheet = np.stack([
        streaks(random, 70, 74, 1.5), streaks(random, 260, 40, 1.0), veils,
    ], -1)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).round().astype('uint8')).save(
        'assets/world/rain.webp', quality=95, method=6)


bake_clouds()
bake_rain()

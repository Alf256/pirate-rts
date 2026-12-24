# Fabrique les vagues et l'écume. Usage, depuis la racine du dépôt :
# python3 tools/models/sea_textures.py
#
# waves.webp : une mer qui bouge vraiment, calculée à partir d'un spectre de vagues comme au
# cinéma. 32 images empilées forment une boucle de 8 secondes sans raccord, ni sur les bords ni
# dans le temps. Rouge et vert : pente ; bleu : hauteur ; transparence : écume des crêtes.
# foam.webp : rouge, dentelle d'écume ; vert, bulles serrées ; bleu, lumière au fond de l'eau.
import numpy as np
from PIL import Image

SIZE = 192
FRAMES = 32
LOOP = 8.0
# Côté du carré de mer, en unités de carte, et longueur des vagues dominantes.
TILE = 72.0
DOMINANT = 17.0
PERIOD = 3.4
WIND = np.deg2rad(28)
# Resserre les crêtes et élargit les creux.
CHOP = 0.62


def sample(image, y, x):
    """Lit entre les pixels une image qui se répète."""
    top, left = np.floor(y).astype(int), np.floor(x).astype(int)
    v, u = y - top, x - left
    read = lambda i, j: image[(top + i) % SIZE, (left + j) % SIZE]
    return ((read(0, 0) * (1 - u) + read(0, 1) * u) * (1 - v)
            + (read(1, 0) * (1 - u) + read(1, 1) * u) * v)


def spectrum(random):
    k = np.fft.fftfreq(SIZE) * SIZE * 2 * np.pi / TILE
    kx, ky = np.meshgrid(k, k)
    size = np.hypot(kx, ky)
    size[0, 0] = 1
    peak = 2 * np.pi / DOMINANT
    along = (kx * np.cos(WIND) + ky * np.sin(WIND)) / size
    power = size ** -4.6 * np.exp(-1.25 * (peak / size) ** 2)
    power *= np.where(along > 0, along ** 6, 0.01 * along ** 2)
    # Les plus courtes changent trop vite pour 32 images : la petite houle les dessine.
    power *= np.exp(-((size * 0.42) ** 4) * 0.25)
    power[0, 0] = 0
    phase = np.exp(2j * np.pi * random.random((SIZE, SIZE)))
    wave = np.sqrt(power) * phase * random.rayleigh(1, (SIZE, SIZE))
    # Chaque vague fait un nombre entier d'allers-retours pendant la boucle.
    turns = np.maximum(np.round(LOOP / PERIOD * np.sqrt(size / peak)), 1)
    return kx, ky, size, wave, turns


def frames():
    kx, ky, size, wave, turns = spectrum(np.random.default_rng(12))
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    pixel = TILE / SIZE
    heights, crests = [], []
    scale = None
    for frame in range(FRAMES):
        now = wave * np.exp(-2j * np.pi * turns * frame / FRAMES)
        field = lambda values: np.fft.ifft2(values).real
        height = field(now)
        if scale is None:
            scale = 1.0 / height.std()
        height = height * scale
        push = [field(1j * axis / size * now) * scale * CHOP for axis in (kx, ky)]
        stretch = [field(-a * b / size * now) * scale * CHOP
                   for a, b in ((kx, kx), (ky, ky), (kx, ky))]
        # L'eau se resserre sous les crêtes : là où elle se replie, la vague casse.
        crests.append((1 + stretch[0]) * (1 + stretch[1]) - stretch[2] ** 2)
        at = (y, x)
        for _ in range(6):
            at = (y - sample(push[1], *at) / pixel, x - sample(push[0], *at) / pixel)
        heights.append(sample(height, *at))
        crests[-1] = sample(crests[-1], *at)
    return np.array(heights), np.array(crests), pixel


def bake_waves():
    heights, folds, pixel = frames()
    low, high = np.percentile(folds, [1.5, 11])
    breaking = np.clip((high - folds) / (high - low), 0, 1)
    # L'écume reste un moment derrière la crête : deux tours pour refermer la boucle.
    foam = np.zeros((SIZE, SIZE))
    trails = [None] * FRAMES
    for step in range(FRAMES * 2):
        spread = sum(np.roll(foam, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1)) / 9
        foam = np.maximum(breaking[step % FRAMES], spread * 0.9)
        trails[step % FRAMES] = foam
    images = []
    for frame in range(FRAMES):
        h = heights[frame]
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * pixel)
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * pixel)
        images.append(np.stack([0.5 + dx * 0.32, 0.5 + dy * 0.32, 0.5 + h / 7, trails[frame]], -1))
    sheet = (np.clip(np.concatenate(images), 0, 1) * 255).round().astype('uint8')
    Image.fromarray(sheet).save('assets/world/waves.webp', lossless=True, exact=True, quality=100)


def cells(random, across, size):
    """Distances aux deux points les plus proches, un point par case d'une grille."""
    y, x = np.mgrid[0:size, 0:size] / size
    points = random.random((across, across, 2)) * 0.9
    wobble = np.zeros((2, size, size))
    for turns in (2, 3, 5, 9):
        a, b = random.random(2) * 2 * np.pi
        wobble[0] += np.sin(2 * np.pi * turns * y + a + np.sin(2 * np.pi * turns * x)) * 0.028 / turns
        wobble[1] += np.sin(2 * np.pi * turns * x + b + np.sin(2 * np.pi * turns * y)) * 0.028 / turns
    x, y = (x + wobble[0]) * across, (y + wobble[1]) * across
    column, row = np.floor(x).astype(int), np.floor(y).astype(int)
    first, second = np.full((size, size), 9.0), np.full((size, size), 9.0)
    for i in (-2, -1, 0, 1, 2):
        for j in (-2, -1, 0, 1, 2):
            point = points[(row + i) % across, (column + j) % across]
            far = np.hypot(column + j + point[..., 0] - x, row + i + point[..., 1] - y)
            second = np.where(far < first, first, np.minimum(second, far))
            first = np.minimum(first, far)
    return first, second


def bake_foam():
    random = np.random.default_rng(7)
    size = 512
    lace = np.zeros((size, size))
    for across, weight in ((8, 1.0), (16, 0.8), (32, 0.55)):
        first, second = cells(random, across, size)
        lace = np.maximum(lace, weight * np.exp(-((second - first) / 0.17) ** 1.1))
        lace += 0.16 * weight * np.exp(-((second - first) / 0.5) ** 2)
    bubbles = np.zeros((size, size))
    for across in (30, 56, 95):
        bubbles += np.clip(1 - cells(random, across, size)[0] / 0.62, 0, 1) ** 0.8 / 2
    light = np.zeros((size, size))
    for across, weight in ((8, 0.65), (12, 0.55)):
        first, second = cells(random, across, size)
        light += weight * np.exp(-((second - first) / 0.2) ** 1.3)
    sheet = np.stack([lace / 1.25, bubbles / bubbles.max(), light], -1)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).round().astype('uint8')).save(
        'assets/world/foam.webp', quality=92, method=6)


bake_waves()
bake_foam()

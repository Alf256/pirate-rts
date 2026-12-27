import * as THREE from 'three';
import { random } from './shared.js';

/** Maisons espagnoles : chaux épaisse, pierre ocre, fer forgé et tuiles canal posées une à une. */

/** Colonnes et rangs de l'image `orangeRoof` (architecture_textures.py), et ce qu'elle couvre. */
const [COLUMNS, ROWS] = [10, 8];
const LENGTH = 1.7;
/** Un relief de tuile pour deux rangs de l'image. */
const BAND = (LENGTH / ROWS) * 2;
const LIP = 0.022;
/** Dos d'une tuile de couvert : part de la colonne et hauteur. La fin de la colonne est la rigole. */
const ARCH = [[0, 0], [0.17, 0.05], [0.47, 0.05], [0.66, 0]];

const lerp = (from, to, share) => from.map((value, axis) => value + (to[axis] - value) * share);

/** Pan de tuiles canal, vu de l'extérieur : `low` et `high` vont chacun de gauche à droite. */
export function tiles(b, [lowLeft, lowRight], [highLeft, highRight]) {
  const origin = new THREE.Vector3(...lowLeft);
  const across = new THREE.Vector3(...lowRight).sub(origin);
  if (across.length() < 1e-3) return;
  across.normalize();
  const along = (point) => new THREE.Vector3(...point).sub(origin).dot(across);
  const up = new THREE.Vector3(...highLeft).sub(origin);
  up.addScaledVector(across, -up.dot(across));
  const slope = up.length();
  up.normalize();
  const normal = across.clone().cross(up);
  const point = (x, y, lift) => {
    const at = origin.clone().addScaledVector(across, x).addScaledVector(up, y).addScaledVector(normal, lift);
    return [at.x, at.y, at.z];
  };
  const [position, uv] = [[], []];
  const face = (corners, places) => {
    for (let i = 1; i + 1 < corners.length; i++) {
      for (const k of [0, i, i + 1]) {
        position.push(...corners[k]);
        uv.push(...places[k]);
      }
    }
  };
  const width = LENGTH / COLUMNS;
  const [from, to] = [[0, along(highLeft)], [along(lowRight), along(highRight)]];
  const count = Math.max(1, Math.round(slope / BAND));
  const shift = b.random.next() * width;
  const start = Math.floor(b.random.next() * COLUMNS);
  for (let band = 0; band < count; band++) {
    const [low, high] = [band / count, (band + 1) / count];
    const edge = ([a, c], share) => a + (c - a) * share;
    const [left, right] = [edge(from, low), edge(to, low)];
    const line = (Math.floor(b.random.next() * (ROWS / 2)) * 2) / ROWS;
    // Hauteur du pan au-dessus du bas du rang, de 0 à 1 : les arêtiers coupent les tuiles.
    const reach = (x) => {
      const inLeft = from[1] > from[0] + 1e-4 ? (x - left) / ((from[1] - from[0]) * (high - low)) : 1;
      const inRight = to[1] < to[0] - 1e-4 ? (right - x) / ((to[0] - to[1]) * (high - low)) : 1;
      return Math.max(0, Math.min(1, inLeft, inRight));
    };
    for (let k = Math.floor((left - shift) / width); shift + k * width < right; k++) {
      const column = (((k + start) % COLUMNS) + COLUMNS) % COLUMNS;
      const stops = [...ARCH, [1, 0]].map(([share, lift]) => [shift + (k + share) * width, share, lift]);
      const front = [];
      for (let i = 0; i + 1 < stops.length; i++) {
        const [p, q] = [stops[i], stops[i + 1]];
        const cut = [Math.max(p[0], left), Math.min(q[0], right)];
        if (cut[1] - cut[0] < 1e-4) continue;
        const ends = cut.map((x) => {
          const share = (x - p[0]) / (q[0] - p[0]);
          return [x, p[1] + (q[1] - p[1]) * share, p[2] + (q[2] - p[2]) * share, reach(x)];
        });
        const place = ([, share], height) => [(column + share) / COLUMNS, line + ((1 - height) * 2) / ROWS];
        const foot = ([x, , lift]) => point(x, low * slope, lift + LIP);
        const head = ([x, , lift, top]) => point(x, (low + (high - low) * top) * slope, lift * 0.85 + LIP * (1 - top));
        face([foot(ends[0]), foot(ends[1]), head(ends[1]), head(ends[0])],
          [place(ends[0], 0), place(ends[1], 0), place(ends[1], ends[1][3]), place(ends[0], ends[0][3])]);
        if (i < ARCH.length - 1) front.push(...(front.length ? [ends[1]] : ends));
      }
      if (front.length < 2) continue;
      // Le bout rond de la tuile, au-dessus du rang du dessous.
      const ends = [front[0], front.at(-1)].map(([x]) => point(x, low * slope, 0));
      const rim = front.map(([x, , lift]) => point(x, low * slope, lift + LIP)).reverse();
      const shade = [(column + 0.3) / COLUMNS, line + 0.1 / ROWS];
      face([ends[0], ends[1], ...rim], [ends[0], ends[1], ...rim].map(() => shade));
    }
  }
  b.mapped('orangeRoof', position, uv);
}

/** Pans de tuiles superposés : chaque étage est [demi-largeur, demi-profondeur, hauteur]. */
export function tiledTiers(b, levels) {
  const corners = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
  const at = ([x, z, y], [i, k]) => [i * x, y, k * z];
  for (let level = 0; level + 1 < levels.length; level++) {
    const [low, high] = [levels[level], levels[level + 1]];
    corners.forEach((from, i) => {
      const to = corners[(i + 1) % 4];
      tiles(b, [at(low, from), at(low, to)], [at(high, from), at(high, to)]);
    });
  }
}

/** Coupole de tuiles, à pans, et ses arêtes de pierre. `profile` donne [rayon, hauteur], de bas en haut. */
export function tiledDome(b, profile, sides = 10) {
  const at = ([radius, y], i) => {
    const angle = ((i + 0.5) / sides) * Math.PI * 2;
    return [Math.sin(angle) * radius, y, Math.cos(angle) * radius];
  };
  for (let tier = 0; tier + 1 < profile.length; tier++) {
    const [low, high] = [profile[tier], profile[tier + 1]];
    for (let i = 0; i < sides; i++) {
      tiles(b, [at(low, i), at(low, i + 1)], [at(high, i), at(high, i + 1)]);
      b.beam('ochrePlaster', at(low, i), at(high, i), 0.05, 0.05);
    }
  }
}

/** Grille de fer forgé en saillie, entre deux petites consoles de pierre. */
function grille(b, x, y, w, h, isSimple) {
  const [wide, tall, out] = [w + 0.08, h + 0.12, 0.13];
  const bars = isSimple ? 3 : 5;
  for (let i = 0; i < bars; i++) b.box('iron', [0.017, tall, 0.017], x + (i / (bars - 1) - 0.5) * wide, y + 0.02, out);
  for (const up of isSimple ? [-0.3, 0.34] : [-0.4, 0, 0.44]) {
    b.box('iron', [wide + 0.02, 0.02, 0.02], x, y + up * tall + 0.02, out);
    for (const side of isSimple ? [] : [-1, 1]) b.box('iron', [0.018, 0.02, out], x + side * wide * 0.5, y + up * tall + 0.02, out / 2);
  }
  if (isSimple) return;
  // Pointes au-dessus de la grille.
  for (let i = 0; i < bars; i += 2) b.cylinder('iron', [0.002, 0.018, 0.07, 4], x + (i / (bars - 1) - 0.5) * wide, y + tall / 2 + 0.05, out);
}

/** Fenêtre centrée en (x, y) : tableau creusé, encadrement de pierre ocre, appui et fronton. */
export function spanishWindow(b, x, y, { w = 0.32, h = 0.46, shutters = true, hasGrille = false, isSimple = false } = {}) {
  const half = w / 2;
  b.box('shadow', [w + 0.03, h + 0.03, 0.02], x, y, 0.004);
  b.picture('window', 'spanish', w, h, x, y, 0.018);
  const stone = 'ochrePlaster';
  for (const side of [-1, 1]) {
    b.box(stone, [0.07, h + 0.06, 0.08], x + side * (half + 0.03), y, 0.03);
    // Oreilles de l'encadrement.
    if (!isSimple) for (const up of [-1, 1]) b.box(stone, [0.05, 0.1, 0.07], x + side * (half + 0.075), y + up * (h / 2 - 0.02), 0.028);
  }
  b.box(stone, [w + 0.2, 0.075, 0.09], x, y + h / 2 + 0.035, 0.035);
  b.box('paleStone', [w + 0.26, 0.04, 0.13], x, y + h / 2 + 0.09, 0.05);
  b.box('paleStone', [w + 0.24, 0.05, 0.15], x, y - h / 2 - 0.03, 0.06);
  if (!isSimple) {
    b.box(stone, [0.09, 0.13, 0.1], x, y + h / 2 + 0.05, 0.05);
    for (const side of [-1, 1]) b.box(stone, [0.05, 0.08, 0.09], x + side * half, y - h / 2 - 0.09, 0.035);
  }
  if (hasGrille) {
    grille(b, x, y, w, h, isSimple);
    return;
  }
  if (!shutters) return;
  // Volets de bois plein, à panneaux, ouverts contre le mur.
  for (const side of [-1, 1]) {
    b.at(x + side * (half + 0.07), y, 0.05, side * -0.2, () => b.hang(-1, () => {
      const width = w * 0.52;
      b.box('darkPlanks', [width, h, 0.024], (side * width) / 2, 0, 0);
      if (isSimple) {
        b.picture('shutter', 'spanish', width, h, (side * width) / 2, 0, 0.015);
        return;
      }
      for (const [up, tall] of [[0.24, 0.4], [-0.24, 0.4]]) b.box('planks', [width - 0.06, h * tall, 0.02], (side * width) / 2, up * h, 0.012);
      for (const up of [-0.34, 0.34]) b.box('iron', [width * 0.7, 0.02, 0.01], side * width * 0.35, up * h, 0.026);
    }));
  }
}

/** Chaînes d'angle en pierre de taille, posées en harpe. */
export function harpedCorners(b, w, d, from, height) {
  const count = Math.max(2, Math.round(height / 0.2));
  const step = height / count;
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) {
      for (let i = 0; i < count; i++) {
        const [a, c] = i % 2 ? [0.24, 0.14] : [0.14, 0.24];
        b.box('ochrePlaster', [a, step - 0.022, c], x * (w / 2 - a / 2 + 0.028), from + (i + 0.5) * step, z * (d / 2 - c / 2 + 0.028));
      }
    }
  }
}

/** Bougainvillier qui déborde d'un angle ou d'un balcon. */
function bougainvillea(b, x, y, z, reach, seed) {
  const { range } = random(seed);
  for (let i = 0; i < 26; i++) {
    const share = range(0, 1);
    b.add(i % 3 ? 'flower' : 'leafDark', new THREE.IcosahedronGeometry(range(0.045, 0.085), 0),
      x + range(-0.2, 0.2) * (1 - share * 0.4), y + share * reach, z + range(0, 0.07));
  }
}

/** Balcon de bois tourné sur consoles, son garde-corps et sa couverture qui sèche. */
function spanishBalcony(b, x, y, width = 1) {
  const wood = 'darkPlanks';
  b.box('planks', [width, 0.05, 0.46], x, y, 0.24);
  b.box(wood, [width + 0.05, 0.07, 0.06], x, y - 0.02, 0.46);
  for (const share of [-0.38, 0, 0.38]) {
    b.box(wood, [0.07, 0.09, 0.4], x + share * width, y - 0.07, 0.2);
    b.box(wood, [0.07, 0.09, 0.22], x + share * width, y - 0.15, 0.11);
  }
  for (const side of [-1, 1]) {
    b.box(wood, [0.06, 0.46, 0.06], x + side * (width / 2 - 0.03), y + 0.23, 0.44);
    b.box(wood, [0.05, 0.05, 0.44], x + side * (width / 2 - 0.03), y + 0.42, 0.22);
    b.cylinder(wood, [0.02, 0.035, 0.07, 6], x + side * (width / 2 - 0.03), y + 0.49, 0.44);
    for (const z of [0.12, 0.28]) b.box(wood, [0.03, 0.36, 0.03], x + side * (width / 2 - 0.03), y + 0.21, z);
  }
  b.box(wood, [width, 0.05, 0.07], x, y + 0.42, 0.44);
  for (let i = 1; i < 8; i++) {
    const at = x + (i / 8 - 0.5) * (width - 0.06);
    b.box(wood, [0.026, 0.36, 0.026], at, y + 0.2, 0.44);
    b.box(wood, [0.045, 0.09, 0.045], at, y + 0.2, 0.44);
  }
  b.box('redCloth', [0.32, 0.3, 0.02], x + 0.22, y + 0.27, 0.485);
}

/** Murs d'un étage : soubassement de pierre, chaux blanche, chaînes d'angle et bandeau. */
export function spanishFloor(b, { w, d, from, height, level, hasDoor, door, onWalls, bays, plinth, isPlain }) {
  b.box('whitePlaster', [w, height, d], 0, from + height / 2, 0);
  if (level) {
    b.box('ochrePlaster', [w + 0.08, 0.06, d + 0.08], 0, from, 0);
    b.box('paleStone', [w + 0.14, 0.035, d + 0.14], 0, from + 0.045, 0);
  } else {
    b.box('paleStone', [w + 0.07, 0.3, d + 0.07], 0, from + 0.13, 0);
    b.box('ochrePlaster', [w + 0.1, 0.045, d + 0.1], 0, from + 0.3, 0);
  }
  const foot = level ? 0.07 : 0.33;
  harpedCorners(b, w, d, from + foot, height - foot);
  onWalls(b, w, d, (length, name) => bays(length, 1.05).forEach((x, i, all) => {
    const isMiddle = i === all.length >> 1;
    if (hasDoor && name === 'front' && isMiddle) {
      b.at(0, from - plinth, 0, 0, () => {
        door(x);
        portal(b, x, 0.66, 0.9);
      });
      return;
    }
    const isBalcony = level > 0 && name === 'front' && isMiddle;
    const isSimple = isPlain ? name !== 'front' : name === 'back';
    const y = from + (isBalcony ? 0.46 : level ? 0.54 : 0.62);
    spanishWindow(b, x, y, { w: 0.32, h: isBalcony ? 0.7 : 0.44, hasGrille: !level, isSimple });
    if (isBalcony) spanishBalcony(b, x, from + 0.06);
  }));
  if (!level && !isPlain) bougainvillea(b, w / 2 - 0.16, from + 0.3, d / 2 + 0.04, height * 0.95, Math.round(w * 100));
}

/** Portail de pierre : deux pilastres, leur corniche et deux pinacles. */
function portal(b, x, w, h) {
  const top = h + w / 2 + 0.14;
  for (const side of [-1, 1]) {
    const at = x + side * (w / 2 + 0.19);
    b.box('paleStone', [0.15, 0.2, 0.15], at, 0.1, 0.06);
    b.box('ochrePlaster', [0.11, top - 0.2, 0.1], at, 0.2 + (top - 0.2) / 2, 0.045);
    b.box('paleStone', [0.16, 0.06, 0.15], at, top, 0.06);
    b.cylinder('paleStone', [0.012, 0.05, 0.16, 6], at, top + 0.16, 0.07);
  }
  b.box('ochrePlaster', [w + 0.5, 0.07, 0.12], x, top + 0.05, 0.05);
  b.box('paleStone', [w + 0.6, 0.04, 0.18], x, top + 0.1, 0.07);
}

/** Corniche de chaux et consoles de bois sous les tuiles. */
export function corbels(b, w, d, y, onWalls, step = 0.3) {
  b.box('ochrePlaster', [w + 0.08, 0.07, d + 0.08], 0, y - 0.13, 0);
  b.box('whitePlaster', [w + 0.14, 0.05, d + 0.14], 0, y - 0.07, 0);
  onWalls(b, w, d, (length) => {
    const count = Math.max(2, Math.round(length / step));
    for (let i = 0; i < count; i++) {
      const x = ((i + 0.5) / count - 0.5) * length;
      b.box('darkPlanks', [0.06, 0.075, 0.32], x, y - 0.02, 0.15);
    }
  });
}

/** Cheminée blanchie, sous son petit toit de tuiles percé de niches. */
export function spanishChimney(b, x, y, z, top, width = 0.32) {
  b.box('whitePlaster', [width, top - y, width], x, (top + y) / 2, z);
  b.box('ochrePlaster', [width + 0.09, 0.05, width + 0.09], x, top - 0.1, z);
  b.box('coal', [width * 0.8, 0.14, width * 0.8], x, top + 0.02, z);
  for (const i of [-1, 1]) for (const k of [-1, 1]) b.box('whitePlaster', [0.08, 0.16, 0.08], x + i * (width / 2 - 0.04), top + 0.02, z + k * (width / 2 - 0.04));
  b.at(x, 0, z, 0, () => {
    const [half, rise] = [width / 2 + 0.08, 0.15];
    const corners = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
    corners.forEach(([i, k], n) => {
      const [p, q] = corners[(n + 1) % 4];
      b.sheet('orangeRoof', [[i * half, top + 0.1, k * half], [p * half, top + 0.1, q * half], [0, top + 0.1 + rise, 0]]);
    });
    b.box('terracotta', [half * 2, 0.03, half * 2], 0, top + 0.09, 0);
    b.add('terracotta', new THREE.SphereGeometry(0.04, 6, 5), 0, top + 0.27, 0);
  });
  b.mark('smoke', x, top + 0.24, z);
}

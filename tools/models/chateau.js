import * as THREE from 'three';
import { random } from './shared.js';

/** Maisons françaises : pierre de taille, enduit clair, ardoises posées rang par rang et zinc. */

/** Rangs d'ardoises de l'image `blueRoof` (architecture_textures.py), et ce qu'elle couvre. */
const SLATE_ROWS = 12;
const SLATE_LENGTH = 1.7;
const COURSE = SLATE_LENGTH / SLATE_ROWS;
/** Chaque rang se soulève au-dessus du suivant. */
const LIP = 0.028;
const lerp = (from, to, share) => from.map((value, axis) => value + (to[axis] - value) * share);

/**
 * Pan de toit ardoisé, vu de l'extérieur : `low` et `high` vont chacun de gauche à droite.
 * Chaque rang de l'image couvre un vrai rang d'ardoises, qui recouvre le précédent.
 */
export function slates(b, [lowLeft, lowRight], [highLeft, highRight]) {
  const [a, c, e] = [lowLeft, lowRight, highLeft].map((point) => new THREE.Vector3(...point));
  const across = c.clone().sub(a);
  const width = across.length();
  across.normalize();
  const rise = lerp(highLeft, highRight, 0.5).map((value, axis) => value - (lowLeft[axis] + lowRight[axis]) / 2);
  const normal = across.clone().cross(new THREE.Vector3(...rise)).normalize();
  const count = Math.max(1, Math.round(new THREE.Vector3(...rise).length() / COURSE));
  const start = b.random.next() * SLATE_LENGTH;
  const [position, uv] = [[], []];
  const quad = (points, places) => {
    for (const i of [0, 1, 2, 0, 2, 3]) {
      position.push(...points[i]);
      uv.push(...places[i]);
    }
  };
  for (let row = 0; row < count; row++) {
    const lifted = (point) => point.map((value, axis) => value + normal.getComponent(axis) * LIP);
    const [left, right] = [lerp(lowLeft, highLeft, row / count), lerp(lowRight, highRight, row / count)];
    const [topLeft, topRight] = [lerp(lowLeft, highLeft, (row + 1) / count), lerp(lowRight, highRight, (row + 1) / count)];
    const line = (SLATE_ROWS - 1 - Math.floor(b.random.next() * SLATE_ROWS)) / SLATE_ROWS;
    // L'image se répète en miroir : on coupe le rang à chaque bord.
    const place = (point) => new THREE.Vector3(...point).sub(a).dot(across) + start + row * 0.37;
    const [from, to] = [place(left), place(right)];
    const cuts = [0];
    for (let k = Math.ceil(from / SLATE_LENGTH + 0.001); k * SLATE_LENGTH < to; k++) cuts.push((k * SLATE_LENGTH - from) / (to - from));
    cuts.push(1);
    const mirrored = (value) => {
      const turn = (value / SLATE_LENGTH) % 2;
      return turn > 1 ? 2 - turn : turn;
    };
    for (let k = 0; k + 1 < cuts.length; k++) {
      const ends = [cuts[k], cuts[k + 1]];
      const [foot, head] = [[left, right], [topLeft, topRight]].map(([p, q]) => ends.map((share) => lerp(p, q, share)));
      const u = ends.map((share, end) => mirrored(from + (to - from) * share - (end ? 1e-4 : -1e-4)));
      quad([lifted(foot[0]), lifted(foot[1]), head[1], head[0]], [
        [u[0], line + 1 / SLATE_ROWS], [u[1], line + 1 / SLATE_ROWS], [u[1], line], [u[0], line],
      ]);
      // La tranche, à l'ombre.
      quad([foot[0], foot[1], lifted(foot[1]), lifted(foot[0])], [
        [u[0], line + 1 / SLATE_ROWS], [u[1], line + 1 / SLATE_ROWS], [u[1], line + 0.97 / SLATE_ROWS], [u[0], line + 0.97 / SLATE_ROWS],
      ]);
    }
  }
  if (width > 0) b.mapped('blueRoof', position, uv);
}

/** Ardoises en écailles sur une forme ronde : `profile` donne [rayon, hauteur], de bas en haut. */
export function slatedLathe(b, profile, sides = 14) {
  const at = ([radius, y], i) => [Math.sin((i / sides) * Math.PI * 2) * radius, y, Math.cos((i / sides) * Math.PI * 2) * radius];
  for (let tier = 0; tier + 1 < profile.length; tier++) {
    for (let i = 0; i < sides; i++) {
      const [low, high] = [profile[tier], profile[tier + 1]];
      slates(b, [at(low, i), at(low, i + 1)], [at(high, i), at(high, i + 1)]);
    }
  }
}

/** Voûte ardoisée, faîte selon X. */
export function slatedVault(b, length, radius, sides = 12) {
  const at = (x, i) => [x, Math.sin((i / sides) * Math.PI) * radius, Math.cos((i / sides) * Math.PI) * radius];
  const half = length / 2;
  for (let i = 0; i < sides; i++) slates(b, [at(-half, i), at(half, i)], [at(-half, i + 1), at(half, i + 1)]);
  b.cylinder('steel', [0.06, 0.06, length, 7], 0, radius + 0.02, 0, 0, 0, Math.PI / 2);
}

/** Pans ardoisés superposés : chaque étage est [demi-largeur, demi-profondeur, hauteur]. */
export function slatedTiers(b, tiers) {
  const corners = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
  const corner = ([x, z, y], [i, k]) => [i * x, y, k * z];
  for (let tier = 0; tier + 1 < tiers.length; tier++) {
    const [low, high] = [tiers[tier], tiers[tier + 1]];
    corners.forEach((from, i) => {
      const to = corners[(i + 1) % 4];
      slates(b, [corner(low, from), corner(low, to)], [corner(high, from), corner(high, to)]);
      // Arêtier de zinc.
      b.beam('steel', corner(low, from), corner(high, from), 0.045, 0.05);
    });
  }
}

/** Moulure qui fait le tour : [débord, hauteur] de chaque lit, de bas en haut. */
function moulding(b, tile, w, d, y, beds) {
  let at = y;
  for (const [reach, height] of beds) {
    b.box(tile, [w + reach * 2, height, d + reach * 2], 0, at + height / 2, 0);
    at += height;
  }
  return at;
}

const CORNICE = [[0.05, 0.06], [0.1, 0.05], [0.2, 0.06], [0.24, 0.035]];

/** Corniche à modillons, sous la gouttière de zinc. */
export function cornice(b, w, d, y, onWalls, step = 0.21) {
  const top = moulding(b, 'pale', w, d, y, CORNICE);
  onWalls(b, w, d, (length) => {
    const count = Math.round(length / step);
    for (let i = 0; i <= count; i++) b.box('pale', [0.075, 0.075, 0.12], (i / count - 0.5) * (length + 0.06), y + 0.075, 0.12);
    b.box('steel', [length + 0.56, 0.05, 0.06], 0, top + 0.02, 0.26);
  });
  return top;
}

/** Descentes de gouttière aux angles de derrière et de côté. */
export function drainpipes(b, w, d, from, to) {
  for (const [x, z] of [[-1, 1], [1, -1]]) {
    b.cylinder('steel', [0.035, 0.035, to - from, 6], x * (w / 2 + 0.06), (from + to) / 2, z * (d / 2 - 0.34));
    for (const share of [0.15, 0.55, 0.9]) b.box('iron', [0.1, 0.03, 0.1], x * (w / 2 + 0.05), from + (to - from) * share, z * (d / 2 - 0.34));
  }
}

/** Fenêtre à encadrement de pierre, cintrée, avec sa clef, son appui sur consoles et ses volets. */
export function frenchWindow(b, x, y, { w = 0.32, h = 0.6, shutters = true, isOpen = 0, balcony = false, isSimple = false } = {}) {
  const [half, top] = [w / 2, y + h / 2];
  b.picture('window', 'french', w, h, x, y, 0.012);
  for (const side of [-1, 1]) {
    b.box('pale', [0.075, h + 0.02, 0.13], x + side * (half + 0.035), y, 0.035);
    // Harpage : une pierre sur deux déborde.
    for (const step of isSimple ? [] : [-0.32, 0.02, 0.36]) b.box('pale', [0.05, h * 0.16, 0.1], x + side * (half + 0.09), y + h * step, 0.02);
  }
  const stones = isSimple ? 3 : 5;
  for (let i = 0; i < stones; i++) {
    const share = (i + 0.5) / stones - 0.5;
    const isKey = i === stones >> 1;
    b.box('pale', [(w + 0.2) / stones - 0.008, isKey ? 0.17 : 0.11, isKey ? 0.19 : 0.14],
      x + share * (w + 0.2), top + 0.06 - share * share * 0.12 + (isKey ? 0.02 : 0), 0.035, 0, 0, -share * 0.3);
  }
  b.box('pale', [w + 0.3, 0.05, 0.2], x, y - h / 2 - 0.03, 0.07);
  for (const side of isSimple ? [] : [-1, 1]) b.box('pale', [0.06, 0.09, 0.12], x + side * (half + 0.03), y - h / 2 - 0.095, 0.04);
  if (balcony) {
    // Garde-corps de fer forgé.
    const [low, high] = [y - h / 2 + 0.02, y - h / 2 + 0.25];
    for (const at of [low, high]) b.box('iron', [w + 0.18, 0.022, 0.022], x, at, 0.2);
    for (let i = 0; i < 7; i++) b.box('iron', [0.014, 0.23, 0.014], x + (i / 6 - 0.5) * (w + 0.15), (low + high) / 2, 0.2);
    for (const side of [-1, 1]) b.box('iron', [0.018, 0.022, 0.16], x + side * (half + 0.08), high, 0.12);
    b.box('gold', [0.07, 0.09, 0.02], x, (low + high) / 2, 0.215);
  }
  if (!shutters) return;
  for (const side of [-1, 1]) {
    b.at(x + side * (half + 0.075), y, 0.095, side * -(0.2 + isOpen), () => b.hang(-1, () => {
      const width = w * 0.5;
      b.box('blueShutter', [width, h, 0.022], (side * width) / 2, 0, 0);
      if (isSimple) {
        b.picture('shutter', 'french', width, h, (side * width) / 2, 0, 0.014);
        return;
      }
      for (const rail of [-0.47, 0, 0.47]) b.box('blueShutter', [width, 0.045, 0.045], (side * width) / 2, h * rail, 0);
      for (const edge of [0.07, 0.93]) b.box('blueShutter', [0.032, h, 0.045], side * width * edge, 0, 0);
      for (let i = 0; i < 7; i++) {
        if (i === 3) continue;
        b.box('blueShutter', [width * 0.8, 0.02, 0.03], (side * width) / 2, h * (i / 6 - 0.5) * 0.8, 0.008, 0.6);
      }
      for (const pin of [-0.3, 0.3]) b.box('iron', [width * 0.45, 0.022, 0.012], side * width * 0.22, h * pin, 0.03);
    }));
  }
}

/** Chaînage d'angle à bossages. */
export function quoins(b, w, d, from, height) {
  const count = Math.round(height / 0.17);
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) {
      for (let i = 0; i < count; i++) {
        const [long, wide] = i % 2 ? [0.17, 0.29] : [0.29, 0.17];
        b.box('pale', [long, height / count - 0.022, wide],
          x * (w / 2 - long / 2 + 0.035), from + ((i + 0.5) * height) / count, z * (d / 2 - wide / 2 + 0.035));
      }
    }
  }
}

/** Lierre qui grimpe le long d'un angle. */
function ivy(b, x, z, from, height, seed) {
  const { range } = random(seed);
  for (let i = 0; i < 34; i++) {
    const share = range(0, 1) ** 1.5;
    const spread = 0.42 * (1 - share * 0.7);
    const isFront = i % 2;
    b.add(i % 3 ? 'leafDark' : 'leaf', new THREE.IcosahedronGeometry(range(0.05, 0.1), 0),
      x + (isFront ? -range(0, spread) : 0.05), from + share * height, z + (isFront ? 0.06 : -range(0, spread)));
  }
}

/** Murs d'un étage : bossages au rez-de-chaussée, enduit clair et chaînages au-dessus. */
export function frenchFloor(b, { w, d, from, height, level, hasDoor, door, onWalls, bays, plinth, isPlain }) {
  if (level) {
    b.box('plaster', [w, height, d], 0, from + height / 2, 0);
    quoins(b, w, d, from + 0.1, height - 0.1);
    moulding(b, 'pale', w, d, from - 0.05, [[0.045, 0.05], [0.085, 0.05], [0.05, 0.035]]);
  } else {
    b.box('stone', [w + 0.1, 0.2, d + 0.1], 0, from + 0.1, 0);
    b.box('pale', [w + 0.07, 0.035, d + 0.07], 0, from + 0.215, 0);
    b.box('stone', [w - 0.03, height, d - 0.03], 0, from + height / 2, 0);
    // Assises de pierre de taille, séparées par des joints creux.
    const count = Math.round((height - 0.23) / 0.155);
    const bed = (height - 0.23) / count;
    for (let i = 0; i < count; i++) {
      b.box('paleStone', [w + 0.02, bed - 0.026, d + 0.02], 0, from + 0.23 + (i + 0.5) * bed, 0);
    }
  }
  onWalls(b, w, d, (length, name) => bays(length).forEach((x, i, all) => {
    const isMiddle = i === all.length >> 1;
    if (hasDoor && name === 'front' && isMiddle) {
      b.at(0, from - plinth, 0, 0, () => door(x));
      return;
    }
    frenchWindow(b, x, from + height * (level ? 0.54 : 0.55), {
      h: level ? 0.62 : 0.56, isOpen: ((i * 7 + length * 3) % 3) * 0.12, balcony: level > 0 && !isPlain, isSimple: isPlain ? name !== 'front' : name === 'back',
    });
  }));
}

/** Lucarne de pierre à ailerons, sous un fronton pointu ou cintré, couverte d'ardoises. */
export function frenchDormer(b, x, y, z, isRound) {
  const [w, h, depth] = [0.46, 0.5, 0.6];
  b.at(x, y, z, 0, () => {
    b.box('plaster', [w, h, depth], 0, h / 2, -depth / 2);
    b.picture('window', 'french', 0.25, 0.37, 0, h * 0.5, 0.014);
    for (const side of [-1, 1]) {
      b.box('pale', [0.085, h, 0.09], side * 0.17, h / 2, 0.01);
      // Aileron en volute au pied de chaque jambage.
      b.cylinder('pale', [0.075, 0.075, 0.07, 9], side * (w / 2 + 0.05), 0.09, 0, Math.PI / 2);
      b.cylinder('pale', [0.045, 0.045, 0.06, 8], side * (w / 2 + 0.02), 0.22, 0, Math.PI / 2);
    }
    b.box('pale', [w + 0.18, 0.05, 0.16], 0, 0.02, 0.03);
    b.box('pale', [w + 0.14, 0.06, 0.15], 0, h + 0.02, 0.02);
    const half = w / 2 + 0.09;
    const outline = isRound
      ? Array.from({ length: 9 }, (_, i) => [Math.cos((i / 8) * Math.PI) * half, Math.sin((i / 8) * Math.PI) * 0.19])
      : [[half, 0], [0, 0.23], [-half, 0]];
    const shape = new THREE.Shape(outline.map((point) => new THREE.Vector2(...point)));
    b.add('pale', new THREE.ExtrudeGeometry(shape, { depth: 0.09, bevelEnabled: false }), 0, h + 0.05, -0.02);
    for (let i = 0; i + 1 < outline.length; i++) {
      const [p, q] = [outline[i], outline[i + 1]];
      b.beam('pale', [p[0], h + 0.07 + p[1], 0.05], [q[0], h + 0.07 + q[1], 0.05], 0.13, 0.045);
    }
    b.cylinder('steel', [0.05, 0.05, 0.03, 8], 0, h + 0.13, 0.08, Math.PI / 2);
    const top = [0, h + 0.25];
    for (const side of [-1, 1]) {
      const eave = side * (w / 2 + 0.07);
      const [front, back] = [[eave, h + 0.03, 0], [eave, h + 0.03, -depth]];
      const [near, far] = [[top[0], top[1], 0], [top[0], top[1], -depth]];
      if (side > 0) slates(b, [front, back], [near, far]);
      else slates(b, [back, front], [far, near]);
    }
    b.beam('steel', [0, h + 0.27, 0.02], [0, h + 0.27, -depth], 0.05, 0.04);
  });
}

/** Souche de cheminée en pierre à bandeaux, son couronnement et ses mitrons. */
export function frenchChimney(b, x, y, z, top) {
  const width = 0.34;
  b.box('stone', [width + 0.08, 0.5, width * 0.86], x, y + 0.2, z);
  b.box('plaster', [width, top - y, width * 0.72], x, (top + y) / 2, z);
  for (const side of [-1, 1]) {
    const count = Math.floor((top - y) / 0.13);
    for (let i = 0; i < count; i++) {
      b.box('pale', [i % 2 ? 0.07 : 0.11, 0.105, width * 0.72 + 0.03], x + side * (width / 2 - 0.03), y + (i + 0.5) * 0.13, z);
    }
  }
  for (const [reach, up] of [[0.05, -0.16], [0.1, -0.1], [0.06, -0.04]]) {
    b.box('pale', [width + reach * 2, 0.055, width * 0.72 + reach * 2], x, top + up, z);
  }
  b.box('coal', [width * 0.8, 0.03, width * 0.5], x, top, z);
  for (const side of [-1, 0, 1]) {
    const height = side ? 0.2 : 0.27;
    b.cylinder('terracotta', [0.042, 0.058, height, 7], x + side * width * 0.3, top + height / 2, z);
    b.cylinder('terracotta', [0.055, 0.055, 0.025, 7], x + side * width * 0.3, top + height, z);
  }
  b.mark('smoke', x, top + 0.24, z);
}

/** Épi de faîtage. */
function finial(b, x, y) {
  b.cylinder('steel', [0.05, 0.09, 0.12, 7], x, y + 0.05, 0);
  b.add('gold', new THREE.SphereGeometry(0.055, 7, 6), x, y + 0.16, 0);
  b.cylinder('gold', [0.006, 0.022, 0.24, 5], x, y + 0.3, 0);
}

/** Comble à la Mansart, d'ardoises et de zinc. Renvoie la hauteur de son faîte. */
export function frenchRoof(b, { w, d, y, options, onWalls, bays }) {
  const base = cornice(b, w, d, y, onWalls);
  drainpipes(b, w, d, 0.05, base);
  const height = 0.92;
  const [breakX, breakZ] = [w / 2 - 0.16, d / 2 - 0.16];
  const ridge = Math.max(0, breakX - breakZ);
  const top = base + height + d * 0.19;
  // Le brisis s'évase au pied, puis se redresse.
  slatedTiers(b, [
    [w / 2 + 0.2, d / 2 + 0.2, base],
    [w / 2 + 0.06, d / 2 + 0.06, base + 0.15],
    [w / 2 - 0.03, d / 2 - 0.03, base + 0.42],
    [breakX, breakZ, base + height],
  ]);
  // Boudin de zinc au changement de pente.
  onWalls(b, breakX * 2, breakZ * 2, (length) => {
    b.cylinder('steel', [0.05, 0.05, length + 0.08, 7], 0, base + height, 0.02, 0, 0, Math.PI / 2);
  });
  slatedTiers(b, [[breakX, breakZ, base + height + 0.02], [ridge, 0.001, top]]);
  b.cylinder('steel', [0.05, 0.05, ridge * 2 + 0.06, 7], 0, top + 0.01, 0, 0, 0, Math.PI / 2);
  onWalls(b, w, d, (length, name) => {
    const isLong = name === 'front' || name === 'back';
    const all = bays(length);
    all.forEach((x, i) => {
      if (!isLong && all.length % 2 && i !== all.length >> 1) return;
      frenchDormer(b, x, base + 0.16, 0.05, (i + (isLong ? 0 : 1)) % 2 === 1);
    });
  });
  if (options.chimney) {
    for (const side of [-1, 1]) frenchChimney(b, side * (w / 2 - 0.42), base + 0.5, -d * 0.1, top + 0.3);
  }
  for (const side of [-1, 1]) finial(b, side * ridge, top);
  ivy(b, -w / 2 + 0.02, -d / 2 + 0.3, 0.1, y * 0.62, 29);
  ivy(b, w / 2, d / 2, 0.1, y * 0.5, 17);
  return top;
}

import * as THREE from 'three';
import { random } from './shared.js';

/** Maisons pirates : bois d'épave, bardeaux de travers, chaume épais et vieilles voiles. */

const LENGTH = 1.7;
/** Un rang de couverture : `rows` et `columns` de l'image, taille des pièces et désordre. */
const SHAKES = { tile: 'shingles', rows: 7, columns: 9, course: 0.24, width: 0.19, lip: 0.03, drop: 0.06, lift: 0.02, gap: 0.012 };
const SHEAVES = { tile: 'thatch', rows: 7, columns: 9, course: 0.33, width: 0.24, lip: 0.075, drop: 0.09, lift: 0.025, gap: 0 };

/** Pan couvert de pièces inégales, vu de l'extérieur : `low` et `high` vont chacun de gauche à droite. */
function ragged(b, [lowLeft, lowRight], [highLeft, highRight], { tile, rows, columns, course, width, lip, drop, lift, gap }) {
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
  const [position, uv] = [[], []];
  const quad = (corners, places) => {
    for (const i of [0, 1, 2, 0, 2, 3]) {
      const [x, y, out] = corners[i];
      const at = origin.clone().addScaledVector(across, x).addScaledVector(up, y).addScaledVector(normal, out);
      position.push(at.x, at.y, at.z);
      uv.push(...places[i]);
    }
  };
  const range = (from, to) => from + (to - from) * b.random.next();
  const count = Math.max(1, Math.round(slope / course));
  const step = slope / count;
  const [left, right] = [along(highLeft) / slope, (along(highRight) - along(lowRight)) / slope];
  const end = along(lowRight);
  for (let row = 0; row < count; row++) {
    const [low, high] = [row * step, (row + 1) * step];
    // Bords du pan à une hauteur donnée : les arêtiers coupent les pièces.
    const from = (y) => left * Math.max(y, 0);
    const to = (y) => end + right * Math.max(y, 0);
    let x = from(low) - range(0, width * 0.6);
    while (x < to(low)) {
      const wide = width * range(0.7, 1.3);
      const foot = low - (row ? range(0, drop) : range(0, drop * 0.6));
      const out = lip + range(0, lift);
      const clip = (value, y) => Math.min(Math.max(value, from(y)), to(y));
      const [a, c, e, f] = [clip(x, low), clip(x + wide - gap, low), clip(x + wide - gap, high), clip(x, high)];
      x += wide;
      if (c - a < 0.01) continue;
      const u = Math.floor(b.random.next() * columns) / columns;
      const v = Math.floor(b.random.next() * rows) / rows;
      const [u1, v1] = [Math.min(1, u + wide / LENGTH), v + 1 / rows];
      const places = [[u, v1], [u1, v1], [u1, v], [u, v]];
      quad([[a, foot, out], [c, foot, out], [e, high, 0.004], [f, high, 0.004]], places);
      const rim = v1 - 0.2 / rows;
      quad([[a, foot, -0.01], [c, foot, -0.01], [c, foot, out], [a, foot, out]], [[u, v1], [u1, v1], [u1, rim], [u, rim]]);
    }
  }
  b.mapped(tile, position, uv);
}

export const shakes = (b, foot, head) => ragged(b, foot, head, SHAKES);
export const sheaves = (b, foot, head) => ragged(b, foot, head, SHEAVES);

/** Vieille voile tendue sur les chevrons : elle creuse entre eux et montre ses coutures. */
export function sail(b, [lowLeft, lowRight], [highLeft, highRight]) {
  const lerp = (p, q, share) => p.map((value, axis) => value + (q[axis] - value) * share);
  const length = new THREE.Vector3(...lowLeft).distanceTo(new THREE.Vector3(...lowRight));
  const bays = Math.max(2, Math.round(length / 0.62));
  const [columns, rows] = [bays * 4, 3];
  const at = (i, k) => {
    const [s, t] = [i / columns, k / rows];
    const [x, y, z] = lerp(lerp(lowLeft, lowRight, s), lerp(highLeft, highRight, s), t);
    return [x, y - 0.04 * Math.abs(Math.sin(s * bays * Math.PI)) * (0.4 + Math.sin(t * Math.PI)), z];
  };
  for (let i = 0; i < columns; i++) {
    for (let k = 0; k < rows; k++) b.sheet('linen', [at(i, k), at(i + 1, k), at(i + 1, k + 1), at(i, k + 1)]);
  }
  for (let i = 0; i <= columns; i += 4) {
    for (let k = 0; k < rows; k++) {
      const [from, to] = [at(i, k), at(i, k + 1)].map(([x, y, z]) => [x, y + 0.015, z]);
      b.beam('rope', from, to, 0.028);
    }
  }
}

/** Couverture en paille ou en bardeaux d'une forme ronde. `profile` donne [rayon, hauteur], de bas en haut. */
export function raggedLathe(b, cover, profile, sides = 9) {
  const at = ([radius, y], i) => [Math.sin((i / sides) * Math.PI * 2) * radius, y, Math.cos((i / sides) * Math.PI * 2) * radius];
  for (let tier = 0; tier + 1 < profile.length; tier++) {
    const [low, high] = [profile[tier], profile[tier + 1]];
    for (let i = 0; i < sides; i++) cover(b, [at(low, i), at(low, i + 1)], [at(high, i), at(high, i + 1)]);
  }
}

/** Bordage d'épave : planches debout inégales, certaines encore peintes, sur un fond sombre. */
export function driftBoards(b, length, from, height, seed) {
  const { range } = random(seed);
  b.sheet('darkPlanks', [[-length / 2, from, 0], [length / 2, from, 0], [length / 2, from + height, 0], [-length / 2, from + height, 0]], true);
  let x = -length / 2;
  while (x < length / 2 - 0.03) {
    const wide = Math.min(range(0.13, 0.24), length / 2 - x);
    const kind = range(0, 1);
    const tile = kind < 0.52 ? 'greyPlanks' : kind < 0.82 ? 'planks' : kind < 0.93 ? 'darkPlanks' : 'wine';
    const [foot, top] = [from + range(-0.02, 0.05), from + height - range(0, 0.05)];
    b.box(tile, [wide - 0.016, top - foot, 0.028], x + wide / 2, (top + foot) / 2, 0.002, 0, 0, range(-0.008, 0.008));
    x += wide;
  }
}

/** Fenêtre de récupération : cadre de guingois, appui épais et volets de planches clouées. */
export function shantyWindow(b, x, y, { w = 0.32, h = 0.4, shutters = true } = {}) {
  const { range } = random(Math.round(Math.abs(x * 131 + y * 57 + w * 900)) + 1);
  const half = w / 2;
  b.picture('window', 'pirate', w, h, x, y, 0.024);
  for (const side of [-1, 1]) b.box('darkPlanks', [0.06, h + 0.1, 0.075], x + side * (half + 0.02), y, 0.035, 0, 0, range(-0.03, 0.03));
  b.box('darkPlanks', [w + 0.22, 0.075, 0.09], x, y + h / 2 + 0.035, 0.045, 0, 0, range(-0.05, 0.05));
  b.box('planks', [w + 0.26, 0.055, 0.15], x, y - h / 2 - 0.035, 0.065, 0, 0, range(-0.03, 0.03));
  if (!shutters) return;
  for (const side of [-1, 1]) {
    // Un volet pend parfois à un seul gond.
    const tilt = range(0, 1) < 0.25 ? side * 0.14 : range(-0.02, 0.02);
    b.at(x + side * (half + 0.05), y, 0.06, side * -0.24, () => b.hang(-1, () => {
      const width = w * 0.54;
      for (const i of [0, 1, 2]) {
        b.box(i === 1 ? 'greyPlanks' : 'planks', [width / 3 - 0.008, h + range(-0.03, 0.03), 0.022], side * width * ((i + 0.5) / 3), 0, 0, 0, 0, tilt);
      }
      for (const up of [-0.3, 0.3]) b.box('darkPlanks', [width, 0.045, 0.018], (side * width) / 2, up * h, 0.018, 0, 0, tilt);
    }));
  }
}

/** Ligatures de cordage autour d'un poteau. */
export function lashing(b, x, y, z, radius = 0.1) {
  for (const up of [-0.045, 0, 0.045]) b.cylinder('rope', [radius, radius, 0.034, 8], x, y + up, z);
}

/** Filet de pêche et ses flotteurs de liège, pendus au mur. */
export function wallNet(b, x, y, w = 0.7, h = 0.55) {
  const at = (i, k) => [x + (i / 6 - 0.5) * w, y - (k / 5) * h - 0.09 * Math.sin((i / 6) * Math.PI) * (1 - k / 5), 0.06];
  for (let i = 0; i <= 6; i++) {
    for (let k = 0; k < 5; k++) {
      if (i < 6) b.line(at(i, k), at(i + 1, k + 1), 0.007);
      if (i > 0) b.line(at(i, k), at(i - 1, k + 1), 0.007);
    }
    if (i % 2 === 0) b.add('planks', new THREE.SphereGeometry(0.035, 6, 5), ...at(i, 0));
  }
}

/** Cheminée de pierres sèches, plus large en bas, coiffée d'un tonneau défoncé. */
export function shantyChimney(b, x, y, z, top) {
  const { range } = random(Math.round(top * 100));
  const count = Math.max(3, Math.round((top - y) / 0.15));
  const step = (top - y) / count;
  for (let i = 0; i < count; i++) {
    const wide = 0.42 - 0.1 * (i / count);
    b.box(i % 3 === 1 ? 'paleStone' : 'stone', [wide + range(-0.03, 0.03), step + 0.01, wide * 0.9 + range(-0.03, 0.03)], x + range(-0.012, 0.012), y + (i + 0.5) * step, z, 0, range(-0.09, 0.09), 0);
  }
  b.cylinder('darkPlanks', [0.13, 0.12, 0.22, 9], x, top + 0.1, z);
  for (const up of [0.04, 0.16]) b.cylinder('iron', [0.138, 0.138, 0.025, 9], x, top + up, z);
  b.cylinder('coal', [0.1, 0.1, 0.02, 9], x, top + 0.215, z);
  b.mark('smoke', x, top + 0.24, z);
}

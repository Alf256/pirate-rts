import * as THREE from 'three';
import { Builder } from './builder.js';
import { doorAt, onWalls, STYLES, windowAt } from './houses.js';
import { SCALE } from './ports.js';
import { awning, barrel, lantern, sack, sacks } from './props.js';
import { chimney } from './chimneys.js';
import { cover, dormer, gableRoof } from './roofs.js';
import { random } from './shared.js';
import { cone } from './upgrade_parts.js';
import { woodpile } from './yards.js';

/**
 * Boulangerie d'une ferme française, un modèle par niveau : un four rond dans sa tour de pierre,
 * coiffé d'un cône d'ardoise, et sa table abritée. Une maison de pierre s'y accole ensuite et
 * s'agrandit. La façade regarde +Z.
 */

const FRENCH = STYLES.french;
const HOUSE = { ...FRENCH, wall: 'stone' };
/**
 * La maison, dès le niveau 2 : milieu et cotes, puis ses cheminées (-1 à gauche) et ses
 * lucarnes. `floors` : ses étages.
 */
export const HOUSES = [
  null,
  { x: -0.7, z: -1.4, w: 1.9, d: 1.45, tall: 1.1, floors: 1, chimneys: [], dormers: [] },
  { x: -0.8, z: -1.4, w: 2.3, d: 1.55, tall: 1.2, floors: 1, chimneys: [], dormers: [-0.25] },
  { x: -0.75, z: -1.4, w: 2.8, d: 1.6, tall: 1.3, floors: 1, chimneys: [-1], dormers: [-0.75, 0.25] },
  { x: -0.75, z: -1.4, w: 3.2, d: 1.7, tall: 2.15, floors: 2, chimneys: [-1], dormers: [-0.85, 0.2] },
];
/** Le four à chaque niveau : le milieu de sa tour, son rayon et la hauteur de ses murs. */
export const OVENS = [
  { x: 0.75, z: -0.85, radius: 0.74, tall: 1.2 }, { x: 0.95, z: -0.85, radius: 0.78, tall: 1.4 },
  { x: 1.1, z: -0.85, radius: 0.84, tall: 1.6 }, { x: 1.4, z: -0.85, radius: 0.9, tall: 1.85 },
  { x: 1.55, z: -0.85, radius: 0.96, tall: 2.45 },
];
/** Hauteur du soubassement sous les murs. */
const PLINTH = 0.16;

/** La tour du four : sa gueule cintrée de brique, sa tablette, son toit et sa souche. */
function oven(b, { x, z, radius, tall }, level, isLit) {
  b.at(x, 0, z, 0, () => {
    b.cylinder('stone', [radius + 0.05, radius + 0.1, 0.8, 18], 0, -0.16, 0);
    b.cylinder('stone', [radius - 0.04, radius, tall - 0.2, 18], 0, 0.2 + (tall - 0.2) / 2, 0);
    b.cylinder('paleStone', [radius + 0.04, radius + 0.04, 0.09, 18], 0, tall - 0.05, 0);
    if (level > 3) b.cylinder('paleStone', [radius + 0.02, radius + 0.02, 0.07, 18], 0, 1.36, 0);
    // La gueule avance un peu, pour rester droite dans un mur rond.
    const front = radius + 0.04;
    b.box('paleStone', [0.72, 0.98, 0.3], 0, 0.5, front - 0.13);
    b.box('shadow', [0.42, 0.3, 0.04], 0, 0.79, front + 0.01);
    if (isLit) b.box('glow', [0.3, 0.1, 0.03], 0, 0.7, front + 0.025);
    for (let i = 0; i < 9; i++) {
      const turn = (i / 8 - 0.5) * Math.PI * 0.9;
      b.tilted([Math.sin(turn) * 0.27, 0.82 + Math.cos(turn) * 0.23, front + 0.03], [0, 0, -turn], () => b.box('terracotta', [0.085, 0.13, 0.08]));
    }
    b.box('stone', [0.78, 0.5, 0.26], 0, 0.27, front + 0.08);
    b.box('pale', [0.9, 0.07, 0.36], 0, 0.55, front + 0.12);
    cone(b, 'blueRoof', 0, tall, 0, radius + 0.17, radius * 1.45, 16);
    // La souche monte derrière, contre la tour.
    const [back, top] = [-radius * 0.92, tall + radius * 1.3 + 0.2];
    if (isLit) chimney(b, 'stone', radius * 0.35, -0.3, back, top, 0.4);
    else b.box('stone', [0.4, top + 0.3, 0.4], radius * 0.35, (top - 0.3) / 2, back);
    if (level > 2) for (const side of [-1, 1]) lantern(b, side * 0.52, 1.02, front - 0.06);
    // Des jours d'aération sous le toit.
    for (let i = 0; level > 3 && i < 5; i++) {
      const turn = (i - 2) * 0.62;
      b.box('shadow', [0.13, 0.24, 0.05], Math.sin(turn) * (radius - 0.03), tall - 0.32, Math.cos(turn) * (radius - 0.03), 0, turn);
      b.box('pale', [0.21, 0.05, 0.1], Math.sin(turn) * radius, tall - 0.47, Math.cos(turn) * radius, 0, turn);
    }
  });
}

/** Miches rondes, en rang sur une planche le long de X. */
function loaves(b, x, y, z, count, seed) {
  const { range } = random(seed * 29);
  for (let i = 0; i < count; i++) {
    const at = x + (i - (count - 1) / 2) * 0.23;
    b.add(i % 3 ? 'tan' : 'bronze', new THREE.SphereGeometry(0.105, 8, 5).scale(1, 0.72, 1), at, y + 0.05, z + range(-0.02, 0.02));
    b.box('straw', [0.13, 0.015, 0.025], at, y + 0.125, z, 0, 0.6);
  }
}

/** Table à tréteaux couverte de pain. */
function table(b, x, z, count, rows) {
  const width = count * 0.23 + 0.12;
  for (const side of [-1, 1]) b.box('darkPlanks', [0.06, 0.5, 0.36], x + side * (width / 2 - 0.12), 0.25, z);
  b.box('planks', [width, 0.05, rows * 0.24 + 0.06], x, 0.52, z);
  for (let row = 0; row < rows; row++) loaves(b, x, 0.545, z + (row - (rows - 1) / 2) * 0.24, count, row + 3);
}

/** Abri d'ardoise sur quatre poteaux, au-dessus de la table du boulanger. */
function shelter(b, x, z) {
  const [half, low, high] = [0.72, 1.3, 1.72];
  b.at(x, 0, z, 0, () => {
    for (const side of [-1, 1]) {
      b.beam('darkPlanks', [side * half, -0.4, half], [side * half, low, half], 0.09);
      b.beam('darkPlanks', [side * half, -0.4, -half], [side * half, high, -half], 0.09);
      b.beam('darkPlanks', [side * half, low, half], [side * half, high, -half], 0.07);
    }
    b.beam('darkPlanks', [-half - 0.1, low, half], [half + 0.1, low, half], 0.08);
    const [out, back, wide] = [half + 0.14, -half - 0.14, half + 0.16];
    cover(b, 'blueRoof', [[-wide, low + 0.03, out], [wide, low + 0.03, out]], [[-wide, high + 0.09, back], [wide, high + 0.09, back]]);
    b.sheet('darkPlanks', [[wide, low, out], [-wide, low, out], [-wide, high + 0.04, back], [wide, high + 0.04, back]]);
  });
}

/** Pelles à enfourner, appuyées contre le four. */
function peels(b, x, z) {
  for (const [i, lean] of [0.16, 0.3].entries()) {
    b.beam('planks', [x + i * 0.14, 0, z + 0.3], [x + i * 0.14, 1.5, z + 0.3 - lean], 0.035);
    b.box('planks', [0.2, 0.3, 0.03], x + i * 0.14, 1.55, z + 0.3 - lean, -0.12);
  }
}

/** Une miche peinte sur l'enseigne, pendue à sa potence, à droite du point donné. */
function sign(b, x, y, z) {
  b.beam('iron', [x, y + 0.2, z], [x, y + 0.2, z + 0.42], 0.03);
  for (const at of [0.14, 0.34]) b.line([x, y + 0.2, z + at], [x, y + 0.08, z + at], 0.01);
  b.box('darkPlanks', [0.05, 0.26, 0.34], x, y - 0.05, z + 0.24);
  for (const side of [-1, 1]) b.add('bronze', new THREE.SphereGeometry(0.11, 8, 5).scale(0.3, 0.75, 1.1), x + side * 0.03, y - 0.05, z + 0.24);
}

/** Maison de pierre au toit d'ardoise, dont la tour du four cache le bout droit. */
function house(b, { w, d, tall, floors, chimneys, dormers }) {
  b.box('stone', [w + 0.12, 0.7, d + 0.12], 0, PLINTH - 0.35, 0);
  b.hemAround(w + 0.12, d + 0.12);
  b.box('stone', [w, tall, d], 0, PLINTH + tall / 2, 0);
  const door = w * 0.02;
  const aside = -w * 0.33;
  onWalls(b, w, d, (length, name) => {
    const isLong = name === 'front' || name === 'back';
    if (name === 'front') doorAt(b, FRENCH, door, { w: 0.56, h: 0.94 });
    if (isLong) windowAt(b, FRENCH, aside, 0.83, { w: 0.28, h: 0.44, hasShutters: name === 'front' });
    if (isLong && floors > 1) {
      for (const x of [aside, door]) windowAt(b, FRENCH, x, 1.8, { w: 0.28, h: 0.44, hasShutters: name === 'front' });
    }
    if (!isLong) windowAt(b, FRENCH, 0, PLINTH + tall + 0.15, { w: 0.26, h: 0.34, hasShutters: false });
  });
  if (floors > 1) b.box('paleStone', [w + 0.08, 0.08, d + 0.08], 0, PLINTH + 1.16, 0);
  quoins(b, w, d, tall);
  sign(b, door + 0.4, 1.12, d / 2);
  const { ridge } = gableRoof(b, HOUSE, w, d, PLINTH + tall, { pitch: 0.86, over: 0.16 });
  for (const side of chimneys) chimney(b, 'stone', side * (w / 2 - 0.26), PLINTH + tall + 0.25, 0, ridge + 0.42, 0.44);
  for (const x of dormers) dormer(b, HOUSE, 'french', x, PLINTH + tall + 0.02, d / 2 - 0.09);
}

/** Chaînes d'angle en pierre claire. */
function quoins(b, w, d, tall) {
  for (const [x, z] of [[-1, -1], [-1, 1], [1, -1], [1, 1]]) {
    for (let i = 0; i < Math.floor(tall / 0.2); i++) {
      const [long, deep] = i % 2 ? [0.3, 0.18] : [0.18, 0.3];
      b.box('paleStone', [long, 0.18, deep], x * (w / 2 - long / 2 + 0.03), PLINTH + 0.11 + i * 0.2, z * (d / 2 - deep / 2 + 0.03));
    }
  }
}

/** Le bâti seul : `isBare` tant que rien n'y cuit. */
export function bakehouse(b, level, isBare = false) {
  const plan = HOUSES[level - 1];
  oven(b, OVENS[level - 1], level, !isBare);
  if (level === 1) {
    shelter(b, -1.1, -0.95);
    if (isBare) return;
    table(b, -1.1, -0.5, 5, 2);
    woodpile(b, -1.1, -1.25);
    peels(b, 1.42, -0.2);
    // Deux sacs de farine, devant la table.
    sack(b, -0.75, 0, 0.35, 0.3, 1.5);
    sack(b, -0.2, 0, 0.5, -0.5, 1.5);
    return;
  }
  b.at(plan.x, 0, plan.z, 0, () => house(b, plan));
  const [left, front] = [plan.x - plan.w / 2, plan.z + plan.d / 2];
  const { x, z, radius } = OVENS[level - 1];
  peels(b, x + radius * 0.6, z + radius - 0.02);
  sacks(b, x - radius * 0.95, 0, z + radius + 0.35, 0.5);
  table(b, left + 0.55, front + (level > 2 ? 0.5 : 0.4), level > 2 ? 5 : 4, level > 2 ? 2 : 1);
  if (level > 3) awning(b, 'french', left + 0.6, 1.3, front + 0.02, 1.15, 0.62, 0.22);
  if (level === 5) {
    woodpile(b, left - 0.02, front + 0.95, 0);
    barrel(b, x + radius + 0.1, 0, z + radius * 0.62, 0.9);
  }
}

function built(level) {
  const b = new Builder();
  bakehouse(b, level);
  return b.build(SCALE);
}

export const bakeries = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`bakery_${level}`, () => built(level)]));

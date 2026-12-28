import * as THREE from 'three';
import { Builder } from './builder.js';
import { doorAt, onWalls, STYLES, windowAt } from './houses.js';
import { SCALE } from './ports.js';
import { awning, barrel, sack, sacks } from './props.js';
import { chimney, cover, dormer, gableRoof } from './roofs.js';
import { random } from './shared.js';
import { woodpile } from './yards.js';

/**
 * Boulangerie bretonne d'une ferme française, un modèle par niveau : un four à pain et sa table
 * abritée, puis une longère de granit et de chaume qui s'allonge. La façade regarde +Z.
 */

const FRENCH = STYLES.french;
const LONGHOUSE = { ...FRENCH, wall: 'stone', roof: 'thatch', trim: 'darkPlanks' };
/** La longère, dès le niveau 2 : milieu et cotes, puis ses cheminées (-1 à gauche, 1 à droite) et ses lucarnes. */
export const HOUSES = [
  null,
  { x: -0.55, z: -1.35, w: 1.9, d: 1.5, tall: 1.1, chimneys: [-1], dormers: [] },
  { x: -0.65, z: -1.35, w: 2.3, d: 1.6, tall: 1.15, chimneys: [-1], dormers: [0] },
  { x: -0.7, z: -1.35, w: 2.8, d: 1.65, tall: 1.2, chimneys: [-1, 1], dormers: [0] },
  { x: -0.75, z: -1.35, w: 3.3, d: 1.75, tall: 1.25, chimneys: [-1, 1], dormers: [-0.7, 0.75] },
];
/** Le four à chaque niveau : son milieu et son rayon. */
export const OVENS = [
  { x: 0.75, z: -0.95, radius: 0.72 }, { x: 1.15, z: -1.25, radius: 0.72 }, { x: 1.28, z: -1.25, radius: 0.76 },
  { x: 1.55, z: -1.25, radius: 0.82 }, { x: 1.8, z: -1.25, radius: 0.88 },
];
/** Hauteur du soubassement sous les murs. */
const PLINTH = 0.16;

/** Four à pain : un massif, sa voûte de terre ou de chaux, sa gueule et sa cheminée. */
function oven(b, { x, z, radius }, isLit = true) {
  b.at(x, 0, z, 0, () => {
    const side = radius * 2;
    b.box('stone', [side, 0.98, side], 0, 0.11, 0);
    b.box('paleStone', [side + 0.12, 0.08, side + 0.12], 0, 0.62, 0);
    b.add('ochrePlaster', new THREE.SphereGeometry(radius * 0.94, 16, 8, 0, Math.PI * 2, 0, Math.PI / 2).scale(1, 0.92, 1), 0, 0.64, 0);
    // La gueule, son arc et sa tablette.
    const front = radius * 0.9;
    b.box('stone', [0.62, 0.5, 0.24], 0, 0.88, front - 0.12);
    b.box('shadow', [0.38, 0.3, 0.04], 0, 0.83, front + 0.01);
    if (isLit) b.box('glow', [0.26, 0.09, 0.03], 0, 0.75, front + 0.025);
    b.box('paleStone', [0.7, 0.07, 0.3], 0, 0.66, front + 0.12);
    b.box('stone', [0.34, 1.5, 0.34], 0, 1.35, -radius * 0.62);
    b.box('paleStone', [0.44, 0.08, 0.44], 0, 2.1, -radius * 0.62);
    if (isLit) b.mark('smoke', 0, 2.2, -radius * 0.62);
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

/** Abri de chaume sur quatre poteaux, au-dessus de la table du boulanger. */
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
    cover(b, 'thatch', [[-wide, low + 0.03, out], [wide, low + 0.03, out]], [[-wide, high + 0.09, back], [wide, high + 0.09, back]]);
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

/** Longère de granit au toit de chaume : une porte, des fenêtres de chaque côté. */
function longhouse(b, { w, d, tall, chimneys, dormers }) {
  b.box('stone', [w + 0.12, 0.7, d + 0.12], 0, PLINTH - 0.35, 0);
  b.hemAround(w + 0.12, d + 0.12);
  b.box('stone', [w, tall, d], 0, PLINTH + tall / 2, 0);
  const aside = w * 0.33;
  onWalls(b, w, d, (length, name) => {
    if (name === 'front') doorAt(b, FRENCH, 0.1, { w: 0.6, h: 0.96 });
    if (name === 'front' || name === 'back') {
      for (const x of [-aside, aside]) windowAt(b, FRENCH, x, 0.83, { w: 0.28, h: 0.44, hasShutters: name === 'front' });
    } else windowAt(b, FRENCH, 0, PLINTH + tall + 0.15, { w: 0.26, h: 0.34, hasShutters: false });
  });
  quoins(b, w, d, tall);
  const { ridge } = gableRoof(b, LONGHOUSE, w, d, PLINTH + tall, { pitch: 0.82, over: 0.16 });
  for (const side of chimneys) chimney(b, 'stone', side * (w / 2 - 0.26), PLINTH + tall + 0.25, 0, ridge + 0.42, 0.46);
  for (const x of dormers) dormer(b, LONGHOUSE, 'french', x, PLINTH + tall + 0.02, d / 2 - 0.09);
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
  oven(b, OVENS[level - 1], !isBare);
  if (level === 1) {
    shelter(b, -1.1, -0.95);
    if (isBare) return;
    table(b, -1.1, -0.5, 5, 2);
    woodpile(b, -1.1, -1.25);
    peels(b, 1.6, -0.5);
    // Deux sacs de farine, devant la table.
    sack(b, -0.75, 0, 0.35, 0.3, 1.5);
    sack(b, -0.2, 0, 0.5, -0.5, 1.5);
    return;
  }
  b.at(plan.x, 0, plan.z, 0, () => longhouse(b, plan));
  const [left, front] = [plan.x - plan.w / 2, plan.z + plan.d / 2];
  const { x, z, radius } = OVENS[level - 1];
  peels(b, x + radius * 0.55, z + radius + 0.05);
  sacks(b, x - radius * 0.5, 0, front + 0.75, 0.5);
  table(b, left + 0.55, front + (level > 2 ? 0.5 : 0.4), level > 2 ? 5 : 4, level > 2 ? 2 : 1);
  if (level > 3) awning(b, 'french', left + 0.6, 1.3, front + 0.02, 1.15, 0.62, 0.22);
  if (level === 5) {
    table(b, plan.x + 1.15, front + 0.5, 4, 1);
    barrel(b, plan.x + 0.62, 0, front + 0.28, 0.9);
  }
}

function built(level) {
  const b = new Builder();
  bakehouse(b, level);
  return b.build(SCALE);
}

export const bakeries = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`bakery_${level}`, () => built(level)]));

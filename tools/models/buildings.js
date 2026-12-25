import * as THREE from 'three';
import { Builder } from './builder.js';
import { house, STYLES } from './houses.js';
import { GROUND, quay, SCALE } from './ports.js';
import {
  anchor, banner, barrel, cannonballs, cart, coil, crate, lampPost, planksPile, pot, sacks, shrub,
} from './props.js';
import { scan } from './scans.js';
import { gable, random } from './shared.js';
import { tower } from './towers.js';
import { fence, laundry, vegetables, woodpile } from './yards.js';

/** Bâtiments ajoutés à côté d'un port. +X regarde la mer, comme lui. */
const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

function platform(b, style, width, depth) {
  quay(b, style, [-width / 2, width / 2, depth / 2], { hasFenders: false });
}

function warehouse(b, style) {
  platform(b, style, 5.4, 3.8);
  b.at(-0.85, GROUND, 0, TOWARDS_SEA, () => {
    house(b, style, { w: 3, d: 2.9, storeys: 1, isBarn: true, isPlain: true, chimney: false });
    b.at(0, 0, 1.45, 0, () => banner(b, style.faction, 1.16, 1.36, 0.03, 0.4, 0.9));
  });
  // Marchandises qui attendent dehors.
  for (const [x, z, size, turn, up] of [[2.1, -1.2, 0.6, 0.2, 0], [2.15, -0.55, 0.52, 0.5, 0], [2.05, -1.05, 0.44, 0.7, 0.6],
    [1.45, -1.35, 0.46, 0.1, 0]]) crate(b, x, Y + up, z, size, turn);
  for (const [x, z] of [[2.2, 0.75], [1.8, 0.95], [2.2, 1.2], [1.75, 1.45]]) barrel(b, x, Y, z);
  sacks(b, 1.35, Y, 0.55, 0.3);
  cart(b, -0.2, Y, 1.62, 3.1);
  b.route('docker', [[1.15, Y, -0.75], [0.85, Y, 0], [1.7, Y, 0.3]]);
}

/** Coque en construction sur sa cale, l'avant vers la mer. */
function shipyard(b, style) {
  platform(b, style, 7, 3.8);
  const center = 0.35;
  for (const x of [-1.9, -0.6, 0.7, 1.9]) {
    b.box('darkPlanks', [0.26, 0.4, 0.3], x, GROUND + 0.22, center);
    for (const side of [-1, 1]) b.beam('darkPlanks', [x, GROUND + 0.05, center + side * 1.35], [x, GROUND + 1.05, center + side * 0.72], 0.1);
  }
  b.box('planks', [4.9, 0.2, 0.2], 0, GROUND + 0.55, center);
  const ribs = 13;
  const half = (s) => 0.95 * Math.sqrt(Math.max(1 - Math.abs(s * 2 - 1) ** 3.4, 0.1));
  const at = (s, side, t) => {
    // De la quille (t = 0) à la lisse (t = 1).
    const width = half(s) * Math.sin((Math.min(1, t * 1.25) * Math.PI) / 2);
    return [-2.35 + s * 4.6, GROUND + 0.62 + t * 1.35 + 0.25 * Math.abs(s * 2 - 1) ** 3, center + side * width];
  };
  for (let i = 0; i < ribs; i++) {
    const s = i / (ribs - 1);
    for (const side of [-1, 1]) {
      for (let k = 0; k < 4; k++) b.beam('planks', at(s, side, k / 4), at(s, side, (k + 1) / 4), 0.075, 0.09);
    }
  }
  // Bordage posé seulement sur l'arrière : le chantier avance.
  for (const side of [-1, 1]) {
    for (let row = 0; row < 6; row++) {
      const t = 0.18 + row * 0.145;
      for (let i = 0; i < 8 - row; i++) {
        const [from, to] = [at(i / 12, side, t), at((i + 1) / 12, side, t)];
        for (const point of [from, to]) point[2] += side * 0.06;
        b.beam('planks', from, to, 0.05, 0.185);
      }
    }
    for (let i = 0; i < 12; i++) b.beam('darkPlanks', at(i / 12, side, 1), at((i + 1) / 12, side, 1), 0.09, 0.07);
  }
  b.beam('planks', [2.25, GROUND + 0.6, center], [2.85, GROUND + 2.35, center], 0.15);
  b.beam('planks', [-2.35, GROUND + 0.6, center], [-2.6, GROUND + 2.2, center], 0.15);
  // Échafaudage.
  for (const x of [-1.9, -0.4, 1.1]) b.cylinder('darkPlanks', [0.05, 0.05, 1.9, 5], x, GROUND + 0.95, center + 1.42);
  b.box('planks', [3.3, 0.06, 0.4], -0.4, GROUND + 1.35, center + 1.28);
  b.box('planks', [0.06, 0.9, 0.06], 0.2, GROUND + 1.75, center + 1.3, 0.3);
  // Grue, réserve de planches et atelier.
  b.at(-2.95, GROUND, -1.25, 0.25, () => {
    b.beam('darkPlanks', [0, 0, 0], [0, 3, 0], 0.17);
    b.beam('darkPlanks', [-0.5, 2.5, 0], [2.2, 3.5, 0], 0.13);
    b.beam('darkPlanks', [0, 1.7, 0], [1, 2.95, 0], 0.09);
    b.line([0, 3, 0], [2.1, 3.48, 0], 0.02);
    b.line([2.15, 3.45, 0], [2.15, 2.2, 0], 0.02);
    b.box('planks', [0.8, 0.08, 0.2], 2.15, 2.15, 0, 0, 0.4);
  });
  planksPile(b, 1.5, Y, -1.4, 0.03, 2.2);
  b.at(-1, GROUND, -1.35, 0, () => {
    for (const x of [-0.75, 0.75]) for (const z of [-0.4, 0.4]) b.cylinder('darkPlanks', [0.05, 0.06, 1.3, 5], x, 0.65, z);
    b.add(style.roof, gable(1.9, 0.42, 1.25), 0, 1.28, 0);
    b.box('planks', [1.1, 0.08, 0.45], 0, 0.55, 0);
    for (const x of [-0.4, 0.4]) b.box('darkPlanks', [0.08, 0.52, 0.4], x, 0.27, 0);
    b.box('iron', [0.3, 0.05, 0.07], 0.1, 0.62, 0.05, 0, 0.5);
    b.box('planks', [0.34, 0.05, 0.05], -0.25, 0.62, -0.05, 0, -0.3);
  });
  barrel(b, 3.1, Y, -1.55);
  barrel(b, 2.85, Y, -1.2);
  b.mark('stand_carpenter', 0.75, GROUND + 0.03, center - 1.25, -Math.PI / 2);
  b.mark('stand_carpenter', -0.9, GROUND + 1.39, center + 1.35, Math.PI / 2);
  coil(b, 2.9, Y, 1.55);
  anchor(b, 3.1, Y, -0.4, 1.3);
  lampPost(b, -3.2, Y, 1.55, 0.6);
}

function watchtower(b, style) {
  platform(b, style, 3.9, 3.9);
  b.at(-0.1, GROUND, 0, TOWARDS_SEA, () => tower(b, style));
  if (style.faction !== 'pirate') {
    shrub(b, -1.6, GROUND, -1.6, 0.5, 4);
    shrub(b, 1.55, GROUND, -1.6, 0.42, 6, true);
  }
  barrel(b, 1.6, Y, 1.6);
  crate(b, 1.55, Y, 1.1, 0.4, 0.3);
  cannonballs(b, 1.4, Y, -1.15);
}

/** Alambic de cuivre sur son foyer, et le serpentin qui rejoint un tonneau. */
function still(b, x, z, turn) {
  b.at(x, GROUND, z, turn, () => {
    b.cylinder('stone', [0.5, 0.56, 0.5, 10], 0, 0.25, 0);
    b.box('glow', [0.3, 0.2, 0.05], 0, 0.2, 0.53);
    b.add('bronze', new THREE.SphereGeometry(0.5, 12, 8), 0, 0.9, 0);
    b.cylinder('bronze', [0.12, 0.28, 0.55, 9], 0, 1.5, 0);
    b.beam('bronze', [0, 1.72, 0], [0.95, 1.3, 0], 0.12);
    b.beam('bronze', [0.95, 1.35, 0], [0.95, 0.75, 0], 0.1);
    barrel(b, 0.95, 0.02, 0);
  });
}

/** Distillerie : une halle, deux alambics et le rhum qui vieillit dehors. */
function distillery(b, style) {
  platform(b, style, 5.4, 3.9);
  b.at(-1.2, GROUND, -0.1, TOWARDS_SEA, () => {
    house(b, style, { w: 3, d: 2.1, storeys: 1, isBarn: true, isPlain: true, chimney: true });
  });
  still(b, 1, -1, 0.5);
  still(b, 0.75, 0.75, -0.2);
  for (const [x, up, z] of [[2.3, 0, 0], [2.3, 0, -0.5], [2.3, 0.62, -0.25], [2.25, 0, 1.55], [1.8, 0, 1.6]]) barrel(b, x, Y + up, z);
  sacks(b, 0.35, Y, -1.6, 0.4);
  b.route('docker', [[0.4, Y, -0.1], [1.75, Y, 0], [1.75, Y, -0.6]]);
}

/** Atelier de toile : les pièces sèchent sur leurs portiques, les rouleaux attendent. */
function clothWorkshop(b, style) {
  platform(b, style, 5.4, 3.9);
  b.at(-1.25, GROUND, 0, TOWARDS_SEA, () => {
    house(b, style, { w: 2.9, d: 1.9, storeys: 1, dress: 1, isPlain: true, chimney: false });
  });
  ['whiteCloth', 'yellowCloth', 'whiteCloth'].forEach((tile, i) => {
    b.at(0.55 + i * 0.75, GROUND, -0.55, 0, () => {
      for (const z of [-1.05, 1.05]) b.cylinder('darkPlanks', [0.05, 0.06, 1.95, 6], 0, 0.97, z);
      b.beam('darkPlanks', [0, 1.9, -1.15], [0, 1.9, 1.15], 0.07);
      b.box(tile, [0.05, 1.45, 1.8], 0, 1.14, 0, 0, 0, i % 2 ? 0.05 : -0.05);
    });
  });
  for (const [y, z] of [[0.18, 1.1], [0.18, 1.48], [0.5, 1.29]]) {
    b.cylinder('whiteCloth', [0.18, 0.18, 1.5, 9], 1.55, GROUND + y, z, 0, 0, Math.PI / 2);
  }
  scan(b, 'basket', 0.4, Y, 1.35, 0.4, 1.2);
  scan(b, 'basket', 0.05, Y, 1.6, 1.9, 1.1);
  b.route('woman', [[0.2, Y, -1.3], [0.2, Y, 0.9], [2.45, Y, 0.85]]);
}

/** Poudrière : un magasin de pierre voûté, loin de tout feu, et sa meule. */
function powderMill(b, style) {
  platform(b, style, 5.4, 3.9);
  b.at(-1.1, GROUND, 0, 0, () => {
    b.box('stone', [2.6, 1.55, 2.9], 0, 0.75, 0);
    b.box('paleStone', [2.75, 0.16, 3.05], 0, 1.55, 0);
    b.add('stone', new THREE.CylinderGeometry(1.4, 1.4, 2.6, 14, 1, false, 0, Math.PI), 0, 1.55, 0, 0, 0, Math.PI / 2);
    for (const side of [-1, 1]) for (const x of [-0.85, 0, 0.85]) b.box('paleStone', [0.3, 1.35, 0.35], x, 0.67, side * 1.55);
    b.box('darkPlanks', [0.08, 1.15, 0.85], 1.32, 0.6, 0);
    for (const y of [0.35, 0.9]) b.box('iron', [0.1, 0.07, 0.85], 1.33, y, 0);
    b.at(1.32, 0, 0.95, TOWARDS_SEA, () => banner(b, style.faction, 0, 1.4, 0.02, 0.36, 0.8));
  });
  b.at(1.35, GROUND, -0.95, 0.4, () => {
    b.cylinder('stone', [0.75, 0.8, 0.3, 14], 0, 0.15, 0);
    b.cylinder('paleStone', [0.42, 0.42, 0.2, 14], 0.35, 0.72, 0, 0, 0, Math.PI / 2);
    b.cylinder('darkPlanks', [0.06, 0.06, 1.35, 6], 0, 0.85, 0);
    b.beam('darkPlanks', [-0.95, 0.74, 0], [0.75, 0.74, 0], 0.08);
  });
  for (const [x, up, z] of [[1, 0, 0.95], [1.5, 0, 0.95], [1.25, 0, 1.4], [1.25, 0.62, 1.1], [2.05, 0, 1.2]]) barrel(b, x, Y + up, z);
  cannonballs(b, 2.15, Y, 0.35);
  sacks(b, 2.1, Y, -0.1, 0.8);
  b.route('docker', [[0.75, Y, 0.1], [1.7, Y, 0.1], [0.75, Y, 0.45]]);
}

/** Clôture autour d'une maison, ouverte devant la porte. */
function yard(b, [left, right], front, back) {
  const gate = 0.5;
  fence(b, [left, back], [left, front], 3);
  fence(b, [left, front], [-gate, front], 4);
  fence(b, [gate, front], [right, front], 5);
  fence(b, [right, front], [right, back], 6);
  fence(b, [right, back], [left, back], 7);
}

/** Maisons de la ville, posées à même le sol. */
function cottage(b, style) {
  house(b, style, { w: 2.9, d: 1.9, chimney: true, dress: 1 });
  barrel(b, 1.68, 0, 0.62);
  shrub(b, 1.75, 0, -0.75, 0.5, 5, true);
  woodpile(b, -1.72, -0.15, -TOWARDS_SEA);
  vegetables(b, 2.75, 0.35, 1.25, 1.9);
  vegetables(b, -0.75, -1.95, 1.9, 1.1, 8);
  laundry(b, -2.7, 0.2, 2, style.faction);
  yard(b, [-3.2, 3.6], 1.72, -2.75);
  for (const [x, z, turn] of [[-1.05, 1.42, 0.6], [-1.7, 1.2, 2.5], [1.55, 1.35, 1.9]]) b.mark('stand_hen', x, 0, z, turn);
  for (const [x, z, turn] of [[1, -1.6, 0.6], [1.5, -2.1, 3.4]]) b.mark('stand_hen', x, 0, z, turn);
  b.mark('stand_gardener', 2, 0, 0.5, 0.1);
  b.mark('stand_gardener', -0.6, 0, -2.6, TOWARDS_SEA);
}

function manor(b, style) {
  house(b, style, { w: 3.9, d: 2.1, chimney: true, dormers: [-1.2, 1.2], dress: 2 });
  shrub(b, -2.2, 0, 0.8, 0.5, 8, true);
  pot(b, 1.6, 0, 1.35, 3);
  barrel(b, 2.3, 0, -0.85);
  woodpile(b, 2.3, 0.15, TOWARDS_SEA);
  vegetables(b, -3.05, 0.35, 1.05, 1.9, 9);
  laundry(b, 3.1, 0.25, 1.9, style.faction, 11);
  vegetables(b, 1.55, -2, 2.1, 1.1, 12);
  b.at(-1.3, 0, -1.95, TOWARDS_SEA, () => laundry(b, 0, 0, 2.2, style.faction, 15));
  yard(b, [-3.75, 3.6], 1.72, -2.75);
  for (const [x, z, turn] of [[1.2, 1.5, 0.4], [1.95, 1.3, 2.9], [0, -1.6, 0.8], [-0.2, -2.3, 2.6]]) b.mark('stand_hen', x, 0, z, turn);
  b.route('woman', [[2.75, 0, 0.4], [2.6, 0, 1.45], [0.35, 0, 1.45], [-2.2, 0, 1.45]]);
}

/** Chantier d'une construction : soubassement, charpente et échafaudage. */
function buildingSite() {
  const b = new Builder();
  const [w, d] = [2.9, 1.9];
  const { range } = random(83);
  for (const side of [-1, 1]) {
    b.box('stone', [w + 0.1, 0.5, 0.2], 0, -0.02, (side * d) / 2);
    b.box('stone', [0.2, 0.5, d + 0.1], (side * w) / 2, -0.02, 0);
  }
  b.box('sand', [w, 0.3, d], 0, -0.02, 0);
  // Murs inachevés, plus hauts d'un côté.
  b.box('stone', [0.18, 0.75, d], -w / 2, 0.55, 0);
  b.box('stone', [w * 0.45, 0.45, 0.18], -w * 0.27, 0.42, -d / 2);
  b.box('stone', [w * 0.24, 0.25, 0.18], -w * 0.38, 0.95, -d / 2);
  for (const x of [-1, 0, 1]) {
    for (const z of [-1, 1]) b.box('planks', [0.11, 1.75, 0.11], (x * w) / 2, 1.1, (z * d) / 2, 0, 0, range(-0.02, 0.02));
  }
  for (const z of [-1, 1]) b.box('planks', [w + 0.2, 0.11, 0.11], 0, 1.98, (z * d) / 2);
  for (const x of [-1, 0]) {
    b.box('planks', [0.1, 0.1, d + 0.2], (x * w) / 2, 2.05, 0);
    for (const z of [-1, 1]) b.beam('planks', [(x * w) / 2, 2, (z * d) / 2], [(x * w) / 2, 2.85, 0], 0.09);
  }
  b.beam('planks', [-w / 2 - 0.15, 2.86, 0], [0.3, 2.86, 0], 0.1);
  b.beam('planks', [w / 2, 0.3, d / 2], [w / 4, 1.9, d / 2], 0.08);
  // Échafaudage côté façade.
  for (const x of [-1.3, 0, 1.3]) b.cylinder('darkPlanks', [0.045, 0.05, 1.7, 5], x, 0.85, d / 2 + 0.65);
  b.box('planks', [2.9, 0.06, 0.5], 0, 1.2, d / 2 + 0.4);
  for (const side of [-1, 1]) b.beam('planks', [1.55 + side * 0.13, 0, d / 2 + 0.9], [1.35 + side * 0.13, 1.45, d / 2 + 0.55], 0.05);
  for (let i = 1; i < 6; i++) b.box('planks', [0.3, 0.04, 0.04], 1.55 - i * 0.033, i * 0.24, d / 2 + 0.9 - i * 0.058);
  planksPile(b, -0.6, 0, d / 2 + 1.35, 0.1, 1.7);
  for (const [x, y, z] of [[1, 0, 0], [1.3, 0, 0.1], [1.12, 0.2, 0.03], [0.75, 0, 0.12]]) {
    b.box('paleStone', [0.27, 0.19, 0.2], x, y + 0.1, d / 2 + 1.35 + z, 0, range(-0.3, 0.3));
  }
  barrel(b, 1.85, 0, 0.2);
  sacks(b, 1.8, 0, -0.5, 0.4);
  return b.build(SCALE);
}

const KINDS = { warehouse, shipyard, tower: watchtower, cottage, manor,
  distillery, cloth_workshop: clothWorkshop, powder_mill: powderMill,
};

export const buildings = {
  building_site: buildingSite,
  ...Object.fromEntries(
    Object.entries(KINDS).flatMap(([kind, draw]) => Object.keys(STYLES).map((faction) => [
      `building_${kind}_${faction}`,
      () => {
        const b = new Builder();
        draw(b, STYLES[faction]);
        return b.build(SCALE);
      },
    ])),
  ),
};

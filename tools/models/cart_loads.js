import * as THREE from 'three';
import { Builder } from './builder.js';
import { barrel, crate, sack } from './props.js';
import { lump, random } from './shared.js';

/**
 * Ce que porte une charrette, une ressource par modèle. Cotes de `cart.glb` : en mètres,
 * l'essieu à l'origine, l'avant vers +X. Tout dépasse des ridelles, pour se voir d'en haut.
 */
export const FLOOR = 0.72;

function logs(b) {
  const { range } = random(9);
  for (const [row, count] of [[0, 5], [1, 4], [2, 3], [3, 2]]) {
    for (let i = 0; i < count; i++) {
      const [length, y, z] = [range(1.9, 2.25), FLOOR + 0.16 + row * 0.24, (i - (count - 1) / 2) * 0.27];
      const x = range(-0.06, 0.12);
      b.cylinder('darkPlanks', [0.125, 0.138, length, 8], x, y, z, 0, 0, Math.PI / 2);
      for (const side of [-1, 1]) b.cylinder('straw', [0.12, 0.12, 0.02, 8], x + side * (length / 2 + 0.008), y, z, 0, 0, Math.PI / 2);
    }
  }
}

function blocks(b) {
  const { range } = random(23);
  for (const [row, columns, lines] of [[0, 4, 3], [1, 4, 3], [2, 3, 2]]) {
    for (let i = 0; i < columns; i++) {
      for (let j = 0; j < lines; j++) {
        b.box(range(0, 1) < 0.7 ? 'paleStone' : 'stone', [0.42, 0.3, 0.36],
          (i - (columns - 1) / 2) * 0.46 + 0.05, FLOOR + 0.16 + row * 0.31, (j - (lines - 1) / 2) * 0.39, range(-0.05, 0.05), range(-0.14, 0.14), range(-0.04, 0.04));
      }
    }
  }
}

/** Trois coffres ouverts, l'or en tas. */
function chests(b) {
  const { range } = random(31);
  for (const [x, z, turn] of [[-0.5, 0, 0.06], [0.5, -0.02, -0.08]]) {
    b.at(x, FLOOR, z, turn, () => {
      b.box('darkPlanks', [0.8, 0.56, 1], 0, 0.28, 0);
      for (const side of [-0.38, 0, 0.38]) b.box('iron', [0.83, 0.58, 0.07], 0, 0.28, side);
      b.add('gold', lump(4 + Math.round(x * 4), 1, 0.12).scale(0.36, 0.3, 0.46), 0, 0.55, 0);
      for (let i = 0; i < 26; i++) b.cylinder('gold', [0.055, 0.055, 0.022, 7], range(-0.33, 0.33), range(0.72, 0.86), range(-0.42, 0.42), range(-1, 1), 0, range(-1, 1));
    });
  }
}

/** Sacs de grain et gerbes de maïs. */
function harvest(b) {
  const { range } = random(37);
  for (const [x, y, z] of [[-0.6, 0, -0.3], [-0.6, 0, 0.3], [-0.05, 0, -0.3], [-0.05, 0, 0.3], [-0.35, 0.3, 0], [-0.75, 0.3, 0.05]]) {
    sack(b, x, FLOOR + y, z, range(-0.4, 0.4), 1.7);
  }
  for (let i = 0; i < 26; i++) {
    const [x, z] = [range(0.3, 0.95), range(-0.48, 0.48)];
    b.beam(i % 3 ? 'leaf' : 'olive', [x, FLOOR, z], [x + range(-0.12, 0.2), FLOOR + range(0.75, 1.05), z + range(-0.14, 0.14)], 0.04);
    b.add('straw', new THREE.IcosahedronGeometry(1, 0).scale(0.06, 0.16, 0.06), x + range(-0.05, 0.1), FLOOR + range(0.72, 1), z, range(-0.4, 0.4));
  }
}

/** Paniers d'épices, un tas de chaque couleur. */
function baskets(b) {
  const tiles = ['redCloth', 'yellowCloth', 'terracotta', 'gold', 'wine', 'olive'];
  tiles.forEach((tile, i) => {
    const [x, z] = [(Math.floor(i / 2) - 1) * 0.62 + 0.05, (i % 2 ? 1 : -1) * 0.3];
    b.cylinder('sack', [0.3, 0.24, 0.52, 11], x, FLOOR + 0.28, z);
    b.cylinder('strawBand', [0.32, 0.32, 0.07, 11], x, FLOOR + 0.55, z);
    b.add(tile, new THREE.ConeGeometry(0.285, 0.34, 11), x, FLOOR + 0.74, z);
  });
}

/** Ballots de peaux ficelées. */
function pelts(b) {
  const tiles = ['leather', 'tan', 'brownCloth', 'sand', 'hair', 'tan', 'leather', 'sand'];
  const { range } = random(43);
  for (const x of [-0.52, 0.46]) {
    tiles.forEach((tile, i) => {
      const wide = i % 2 ? 1 : 0.9;
      b.cylinder(tile, [0.44 * wide, 0.46 * wide, 0.085, 9], x + range(-0.03, 0.03), FLOOR + 0.06 + i * 0.105, range(-0.03, 0.03), range(-0.03, 0.03), range(-0.5, 0.5), 0);
    });
    // La patte d'une peau dépasse à chaque coin.
    for (const [i, k] of [[-1, -1], [-1, 1], [1, -1], [1, 1]]) b.box('sand', [0.2, 0.05, 0.11], x + i * 0.36, FLOOR + 0.8, k * 0.38, 0, -i * k * 0.8, 0);
    for (const z of [-0.18, 0.18]) {
      b.box('rope', [0.94, 0.03, 0.045], x, FLOOR + 0.87, z);
      for (const side of [-1, 1]) b.box('rope', [0.03, 0.84, 0.045], x + side * 0.46, FLOOR + 0.45, z);
    }
  }
}

/** Pains d'indigo sur leurs claies, et deux rouleaux de toile teinte. */
function dye(b) {
  const { range } = random(47);
  for (let row = 0; row < 3; row++) {
    b.box('planks', [1.1, 0.04, 1.02], -0.4, FLOOR + 0.03 + row * 0.27, 0);
    for (let i = 0; i < 5; i++) {
      for (let j = 0; j < 5; j++) {
        b.box((i + j + row) % 2 ? 'blueCloth' : 'blueShutter', [0.18, 0.15, 0.16], -0.82 + i * 0.21, FLOOR + 0.13 + row * 0.27, (j - 2) * 0.195, 0, range(-0.1, 0.1), 0);
      }
    }
  }
  for (const [x, y] of [[0.4, 0.19], [0.79, 0.19], [0.6, 0.52]]) {
    b.cylinder('blueCloth', [0.19, 0.19, 1.02, 12], x, FLOOR + y, 0, Math.PI / 2);
    for (const z of [-0.3, 0.3]) b.cylinder('rope', [0.197, 0.197, 0.04, 12], x, FLOOR + y, z, Math.PI / 2);
  }
}

/** Tout ce qui se fabrique : des caisses et des tonneaux. */
function goods(b) {
  crate(b, -0.55, FLOOR, -0.02, 0.72, 0.05);
  crate(b, -0.5, FLOOR + 0.72, 0.03, 0.5, -0.2);
  for (const [x, z] of [[0.2, -0.3], [0.2, 0.3], [0.72, -0.3], [0.72, 0.3]]) barrel(b, x, FLOOR, z, 1.3);
}

/** Aussi en réserve dans l'abri d'une exploitation (`reserves.js`). */
export const LOADS = { wood: logs, stone: blocks, gold: chests, food: harvest, spices: baskets, furs: pelts, indigo: dye, goods };

export const cartLoads = Object.fromEntries(Object.entries(LOADS).map(([name, draw]) => [`cart_load_${name}`, () => {
  const b = new Builder();
  draw(b);
  return b.build(1);
}]));

import * as THREE from 'three';
import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { haystack, sheaf } from './farms.js';
import { house, STYLES } from './houses.js';
import { bale, pelt } from './landmarks.js';
import { SCALE } from './ports.js';
import { barrel, cart, crate, rocks, sacks } from './props.js';
import { chimney } from './chimneys.js';
import { cover } from './roofs.js';
import { gable } from './shared.js';

/**
 * Ce que fait une exploitation, posé contre sa maison du côté -X : grange et charrue aux
 * champs, forge et outils à la mine, séchoir à peaux chez les trappeurs. Les mêmes pour
 * tous les camps, en trois tailles : cabane et chaumière, ferme, grande ferme et manoir.
 */

/** Bâti de planches, le même pour tous les camps. */
const HUT = { ...STYLES.pirate, faction: 'english', wall: 'greyPlanks', ground: 'stone' };

/** Charrue à versoir, le soc vers +X. */
function plough(b, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    b.beam('planks', [-0.35, 0.34, 0], [0.85, 0.42, 0], 0.08);
    for (const side of [-1, 1]) {
      b.beam('darkPlanks', [-0.3, 0.3, side * 0.06], [-1, 0.78, side * 0.24], 0.055);
      b.add('darkPlanks', new THREE.TorusGeometry(0.2, 0.03, 4, 12), 0.72, 0.2, side * 0.2);
    }
    b.cylinder('darkPlanks', [0.03, 0.03, 0.46, 5], 0.72, 0.2, 0, Math.PI / 2);
    b.beam('steel', [-0.2, 0.36, 0], [0.12, 0.03, 0], 0.07, 0.12);
    b.sheet('steel', [[-0.3, 0.05, 0.05], [0.16, 0.02, 0.05], [0.02, 0.32, 0.16], [-0.36, 0.34, 0.2]]);
    b.sheet('steel', [[0.16, 0.02, 0.05], [-0.3, 0.05, 0.05], [-0.36, 0.34, 0.2], [0.02, 0.32, 0.16]]);
  });
}

/** Appentis ouvert sur +X, son toit à une pente adossé au fond. */
function leanTo(b, width, depth, height, tile) {
  for (const z of [-0.5, 0, 0.5]) {
    b.cylinder('darkPlanks', [0.06, 0.08, height + 0.3, 6], depth / 2, height / 2 - 0.15, z * width);
    b.cylinder('darkPlanks', [0.06, 0.08, height + 0.8, 6], -depth / 2, height / 2 + 0.1, z * width);
  }
  b.box('greyPlanks', [0.06, height + 0.6, width], -depth / 2, height / 2 - 0.05, 0);
  const [half, front, back] = [width / 2 + 0.2, depth / 2 + 0.24, -depth / 2 - 0.12];
  const [low, high] = [height - 0.02, height + 0.52];
  cover(b, tile, [[front, low, half], [front, low, -half]], [[back, high, half], [back, high, -half]]);
  b.sheet('darkPlanks', [[front, low - 0.05, -half], [front, low - 0.05, half], [back, high - 0.05, half], [back, high - 0.05, -half]]);
}

/** Outils dressés contre une traverse : pics, pelles et masses. */
function toolRack(b, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.035, 0.045, 1.05, 5], side * 0.52, 0.45, 0);
    b.beam('darkPlanks', [-0.6, 0.86, 0], [0.6, 0.86, 0], 0.05);
    [-0.4, -0.2, 0, 0.2, 0.4].forEach((at, i) => {
      b.beam('planks', [at, 0, 0.22], [at, 1.02, 0.02], 0.035);
      if (i % 2) b.box('steel', [0.17, 0.22, 0.025], at, 1.08, 0.02, -0.2);
      else b.add('iron', new THREE.TorusGeometry(0.26, 0.028, 4, 7, 1.5), at, 0.78, 0.03, 0, 0, 0.82);
    });
  });
}

/** Enclume sur son billot, le marteau dessus. */
function anvil(b, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    b.cylinder('darkPlanks', [0.2, 0.23, 0.42, 9], 0, 0.19, 0);
    b.box('iron', [0.2, 0.09, 0.16], 0, 0.44, 0);
    b.box('iron', [0.44, 0.1, 0.18], 0, 0.53, 0);
    b.add('iron', new THREE.ConeGeometry(0.075, 0.24, 7), 0.33, 0.54, 0, 0, 0, -Math.PI / 2);
    b.beam('planks', [-0.28, 0.6, 0.1], [0.08, 0.61, -0.02], 0.03);
    b.box('steel', [0.09, 0.09, 0.16], 0.08, 0.63, -0.02);
  });
}

/** Foyer de pierre, sa hotte et ses braises. */
function forgeHearth(b, x, z, turn, top) {
  b.at(x, 0, z, turn, () => {
    b.box('stone', [0.95, 0.9, 0.75], 0, 0.3, 0);
    b.box('coal', [0.7, 0.06, 0.5], 0, 0.76, 0.05);
    b.box('glow', [0.36, 0.05, 0.26], 0, 0.8, 0.08);
    b.sheet('stone', [[-0.48, 1.25, 0.36], [0.48, 1.25, 0.36], [0.2, 1.85, -0.1], [-0.2, 1.85, -0.1]]);
    b.box('stone', [0.96, 0.5, 0.2], 0, 1.05, -0.3);
    for (const side of [-1, 1]) b.box('stone', [0.12, 0.5, 0.6], side * 0.42, 1.02, 0);
    chimney(b, 'stone', 0, 1.2, -0.2, top, 0.4);
  });
}

/** Brouette chargée de minerai. */
function barrow(b, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    b.box('planks', [0.62, 0.07, 0.42], 0, 0.3, 0);
    for (const side of [-1, 1]) {
      b.box('planks', [0.66, 0.2, 0.04], 0, 0.4, side * 0.21, side * 0.2);
      b.beam('darkPlanks', [0.45, 0.2, side * 0.12], [-0.75, 0.42, side * 0.24], 0.045);
      b.cylinder('darkPlanks', [0.025, 0.03, 0.34, 5], -0.24, 0.13, side * 0.2);
    }
    b.add('darkPlanks', new THREE.TorusGeometry(0.17, 0.035, 4, 11), 0.5, 0.18, 0);
    rocks(b, [[-0.12, 0.44, 0.05, 0.15], [0.12, 0.45, -0.05, 0.16], [0, 0.54, 0.02, 0.12]], 13);
  });
}

/** Perche où pendent des peaux, le long de Z. */
function hangingHides(b, x, y, z, length, count) {
  b.beam('darkPlanks', [x, y, z - length / 2], [x, y, z + length / 2], 0.05);
  for (let i = 0; i < count; i++) {
    const at = z + ((i + 0.5) / count - 0.5) * (length - 0.1);
    const width = (length / count) * 0.8;
    b.box(['leather', 'tan', 'brownCloth'][i % 3], [0.05, 0.62, width], x, y - 0.3, at);
    b.box(['leather', 'tan', 'brownCloth'][i % 3], [0.05, 0.2, width * 0.4], x, y - 0.68, at);
  }
}

/** Cuve de tanneur. */
function vat(b, x, z) {
  b.cylinder('planks', [0.36, 0.32, 0.46, 12], x, 0.2, z);
  for (const y of [0.1, 0.34]) b.cylinder('iron', [0.365, 0.355, 0.04, 12], x, y, z);
  b.cylinder('strawBand', [0.31, 0.31, 0.03, 12], x, 0.41, z);
}

const crops = [
  (b) => {
    plough(b, -1.6, 0.9, 0.5);
    sheaf(b, -1.5, -0.25, 2);
    sheaf(b, -1.95, -0.05, 3);
    sheaf(b, -1.75, -0.55, 4);
  },
  (b) => {
    b.at(-2.45, 0, -0.9, 0, () => {
      leanTo(b, 2.2, 1.4, 1.35, 'thatch');
      b.add('straw', new THREE.SphereGeometry(0.62, 9, 6).scale(0.8, 0.95, 1.1), -0.05, 0.1, 0.42);
      sacks(b, 0, 0, -0.55, 0.4);
    });
    plough(b, -2.3, 1.55, 0.5);
    haystack(b, -2.55, 0.85, 0.62);
    for (const [x, z, seed] of [[-1.55, 0.75, 2], [-1.7, 1.1, 3]]) sheaf(b, x, z, seed);
  },
  (b) => {
    court(b, 'wood', -2.3, 0.55, 1.6, 2.6);
    b.at(-2.95, 0, -0.35, Math.PI / 2, () => {
      house(b, HUT, { w: 2.7, d: 1.7, storeys: 1, tall: 1.7, roof: 'thatch', isBarn: true });
    });
    haystack(b, -2.75, 1.75, 0.8);
    plough(b, -2.7, 2.8, 0.1);
    cart(b, -1.65, 0, 0.5, 1.9);
    for (const [x, z, seed] of [[-3.35, 1.6, 2], [-3.2, 2.05, 3]]) sheaf(b, x, z, seed);
  },
];

const forge = [
  (b) => {
    anvil(b, -1.45, 0.75, 0.4);
    toolRack(b, -1.75, -0.3, Math.PI / 2);
    barrel(b, -1.95, 0, 0.95, 0.85);
  },
  (b) => {
    b.at(-2.45, 0, -0.85, 0, () => {
      leanTo(b, 2.2, 1.4, 1.5, 'shingles');
      forgeHearth(b, -0.3, 0.45, Math.PI / 2, 2.75);
    });
    anvil(b, -1.95, 0.3, 0.9);
    toolRack(b, -2.05, -1.45, Math.PI / 2);
    barrel(b, -2.9, 0, 0.65, 0.9);
    barrow(b, -2.1, 1.6, 0.5);
    rocks(b, [[-2.95, 0.12, 1.5, 0.3], [-2.75, 0.1, 1.95, 0.22], [-3.1, 0.1, 1.95, 0.2]], 5);
  },
  (b) => {
    court(b, 'stone', -2.2, 0.45, 1.7, 2.6);
    b.at(-2.95, 0, -0.45, Math.PI / 2, () => {
      house(b, { ...HUT, wall: 'stone' }, { w: 2.5, d: 1.6, storeys: 1, tall: 1.5, roof: 'steep', isBarn: true, chimney: false });
      chimney(b, 'stone', -0.8, 0.8, 0.15, 3.7, 0.55);
    });
    b.at(-2.85, 0, 1.55, 0, () => forgeHearth(b, 0, 0, Math.PI / 2, 3.25));
    anvil(b, -2.05, 1.3, 0.5);
    toolRack(b, -1.95, 2.55, 0.1);
    barrel(b, -2.95, 0, 2.4, 0.9);
    barrow(b, -1.6, 0.5, 1.9);
    rocks(b, [[-3.35, 0.12, 2.35, 0.26], [-3.45, 0.1, 0.95, 0.24]], 5);
  },
];

const furs = [
  (b) => {
    pelt(b, -1.6, 0.4, Math.PI / 4, 'leather');
    bale(b, -1.5, 0, -0.55, 0.3);
  },
  (b) => {
    b.at(-2.5, 0, -0.85, 0, () => {
      leanTo(b, 2.2, 1.3, 1.45, 'shingles');
      hangingHides(b, 0.1, 1.42, 0, 2, 5);
    });
    pelt(b, -1.9, 0.85, Math.PI / 3, 'leather');
    pelt(b, -2.4, 1.75, Math.PI / 5, 'brownCloth');
    bale(b, -3.05, 0, 0.75, 0.3);
    bale(b, -3.05, 0.38, 0.75, 0.5, 'leather');
  },
  (b) => {
    court(b, 'wood', -2.3, 0.4, 1.9, 2.8);
    // Séchoir à claire-voie : les peaux pendent sur deux rangs.
    b.at(-2.85, 0, -0.45, Math.PI / 2, () => {
      house(b, HUT, { w: 2.6, d: 1.6, storeys: 1, tall: 1.95, roof: 'thatch', isOpen: true });
      for (const [z, y] of [[0.62, 1.95], [0.1, 1.95], [0.62, 1.05]]) {
        b.at(0, 0, z, Math.PI / 2, () => hangingHides(b, 0, y, 0, 2.3, 6));
      }
    });
    pelt(b, -1.85, 1.35, Math.PI / 3, 'leather');
    pelt(b, -2.35, 2.35, Math.PI / 5, 'brownCloth');
    vat(b, -2.75, 1.45);
    vat(b, -3.35, 1.75);
    bale(b, -1.6, 0, 0.35, 0.3);
    bale(b, -1.6, 0.38, 0.35, 0.5, 'leather');
  },
];

export const trades = Object.fromEntries(
  Object.entries({ crops, forge, furs }).flatMap(([trade, sizes]) => sizes.map((draw, i) => [
    `trade_${trade}_${i + 1}`,
    () => {
      const b = new Builder();
      draw(b);
      return b.build(SCALE);
    },
  ])),
);

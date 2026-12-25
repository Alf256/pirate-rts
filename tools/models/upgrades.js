import * as THREE from 'three';
import { Builder } from './builder.js';
import { GROUND, SCALE } from './ports.js';
import {
  barrel, cannon, cannonballs, coil, crate, lampPost, lantern, planksPile, pot, rowboat, sacks, shrub,
} from './props.js';
import { gable } from './shared.js';

/** Détails ajoutés à un bâtiment ou à un port quand il change de niveau, dans le
 *  repère de son modèle. Les mêmes pour toutes les civilisations. */
const Y = GROUND + 0.02;

/** Fanion au bout d'un mât. */
function pennant(b, x, y, z, tile, length = 1.1) {
  const shape = new THREE.BufferGeometry();
  const [a, c, d] = [[0, 0.28, 0], [0, -0.28, 0], [length, 0, 0.12]];
  shape.setAttribute('position', new THREE.Float32BufferAttribute([...a, ...c, ...d, ...a, ...d, ...c], 3));
  shape.setAttribute('uv', new THREE.Float32BufferAttribute([0, 1, 0, 0, 1, 0.5, 0, 1, 1, 0.5, 0, 0], 2));
  shape.computeVertexNormals();
  b.add(tile, shape, x, y, z, 0, -Math.PI / 4);
}

function mast(b, x, y, z, height, tile) {
  b.cylinder('darkPlanks', [0.05, 0.09, height, 7], x, y + height / 2, z);
  pennant(b, x, y + height - 0.35, z, tile);
}

/** Appentis sur poteaux, son toit à deux pans. */
function shed(b, x, y, z, width, depth, height) {
  for (const i of [-1, 1]) {
    for (const k of [-1, 1]) {
      b.cylinder('darkPlanks', [0.07, 0.08, height + 0.6, 6], x + (i * width) / 2, y + height / 2 - 0.3, z + (k * depth) / 2);
    }
  }
  b.add('greyPlanks', gable(width + 0.4, 0.6, depth + 0.4), x, y + height, z);
}

function warehouseSecond() {
  const b = new Builder();
  b.box('darkPlanks', [4.6, 2.6, 1.9], 0, GROUND - 1.32, -2.85);
  shed(b, -0.4, GROUND, -2.85, 3.1, 1.3, 1.5);
  for (const [x, up, size] of [[-1.5, 0, 0.62], [-0.8, 0, 0.62], [-1.15, 0.62, 0.55], [0.05, 0, 0.56]]) crate(b, x, Y + up, -2.95, size, x);
  for (const [x, z] of [[0.7, -2.6], [0.95, -3.05], [1.75, -2.5], [1.9, -3]]) barrel(b, x, Y, z);
  return b;
}

/** Grand mât de charge et fanion. */
function warehouseThird() {
  const b = new Builder();
  b.box('darkPlanks', [4.6, 2.6, 1.7], 0, GROUND - 1.32, 2.75);
  b.at(-0.9, GROUND, 2.8, 0, () => {
    b.beam('darkPlanks', [0, 0, 0], [0, 4.6, 0], 0.2);
    b.beam('darkPlanks', [0, 1.2, 0], [2.3, 4, 0], 0.14);
    b.line([0, 4.5, 0], [2.25, 3.95, 0], 0.025);
    b.line([2.25, 3.95, 0], [2.25, 1.6, 0], 0.025);
    crate(b, 2.25, 1.05, 0, 0.55, 0.4);
    pennant(b, 0, 4.4, 0, 'yellowCloth');
  });
  sacks(b, 0.4, Y, 2.5, 0.4);
  sacks(b, 1.6, Y, 2.9, 1.9);
  crate(b, -1.8, Y, 2.8, 0.6, 0.2);
  return b;
}

function shipyardSecond() {
  const b = new Builder();
  b.box('darkPlanks', [5.4, 2.6, 2], -0.6, GROUND - 1.32, -2.85);
  shed(b, -1.2, GROUND, -2.85, 3.4, 1.4, 1.6);
  planksPile(b, -1.8, Y, -2.9, 0, 1.9);
  planksPile(b, 0, Y, -2.8, 0.05, 1.5);
  coil(b, 1.4, Y, -2.5, 1.3);
  barrel(b, 1.7, Y, -3.1);
  return b;
}

/** La coque reçoit ses mâts. */
function shipyardThird() {
  const b = new Builder();
  const center = 0.35;
  for (const [x, height] of [[-1.2, 4.4], [0.7, 5]]) {
    b.at(x, GROUND + 0.6, center, 0, () => {
      b.cylinder('planks', [0.07, 0.12, height, 8], 0, height / 2, 0);
      for (const y of [height * 0.55, height * 0.82]) b.beam('darkPlanks', [0, y, -0.95], [0, y, 0.95], 0.08);
      for (const side of [-1, 1]) b.line([0, height * 0.9, 0], [-0.4, 1.3, side * 0.9], 0.02);
      pennant(b, 0, height - 0.1, 0, 'yellowCloth', 0.9);
    });
  }
  return b;
}

/** Batterie basse au pied de la tour. */
function towerSecond() {
  const b = new Builder();
  for (const side of [-1, 1]) {
    b.box('stone', [2.6, 2.9, 1.5], 0.4, GROUND - 1.25, side * 2.6);
    b.box('paleStone', [0.3, 0.42, 1.5], 1.6, GROUND + 0.36, side * 2.6);
    cannon(b, 0.95, GROUND + 0.2, side * 2.6);
    cannonballs(b, 0, GROUND + 0.2, side * 2.6);
  }
  return b;
}

/** Fanal d'alerte sur un haut mât, haubané. */
function towerThird() {
  const b = new Builder();
  b.box('stone', [1.5, 2.9, 1.6], -2.6, GROUND - 1.25, 0);
  b.at(-2.6, GROUND + 0.2, 0, 0, () => {
    b.beam('darkPlanks', [0, 0, 0], [0, 6.6, 0], 0.2);
    for (const side of [-1, 1]) b.beam('darkPlanks', [0, 0.1, side * 0.7], [0, 1.9, 0], 0.11);
    b.box('darkPlanks', [0.95, 0.1, 0.95], 0, 6.1, 0);
    b.cylinder('iron', [0.4, 0.24, 0.42, 8], 0, 6.75, 0);
    b.add('glow', new THREE.ConeGeometry(0.3, 0.85, 7), 0, 7.3, 0);
    pennant(b, 0, 5.4, 0, 'yellowCloth', 1.3);
  });
  return b;
}

/** Réserve couverte d'un bâtiment de raffinage. */
function refinerySecond() {
  const b = new Builder();
  b.box('darkPlanks', [4.6, 2.6, 1.8], 0, GROUND - 1.32, -2.8);
  shed(b, 0.4, GROUND, -2.8, 3, 1.2, 1.5);
  for (const [x, up, z] of [[-0.6, 0, -3], [-0.1, 0, -3], [0.4, 0, -3], [-0.35, 0.62, -3], [0.15, 0.62, -3]]) barrel(b, x, Y + up, z);
  crate(b, 1.4, Y, -2.8, 0.6, 0.2);
  sacks(b, -1.8, Y, -2.8, 0.5);
  return b;
}

/** Grande cheminée de brique et citerne cerclée. */
function refineryThird() {
  const b = new Builder();
  b.box('darkPlanks', [4.6, 2.6, 1.7], 0, GROUND - 1.32, 2.75);
  b.at(-1.3, GROUND, 2.75, 0, () => {
    b.box('stone', [1.1, 0.9, 1.1], 0, 0.45, 0);
    b.cylinder('terracotta', [0.3, 0.46, 4.4, 9], 0, 3, 0);
    b.cylinder('paleStone', [0.4, 0.34, 0.25, 9], 0, 5.2, 0);
  });
  b.at(0.7, GROUND, 2.75, 0, () => {
    b.cylinder('planks', [0.68, 0.75, 1.6, 14], 0, 0.85, 0);
    for (const y of [0.4, 1.3]) b.cylinder('iron', [0.75, 0.75, 0.08, 14], 0, y, 0);
    b.cylinder('darkPlanks', [0.1, 0.78, 0.4, 14], 0, 1.85, 0);
  });
  return b;
}

/** Puits et massifs. */
function houseSecond() {
  const b = new Builder();
  b.at(-2.35, 0, 2.45, 0.3, () => {
    b.cylinder('stone', [0.52, 0.56, 0.75, 10], 0, 0.3, 0);
    b.cylinder('iron', [0.4, 0.4, 0.03, 10], 0, 0.69, 0);
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.05, 0.05, 1.3, 5], side * 0.5, 1.1, 0);
    b.add('terracotta', gable(1.4, 0.4, 0.95), 0, 1.7, 0);
    b.cylinder('planks', [0.08, 0.08, 0.9, 6], 0, 1.45, 0, 0, 0, Math.PI / 2);
  });
  for (const [x, z, seed] of [[-1, 2.2, 2], [1, 2.2, 3], [1.9, 2.4, 6]]) shrub(b, x, 0, z, 0.55, seed, true);
  pot(b, 0.75, 0, 2.7, 5);
  return b;
}

/** Moulin à vent derrière la maison. */
function houseThird() {
  const b = new Builder();
  b.at(3.6, 0, -2.6, -0.5, () => {
    b.cylinder('stone', [0.95, 1.05, 0.9, 10], 0, 0.2, 0);
    b.cylinder('paleStone', [0.6, 0.92, 2.9, 10], 0, 2, 0);
    b.cylinder('greyPlanks', [0, 0.8, 0.9, 10], 0, 3.9, 0);
    b.cylinder('darkPlanks', [0.08, 0.08, 0.6, 6], 0, 3.35, 0.8, Math.PI / 2);
    for (let i = 0; i < 4; i++) {
      const [c, s] = [Math.cos(i * Math.PI / 2 + 0.4), Math.sin(i * Math.PI / 2 + 0.4)];
      b.beam('darkPlanks', [0, 3.35, 1.1], [c * 2, 3.35 + s * 2, 1.1], 0.09);
      b.box('sack', [1.45, 0.5, 0.03], c * 1.2 - s * 0.27, 3.35 + s * 1.2 + c * 0.27, 1.12, 0, 0, i * Math.PI / 2 + 0.4);
    }
  });
  return b;
}

/** Second appontement, avec son mât et ses marchandises. */
function portSecond() {
  const b = new Builder();
  b.at(3.3, GROUND, 5, 0, () => {
    b.box('planks', [3.4, 0.14, 1.7], 0, -0.1, 0);
    for (const x of [-1.4, 0, 1.4]) for (const z of [-0.75, 0.75]) b.cylinder('darkPlanks', [0.12, 0.14, 3.4, 7], x, -1.5, z);
    mast(b, 1.45, 0, 0.6, 4.2, 'yellowCloth');
    crate(b, 0.3, 0, 0.35, 0.6, 0.2);
    crate(b, -0.4, 0, 0.4, 0.55, 0.5);
    crate(b, 0, 0.6, 0.35, 0.45, 0.1);
    barrel(b, 0.8, 0, -0.45);
    barrel(b, 1.15, 0, -0.2);
  });
  lampPost(b, 4.8, GROUND, 4.4, 0.4);
  rowboat(b, 3.3, 0.12, 6.5, 0.1);
  return b;
}

/** Phare de pierre au bout du quai. */
function portThird() {
  const b = new Builder();
  b.at(3.5, 0, -5, 0, () => {
    b.cylinder('stone', [1.5, 1.8, 4.4, 10], 0, -0.4, 0);
    b.cylinder('paleStone', [1.55, 1.55, 0.18, 10], 0, 1.85, 0);
    b.cylinder('paleStone', [0.68, 1.05, 5, 12], 0, 4.4, 0);
    b.cylinder('terracotta', [0.81, 0.9, 1.1, 12], 0, 4.7, 0);
    b.cylinder('stone', [1, 0.78, 0.25, 12], 0, 7, 0);
    b.cylinder('glow', [0.42, 0.42, 0.8, 8], 0, 7.5, 0);
    for (let i = 0; i < 6; i++) b.cylinder('iron', [0.04, 0.04, 0.85, 5], Math.cos(i * 1.047) * 0.62, 7.5, Math.sin(i * 1.047) * 0.62);
    b.cylinder('terracotta', [0.06, 0.85, 0.7, 10], 0, 8.25, 0);
    lantern(b, 0, 2.6, 1.05);
  });
  b.box('greyPlanks', [2, 0.12, 0.8], 2.1, GROUND + 0.04, -4.8);
  return b;
}

/** Terrasse d'un bâtiment unique : fontaine, bancs et massifs. */
function landmarkSecond() {
  const b = new Builder();
  b.box('stone', [4.6, 2.6, 1.9], 0, GROUND - 1.32, 2.85);
  b.box('paving', [4.4, 0.06, 1.7], 0, GROUND, 2.85);
  b.at(0, GROUND, 2.9, 0, () => {
    b.cylinder('paleStone', [0.72, 0.78, 0.36, 14], 0, 0.18, 0);
    b.cylinder('glass', [0.62, 0.62, 0.04, 14], 0, 0.35, 0);
    b.cylinder('paleStone', [0.12, 0.18, 0.9, 8], 0, 0.6, 0);
    b.cylinder('paleStone', [0.4, 0.14, 0.16, 12], 0, 1.05, 0);
    b.add('gold', new THREE.SphereGeometry(0.12, 8, 6), 0, 1.24, 0);
  });
  for (const x of [-1.45, 1.45]) {
    b.box('planks', [0.9, 0.07, 0.3], x, Y + 0.3, 2.55);
    for (const side of [-1, 1]) b.box('darkPlanks', [0.08, 0.3, 0.26], x + side * 0.34, Y + 0.14, 2.55);
    shrub(b, x, GROUND, 3.3, 0.5, x > 0 ? 4 : 7, true);
    pot(b, x * 1.35, GROUND, 2.6, 3);
  }
  return b;
}

/** Haut mât de fête, ses flammes et ses lanternes. */
function landmarkThird() {
  const b = new Builder();
  b.box('stone', [4.6, 2.6, 1.6], 0, GROUND - 1.32, -2.7);
  b.box('paving', [4.4, 0.06, 1.4], 0, GROUND, -2.7);
  b.at(0, GROUND, -2.75, 0, () => {
    b.cylinder('paleStone', [0.4, 0.5, 0.4, 10], 0, 0.2, 0);
    b.cylinder('planks', [0.06, 0.13, 6.4, 8], 0, 3.4, 0);
    b.beam('darkPlanks', [-0.95, 4.6, 0], [0.95, 4.6, 0], 0.09);
    b.add('gold', new THREE.SphereGeometry(0.13, 8, 6), 0, 6.66, 0);
    pennant(b, 0, 6.2, 0, 'yellowCloth', 1.7);
    for (const side of [-1, 1]) {
      pennant(b, side * 0.95, 4.35, 0, 'redCloth', 0.9);
      b.line([0, 5.9, 0], [side * 2, 1.7, 0], 0.016);
      for (const share of [0.3, 0.55, 0.8]) lantern(b, side * 2 * share, 5.62 - 4.2 * share, 0);
      b.cylinder('darkPlanks', [0.05, 0.07, 1.7, 6], side * 2, 0.85, 0);
    }
  });
  return b;
}

/** Mannequin d'exercice : un poteau, une traverse et un sac de paille habillé. */
function dummy(b, x, z, turn, tile, hat) {
  b.at(x, GROUND, z, turn, () => {
    b.cylinder('darkPlanks', [0.05, 0.06, 1.25, 6], 0, 0.62, 0);
    b.box('darkPlanks', [0.5, 0.06, 0.5], 0, 0.04, 0);
    b.beam('planks', [0, 1.02, -0.46], [0, 1.06, 0.46], 0.07);
    b.cylinder(tile, [0.2, 0.16, 0.52, 9], 0, 0.9, 0);
    b.cylinder('rope', [0.18, 0.18, 0.05, 9], 0, 0.76, 0);
    b.add('straw', new THREE.IcosahedronGeometry(0.15, 1), 0, 1.33, 0);
    for (const side of [-1, 1]) b.cylinder('straw', [0.05, 0.075, 0.16, 6], 0, 1.04, side * 0.5, Math.PI / 2);
    b.cylinder(hat, [0.24, 0.26, 0.04, 9], 0, 1.43, 0);
    b.cylinder(hat, [0.1, 0.14, 0.14, 8], 0, 1.51, 0);
  });
}

/** Cible de paille tressée sur son chevalet, vers +X. */
function target(b, x, z, turn) {
  b.at(x, GROUND, z, turn, () => {
    for (const side of [-1, 1]) b.beam('darkPlanks', [0, 0, side * 0.42], [-0.12, 1.5, side * 0.1], 0.07);
    b.beam('darkPlanks', [-0.6, 0, 0], [-0.12, 1.4, 0], 0.07);
    b.tilted([0.02, 0.88, 0], [0, 0, Math.PI / 2 + 0.1], () => {
      for (const [radius, tile, out] of [[0.52, 'straw', 0], [0.42, 'whiteCloth', 0.03], [0.29, 'redCloth', 0.045], [0.15, 'whiteCloth', 0.06], [0.07, 'redCloth', 0.075]]) {
        b.cylinder(tile, [radius, radius, 0.12, 16], 0, -out, 0);
      }
    });
  });
}

/** Terrain d'exercice d'une caserne : mannequins, cible et bottes de paille. */
function barracksSecond() {
  const b = new Builder();
  b.box('stone', [4.8, 2.6, 1.9], 0, GROUND - 1.32, 3.1);
  b.box('sand', [4.5, 0.08, 1.65], 0, GROUND, 3.1);
  target(b, -1.85, 3.1, 0);
  dummy(b, 0.1, 2.7, 0.2, 'redCloth', 'darkCloth');
  dummy(b, 0.95, 3.45, -0.3, 'sack', 'straw');
  dummy(b, 1.75, 2.75, 0.5, 'brownCloth', 'darkCloth');
  for (const [x, up, z, turn] of [[-1.15, 0, 3.7, 0.1], [-0.7, 0, 3.72, -0.06], [-0.92, 0.3, 3.7, 0.2]]) {
    b.box('straw', [0.42, 0.3, 0.32], x, Y + 0.16 + up, z, 0, turn, 0);
    for (const side of [-1, 1]) b.box('strawBand', [0.03, 0.32, 0.34], x + side * 0.11, Y + 0.16 + up, z, 0, turn, 0);
  }
  for (const x of [-2.2, -1.1, 0, 1.1, 2.2]) b.box('darkPlanks', [0.1, 0.62, 0.1], x, Y + 0.3, 3.98);
  for (const y of [0.3, 0.54]) b.box('planks', [4.5, 0.08, 0.06], 0, Y + y, 3.98);
  return b;
}

/** Armurerie d'une caserne : un auvent chargé d'armes, un canon et un haut mât de guerre. */
function barracksThird() {
  const b = new Builder();
  b.box('stone', [4.8, 2.6, 1.9], 0, GROUND - 1.32, -3.1);
  b.box('paving', [4.6, 0.06, 1.7], 0, GROUND, -3.1);
  b.at(-0.9, GROUND, -3.3, 0, () => {
    for (const [x, z, h] of [[-1.15, -0.45, 1.75], [0, -0.45, 1.75], [1.15, -0.45, 1.75], [-1.15, 0.5, 1.35], [1.15, 0.5, 1.35]]) b.box('darkPlanks', [0.11, h, 0.11], x, h / 2, z);
    b.sheet('shingles', [[-1.35, 1.34, 0.72], [1.35, 1.34, 0.72], [1.35, 1.86, -0.62], [-1.35, 1.86, -0.62]]);
    b.sheet('darkPlanks', [[1.35, 1.28, 0.72], [-1.35, 1.28, 0.72], [-1.35, 1.8, -0.62], [1.35, 1.8, -0.62]]);
    b.box('planks', [2.3, 1.2, 0.06], 0, 0.7, -0.45);
    // Fusils, sabres et boucliers accrochés au mur.
    for (let i = 0; i < 6; i++) {
      const x = -0.95 + i * 0.24;
      b.box('planks', [0.05, 0.95, 0.05], x, 0.66, -0.36);
      b.box('iron', [0.035, 0.75, 0.04], x, 0.95, -0.33);
      b.box('darkPlanks', [0.08, 0.26, 0.05], x, 0.26, -0.36);
    }
    for (const side of [-1, 1]) b.beam('steel', [0.8 - side * 0.24, 0.55, -0.38], [0.8 + side * 0.24, 1.15, -0.38], 0.05, 0.02);
    b.cylinder('gold', [0.17, 0.17, 0.06, 12], 0.8, 0.86, -0.36, Math.PI / 2);
    b.cylinder('steel', [0.12, 0.12, 0.08, 12], 0.8, 0.86, -0.34, Math.PI / 2);
    crate(b, -0.7, 0.03, 0.1, 0.4, 0.2);
    barrel(b, 0.75, 0.03, 0.05);
  });
  cannon(b, 1.05, Y, -2.6);
  cannonballs(b, 1.75, Y, -3.05);
  mast(b, 1.65, GROUND, -3.6, 5.6, 'redCloth');
  return b;
}

const DETAILS = {
  barracks: [barracksSecond, barracksThird],
  warehouse: [warehouseSecond, warehouseThird],
  shipyard: [shipyardSecond, shipyardThird],
  tower: [towerSecond, towerThird],
  house: [houseSecond, houseThird],
  refinery: [refinerySecond, refineryThird],
  landmark: [landmarkSecond, landmarkThird],
  port: [portSecond, portThird],
};

export const upgrades = Object.fromEntries(
  Object.entries(DETAILS).flatMap(([kind, levels]) => levels.map((draw, i) => [
    `upgrade_${kind}_${i + 2}`, () => draw().build(SCALE),
  ])),
);

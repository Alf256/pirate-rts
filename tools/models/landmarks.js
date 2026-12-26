import * as THREE from 'three';
import { worker } from './benches.js';
import { arcade, doorAt, porch } from './houses.js';
import { GROUND } from './courts.js';
import { bellTower, cupola } from './ports.js';
import { flagpole, pot, shrub, stall } from './props.js';

/** Bâtiment unique de chaque civilisation : ce qui s'ajoute à son corps de logis. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/** Peau tendue sur un cadre de perches. */
export function pelt(b, x, z, turn, tile) {
  b.at(x, GROUND, z, turn, () => {
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.035, 0.045, 1.5, 5], side * 0.42, 0.75, 0);
    for (const y of [0.25, 1.4]) b.beam('darkPlanks', [-0.52, y, 0], [0.52, y, 0], 0.05);
    const outline = [[0, 1.32], [0.16, 1.12], [0.36, 1.2], [0.3, 0.9], [0.27, 0.62], [0.36, 0.36], [0.12, 0.46], [0, 0.3]];
    const shape = new THREE.Shape([...outline, ...outline.slice(1, -1).reverse().map(([a, c]) => [-a, c])]
      .map((point) => new THREE.Vector2(...point)));
    b.add(tile, new THREE.ExtrudeGeometry(shape, { depth: 0.05, bevelEnabled: false }), 0, 0, -0.02);
  });
}

/** Ballot de fourrures ficelé. */
export function bale(b, x, y, z, turn, tile = 'brownCloth') {
  b.at(x, y, z, turn, () => {
    b.box(tile, [0.56, 0.38, 0.42], 0, 0.19, 0);
    b.box(tile === 'leather' ? 'brownCloth' : 'leather', [0.42, 0.04, 0.3], 0, 0.39, 0);
    for (const at of [-0.16, 0.16]) b.box('straw', [0.035, 0.42, 0.46], at, 0.2, 0);
  });
}

/** Grande balance de marchand. */
function scales(b, x, z) {
  b.at(x, GROUND, z, 0.5, () => {
    b.box('darkPlanks', [0.5, 0.1, 0.5], 0, 0.05, 0);
    b.cylinder('darkPlanks', [0.05, 0.08, 1.7, 7], 0, 0.88, 0);
    b.beam('gold', [0, 1.62, -0.62], [0, 1.78, 0.62], 0.06);
    for (const [side, y] of [[-1, 1.62], [1, 1.78]]) {
      for (const [i, k] of [[0.17, 0.12], [-0.17, 0.12], [0, -0.2]]) b.line([0, y, side * 0.6], [i, y - 0.72, side * 0.6 + k], 0.01);
      b.cylinder('gold', [0.24, 0.16, 0.07, 10], 0, y - 0.74, side * 0.6);
    }
    b.box('brownCloth', [0.24, 0.16, 0.24], 0, 0.96, -0.6);
    b.cylinder('iron', [0.09, 0.09, 0.14, 8], 0, 1.12, 0.6);
  });
}

/** Maison des fourrures française : galerie marchande sous le lanternon, fourrures et balance. */
function furHouse(b, style, { x, plan: { w, d } }) {
  b.at(x, GROUND, 0, TOWARDS_SEA, () => {
    b.at(0, 0, d / 2, 0, () => porch(b, style, w - 0.1, { depth: 0.62, count: 5 }));
    cupola(b, style, 3.5);
    flagpole(b, style.faction, 0, 4.9, 0, 1.7);
  });
  b.at(1.15, GROUND, -1.33, TOWARDS_SEA, () => stall(b, style.faction, 0, 0, 0));
  pelt(b, 1.95, 0.1, TOWARDS_SEA - 0.2, 'leather');
  pelt(b, 1.75, 1.45, TOWARDS_SEA + 0.35, 'brownCloth');
  scales(b, 1, 0.5);
  for (const [i, up, k, turn, tile] of [[2.3, 0, -1.55, 0.1], [2.3, 0, -1.05, -0.1, 'leather'], [2.3, 0.4, -1.3, 0.2],
    [0.55, 0, 1.62, 0.3, 'leather'], [1.15, 0, 1.66, -0.1]]) bale(b, i, Y + up, k, turn, tile);
  b.mark('stand_merchant', 0.8, Y, -1.33);
  b.route('docker', [[2.2, Y, -0.58], [1.7, Y, -0.44], [0.385, Y, -0.32], [0.385, Y, 1.2]]);
  worker(b, 'tanner', 2.36, 0.18, Math.PI + 0.2);
  worker(b, 'clerk', 1.4, 0.75, 2.63);
}

/** Clocher-mur : le pignon monte plus haut que la nef et porte deux cloches. */
function frontage(b, style, width) {
  const outline = [[-0.5, 0], [0.5, 0], [0.5, 2.15], [0.36, 2.3], [0.36, 2.62], [0.27, 2.86], [0.27, 3.3], [0.17, 3.55], [0, 3.72]];
  const shape = new THREE.Shape([...outline, ...outline.slice(3, -1).reverse().map(([a, c]) => [-a, c]), [-0.5, 2.15]]
    .map(([a, c]) => new THREE.Vector2(a * width, c)));
  const holes = [[-0.13, 2.45], [0.13, 2.45]];
  for (const [a, y] of holes) {
    const hole = new THREE.Path();
    hole.moveTo(a * width - 0.15, y);
    hole.lineTo(a * width + 0.15, y);
    hole.lineTo(a * width + 0.15, y + 0.32);
    hole.absarc(a * width, y + 0.32, 0.15, 0, Math.PI, false);
    shape.holes.push(hole);
  }
  b.add(style.wall, new THREE.ExtrudeGeometry(shape, { depth: 0.3, bevelEnabled: false, curveSegments: 6 }), 0, 0, -0.3);
  for (const [a, y] of holes) {
    b.cylinder('bronze', [0.05, 0.12, 0.2, 8], a * width, y + 0.24, -0.15);
    b.box('ochrePlaster', [0.4, 0.06, 0.38], a * width, y - 0.02, -0.15);
  }
  b.box('ochrePlaster', [width + 0.08, 0.36, 0.38], 0, 0.18, -0.15);
  b.box('ochrePlaster', [width + 0.12, 0.1, 0.4], 0, 2.12, -0.15);
  for (const side of [-1, 1]) {
    b.box('ochrePlaster', [0.16, 2.1, 0.08], side * (width / 2 - 0.08), 1.05, 0.02);
    b.add('ochrePlaster', new THREE.SphereGeometry(0.11, 8, 6), side * 0.46 * width, 2.3, -0.15);
  }
  doorAt(b, style, 0, { w: 0.72, h: 1.02, isArched: true, hasLantern: false });
  b.add('glass', new THREE.CircleGeometry(0.2, 12), 0, 1.75, 0.02);
  b.add('ochrePlaster', new THREE.TorusGeometry(0.22, 0.045, 6, 14), 0, 1.75, 0.02);
  cross(b, 0, 3.72, -0.15, 0.62);
}

function cross(b, x, y, z, size) {
  b.box('gold', [size * 0.13, size, size * 0.13], x, y + size / 2, z);
  b.box('gold', [size * 0.62, size * 0.13, size * 0.13], x, y + size * 0.68, z);
}

/** Façade et clocher de la mission, qui montent avec ses murs. */
export function missionShell(b, style, { x, z, plan: { w, d } }) {
  b.at(x + w / 2 + 0.16, GROUND, z, TOWARDS_SEA, () => frontage(b, style, d + 0.3));
  b.at(-1.45, GROUND, -1.15, TOWARDS_SEA, () => bellTower(b, style));
}

/** Mission espagnole : l'église blanche, son clocher et son jardin clos. */
function mission(b, style, hall) {
  missionShell(b, style, hall);
  // Cloître au pied du clocher.
  b.at(-0.05, GROUND, -1.72, 0, () => {
    b.at(0, 0, 0.55, 0, () => arcade(b, style, 1.7, 0.95, 3));
    b.box(style.roof, [1.8, 0.08, 0.72], 0, 1.05, 0.28, 0.14);
    b.box(style.wall, [1.7, 1.02, 0.14], 0, 0.51, -0.1);
  });
  // Jardin, puits et croix de pierre.
  b.at(1.75, GROUND, -1.05, 0, () => {
    b.cylinder('paleStone', [0.36, 0.4, 0.5, 10], 0, 0.25, 0);
    b.cylinder('glass', [0.28, 0.28, 0.03, 10], 0, 0.49, 0);
    for (const side of [-1, 1]) b.beam('darkPlanks', [side * 0.36, 0.3, 0], [side * 0.3, 1.2, 0], 0.07);
    b.beam('darkPlanks', [-0.42, 1.2, 0], [0.42, 1.2, 0], 0.08);
  });
  b.at(1.9, GROUND, 0.55, TOWARDS_SEA, () => {
    b.box('paleStone', [0.55, 0.16, 0.55], 0, 0.08, 0);
    b.box('paleStone', [0.36, 0.22, 0.36], 0, 0.26, 0);
    b.box('paleStone', [0.13, 1.35, 0.13], 0, 1, 0);
    b.box('paleStone', [0.7, 0.13, 0.13], 0, 1.32, 0);
  });
  for (const [x, z, size, seed] of [[2.35, -1.65, 0.5, 4], [1.15, -1.7, 0.42, 6], [2.35, 1.6, 0.52, 8], [1.35, 1.65, 0.4, 2]]) shrub(b, x, GROUND, z, size, seed, true);
  for (const z of [-0.35, 0.05]) pot(b, 2.4, GROUND, z, 3 + z);
  b.mark('stand_gardener', 1.95, Y, 1.35, -0.4);
  b.route('friar', [[1.35, Y, 1.15], [1.35, Y, -0.35]]);
  worker(b, 'sweeper', 0.72, -0.82);
}

export const landmarks = { fur_house: furHouse, mission };

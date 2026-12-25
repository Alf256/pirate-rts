import * as THREE from 'three';
import { arcade, doorAt, porch } from './houses.js';
import { bellTower, cupola, GROUND } from './ports.js';
import {
  awning, barrel, coil, crate, flagpole, lantern, pot, sacks, shrub, stall,
} from './props.js';
import { random } from './shared.js';
import { cask, sign } from './yards.js';

/** Bâtiment unique de chaque civilisation : ce qui s'ajoute à son corps de logis. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/** Peau tendue sur un cadre de perches. */
function pelt(b, x, z, turn, tile) {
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
function bale(b, x, y, z, turn, tile = 'brownCloth') {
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
  b.at(1.15, GROUND, -1.2, TOWARDS_SEA, () => stall(b, style.faction, 0, 0, 0));
  pelt(b, 1.95, 0.1, TOWARDS_SEA - 0.2, 'leather');
  pelt(b, 1.75, 1.45, TOWARDS_SEA + 0.35, 'brownCloth');
  scales(b, 0.95, 0.5);
  for (const [i, up, k, turn, tile] of [[2.3, 0, -1.55, 0.1], [2.3, 0, -1.05, -0.1, 'leather'], [2.3, 0.4, -1.3, 0.2],
    [0.55, 0, 1.62, 0.3, 'leather'], [1.15, 0, 1.66, -0.1]]) bale(b, i, Y + up, k, turn, tile);
  b.mark('stand_merchant', 0.8, Y, -1.2);
  b.route('docker', [[2.2, Y, -0.55], [0.35, Y, -0.35], [0.35, Y, 1.2]]);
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
  b.route('woman', [[1.35, Y, 0.2], [1.3, Y, -0.55], [0.4, Y, -0.85]]);
}

/** Galerie de poupe d'une prise, remontée au-dessus de la porte. */
function sternGallery(b, width, y) {
  b.at(0, y, 0, 0, () => {
    b.box('wine', [width, 0.92, 0.8], 0, 0.46, 0.05);
    b.box('darkPlanks', [width + 0.24, 0.12, 1], 0, 0, 0.12);
    b.box('gold', [width + 0.14, 0.07, 0.6], 0, 0.13, 0.22);
    b.box('gold', [width + 0.18, 0.08, 0.62], 0, 0.95, 0.22);
    const count = 5;
    for (let i = 0; i < count; i++) {
      const x = ((i + 0.5) / count - 0.5) * width;
      b.picture('window', 'spanish', 0.32, 0.5, x, 0.55, 0.462);
      for (const side of [-1, 1]) b.box('gold', [0.045, 0.7, 0.05], x + (side * width) / count / 2, 0.55, 0.46);
    }
    // Couronnement sculpté et ses trois fanaux.
    for (let i = 0; i < 9; i++) {
      const share = i / 8 - 0.5;
      b.box(i % 2 ? 'gold' : 'wine', [width / 9 + 0.02, 0.2 + 0.32 * Math.cos(share * Math.PI), 0.1], share * width * 0.94, 1.05, 0.42);
    }
    for (const x of [-0.42, 0, 0.42]) {
      b.cylinder('iron', [0.03, 0.03, 0.4, 5], x * width, 1.4, 0.44);
      b.cylinder('gold', [0.13, 0.09, 0.07, 8], x * width, 1.6, 0.44);
      b.cylinder('glow', [0.12, 0.1, 0.24, 8], x * width, 1.75, 0.44);
      b.cylinder('gold', [0.02, 0.15, 0.13, 8], x * width, 1.93, 0.44);
    }
    for (const side of [-1, 1]) {
      b.cylinder('darkPlanks', [0.07, 0.09, y, 7], side * width * 0.46, -y / 2, 0.5);
      b.beam('darkPlanks', [side * width * 0.46, -0.5, 0.5], [side * width * 0.3, -0.05, 0.5], 0.09);
    }
  });
}

/** Tonneau debout, ses tabourets et ses chopes. */
function table(b, x, z, seed) {
  const { range } = random(seed);
  barrel(b, x, Y, z);
  b.cylinder('planks', [0.42, 0.42, 0.06, 10], x, Y + 0.64, z);
  for (let i = 0; i < 3; i++) {
    const angle = i * 2.1 + range(0, 1);
    b.cylinder('darkPlanks', [0.14, 0.12, 0.32, 7], x + Math.cos(angle) * 0.56, Y + 0.16, z + Math.sin(angle) * 0.56);
    b.cylinder('bronze', [0.06, 0.06, 0.13, 7], x + Math.cos(angle) * 0.22, Y + 0.73, z + Math.sin(angle) * 0.22);
  }
}

/** Taverne des pirates : une poupe volée sur la façade, un mât dans le toit, du rhum partout. */
function tavern(b, style, { x, plan: { w, d } }) {
  b.at(x, GROUND, 0, TOWARDS_SEA, () => {
    b.at(0, 0, d / 2 + 0.32, 0, () => sternGallery(b, w - 0.3, 1.36));
    b.tilted([-0.75, 3, -0.2], [0.05, 0, 0.07], () => {
      flagpole(b, style.faction, 0, 0, 0, 4);
      b.cylinder('darkPlanks', [0.36, 0.26, 0.36, 9], 0, 1.7, 0);
      b.beam('darkPlanks', [-1, 2.2, 0], [1, 2.2, 0], 0.09);
      b.cylinder('linen', [0.12, 0.12, 1.7, 7], 0, 2.1, 0.08, 0, 0, Math.PI / 2);
      for (const side of [-1, 1]) b.line([0, 2.6, 0], [side * 1.4, 0.1, 0.6], 0.018);
    });
    awning(b, style.faction, 0, 1.3, d / 2 + 0.86, 1.5, 0.45, 0.2);
    b.at(0, 0, d / 2 + 0.88, 0, () => sign(b, 1.15, 1.42, 0.02));
  });
  b.at(1.55, GROUND, -1.35, 0, () => cask(b, 0.52, 1.25));
  table(b, 1.1, 0.95, 3);
  table(b, 2.1, 0.15, 8);
  table(b, 2.05, 1.5, 5);
  // Lanternes sur un fil, d'un poteau à l'autre.
  const posts = [[0.55, -1.75], [2.55, -0.65], [2.55, 1.85], [0.55, 1.85]];
  for (const [px, pz] of posts) b.cylinder('darkPlanks', [0.05, 0.06, 2, 6], px, GROUND + 1, pz);
  posts.slice(1).forEach(([px, pz], i) => {
    const [qx, qz] = posts[i];
    b.line([qx, GROUND + 1.95, qz], [px, GROUND + 1.95, pz], 0.014);
    for (const share of [0.33, 0.67]) lantern(b, qx + (px - qx) * share, GROUND + 1.72, qz + (pz - qz) * share);
  });
  sacks(b, 0.4, Y, -1.45, 0.8);
  crate(b, 0.5, Y, 1.55, 0.45, 0.4);
  coil(b, 2.4, Y + 0.02, -0.75);
  b.mark('stand_merchant', 0.55, Y, 0.35);
  b.route('woman', [[0.6, Y, -0.1], [1.45, Y, 0.35], [1.5, Y, 1.5]]);
}

export const landmarks = { fur_house: furHouse, mission, tavern };

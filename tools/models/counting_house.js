import * as THREE from 'three';
import { worker } from './benches.js';
import { doorAt, onWalls, windowAt } from './houses.js';
import { GROUND } from './courts.js';
import { crane } from './ports.js';
import {
  awning, banner, barrel, crate, flagpole, lantern, pot, sacks, shrub,
} from './props.js';
import { dome, hipRoof } from './roofs.js';
import { random } from './shared.js';

/** Comptoir commercial : la tour de guet, le guichet couvert, le coffre et la grue. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/** Tour d'où l'on guette les voiles de la métropole. */
function lookout(b, style) {
  const [side, height] = [1.08, 3.55];
  const isWooden = style.faction === 'pirate';
  const stone = isWooden ? 'darkPlanks' : 'paleStone';
  b.box(style.wall, [side, height, side], 0, height / 2, 0);
  b.box(stone, [side + 0.14, 0.34, side + 0.14], 0, 0.1, 0);
  for (const y of [1.25, 2.42]) b.box(stone, [side + 0.1, 0.09, side + 0.1], 0, y, 0);
  onWalls(b, side, side, (length, name) => {
    windowAt(b, style, 0, 1.85, { w: 0.26, h: 0.5, hasShutters: !isWooden });
    if (name !== 'left') windowAt(b, style, 0, 2.95, { w: 0.24, h: 0.4, hasShutters: false });
    if (name === 'front') doorAt(b, style, 0, { w: 0.46, h: 0.84, isArched: style.faction === 'spanish', hasLantern: false });
    if (!isWooden) {
      for (const end of [-1, 1]) {
        for (let i = 0; i < 9; i++) b.box('paleStone', [i % 2 ? 0.16 : 0.24, 0.3, 0.05], end * (length / 2 - (i % 2 ? 0.07 : 0.11)), 0.42 + i * 0.37, 0.015);
      }
    }
    // Consoles sous la galerie.
    for (const x of [-0.42, 0, 0.42]) b.beam(stone, [x, height - 0.34, 0.02], [x, height - 0.03, 0.26], 0.09);
  });
  b.at(0, height, 0, 0, () => {
    const [reach, top] = [side / 2 + 0.26, 1.02];
    b.box('planks', [reach * 2, 0.09, reach * 2], 0, 0.03, 0);
    onWalls(b, reach * 2 - 0.1, reach * 2 - 0.1, (length) => {
      b.box('darkPlanks', [length + 0.06, 0.06, 0.07], 0, 0.46, 0);
      for (let i = 0; i <= 6; i++) b.box('darkPlanks', [0.04, 0.4, 0.04], (i / 6 - 0.5) * length, 0.25, 0);
    });
    for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.05, 0.06, top, 7], x * (reach - 0.05), top / 2, z * (reach - 0.05));
    // La longue-vue sur son trépied, pointée vers le large.
    for (const angle of [0, 2.1, 4.2]) b.beam('darkPlanks', [0.1, 0.62, 0], [0.1 + Math.cos(angle) * 0.2, 0.08, Math.sin(angle) * 0.2], 0.03);
    b.beam('gold', [-0.16, 0.6, 0.02], [0.46, 0.72, 0.02], 0.085);
    b.at(0, top - 0.02, 0, 0, () => {
      if (style.faction === 'spanish') {
        b.box('paleStone', [reach * 2 + 0.06, 0.1, reach * 2 + 0.06], 0, 0.02, 0);
        dome(b, style.roof, 0, 0.06, 0, reach * 0.86);
      } else {
        hipRoof(b, style, reach * 2 - 0.1, reach * 2 - 0.12, 0, { pitch: 0.85, over: 0.16 });
        flagpole(b, style.faction, 0, 0.6, 0, 1.55);
      }
    });
    if (style.faction === 'spanish') flagpole(b, style.faction, 0, top + 0.55, 0, 1.6);
    lantern(b, reach - 0.2, top - 0.3, reach - 0.2);
  });
}

/** Piles de pièces, une par place donnée. */
function coins(b, y, places) {
  places.forEach(([x, z, count], i) => {
    for (let k = 0; k < count; k++) {
      b.cylinder('gold', [0.052, 0.052, 0.024, 9], x + Math.sin(i * 7 + k * 2.3) * 0.006, y + 0.013 + k * 0.027, z);
    }
  });
}

/** Balance de comptoir. */
function balance(b, x, y, z) {
  b.at(x, y, z, 0.2, () => {
    b.cylinder('darkPlanks', [0.09, 0.12, 0.05, 9], 0, 0.02, 0);
    b.cylinder('gold', [0.016, 0.022, 0.42, 6], 0, 0.24, 0);
    b.beam('gold', [-0.2, 0.43, 0], [0.2, 0.47, 0], 0.024);
    for (const [side, top] of [[-1, 0.43], [1, 0.47]]) {
      for (const k of [-0.06, 0.06]) b.line([side * 0.2, top, 0], [side * 0.2 + k, top - 0.24, k], 0.006);
      b.cylinder('gold', [0.09, 0.05, 0.03, 9], side * 0.2, top - 0.25, 0);
    }
  });
}

/** Guichet sous sa toile rayée : registre, balance et piles d'or. */
function counter(b, style, width) {
  awning(b, style.faction, 0, 1.42, 0.02, width + 0.3, 0.92, 0.3);
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.035, 0.045, 1.14, 6], side * (width / 2 + 0.06), 0.57, 0.88);
    b.beam('darkPlanks', [side * (width / 2 + 0.06), 1.4, 0.03], [side * (width / 2 + 0.06), 1.12, 0.9], 0.045);
  }
  b.box('darkPlanks', [width, 0.46, 0.32], 0, 0.23, 0.56);
  for (let i = 0; i < 5; i++) b.box('planks', [width / 5 - 0.07, 0.32, 0.03], (i - 2) * (width / 5), 0.24, 0.73);
  b.box('planks', [width + 0.12, 0.06, 0.48], 0, 0.49, 0.56);
  coins(b, 0.52, [[0.36, 0.5, 5], [0.48, 0.5, 3], [0.42, 0.61, 4], [0.55, 0.62, 2], [0.3, 0.63, 1]]);
  balance(b, 0, 0.52, 0.55);
  // Le registre ouvert et sa plume.
  b.at(-0.42, 0.53, 0.56, 0.16, () => {
    b.box('leather', [0.4, 0.02, 0.27], 0, 0, 0);
    for (const side of [-1, 1]) b.box('pale', [0.18, 0.025, 0.24], side * 0.093, 0.02, 0, 0, 0, side * -0.08);
    b.beam('pale', [0.1, 0.03, 0.05], [0.2, 0.26, -0.04], 0.02, 0.05);
  });
}

/** Coffre ouvert, plein d'or. */
function chest(b, x, z, turn) {
  b.at(x, Y, z, turn, () => {
    b.box('darkPlanks', [0.72, 0.36, 0.44], 0, 0.18, 0);
    for (const at of [-0.27, 0, 0.27]) b.box('iron', [0.05, 0.38, 0.46], at, 0.18, 0);
    b.box('iron', [0.12, 0.13, 0.03], 0, 0.28, 0.235);
    b.tilted([0, 0.36, -0.22], [-1.05, 0, 0], () => {
      b.cylinder('darkPlanks', [0.22, 0.22, 0.72, 10], 0, 0.03, 0.22, 0, 0, Math.PI / 2);
      for (const at of [-0.27, 0, 0.27]) b.cylinder('iron', [0.232, 0.232, 0.05, 10], at, 0.03, 0.22, 0, 0, Math.PI / 2);
    });
    const { range } = random(19);
    b.box('gold', [0.62, 0.1, 0.34], 0, 0.33, 0);
    for (let i = 0; i < 26; i++) {
      b.cylinder('gold', [0.05, 0.05, 0.02, 8], range(-0.28, 0.28), range(0.38, 0.45), range(-0.14, 0.14), range(-0.7, 0.7), 0, range(-0.7, 0.7));
    }
    for (const [i, k] of [[0.46, 0.24], [0.4, 0.36], [-0.3, 0.36]]) b.cylinder('gold', [0.05, 0.05, 0.02, 8], i, 0.02, k);
  });
}

/** Écu doré au-dessus du guichet : une nef sur trois vagues. */
function crest(b, style, y) {
  const outline = [[-0.3, 0.34], [0.3, 0.34], [0.3, -0.02], [0.2, -0.24], [0, -0.4], [-0.2, -0.24], [-0.3, -0.02]];
  const plate = (scale, depth, tile, z) => b.add(tile, new THREE.ExtrudeGeometry(
    new THREE.Shape(outline.map(([a, c]) => new THREE.Vector2(a * scale, c * scale))), { depth, bevelEnabled: false },
  ), 0, y, z);
  plate(1.14, 0.05, 'gold', 0);
  plate(1, 0.03, { french: 'blueCloth', spanish: 'redCloth', pirate: 'wine' }[style.faction] ?? 'redCloth', 0.045);
  b.box('gold', [0.3, 0.07, 0.03], 0, y - 0.05, 0.085);
  b.box('gold', [0.022, 0.3, 0.03], 0, y + 0.12, 0.085);
  b.add('pale', new THREE.CircleGeometry(0.12, 10, -Math.PI / 2, Math.PI), 0.015, y + 0.13, 0.09);
  b.add('pale', new THREE.CircleGeometry(0.08, 10, -Math.PI / 2, Math.PI), -0.12, y + 0.08, 0.09);
  for (const [x, up] of [[-0.1, -0.15], [0.07, -0.15], [-0.01, -0.22]]) b.cylinder('gold', [0.05, 0.05, 0.03, 8], x, y + up, 0.08, Math.PI / 2);
}

/** Rouleaux d'étoffe et ballots marqués, prêts à embarquer. */
function cargo(b) {
  const roll = (tile, x, up, z) => b.cylinder(tile, [0.13, 0.13, 0.85, 9], x, Y + up, z, 0, 0, Math.PI / 2);
  b.box('darkPlanks', [1, 0.08, 0.72], 1.6, Y + 0.04, 1.42);
  for (const [tile, up, z] of [['redCloth', 0.21, 1.2], ['yellowCloth', 0.21, 1.47], ['blueCloth', 0.21, 1.72], ['whiteCloth', 0.43, 1.34], ['redCloth', 0.43, 1.6]]) roll(tile, 1.6, up, z);
  for (const [x, up, z, size, turn] of [[2.35, 0, 0.5, 0.5, 0.1], [2.32, 0.5, 0.48, 0.4, 0.5], [1.82, 0, 0.42, 0.42, -0.2], [2.4, 0, 1.12, 0.4, 0.3]]) crate(b, x, Y + up, z, size, turn);
  for (const [x, z] of [[2.42, 1.62], [2.15, 1.78]]) barrel(b, x, Y, z);
}

export function countingHouse(b, style, { x, z, plan: { w, d } }) {
  // Les fenêtres françaises ressortent du mur : le guichet laisse la place du marchand.
  const gap = style.faction === 'french' ? 0.06 : 0;
  b.at(x, GROUND, z, TOWARDS_SEA, () => {
    b.at(0.18, 0.02, d / 2 + gap, 0, () => counter(b, style, 1.7));
    // Chez les Espagnols, il pend au balcon.
    if (style.faction === 'spanish') b.at(0, 0, d / 2 + 0.5, 0, () => crest(b, style, 1.62));
    else b.at(0.18, 0, d / 2 + 0.03, 0, () => crest(b, style, 1.86));
    for (const side of [-1, 1]) banner(b, style.faction, 0.18 + side * 0.98, 2.24, d / 2 + 0.02, 0.36, 0.85);
    pot(b, -w / 2 + 0.2, 0, d / 2 + 0.22, 4);
  });
  b.at(x + 0.05, GROUND, z - w / 2 - 0.42, TOWARDS_SEA, () => lookout(b, style));
  crane(b, 1.2, -1.25);
  chest(b, 0.78, 1.42, TOWARDS_SEA - 0.35);
  cargo(b);
  sacks(b, 0.35, Y, -1.62, 0.5);
  shrub(b, -2.3, GROUND, 1.72, 0.45, 6, true);
  b.mark('stand_merchant', x + d / 2 + 0.185 + gap * 1.2, Y, z - (gap ? 0.465 : 0.4));
  worker(b, 'clerk', 1.75, -0.25, -TOWARDS_SEA);
  b.route('docker', [[1.05, Y, -0.45], [1.25, Y, 0.35], [1.15, Y, 1]]);
  b.route('cooper', [[0.5, Y, -0.75], [0.5, Y, 0.5]]);
}

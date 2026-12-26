import * as THREE from 'three';
import { doorAt, windowAt } from './houses.js';
import { GROUND } from './courts.js';
import { anchor, cannon, cannonballs, flagpole, planksPile, sacks } from './props.js';
import { tieredRoof } from './roofs.js';
import { gable } from './shared.js';

/** Arsenal royal des Français : le pavillon d'ardoise, la bigue qui lève un canon et le parc. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/** Pavillon central : haute porte en arc, fronton et comble à l'impériale. */
function pavilion(b, style) {
  const [w, d, height] = [1.62, 2.1, 2.42];
  b.box(style.wall, [w, height, d], 0, height / 2, 0);
  b.box('paleStone', [w + 0.14, 0.3, d + 0.14], 0, 0.1, 0);
  for (const y of [1.62, height]) b.box('pale', [w + 0.16, 0.1, d + 0.16], 0, y, 0);
  b.at(0, 0, d / 2, 0, () => {
    doorAt(b, style, 0, { w: 0.86, h: 1.02, isArched: true });
    windowAt(b, style, 0, 2.02, { w: 0.4, h: 0.44, hasShutters: false });
    for (const side of [-1, 1]) {
      b.box('pale', [0.17, height, 0.1], side * (w / 2 - 0.09), height / 2, 0.02);
      b.box('gold', [0.2, 0.08, 0.13], side * (w / 2 - 0.09), height - 0.12, 0.03);
    }
    // Fronton et les armes de l'arsenal : une ancre d'or sur deux canons croisés.
    b.add(style.wall, gable(w + 0.18, 0.52, 0.2), 0, height + 0.05, 0);
    for (const side of [-1, 1]) {
      b.beam('pale', [side * (w / 2 + 0.12), height + 0.07, 0.1], [0, height + 0.61, 0.1], 0.09, 0.16);
      b.beam('bronze', [side * -0.27, height + 0.13, 0.13], [side * 0.24, height + 0.36, 0.13], 0.075);
    }
    b.box('gold', [0.035, 0.36, 0.03], 0, height + 0.28, 0.18);
    b.box('gold', [0.2, 0.035, 0.03], 0, height + 0.41, 0.18);
    b.add('gold', new THREE.TorusGeometry(0.12, 0.024, 5, 9, Math.PI), 0, height + 0.24, 0.18, Math.PI);
  });
  // Comble carré, galbé, et son terrasson à balustrade dorée.
  const [x, z] = [w / 2, d / 2];
  tieredRoof(b, style.roof, [
    [x + 0.17, z + 0.17, height + 0.05], [x + 0.03, z + 0.03, height + 0.22], [x - 0.08, z - 0.08, height + 0.75],
    [x - 0.24, z - 0.24, height + 1.22], [x - 0.46, z - 0.46, height + 1.48],
  ], { cap: 'pale', soffit: 'paleStone' });
  b.box('pale', [w - 0.86, 0.07, d - 0.86], 0, height + 1.51, 0);
  for (const i of [-1, 0, 1]) {
    for (const side of [-1, 1]) {
      b.box('gold', [0.03, 0.2, 0.03], i * 0.34, height + 1.64, side * 0.58);
      b.box('gold', [0.03, 0.2, 0.03], side * 0.34, height + 1.64, i * 0.58);
    }
  }
  for (const side of [-1, 1]) {
    b.box('gold', [0.72, 0.03, 0.03], 0, height + 1.75, side * 0.58);
    b.box('gold', [0.03, 0.03, 1.2], side * 0.34, height + 1.75, 0);
  }
  flagpole(b, style.faction, 0, height + 1.5, 0, 2);
}

/** Bigue : trois bras de sapin, un gros palan et le canon qui monte. */
function sheers(b, x, z) {
  b.at(x, GROUND, z, 0.35, () => {
    const top = [0.1, 4.35, 0];
    for (const foot of [[0.95, 0, 0.85], [0.95, 0, -0.85], [-1, 0, 0]]) {
      b.beam('planks', foot, top, 0.15);
      b.box('darkPlanks', [0.34, 0.12, 0.34], foot[0], 0.05, foot[2]);
      b.cylinder('rope', [0.115, 0.115, 0.2, 8], foot[0] * 0.55 + 0.045, 4.35 * 0.45, foot[2] * 0.55);
    }
    b.cylinder('rope', [0.17, 0.17, 0.3, 8], 0.1, 4.28, 0);
    b.beam('darkPlanks', [0.5, 2.05, -0.44], [0.5, 2.05, 0.44], 0.1);
    b.cylinder('iron', [0.13, 0.13, 0.12, 9], 0.1, 3.86, 0, Math.PI / 2);
    for (const side of [-1, 1]) b.line([0.1 + side * 0.09, 3.86, 0], [0.1 + side * 0.09, 2.34, 0], 0.02);
    b.cylinder('iron', [0.11, 0.11, 0.12, 9], 0.1, 2.3, 0, Math.PI / 2);
    // Treuil, dont le bout file jusqu'au palan.
    b.cylinder('darkPlanks', [0.13, 0.13, 0.62, 8], -0.72, 0.62, 0, Math.PI / 2);
    for (const side of [-1, 1]) b.line([-0.72, 0.62, side * 0.31], [-0.72 + side * 0.16, 0.92, side * 0.42], 0.03, 'darkPlanks');
    b.line([-0.72, 0.72, 0], [0.02, 3.8, 0], 0.018);
    b.at(0.1, 1.62, 0, 0.5, () => {
      // Culasse, renforts, volée et bourrelet d'un gros canon de fonte.
      const barrel = [[0, 0], [0.06, 0.01], [0.075, 0.07], [0.04, 0.13], [0.2, 0.17], [0.2, 0.24], [0.17, 0.26], [0.17, 0.72],
        [0.19, 0.74], [0.19, 0.8], [0.15, 0.82], [0.13, 1.28], [0.12, 1.5], [0.16, 1.6], [0.16, 1.66], [0.09, 1.68], [0.08, 1.5]];
      b.add('iron', new THREE.LatheGeometry(barrel.map((point) => new THREE.Vector2(...point)), 14), 0.8, -0.02, 0, 0, 0, Math.PI / 2 - 0.08);
      b.cylinder('iron', [0.06, 0.06, 0.52, 8], 0.02, 0.05, 0, Math.PI / 2);
      for (const at of [0.61, 0.03]) b.cylinder('bronze', [0.21, 0.21, 0.05, 14], at, 0, 0, 0, 0, Math.PI / 2 - 0.08);
      for (const end of [-0.36, 0.32]) b.line([0, 0.62, 0], [end, 0.08, 0], 0.02);
    });
  });
}

/** Grande pile de boulets dans son cadre. */
function shotPark(b, x, z, side = 5) {
  const ball = new THREE.IcosahedronGeometry(0.095, 1);
  b.at(x, Y, z, 0, () => {
    for (let row = 0; row < side; row++) {
      const count = side - row;
      for (let i = 0; i < count; i++) {
        for (let k = 0; k < count; k++) {
          b.add('iron', ball.clone(), (i - (count - 1) / 2) * 0.19, 0.1 + row * 0.135, (k - (count - 1) / 2) * 0.19);
        }
      }
    }
    const reach = side * 0.095 + 0.06;
    for (const end of [-1, 1]) {
      b.box('darkPlanks', [reach * 2 + 0.06, 0.09, 0.07], 0, 0.05, end * reach);
      b.box('darkPlanks', [0.07, 0.09, reach * 2], end * reach, 0.05, 0);
    }
  });
}

/** Mâts et vergues de rechange sur leurs chevalets. */
function spars(b, x, z) {
  b.at(x, GROUND, z, 0, () => {
    for (const end of [-1.05, 0.95]) {
      for (const side of [-1, 1]) b.beam('darkPlanks', [end, 0, side * 0.34], [end, 0.5, side * 0.2], 0.08);
      b.box('darkPlanks', [0.1, 0.09, 0.66], end, 0.4, 0);
    }
    for (const [up, k, radius, length] of [[0.55, -0.2, 0.1, 3.1], [0.55, 0.02, 0.09, 2.9], [0.55, 0.22, 0.085, 3], [0.71, -0.09, 0.08, 2.7], [0.71, 0.12, 0.075, 2.85]]) {
      b.cylinder('planks', [radius * 0.62, radius, length, 8], 0, up, k, 0, 0, Math.PI / 2 + 0.01);
      b.cylinder('iron', [radius * 0.98, radius * 1.02, 0.07, 8], length * -0.36, up, k, 0, 0, Math.PI / 2);
    }
  });
}

/** Ce qui monte avec les murs. */
export function arsenalShell(b, style, { x }) {
  b.at(x + 0.12, GROUND, 0, TOWARDS_SEA, () => pavilion(b, style));
}

export function royalArsenal(b, style, hall) {
  arsenalShell(b, style, hall);
  sheers(b, 1.5, -1.2);
  spars(b, 0.95, 1.72);
  shotPark(b, 2.2, 0.95);
  shotPark(b, 1.55, 0.95, 4);
  // Canons prêts à embarquer, bouche vers la mer.
  for (const z of [-0.18, 0.32]) cannon(b, 0.62, Y, z + 0.1);
  cannonballs(b, 1.1, Y, 0.15);
  anchor(b, 2.4, Y, 0.1, 1.2);
  planksPile(b, 2.35, Y, -1.55, Math.PI / 2, 1.2);
  sacks(b, 0.42, Y, -1.72, 0.3);
  b.mark('stand_carpenter', 1, Y, 1.22, -TOWARDS_SEA);
  b.mark('stand_guard', 0.62, Y, -0.66, 0);
  b.route('cooper', [[1.5, Y, -1.8], [1.5, Y, -0.35]]);
  b.route('docker', [[1.55, Y, 0.3], [2.12, Y, -0.45], [2.2, Y, -0.8]]);
}

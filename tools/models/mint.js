import * as THREE from 'three';
import { coinBench } from './benches.js';
import { doorAt, onWalls } from './houses.js';
import { GROUND } from './courts.js';
import { banner, barrel, flagpole, lantern, pot, shrub } from './props.js';
import { chimney } from './chimneys.js';
import { random } from './shared.js';

/** Hôtel des monnaies des Espagnols : la coupole d'or, la pièce géante, la presse et le four. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/** Tambour percé d'arcs et sa coupole dorée à côtes. */
function goldenDome(b, style, y) {
  const radius = 0.86;
  b.cylinder('ochrePlaster', [radius + 0.16, radius + 0.24, 0.16, 16], 0, y + 0.06, 0);
  b.cylinder(style.wall, [radius, radius, 0.72, 16], 0, y + 0.48, 0);
  for (let i = 0; i < 8; i++) {
    const angle = (i / 8) * Math.PI * 2 + Math.PI / 8;
    b.at(0, 0, 0, angle, () => {
      b.box('shadow', [0.24, 0.36, 0.04], 0, y + 0.45, radius - 0.02);
      b.add('shadow', new THREE.CircleGeometry(0.12, 8, 0, Math.PI), 0, y + 0.63, radius + 0.004);
      for (const side of [-1, 1]) b.box('ochrePlaster', [0.06, 0.48, 0.07], side * 0.15, y + 0.45, radius);
    });
    b.at(0, 0, 0, angle + Math.PI / 8, () => b.cylinder('paleStone', [0.05, 0.06, 0.68, 6], 0, y + 0.47, radius + 0.04));
  }
  b.cylinder('ochrePlaster', [radius + 0.13, radius + 0.08, 0.12, 16], 0, y + 0.88, 0);
  const profile = [[1.06, 0], [1, 0.14], [0.95, 0.36], [0.8, 0.66], [0.55, 0.9], [0.24, 1.05], [0.16, 1.08]];
  b.add('gold', new THREE.LatheGeometry(profile.map(([r, h]) => new THREE.Vector2(r * radius, h * radius)), 24), 0, y + 0.93, 0);
  for (let i = 0; i < 8; i++) {
    const angle = (i / 8) * Math.PI * 2;
    for (let k = 1; k + 1 < profile.length; k++) {
      const [from, to] = [profile[k], profile[k + 1]].map(([r, h]) => [
        Math.cos(angle) * r * radius * 1.01, y + 0.94 + h * radius, Math.sin(angle) * r * radius * 1.01,
      ]);
      b.beam('ochrePlaster', from, to, 0.055, 0.055);
    }
  }
  // Lanternon.
  const top = y + 0.93 + radius * 1.08;
  b.cylinder('paleStone', [0.2, 0.22, 0.07, 10], 0, top + 0.02, 0);
  for (let i = 0; i < 6; i++) b.cylinder('paleStone', [0.026, 0.026, 0.3, 5], Math.cos(i * 1.047) * 0.14, top + 0.2, Math.sin(i * 1.047) * 0.14);
  b.add('gold', new THREE.SphereGeometry(0.2, 12, 6, 0, Math.PI * 2, 0, Math.PI / 2), 0, top + 0.35, 0);
  b.cylinder('gold', [0.012, 0.03, 0.4, 5], 0, top + 0.72, 0);
}

/** Pièce d'or géante : son listel, sa croix et ses points frappés. */
function doubloon(b, y, radius) {
  const disc = (tile, r, depth, z) => b.cylinder(tile, [r, r, depth, 26], 0, y, z, Math.PI / 2);
  disc('ochrePlaster', radius + 0.07, 0.1, 0.03);
  disc('gold', radius, 0.13, 0.06);
  b.add('gold', new THREE.TorusGeometry(radius - 0.05, 0.035, 6, 28), 0, y, 0.13);
  for (let i = 0; i < 18; i++) {
    const angle = (i / 18) * Math.PI * 2;
    b.box('bronze', [0.035, 0.035, 0.02], Math.cos(angle) * (radius - 0.13), y + Math.sin(angle) * (radius - 0.13), 0.13);
  }
  const arm = radius * 0.5;
  for (const [a, c] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    b.box('bronze', [a ? arm : 0.07, c ? arm : 0.07, 0.03], (a * arm) / 2, y + (c * arm) / 2, 0.135);
    b.box('bronze', [a ? 0.05 : 0.17, c ? 0.05 : 0.17, 0.03], a * arm, y + c * arm, 0.135);
  }
}

/** Fenêtre haute derrière ses barreaux. */
function barred(b, x, y) {
  b.box('shadow', [0.34, 0.5, 0.04], x, y, 0.005);
  for (const side of [-1, 1]) b.box('ochrePlaster', [0.08, 0.62, 0.09], x + side * 0.21, y, 0.02);
  b.box('ochrePlaster', [0.56, 0.08, 0.12], x, y + 0.31, 0.03);
  b.box('ochrePlaster', [0.56, 0.08, 0.16], x, y - 0.31, 0.05);
  for (const i of [-1, 0, 1]) b.box('iron', [0.022, 0.52, 0.022], x + i * 0.1, y, 0.07);
  for (const up of [-0.12, 0.12]) b.box('iron', [0.34, 0.022, 0.022], x, y + up, 0.072);
}

/** Façade : contreforts, porte ferrée, barreaux, et la pièce au pignon. */
function front(b, style, w, height) {
  doorAt(b, style, 0, { w: 0.62, h: 1.06, isArched: true });
  for (const side of [-1, 1]) {
    barred(b, side * 0.98, 1.28);
    banner(b, style.faction, side * 0.55, height + 0.02, 0.03, 0.3, 0.72);
  }
  const outline = [[-0.78, 0], [0.78, 0], [0.78, 0.3], [0.6, 0.42], [0.6, 0.78], [0.42, 1.1], [0, 1.26], [-0.42, 1.1], [-0.6, 0.78], [-0.6, 0.42], [-0.78, 0.3]];
  b.add(style.wall, new THREE.ExtrudeGeometry(
    new THREE.Shape(outline.map((point) => new THREE.Vector2(...point))), { depth: 0.22, bevelEnabled: false },
  ), 0, height, -0.2);
  for (let i = 2; i < outline.length - 1; i++) {
    const [[a, c], [e, f]] = [outline[i], outline[i + 1]];
    b.beam('ochrePlaster', [a, height + c, -0.09], [e, height + f, -0.09], 0.09, 0.28);
  }
  doubloon(b, height + 0.62, 0.42);
}

/** Presse à vis : deux masselottes d'or au bout du levier, une pièce sous le coin. */
function press(b, x, z, turn) {
  b.at(x, Y, z, turn, () => {
    b.box('paleStone', [0.95, 0.3, 0.7], 0, 0.15, 0);
    b.box('darkPlanks', [0.72, 0.16, 0.5], 0, 0.38, 0);
    for (const side of [-1, 1]) b.box('iron', [0.13, 0.86, 0.2], side * 0.26, 0.86, 0);
    b.box('iron', [0.72, 0.2, 0.26], 0, 1.3, 0);
    b.cylinder('steel', [0.062, 0.062, 0.98, 10], 0, 1.24, 0);
    for (let i = 0; i < 7; i++) b.cylinder('steel', [0.08, 0.08, 0.025, 10], 0, 0.86 + i * 0.125, 0, 0.12);
    b.cylinder('iron', [0.1, 0.13, 0.16, 10], 0, 0.72, 0);
    b.cylinder('gold', [0.1, 0.1, 0.03, 12], 0, 0.5, 0);
    b.at(0, 1.74, 0, 0.55, () => {
      b.beam('iron', [-0.95, 0, 0], [0.95, 0, 0], 0.07);
      for (const side of [-1, 1]) {
        b.add('gold', new THREE.SphereGeometry(0.15, 12, 8), side * 0.95, 0, 0);
        b.line([side * 0.95, -0.1, 0], [side * 0.95, -0.55, 0.05], 0.018);
      }
    });
  });
}

/** Four de fonte et sa lingotière rougie. */
function furnace(b, x, z) {
  b.at(x, GROUND, z, 0, () => {
    b.box('ochrePlaster', [0.94, 1, 0.94], 0, 0.5, 0);
    b.box('terracotta', [1.04, 0.09, 1.04], 0, 1.02, 0);
    b.add('terracotta', new THREE.CylinderGeometry(0.34, 0.66, 0.66, 4, 1, true, Math.PI / 4), 0, 1.38, 0);
    chimney(b, 'terracotta', 0, 1.6, 0, 2.95, 0.34);
    b.box('shadow', [0.05, 0.42, 0.46], 0.47, 0.42, 0);
    b.box('glow', [0.06, 0.2, 0.36], 0.475, 0.33, 0);
    b.box('iron', [0.08, 0.06, 0.6], 0.48, 0.66, 0);
    b.mark('lantern', 0.52, 0.36, 0);
    b.box('iron', [0.4, 0.1, 0.26], 0.75, 0.3, 0);
    b.box('glow', [0.32, 0.03, 0.18], 0.75, 0.35, 0);
    for (const side of [-1, 1]) b.box('iron', [0.05, 0.26, 0.05], 0.75 + side * 0.14, 0.12, 0);
  });
}

/** Lingots empilés en croix sur une palette. */
function ingots(b, x, z, turn, rows = 4) {
  b.at(x, Y, z, turn, () => {
    b.box('darkPlanks', [0.86, 0.09, 0.66], 0, 0.05, 0);
    for (let row = 0; row < rows; row++) {
      const count = 4 - (row >> 1);
      for (let i = 0; i < count; i++) {
        const place = (i - (count - 1) / 2) * 0.17;
        b.at(0, 0.14 + row * 0.1, 0, row % 2 ? Math.PI / 2 : 0, () => {
          b.box('gold', [0.5 - row * 0.03, 0.085, 0.13], 0, 0, place, 0, 0, 0);
        });
      }
    }
  });
}

/** Coffre ferré, plein de pièces neuves. */
function strongbox(b, x, z, turn) {
  const { range } = random(23);
  b.at(x, Y, z, turn, () => {
    b.box('darkPlanks', [0.66, 0.34, 0.42], 0, 0.17, 0);
    for (const at of [-0.26, 0, 0.26]) b.box('iron', [0.05, 0.36, 0.44], at, 0.17, 0);
    b.box('darkPlanks', [0.66, 0.4, 0.06], 0, 0.5, -0.27, -0.25);
    for (const at of [-0.26, 0.26]) b.box('iron', [0.05, 0.42, 0.075], at, 0.5, -0.27, -0.25);
    b.box('gold', [0.58, 0.08, 0.34], 0, 0.31, 0);
    for (let i = 0; i < 20; i++) b.cylinder('gold', [0.05, 0.05, 0.02, 8], range(-0.25, 0.25), range(0.36, 0.42), range(-0.13, 0.13), range(-0.7, 0.7), 0, range(-0.7, 0.7));
  });
}

/** Ce qui monte avec les murs : contreforts, façade et coupole. */
export function mintShell(b, style, { x, z, plan: { w, d, tall } }) {
  const height = tall + 0.16;
  b.at(x, GROUND, z, TOWARDS_SEA, () => {
    b.at(0, 0, d / 2 + 0.02, 0, () => front(b, style, w, height));
    onWalls(b, w, d, (length, name) => {
      for (const side of [-1, 1]) {
        b.box('ochrePlaster', [0.24, height * 0.86, 0.24], side * (length / 2 - 0.1), height * 0.43, 0.07);
        b.box('ochrePlaster', [0.24, 0.3, 0.16], side * (length / 2 - 0.1), height * 0.9, 0.02, -0.5);
      }
      if (name === 'left' || name === 'right') for (const side of [-1, 1]) barred(b, side * 0.5, 1.28);
    });
    goldenDome(b, style, height + 0.08);
  });
}

export function mint(b, style, hall) {
  mintShell(b, style, hall);
  b.at(hall.x - 0.95, GROUND, hall.z - hall.plan.w / 2 + 0.28, 0, () => flagpole(b, style.faction, 0, hall.plan.tall + 0.5, 0, 2.1));
  press(b, 1.2, 0.98, 0.35);
  furnace(b, 1.05, -1.5);
  ingots(b, 2.25, -0.55, 0.2);
  ingots(b, 2.28, 0.22, -0.12, 3);
  strongbox(b, 2.15, 1.5, TOWARDS_SEA - 0.4);
  barrel(b, 0.4, Y, -1.92);
  for (const z of [-0.72, 0.74]) pot(b, 0.32, GROUND, z, 4 + z);
  shrub(b, -2.4, GROUND, 1.75, 0.42, 5, true);
  lantern(b, 0.24, GROUND + 1.72, 1.2);
  b.mark('stand_merchant', 1.57, Y, 1.6, -2.4);
  b.mark('stand_guard', 0.45, Y, -0.45, 0);
  coinBench(b, 0.75, 0.4, 0);
  b.route('docker', [[1.66, Y, -1], [1.65, Y, -0.35], [1.75, Y, 0.3]]);
}

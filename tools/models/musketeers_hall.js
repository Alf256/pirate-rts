import * as THREE from 'three';
import { arcade, doorAt, windowAt } from './houses.js';
import { GROUND } from './courts.js';
import { barrel, cannonballs, flagpole, lantern, pot, shrub } from './props.js';
import { coneRoof } from './roofs.js';
import { gable } from './shared.js';

/** Hôtel des mousquetaires : la tourelle d'ardoise, le porche aux armes et la cour de parade. */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;
const TURRET = { x: 1.72, z: 0.25, radius: 0.74, height: 3.5 };

/** Tourelle d'angle : bandeaux de pierre, fenêtres hautes et toit en poivrière. */
function turret(b, style) {
  const { x, z, radius, height } = TURRET;
  b.at(x, 0, z, 0, () => {
    b.cylinder('stone', [radius + 0.08, radius + 0.14, 0.5, 16], 0, 0.1, 0);
    b.cylinder(style.wall, [radius, radius, height, 16], 0, height / 2, 0);
    for (const y of [1.3, 2.36]) b.cylinder('pale', [radius + 0.06, radius + 0.06, 0.1, 16], 0, y, 0);
    b.cylinder('pale', [radius + 0.16, radius + 0.04, 0.2, 16], 0, height - 0.06, 0);
    for (const turn of [0, 0.95, 1.9]) {
      b.at(0, 0, 0, turn, () => b.at(0, 0, radius - 0.015, 0, () => {
        for (const [y, h] of [[0.86, 0.46], [1.88, 0.5], [2.88, 0.42]]) windowAt(b, style, 0, y, { w: 0.26, h, hasShutters: false });
      }));
    }
    coneRoof(b, style.roof, height + 0.06, radius + 0.1, 1.95);
    for (const turn of [0.45, 0.45 + Math.PI]) {
      // Petites lucarnes du comble.
      b.at(0, height + 0.5, 0, turn, () => {
        b.box(style.wall, [0.28, 0.3, 0.4], 0, 0.1, 0.52);
        b.box('shadow', [0.16, 0.2, 0.02], 0, 0.1, 0.73);
        b.add(style.roof, gable(0.4, 0.2, 0.46), 0, 0.24, 0.52);
      });
    }
  });
}

/** Croix fleurdelisée d'argent sur champ bleu : l'écu des mousquetaires. */
export function shield(b, x, y, z, size = 1) {
  b.at(x, y, z, 0, () => {
    const outline = [[-0.3, 0.34], [0.3, 0.34], [0.3, -0.06], [0.17, -0.28], [0, -0.4], [-0.17, -0.28], [-0.3, -0.06]];
    const plate = (grow, depth) => new THREE.ExtrudeGeometry(
      new THREE.Shape(outline.map(([a, c]) => new THREE.Vector2(a * size * grow, c * size * grow))),
      { depth, bevelEnabled: false },
    );
    b.add('gold', plate(1.16, 0.04), 0, 0, 0);
    b.add('blueCloth', plate(1, 0.06), 0, 0, 0);
    b.box('pale', [0.1 * size, 0.56 * size, 0.03], 0, 0, 0.07);
    b.box('pale', [0.44 * size, 0.1 * size, 0.03], 0, 0.06 * size, 0.07);
    for (const [i, k] of [[0, 0.27], [0, -0.26], [-0.21, 0.06], [0.21, 0.06]]) {
      b.box('pale', [0.15 * size, 0.15 * size, 0.03], i * size, k * size, 0.07, 0, 0, Math.PI / 4);
    }
  });
}

/** Mousquet le long de +X, la crosse à l'origine. */
export function musket(b, length = 1.5) {
  b.box('planks', [length * 0.26, 0.13, 0.05], length * 0.1, -0.04, 0, 0, 0, 0.12);
  b.beam('planks', [length * 0.18, 0, 0], [length * 0.82, 0.01, 0], 0.05, 0.06);
  b.beam('iron', [length * 0.22, 0.045, 0], [length, 0.045, 0], 0.036);
  b.box('gold', [0.12, 0.06, 0.07], length * 0.26, 0.02, 0);
}

/** Porche en saillie : grande porte en arc, fronton, écu et mousquets croisés. */
function portal(b, style, front) {
  const [w, height, depth] = [1.25, 2.55, 0.42];
  b.at(-0.35, 0, front, 0, () => {
    b.box(style.wall, [w, height, depth], 0, height / 2, depth / 2 - 0.05);
    b.box('stone', [w + 0.12, 0.3, depth + 0.1], 0, 0.12, depth / 2 - 0.05);
    for (const y of [1.42, height]) b.box('pale', [w + 0.16, 0.1, depth + 0.14], 0, y, depth / 2 - 0.05);
    b.at(0, 0, depth - 0.04, 0, () => {
      doorAt(b, style, 0, { w: 0.78, h: 0.98, isArched: true, hasLantern: false });
      for (const side of [-1, 1]) {
        b.box('pale', [0.15, height, 0.08], side * (w / 2 - 0.08), height / 2, 0.02);
        lantern(b, side * (w / 2 + 0.02), 1.2, 0.12);
        b.tilted([side * 0.46, 1.62, 0.07], [0, 0, Math.PI / 2 + side * 0.72], () => musket(b, 1.12));
      }
      shield(b, 0, 2.02, 0.07, 0.95);
      b.add(style.wall, gable(w + 0.16, 0.5, 0.18), 0, height + 0.05, -0.02);
      for (const side of [-1, 1]) b.beam('pale', [side * (w / 2 + 0.12), height + 0.06, 0.06], [0, height + 0.6, 0.06], 0.09, 0.16);
      b.add('gold', new THREE.SphereGeometry(0.1, 8, 6), 0, height + 0.24, 0.1);
      b.add('gold', new THREE.SphereGeometry(0.11, 8, 6), 0, height + 0.7, 0);
      for (let i = 0; i < 2; i++) b.box('paleStone', [1.1 + i * 0.22, 0.08, 0.26], 0, 0.1 - i * 0.07, 0.2 + i * 0.22);
    });
  });
}

/** Longue bannière bleue à croix blanche, pendue au premier étage. */
function crossBanner(b, x, y, z, long = 1.35) {
  b.cylinder('gold', [0.028, 0.028, 0.72, 5], x, y, z + 0.1, 0, 0, Math.PI / 2);
  b.hang(y, () => {
    b.box('blueCloth', [0.56, long, 0.025], x, y - long / 2, z + 0.09);
    b.box('pale', [0.1, long * 0.78, 0.03], x, y - long * 0.48, z + 0.095);
    b.box('pale', [0.42, 0.1, 0.03], x, y - long * 0.36, z + 0.095);
    for (const side of [-1, 1]) b.box('gold', [0.03, long, 0.03], x + side * 0.27, y - long / 2, z + 0.095);
    for (const side of [-1, 1]) b.add('blueCloth', gable(0.27, 0.22, 0.025), x + side * 0.14, y - long, z + 0.09, 0, 0, Math.PI);
  });
}

/** Guérite rayée de bleu et de blanc, sa porte vers +X. */
function sentryBox(b, x, z, turn = 0) {
  b.at(x, Y, z, turn, () => {
    const [w, h] = [0.6, 1.36];
    for (const [i, k, wide, deep] of [[-w / 2, 0, 0.05, w], [0, -w / 2, w, 0.05], [0, w / 2, w, 0.05]]) {
      for (let row = 0; row < 6; row++) b.box(row % 2 ? 'pale' : 'blueShutter', [wide, h / 6, deep], i, (row + 0.5) * (h / 6), k);
    }
    b.box('darkPlanks', [w + 0.06, 0.06, w + 0.06], 0, 0.03, 0);
    b.box('shadow', [0.02, h - 0.1, w - 0.08], -w / 2 + 0.05, h / 2, 0);
    b.add('blueRoof', new THREE.ConeGeometry(0.56, 0.5, 4), 0, h + 0.25, 0, 0, Math.PI / 4);
    b.add('gold', new THREE.SphereGeometry(0.06, 7, 5), 0, h + 0.53, 0);
  });
}

/** Trois mousquets en faisceau. */
export function stackedArms(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    for (let i = 0; i < 3; i++) {
      b.at(0, 0, 0, (i / 3) * Math.PI * 2, () => b.tilted([0.42, 0.06, 0], [0, 0, Math.PI - 1.27], () => musket(b, 1.55)));
    }
    b.cylinder('rope', [0.07, 0.07, 0.06, 7], 0, 1.24, 0);
  });
}

function drum(b, x, z) {
  b.cylinder('blueShutter', [0.24, 0.24, 0.36, 12], x, Y + 0.2, z);
  for (const y of [0.03, 0.38]) b.cylinder('gold', [0.26, 0.26, 0.05, 12], x, Y + y, z);
  b.cylinder('pale', [0.22, 0.22, 0.03, 12], x, Y + 0.41, z);
  for (const side of [-1, 1]) b.beam('planks', [x - 0.16, Y + 0.45, z + side * 0.05], [x + 0.18, Y + 0.45, z - side * 0.1], 0.025);
}

/** Muret de la cour et ses piliers à boule, ouvert au milieu. */
function forecourt(b, style, x) {
  for (const side of [-1, 1]) {
    b.box(style.wall, [0.2, 0.42, 1.12], x, Y + 0.2, side * 1.5);
    b.box('pale', [0.28, 0.07, 1.16], x, Y + 0.44, side * 1.5);
    for (const z of [0.86, 2.06]) {
      b.box('paleStone', [0.3, 0.78, 0.3], x, Y + 0.38, side * z);
      b.box('pale', [0.38, 0.08, 0.38], x, Y + 0.8, side * z);
      b.add('paleStone', new THREE.SphereGeometry(0.15, 9, 7), x, Y + 0.95, side * z);
    }
    for (let i = 0; i < 5; i++) b.cylinder('iron', [0.022, 0.022, 0.4, 5], x, Y + 0.65, side * (1.12 + i * 0.18));
    b.box('gold', [0.03, 0.03, 0.96], x, Y + 0.84, side * 1.46);
  }
}

/** Ce qui monte avec les murs. */
export function musketeersShell(b, style, { x, z, plan: { d } }) {
  b.at(x, GROUND, z, TOWARDS_SEA, () => {
    turret(b, style);
    portal(b, style, d / 2);
  });
}

export function musketeersHall(b, style, hall) {
  musketeersShell(b, style, hall);
  const { x, z, plan: { w, d } } = hall;
  b.at(x, GROUND, z, TOWARDS_SEA, () => {
    for (const side of [-1.42, 0.72]) crossBanner(b, side, 2.22, d / 2 + 0.02);
    flagpole(b, style.faction, TURRET.x, TURRET.height + 1.9, TURRET.z, 1.9);
    b.at(-w / 2 - 0.02, 0, 0, -TOWARDS_SEA, () => arcade(b, style, d - 0.2, 1.1, 2));
  });
  forecourt(b, style, 2.62);
  sentryBox(b, 2.05, -0.98, 0);
  sentryBox(b, 2.05, 0.98, 0);
  stackedArms(b, 0.72, Y, 1.35, 0.4);
  stackedArms(b, 1.42, Y, 1.62, 1.1);
  drum(b, 0.62, -0.52);
  drum(b, 0.98, -0.78);
  cannonballs(b, 1.15, Y, -1.72);
  barrel(b, 0.55, Y, -1.78);
  shrub(b, 2.2, Y, 1.75, 0.42, 4);
  shrub(b, 2.2, Y, -1.75, 0.42, 6, true);
  pot(b, -0.35, Y, 1.02, 3);
  b.mark('stand_guard', 2.29, Y, -0.98, 0);
  b.mark('stand_guard', 2.29, Y, 0.98, 0);
  b.route('guard', [[1.52, Y, -1.65], [1.52, Y, -0.65]]);
  for (const z of [-0.28, 0.2, 0.68]) b.mark('stand_musketeer', 0.95, Y, z, 0);
}

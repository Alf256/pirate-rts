import * as THREE from 'three';
import { pile, sawhorse } from './benches.js';
import { Builder } from './builder.js';
import { GROUND } from './courts.js';
import { crane } from './ports.js';
import { crate } from './props.js';
import { random } from './shared.js';

/** Scierie : la grande scie sous sa halle, la roue qui la mène, les grumes et les planches. */

const Y = GROUND + 0.02;
const LOG = 0.2;

/** Grume couchée selon X, son bois clair au bout. */
function log(b, x, y, z, length, radius, turn = 0) {
  b.at(x, y, z, turn, () => {
    b.cylinder('darkPlanks', [radius * 0.92, radius, length, 9], 0, 0, 0, 0, 0, Math.PI / 2);
    for (const side of [-1, 1]) {
      b.cylinder('straw', [radius * 0.86, radius * 0.86, 0.02, 9], side * (length / 2 + 0.008), 0, 0, 0, 0, Math.PI / 2);
      b.cylinder('tan', [radius * 0.34, radius * 0.34, 0.03, 7], side * (length / 2 + 0.01), 0, 0, 0, 0, Math.PI / 2);
    }
  });
}

/** Pyramide de grumes, calée par quatre pieux. */
export function logPile(b, x, z, { rows = 4, length = 2.3, turn = 0 } = {}) {
  const { range } = random(61);
  b.at(x, GROUND, z, turn, () => {
    for (let row = 0; row < rows; row++) {
      for (let i = 0; i < rows + 1 - row; i++) {
        const radius = LOG * range(0.88, 1.04);
        log(b, range(-0.1, 0.1), LOG + row * LOG * 1.74, (i - (rows - row) / 2) * LOG * 2.04, length * range(0.9, 1.06), radius);
      }
    }
    for (const side of [-1, 1]) {
      for (const end of [-0.7, 0.7]) b.box('planks', [0.08, 0.62, 0.08], end, 0.3, side * (rows / 2 + 0.62) * LOG * 2.04, side * 0.12);
    }
  });
}

/** Planches qui sèchent, séparées par des tasseaux. */
function dryingBoards(b, x, z, turn) {
  const { range } = random(17);
  b.at(x, GROUND, z, turn, () => {
    for (let row = 0; row < 7; row++) {
      for (const end of [-0.75, 0, 0.75]) b.box('darkPlanks', [0.07, 0.06, 0.86], end, 0.05 + row * 0.13, 0);
      for (let i = 0; i < 4; i++) b.box('planks', [range(1.85, 2.05), 0.06, 0.19], range(-0.04, 0.04), 0.11 + row * 0.13, (i - 1.5) * 0.215);
    }
  });
}

const [WHEEL, AXLE] = [1.25, 1.42];

/** Grande roue à marches, son essieu à l'origine : `town_life.gd` la fait tourner. */
function treadwheel(b) {
  for (const side of [-1, 1]) {
    b.add('darkPlanks', new THREE.TorusGeometry(WHEEL, 0.075, 5, 22), 0, 0, side * 0.26);
    b.add('planks', new THREE.TorusGeometry(WHEEL * 0.55, 0.045, 5, 16), 0, 0, side * 0.26);
    for (let i = 0; i < 4; i++) {
      const turn = (i * Math.PI) / 4 + 0.2;
      const [x, y] = [Math.cos(turn) * WHEEL, Math.sin(turn) * WHEEL];
      b.beam('planks', [-x, -y, side * 0.26], [x, y, side * 0.26], 0.075);
    }
  }
  for (let i = 0; i < 20; i++) {
    const turn = (i / 20) * Math.PI * 2;
    b.tilted([Math.cos(turn) * WHEEL * 0.96, Math.sin(turn) * WHEEL * 0.96, 0], [0, 0, turn], () => {
      b.box('planks', [0.05, 0.3, 0.5], 0, 0, 0);
    });
  }
  b.cylinder('darkPlanks', [0.1, 0.1, 1.3, 8], 0, 0, -0.15, Math.PI / 2);
  b.cylinder('iron', [0.13, 0.13, 0.08, 8], 0, 0, 0.44, Math.PI / 2);
}

/** Cadre et lames de la scie, qui montent et descendent. */
function blades(b) {
  for (const side of [-1, 1]) b.box('planks', [0.07, 1.05, 0.07], 0, 0, side * 0.34);
  for (const y of [-0.48, 0.48]) b.box('planks', [0.08, 0.09, 0.76], 0, y, 0);
  for (const z of [-0.14, 0, 0.14]) b.box('steel', [0.11, 0.92, 0.012], 0, 0, z);
}

/** Les chevalets de la roue. */
function trestles(b, x, z) {
  b.at(x, GROUND, z, 0, () => {
    for (const side of [-1, 1]) {
      for (const lean of [-1, 1]) b.beam('darkPlanks', [lean * 0.75, 0, side * 0.45], [0, AXLE + 0.08, side * 0.42], 0.13);
    }
    // Pas « wheel » : Godot en ferait une roue de véhicule.
    b.mark('turn_mill', 0, AXLE, 0);
  });
}

/** Bâti de la scie et sa grume sur le chariot, dans l'axe de la halle. */
function frameSaw(b, length) {
  for (const side of [-1, 1]) {
    b.box('darkPlanks', [length, 0.1, 0.1], 0, 0.34, side * 0.28);
    for (let i = 0; i < 4; i++) b.box('darkPlanks', [0.1, 0.32, 0.1], (i / 3 - 0.5) * (length - 0.3), 0.16, side * 0.28);
    b.box('darkPlanks', [0.13, 1.7, 0.13], -0.1, 0.85, side * 0.52);
  }
  b.box('darkPlanks', [0.15, 0.13, 1.2], -0.1, 1.68, 0);
  b.mark('saw_blades', 0, 0.98, 0);
  log(b, -0.45, 0.62, 0, length * 0.72, 0.235);
  // Ce qui est passé dans la scie est déjà en planches.
  for (const z of [-0.18, -0.06, 0.06, 0.18]) b.box('planks', [length * 0.3, 0.42 - Math.abs(z) * 0.9, 0.07], length * 0.17, 0.62, z);
}

/** `inHall` dessine dans le repère du corps de logis, sa porte vers +Z. */
export function sawmillYard(b, style, inHall) {
  inHall((plan) => {
    b.at(0, 0, 0.1, 0, () => frameSaw(b, plan.w * 0.95));
    b.add('straw', new THREE.ConeGeometry(0.55, 0.32, 11).scale(1, 1, 0.7), 0.35, 0.14, plan.d / 2 + 0.1);
  });
  trestles(b, -1.15, -2.55);
  logPile(b, 1.75, 1.6, { turn: 0.05 });
  dryingBoards(b, 1.6, -1.6, -0.12);
  b.at(0.35, GROUND, 2.25, 0.9, () => crane(b, 0, 0, 0));
  sawhorse(b, 0.45, 0.1, 0);
  pile(b, 2.65, -0.45, Math.PI);
  crate(b, 0.35, Y, -1.55, 0.4, 0.4);
  // La hache plantée dans son billot.
  b.cylinder('darkPlanks', [0.2, 0.23, 0.36, 9], 2.75, GROUND + 0.18, 0.35);
  b.box('planks', [0.035, 0.5, 0.035], 2.86, GROUND + 0.56, 0.35, 0, 0, -0.55);
  b.box('steel', [0.15, 0.1, 0.025], 2.74, GROUND + 0.39, 0.35, 0, 0, -0.55);
  b.route('docker', [[2.3, Y, 0.3], [1.7, Y, 0.1], [1.55, Y, -0.6], [0.7, Y, -0.85]]);
}

/** Ce qui bouge dans une scierie, partagé par tous les camps. `scale` : celle des bâtiments. */
export const sawmillParts = (scale) => Object.fromEntries(
  Object.entries({ sawmill_wheel: treadwheel, sawmill_blades: blades }).map(([name, draw]) => [name, () => {
    const b = new Builder();
    draw(b);
    return b.build(scale);
  }]),
);

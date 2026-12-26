import * as THREE from 'three';
import { GROUND } from './courts.js';
import { crate } from './props.js';

/**
 * Postes de travail devant les bâtiments : l'ouvrage, et le figurant qui s'y tient. `x`, `z` :
 * ses pieds ; `turn` : son regard. `town_life.gd` l'anime ; ses outils sont dans `kits.js`.
 */
const Y = GROUND + 0.02;

function bench(b, role, x, z, turn, draw = () => {}) {
  b.mark(`stand_${role}`, x, Y, z, turn);
  b.at(x, Y, z, turn, draw);
}

/** Planche en travers de deux tréteaux, et sa sciure. */
export function sawhorse(b, x, z, turn) {
  bench(b, 'sawyer', x, z, turn, () => {
    b.box('planks', [0.2, 0.045, 0.86], 0.52, 0.42, 0.06, 0, 0, 0);
    for (const side of [-0.28, 0.38]) {
      for (const lean of [-1, 1]) b.beam('darkPlanks', [0.52 + lean * 0.17, 0, side], [0.52 - lean * 0.06, 0.43, side], 0.045);
      b.beam('darkPlanks', [0.4, 0.17, side], [0.64, 0.17, side], 0.035);
    }
    b.add('straw', new THREE.ConeGeometry(0.13, 0.05, 8), 0.5, 0.025, 0.1);
    b.box('planks', [0.2, 0.045, 0.24], 0.62, 0.03, -0.12, 0, 0.5);
  });
}

/** Mortier taillé dans un billot. */
export function mortar(b, x, z, turn) {
  bench(b, 'pounder', x, z, turn, () => {
    b.cylinder('planks', [0.17, 0.2, 0.3, 11], 0.37, 0.15, 0);
    b.cylinder('iron', [0.18, 0.185, 0.03, 11], 0.37, 0.25, 0);
    b.cylinder('coal', [0.135, 0.135, 0.012, 11], 0.37, 0.302, 0);
    b.add('coal', new THREE.IcosahedronGeometry(0.075, 0).scale(1.4, 0.6, 1), 0.32, 0.03, 0.3);
  });
}

/** Cuve de mélasse, qui fermente. */
export function vat(b, x, z, turn) {
  bench(b, 'stirrer', x, z, turn, () => {
    b.cylinder('planks', [0.25, 0.22, 0.42, 14], 0.44, 0.21, 0);
    for (const y of [0.1, 0.34]) b.cylinder('iron', [0.232 + y * 0.055, 0.23 + y * 0.055, 0.03, 14], 0.44, y, 0);
    b.cylinder('terracotta', [0.215, 0.215, 0.012, 14], 0.44, 0.424, 0);
  });
}

/** Métier à tisser debout : la toile descend, les fils attendent dessous. */
export function loom(b, x, z, turn, tile) {
  bench(b, 'weaver', x, z, turn, () => {
    for (const side of [-0.36, 0.36]) {
      b.box('darkPlanks', [0.06, 1.16, 0.06], 0.48, 0.58, side);
      b.box('darkPlanks', [0.34, 0.05, 0.07], 0.48, 0.025, side);
    }
    b.cylinder('planks', [0.045, 0.045, 0.8, 8], 0.48, 1.1, 0, Math.PI / 2);
    b.cylinder('planks', [0.04, 0.04, 0.76, 8], 0.48, 0.22, 0, Math.PI / 2);
    b.box(tile, [0.014, 0.42, 0.6], 0.475, 0.87, 0);
    b.box('pale', [0.018, 0.05, 0.6], 0.475, 0.75, 0);
    for (let i = 0; i < 10; i++) b.line([0.475, 0.66, -0.27 + i * 0.06], [0.475, 0.22, -0.27 + i * 0.06], 0.007);
    b.beam('planks', [0.45, 0.6, -0.4], [0.45, 0.6, 0.4], 0.026);
  });
}

/** Pile où l'on range une caisse, prise à droite puis levée. */
export function pile(b, x, z, turn) {
  bench(b, 'stacker', x, z, turn, () => {
    crate(b, 0.4, 0, 0, 0.34, 0.06);
    crate(b, 0.41, 0.34, 0.01, 0.32, -0.1);
  });
}

/** Enclume du monnayeur, et les écus déjà frappés. */
export function coinBench(b, x, z, turn) {
  bench(b, 'carpenter', x, z, turn, () => {
    b.cylinder('darkPlanks', [0.14, 0.16, 0.24, 9], 0.44, 0.12, 0);
    b.box('iron', [0.16, 0.12, 0.24], 0.44, 0.3, 0);
    b.cylinder('gold', [0.045, 0.045, 0.012, 10], 0.44, 0.366, 0.03);
    [[0.42, 0.3, 0.06], [0.5, 0.36, 0.035], [0.36, 0.37, 0.05]].forEach(([i, k, tall]) => b.cylinder('gold', [0.045, 0.045, tall, 10], i, tall / 2, k));
  });
}

/** Un figurant qui travaille à ce qui est déjà là. */
export const worker = (b, role, x, z, turn = 0) => bench(b, role, x, z, turn);

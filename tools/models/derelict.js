import * as THREE from 'three';
import { Builder, grid } from './builder.js';
import { barrel, crate } from './props.js';
import { mast, spar } from './rigs.js';
import { lump, random } from './shared.js';

/**
 * Épave à explorer : un vieux navire échoué sur un récif, la proue levée, un flanc ouvert sur
 * ses membrures, ses mâts brisés et une voile en lambeaux. En unités de carte, +X vers l'avant,
 * 0 à la ligne d'eau.
 */

const HALF = 5;
const BEAM = 1.45;

/** Le flanc à la part `u` de la longueur (-1 à 1) et `t` de la hauteur, de la quille à la lisse. */
function flank(u, t, side, out = 0) {
  const width = BEAM * Math.max(0, 1 - Math.abs(u > 0 ? u : u * 0.82) ** 2.6) ** 0.7 + 0.05;
  const keel = -1.2 + 1.1 * Math.max(0, u) ** 3;
  const rail = 1.35 + 0.9 * Math.abs(u) ** 2.4 + (u < -0.45 ? 0.75 : 0);
  return [u * HALF * (0.88 + 0.12 * t), keel + (rail - keel) * t, side * (width * t ** 0.42 + out)];
}

function hull(b) {
  const { next } = random(19);
  const rows = 9;
  const columns = 12;
  for (const side of [-1, 1]) {
    for (let row = 0; row < rows; row++) {
      for (let column = 0; column < columns; column++) {
        const middle = ((column + 0.5) / columns) * 2 - 1;
        // Le flanc droit est crevé au milieu ; ailleurs, il manque une planche ici et là.
        const isHole = side > 0 && Math.abs(middle - 0.12) < 0.42 - 0.05 * Math.abs(row - 5) && row > 1;
        if (isHole ? next() < 0.88 : row > 4 && next() < 0.13) continue;
        const [low, high] = [row / rows, (row + 1.06) / rows];
        const [start, end] = [(column / columns) * 2 - 1, ((column + 1.02) / columns) * 2 - 1];
        const tile = row < 3 ? 'olive' : row === 6 ? 'terracotta' : next() < 0.3 ? 'greyPlanks' : 'darkPlanks';
        for (const [face, out] of [[side, 0.05], [-side, -0.03]]) {
          b.add(tile, grid(2, 1, (s, t) => {
            const at = face > 0 ? s : 1 - s;
            return [flank(start + (end - start) * at, low + (high - low) * t, side, out), [s, 1 - t]];
          }));
        }
      }
    }
    for (let u = -0.86; u < 0.9; u += 0.145) {
      for (let i = 0; i < 6; i++) b.beam('planks', flank(u, i / 6, side, -0.08), flank(u, (i + 1) / 6, side, -0.08), 0.15);
    }
    for (let i = 0; i < 14; i++) {
      if (side > 0 && i > 5 && i < 10) continue;
      b.beam('darkPlanks', flank(i / 7 - 1, 1, side), flank((i + 1) / 7 - 1, 1, side), 0.2, 0.15);
    }
  }
  // Étrave, étambot et beaupré cassé.
  for (const [from, to] of [[[4.4, -0.1, 0], [5, 1.2, 0]], [[5, 1.2, 0], [5.1, 2.5, 0]], [[-4.4, -1, 0], [-5, 2.9, 0]]]) spar(b, from, to, 0.24, 0.2);
  spar(b, [4.5, 2.1, 0], [6.5, 3.05, 0.15], 0.2, 0.13);
  // Le tableau arrière et ses fenêtres vides.
  b.box('darkPlanks', [0.16, 2.1, 2], -4.72, 1.65, 0);
  for (const z of [-0.62, 0, 0.62]) {
    b.box('gold', [0.08, 0.62, 0.46], -4.83, 2, z);
    b.box('shadow', [0.1, 0.48, 0.32], -4.85, 2, z);
  }
}

/** Le pont, troué, avec ce qu'il reste à prendre. */
function deck(b) {
  const { next } = random(7);
  for (let i = 0; i < 22; i++) {
    const u = -0.86 + i * 0.08;
    const isGap = Math.abs(u - 0.1) < 0.24;
    if (isGap && next() < 0.75) continue;
    const width = Math.abs(flank(u, 0.78, 1)[2]) * 2 - 0.12;
    const y = u < -0.45 ? 1.5 : 0.78;
    b.box(next() < 0.3 ? 'greyPlanks' : 'planks', [0.38, 0.07, width], u * HALF, y, 0, 0, 0, (next() - 0.5) * 0.08);
  }
  b.box('darkPlanks', [0.1, 0.8, 2.3], -2.2, 1.15, 0);
  b.at(-0.7, 0.8, -0.5, 0.4, () => {
    b.box('darkPlanks', [0.75, 0.42, 0.5], 0, 0.21, 0);
    for (const x of [-0.28, 0.28]) b.box('iron', [0.07, 0.44, 0.52], x, 0.22, 0);
    b.add('gold', lump(5, 1, 0.15).scale(0.34, 0.16, 0.22), 0, 0.44, 0);
    b.box('darkPlanks', [0.77, 0.09, 0.5], 0, 0.62, -0.3, -1.1);
  });
  crate(b, 1.7, 0.8, -0.45, 0.6, 0.3);
  crate(b, 0.4, -0.35, 0.3, 0.66, 0.7);
  barrel(b, 2.4, 0.85, 0.2, 1.2);
  barrel(b, -1.4, 0.8, 0.55, 1.2);
}

/** Un mât debout et sa voile en lambeaux, l'autre tombé en travers. */
function rigging(b) {
  mast(b, [-1.3, -0.4, 0], [-1.7, 6.6, 0.2], 0.26);
  spar(b, [-1.7, 5.1, -2.1], [-1.45, 4.5, 2.1], 0.15, 0.1);
  const { range } = random(29);
  for (let i = 0; i < 6; i++) {
    const [z, next] = [-1.85 + i * 0.6, -1.85 + (i + 0.92) * 0.6];
    const [top, bottom] = [5.02 - i * 0.085, range(2.2, 4)];
    const corners = [[-1.42, bottom, z + 0.12], [-1.3, bottom + range(-0.4, 0.4), next - 0.1], [-1.55, top - 0.08, next], [-1.57, top, z]];
    b.sheet('sack', corners);
    b.sheet('sack', [...corners].reverse());
  }
  mast(b, [1.7, -0.4, 0], [1.6, 2.7, 0.1], 0.25);
  spar(b, [1.55, 2.5, 0.2], [2.5, 0.15, 4.6], 0.22, 0.12);
  spar(b, [1.3, 0.75, 3.2], [3.3, 0.5, 2.9], 0.11, 0.08);
  for (const [x, z] of [[-3.2, 1.3], [0.2, -1.4]]) b.line([-1.62, 5.6, 0.15], [x, 1.5, z], 0.025);
  b.line([-1.65, 6.3, 0.2], [4.9, 2.4, 0], 0.025);
}

/** Le récif qui l'a arrêté, et ce qui flotte autour. */
function reef(b) {
  const { range } = random(37);
  const places = [
    [3.4, -0.35, 1.9, 1.3], [4.6, -0.3, 0.9, 1.1], [2.4, -0.45, -2, 1.2], [4.2, -0.4, -1.6, 1.4], [5.9, -0.5, -0.4, 1],
    [1, -0.5, 2.5, 0.8], [-3.2, -0.55, -2.3, 0.9], [-4.6, -0.6, 2.1, 0.8], [6.3, -0.55, 1.9, 0.7],
  ];
  places.forEach(([x, y, z, size], i) => {
    b.add('stone', lump(i + 11, 1, 0.3).scale(size, size * range(0.6, 0.95), size), x, y, z, 0, range(0, 6), 0);
    b.add('olive', lump(i + 31, 1, 0.3).scale(size * 0.9, 0.16, size * 0.9), x, 0.02, z);
  });
  for (const [x, z, turn] of [[-1.6, 3.6, 0.5], [0.4, 5.2, 1.9], [-3.4, -3.8, 2.6]]) {
    b.box('planks', [1.7, 0.09, 0.26], x, 0.05, z, 0, turn, 0);
  }
  for (const [x, z, turn] of [[-0.2, 3.9, 0.4], [-5.8, -1.7, 1.2]]) {
    b.at(x, 0.02, z, turn, () => b.cylinder('planks', [0.3, 0.3, 0.85, 10], 0, 0.05, 0, Math.PI / 2));
  }
}

export const derelicts = {
  derelict: () => {
    const b = new Builder();
    b.at(0, 0.1, 0, 0, () => {
      // Couché sur un bord, la proue sur les rochers.
      b.matrix.multiply(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(0.3, 0, 0.11)));
      hull(b);
      deck(b);
      rigging(b);
    });
    reef(b);
    return b.build(1);
  },
};

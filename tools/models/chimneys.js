import * as THREE from 'three';
import { random } from './shared.js';

/**
 * Cheminées des trois camps. Chacune part du bas du comble, à cheval sur le faîte ou contre un
 * pignon, et le dépasse franchement. La fumée part du haut d'un conduit : `test/game/chimney_test.gd`
 * le vérifie sur chaque bâtiment.
 */

/** Ce dont une souche dépasse le faîte. */
export const RISE = 0.5;
/** Hauteur d'une assise, et ce qu'on en montre sous le sommet : plus bas, le toit la cache. */
const COURSE = 0.15;
const SHOWN = 1.5;

/** Souche d'assises de pierre aux joints creux. `tiles` : les pierres qui alternent. */
function courses(b, tiles, x, z, foot, top, [w, d], taper = 0) {
  const { range } = random(Math.round((x + top) * 97) + 11);
  b.box(tiles[0], [w - 0.03, top - foot, d - 0.03], x, (top + foot) / 2, z);
  const count = Math.max(2, Math.round((Math.min(top - foot, SHOWN)) / COURSE));
  for (let i = 0; i < count; i++) {
    const wide = 1 + taper * ((i + 0.5) / count);
    const y = top - (i + 0.5) * COURSE;
    // Une assise sur deux porte deux pierres, l'autre une seule.
    const split = i % 2 ? [[0, 1]] : [[-0.27, 0.46], [0.23, 0.54]];
    split.forEach(([at, share], k) => {
      b.box(tiles[(i + k) % tiles.length], [w * share * wide - 0.012, COURSE - 0.016, d * wide + range(0, 0.02)], x + at * w * wide, y, z);
    });
  }
}

/** Mitron de terre cuite, ouvert sur son conduit noir. Renvoie la hauteur de sa bouche. */
function pot(b, x, y, z, height, radius = 0.06) {
  b.cylinder('terracotta', [radius * 0.8, radius * 1.1, height, 9], x, y + height / 2, z);
  b.cylinder('terracotta', [radius, radius, 0.04, 9], x, y + height - 0.02, z);
  b.cylinder('coal', [radius * 0.72, radius * 0.72, 0.012, 9], x, y + height + 0.002, z);
  return y + height;
}

/** Souche de pierre à couronnement mouluré, coiffée de mitrons. `y` : son pied. */
export function chimney(b, tile, x, y, z, top, width = 0.4, { pots = [-1, 1], tiles = [tile] } = {}) {
  const depth = width * 0.86;
  courses(b, tiles, x, z, y, top - 0.12, [width, depth]);
  for (const [reach, up, high] of [[0.04, -0.15, 0.05], [0.09, -0.09, 0.07], [0.05, -0.025, 0.05]]) {
    b.box(tile === 'stone' ? 'paleStone' : tile, [width + reach * 2, high, depth + reach * 2], x, top + up, z);
  }
  const mouths = pots.map((side) => [x + side * width * 0.29, pot(b, x + side * width * 0.29, top, z, side ? 0.2 : 0.27, width * 0.13)]);
  // Le mitron le plus haut fume.
  const [at, mouth] = mouths.reduce((best, one) => (one[1] > best[1] ? one : best));
  b.mark('smoke', at, mouth + 0.02, z);
}

/** Souche de pierre de taille des Français, à trois mitrons. */
export function frenchChimney(b, x, y, z, top) {
  chimney(b, 'stone', x, y, z, top, 0.44, { pots: [-1, 0, 1], tiles: ['paleStone', 'plaster', 'stone'] });
}

/** Cheminée blanchie des Espagnols, sous son petit toit de tuiles percé de niches. */
export function spanishChimney(b, x, y, z, top, width = 0.4) {
  const post = 0.085;
  b.box('whitePlaster', [width, top - y, width], x, (top + y) / 2, z);
  b.box('ochrePlaster', [width + 0.05, 0.06, width + 0.05], x, top - 0.3, z);
  b.box('ochrePlaster', [width + 0.1, 0.06, width + 0.1], x, top - 0.02, z);
  b.box('coal', [width * 0.86, 0.17, width * 0.86], x, top + 0.09, z);
  for (const i of [-1, 1]) {
    for (const k of [-1, 1]) {
      b.box('whitePlaster', [post, 0.18, post], x + i * (width / 2 - post / 2), top + 0.1, z + k * (width / 2 - post / 2));
    }
  }
  const [half, low, rise] = [width / 2 + 0.1, top + 0.19, 0.17];
  b.box('ochrePlaster', [half * 2 - 0.04, 0.035, half * 2 - 0.04], x, low, z);
  // Quatre pans de tuiles, autour d'une bouche ouverte au sommet.
  const mouth = 0.075;
  const corners = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
  corners.forEach(([i, k], n) => {
    const [p, q] = corners[(n + 1) % 4];
    b.sheet('orangeRoof', [
      [x + i * half, low + 0.02, z + k * half], [x + p * half, low + 0.02, z + q * half],
      [x + p * mouth, low + rise, z + q * mouth], [x + i * mouth, low + rise, z + k * mouth],
    ]);
  });
  b.box('terracotta', [mouth * 2 + 0.04, 0.1, mouth * 2 + 0.04], x, low + rise + 0.02, z);
  b.box('coal', [mouth * 1.5, 0.012, mouth * 1.5], x, low + rise + 0.074, z);
  b.mark('smoke', x, low + rise + 0.1, z);
}

/** Cheminée de pierres sèches des Pirates, plus large en bas, coiffée d'un tonneau défoncé. */
export function shantyChimney(b, x, y, z, top) {
  const { range } = random(Math.round(top * 100));
  const count = Math.max(3, Math.round((top - y) / COURSE));
  const step = (top - y) / count;
  for (let i = 0; i < count; i++) {
    const wide = 0.5 - 0.1 * (i / count);
    b.box(['stone', 'paleStone', 'stone', 'paving'][i % 4],
      [wide + range(-0.03, 0.03), step + 0.01, wide * 0.92 + range(-0.03, 0.03)],
      x + range(-0.015, 0.015), y + (i + 0.5) * step, z, 0, range(-0.1, 0.1), 0);
  }
  b.cylinder('darkPlanks', [0.15, 0.14, 0.26, 10], x, top + 0.12, z);
  for (const up of [0.05, 0.19]) b.cylinder('iron', [0.158, 0.158, 0.028, 10], x, top + up, z);
  b.cylinder('coal', [0.12, 0.12, 0.012, 10], x, top + 0.256, z);
  b.mark('smoke', x, top + 0.28, z);
}

/** La cheminée du camp, de son pied `y` à son sommet. */
export function campChimney(b, { faction }, x, y, z, top) {
  if (faction === 'french') frenchChimney(b, x, y, z, top);
  else if (faction === 'spanish') spanishChimney(b, x, y, z, top);
  else if (faction === 'pirate') shantyChimney(b, x, y, z, top);
  else chimney(b, 'stone', x, y, z, top);
}

/**
 * Cheminée dehors, contre un pignon : un large foyer de pierre, ses épaules, puis la souche du
 * camp, qui traverse l'avant-toit. `gable` : le pignon ; `side` : 1 vers +X, -1 vers -X.
 */
export function gableChimney(b, style, gable, side, shoulder, ridge) {
  const [wide, deep] = [0.86, 0.46];
  const x = gable + side * (deep / 2 - 0.04);
  courses(b, ['stone', 'paleStone'], x, 0, -0.1, shoulder, [deep, wide]);
  // Épaules en pente, jusqu'à la souche.
  for (let i = 0; i < 3; i++) {
    b.box(i % 2 ? 'stone' : 'paleStone', [deep - 0.01 * i, 0.1, wide - 0.13 * (i + 1)], x, shoulder + 0.05 + i * 0.1, 0);
  }
  campChimney(b, style, x, shoulder, 0, ridge + RISE);
}

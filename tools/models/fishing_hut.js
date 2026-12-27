import * as THREE from 'three';
import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { anchor, awning, barrel, coil, crate, lampPost, lantern, pot, rowboat } from './props.js';
import { random } from './shared.js';
import { lashing, shakes } from './shanty.js';
import { pennant, shed, Y } from './upgrade_parts.js';
import { fishRack, netHeap } from './yards.js';

/** Cabane de pêcheur : le logis dos à la mer, son ponton, ses filets et ses claies. +X regarde la mer. */

/** Le ponton : où il commence, où il finit, et la hauteur de ses planches. */
const [ROOT, TIP, FLOOR] = [1.7, 7.3, 0.34];

/** Ponton sur pilotis, assez profonds pour la pente du rivage. `skew` : le désordre de ses planches. */
function jetty(b, z, from, to, { width = 1.05, skew = 0.03 } = {}) {
  const { range } = random(37);
  for (const side of [-1, 1]) {
    b.beam('darkPlanks', [from, FLOOR - 0.09, z + side * width * 0.36], [to, FLOOR - 0.09, z + side * width * 0.36], 0.1);
    for (let x = from + 0.25; x <= to; x += 1.05) {
      const rise = skew > 0.05 ? range(0, 0.45) : 0;
      b.cylinder('darkPlanks', [0.075, 0.09, 3 + rise, 7], x, FLOOR - 1.32 + rise / 2, z + side * width * 0.47);
      if (rise > 0.2) lashing(b, x, FLOOR + 0.12, z + side * width * 0.47, 0.095);
    }
  }
  for (let x = from; x < to; x += 0.21) {
    b.box(
      skew > 0.05 && range(0, 1) < 0.3 ? 'planks' : 'greyPlanks', [0.19, 0.05, width * range(0.94, 1.08 + skew)],
      x + 0.1, FLOOR + range(-0.012, 0.012), z, 0, range(-skew, skew), 0,
    );
  }
}

/** Filet étendu sur ses perches, flotteurs en haut. */
function hungNet(b, x, z, length, turn = 0) {
  b.at(x, GROUND, z, turn, () => {
    const top = (s) => 1.38 - 0.14 * Math.sin(s * Math.PI);
    for (const s of [0, 0.5, 1]) b.cylinder('darkPlanks', [0.04, 0.055, 1.62, 6], (s - 0.5) * length, 0.8, 0, 0.03, 0, (s - 0.5) * 0.08);
    const at = (i, k) => [(i / 14 - 0.5) * length, top(i / 14) * (1 - k / 6 * 0.86), 0.1 * Math.sin((k / 6) * Math.PI) + 0.02];
    for (let i = 0; i < 14; i++) {
      b.line(at(i, 0), at(i + 1, 0), 0.016);
      for (let k = 0; k < 6; k++) {
        b.line(at(i, k), at(i + 1, k + 1), 0.009);
        b.line(at(i + 1, k), at(i, k + 1), 0.009);
      }
      if (i % 2) b.add('terracotta', new THREE.SphereGeometry(0.05, 6, 5), ...at(i, 0));
    }
  });
}

/** Casier à homards : une cage d'osier et son entrée. */
function lobsterPot(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    b.box('darkPlanks', [0.52, 0.04, 0.34], 0, 0.03, 0);
    for (let i = 0; i < 5; i++) {
      b.add('straw', new THREE.TorusGeometry(0.16, 0.016, 4, 9, Math.PI), -0.24 + i * 0.12, 0.05, 0, 0, Math.PI / 2, 0);
    }
    for (const angle of [0.35, 0.95, 1.57, 2.2, 2.8]) {
      b.line([-0.25, 0.05 + 0.16 * Math.sin(angle), 0.16 * Math.cos(angle)], [0.25, 0.05 + 0.16 * Math.sin(angle), 0.16 * Math.cos(angle)], 0.012);
    }
  });
}

/** Français : l'étal du poissonnier sous sa toile rayée, des fleurs et des casiers bien rangés. */
function frenchCorner(b) {
  jetty(b, 0.55, ROOT, TIP);
  lampPost(b, TIP - 0.2, FLOOR, 0.98, Math.PI);
  for (const [x, y, turn] of [[4.6, 0, 0.1], [4.62, 0.24, -0.1], [5.25, 0, 0.2]]) lobsterPot(b, x, FLOOR + 0.02 + y, 0.88, turn);
  hungNet(b, 0.75, 1.95, 2.3, -0.06);
  b.at(-1.85, GROUND, 1.85, 0, () => {
    for (const side of [-1, 1]) {
      b.cylinder('pale', [0.035, 0.04, 1.6, 6], side * 0.8, 0.8, -0.4);
      b.cylinder('pale', [0.035, 0.04, 1.25, 6], side * 0.8, 0.62, 0.55);
    }
    awning(b, 'french', 0, 1.6, -0.46, 1.8, 1.1, 0.34);
    b.box('paleStone', [1.45, 0.5, 0.5], 0, 0.25, 0.12);
    b.box('planks', [1.6, 0.06, 0.62], 0, 0.53, 0.12);
    for (let i = 0; i < 7; i++) {
      b.add('steel', new THREE.OctahedronGeometry(0.1, 1).scale(0.36, 0.3, 1.3), -0.6 + i * 0.2, 0.59, 0.12, 0, 0.25, 0);
    }
  });
  for (const z of [-0.95, 0.95]) pot(b, -2.15, Y, z, 4);
  barrel(b, -2.35, Y, -1.45);
}

/** Espagnols : une voile ocre qui sèche à son mât, de grandes jarres et un ponton en T. */
function spanishCorner(b) {
  jetty(b, 0.55, ROOT, TIP);
  b.box('greyPlanks', [1.1, 0.06, 2.5], TIP - 0.45, FLOOR + 0.03, 0.55);
  for (const x of [-0.95, 0.05]) {
    for (const z of [-0.62, 1.72]) b.cylinder('darkPlanks', [0.08, 0.09, 3.2, 7], TIP + x, FLOOR - 1.25, z);
  }
  crate(b, TIP - 0.75, FLOOR + 0.06, 1.45, 0.3, 0.2);
  const [x, z] = [0.95, 2];
  b.cylinder('darkPlanks', [0.045, 0.07, 3.1, 7], x, GROUND + 1.55, z);
  const [low, high, corner] = [[x - 1.15, 1.15, z + 0.06], [x + 0.85, 3.35, z + 0.06], [x + 0.95, 0.75, z + 0.2]];
  b.beam('planks', low, high, 0.06);
  // Trois lés de toile, celui du milieu plus clair.
  const along = (from, to, s) => from.map((v, i) => v + (to[i] - v) * s);
  for (const [i, tile] of ['ochrePlaster', 'linen', 'ochrePlaster'].entries()) {
    const [a, c] = [along(low, high, i / 3), along(low, high, (i + 1) / 3)];
    const [d, e] = [along(low, corner, i / 3), along(low, corner, (i + 1) / 3)];
    b.sheet(tile, [d, e, c, a]);
    b.sheet(tile, [a, c, e, d]);
  }
  b.line(corner, [x + 1.15, GROUND, z + 0.1], 0.014);
  for (const [jx, jz, size] of [[-2.3, 1.25, 1.15], [-2.35, 1.75, 0.9], [-1.95, 1.6, 1]]) {
    b.add('terracotta', new THREE.SphereGeometry(0.24 * size, 10, 8).scale(1, 1.25, 1), jx, Y + 0.29 * size, jz);
    b.cylinder('terracotta', [0.12 * size, 0.09 * size, 0.16 * size, 10], jx, Y + 0.62 * size, jz);
  }
  fishRack(b, -0.9, GROUND, 1.95, 0.04);
  pot(b, -2.2, Y, -0.95, 6);
  barrel(b, -2.35, Y, -1.45);
}

/** Pirates : un requin pendu à sa potence, une ancre rouillée, et un ponton de planches de naufrage. */
function pirateCorner(b) {
  jetty(b, 0.55, ROOT, TIP, { width: 1.1, skew: 0.11 });
  b.cylinder('darkPlanks', [0.06, 0.09, 1.9, 6], TIP - 0.15, FLOOR + 0.9, 1.05, 0, 0, 0.06);
  pennant(b, TIP - 0.2, FLOOR + 1.75, 1.05, 'shadow', 0.8);
  hungNet(b, 0.75, 1.95, 2.3, -0.12);
  b.at(-1.75, GROUND, 1.9, 0.12, () => {
    for (const side of [-1, 1]) {
      for (const lean of [-1, 1]) b.beam('darkPlanks', [side * 0.75, 0, lean * 0.4], [side * 0.62, 2.05, lean * 0.03], 0.075);
      lashing(b, side * 0.62, 1.98, 0, 0.09);
    }
    b.beam('greyPlanks', [-0.95, 2.05, 0], [0.95, 2.05, 0], 0.09);
    b.line([0, 2.05, 0], [0, 1.72, 0], 0.02);
    // Le requin, la queue en haut.
    b.add('steel', new THREE.SphereGeometry(0.2, 10, 10).scale(0.95, 3.1, 1.05), 0, 0.98, 0);
    b.add('pale', new THREE.SphereGeometry(0.19, 10, 10).scale(0.85, 2.8, 0.9), 0, 0.96, 0.035);
    b.add('steel', new THREE.ConeGeometry(0.13, 0.34, 4).scale(0.3, 1, 1), 0, 1.05, -0.28, -1.9);
    for (const side of [-1, 1]) {
      b.add('steel', new THREE.ConeGeometry(0.1, 0.4, 4).scale(1, 1, 0.3), side * 0.28, 0.82, 0.03, 0, 0, side * -1.9);
      b.add('steel', new THREE.ConeGeometry(0.08, 0.36, 4).scale(1, 1, 0.3), side * 0.13, 1.72, 0, 0, 0, side * -0.95);
    }
  });
  anchor(b, 2.35, GROUND, 1.5, 0.7, 0.6);
  barrel(b, -2.35, Y, -1.45);
  barrel(b, -2.05, Y, -1.8, 0.9);
}

/** Anglais : casiers, claies et filets. */
function englishCorner(b) {
  jetty(b, 0.55, ROOT, TIP);
  for (const [x, turn] of [[4.6, 0.1], [5.25, 0.2]]) lobsterPot(b, x, FLOOR + 0.02, 0.88, turn);
  hungNet(b, 0.75, 1.95, 2.3, -0.06);
  fishRack(b, -1.9, GROUND, 1.85, 0.04);
  barrel(b, -2.35, Y, -1.45);
}

const CORNERS = { english: englishCorner, french: frenchCorner, spanish: spanishCorner, pirate: pirateCorner };

/** Ce qui entoure le logis au niveau 1 : ce que tous ont, puis le coin de chaque camp. */
export function fishingYard(b, style) {
  // L'avant de la cour surplombe l'eau, sur ses pieux.
  for (const z of [-2.1, -1.05, 0, 1.05, 2.1]) b.cylinder('darkPlanks', [0.1, 0.11, 1.7, 7], 2.5, GROUND - 0.86, z);
  b.box('darkPlanks', [0.14, 0.16, 4.5], 2.5, GROUND - 0.1, 0);
  CORNERS[style.faction](b);
  b.mark('stand_fisher', TIP - 0.3, FLOOR + 0.07, 0.45, 0);
  coil(b, ROOT + 0.6, FLOOR + 0.05, 0.25, 0.8);
  // La barque tirée au sec sur ses cales.
  for (const x of [1.05, 2.15]) b.box('darkPlanks', [0.14, 0.22, 0.8], x, GROUND + 0.11, -1.35);
  rowboat(b, 1.6, GROUND + 0.4, -1.35, 0.08);
  netHeap(b, 0.75, Y, 0.35, 0.7);
  if (style.faction !== 'pirate') lantern(b, 0.18, GROUND + 1.25, 0.55);
  b.route('docker', [[2.2, Y, -0.35], [1.2, Y, -0.45], [0.55, Y, -0.45]]);
}

/** Niveau 2 : des claies de séchage et des paniers, sur le côté. */
function dryingYard() {
  const b = new Builder();
  court(b, 'wood', -0.4, 3.15, 4.4, 1.7);
  for (const [x, z] of [[-1.6, 2.85], [-1.55, 3.5], [0.25, 3.15]]) fishRack(b, x, GROUND, z, 0.05);
  for (const [x, z] of [[1.35, 2.9], [1.6, 3.25], [1.25, 3.4]]) b.cylinder('straw', [0.2, 0.15, 0.24, 9], x, Y + 0.12, z);
  return b;
}

/** Niveau 3 : un abri à bateau et un second ponton. */
function boathouse() {
  const b = new Builder();
  court(b, 'wood', 0.2, -3.3, 4.4, 1.9);
  shed(b, 0.1, GROUND, -3.3, 2.9, 1.5, 1.5);
  for (const x of [-0.45, 0.65]) b.box('darkPlanks', [0.14, 0.26, 0.9], x, GROUND + 0.13, -3.3);
  rowboat(b, 0.1, GROUND + 0.44, -3.3, 0);
  jetty(b, -3.3, 1.9, 6.9, { width: 0.95 });
  for (const z of [-3.65, -2.95]) b.cylinder('darkPlanks', [0.09, 0.1, 0.55, 7], 6.7, FLOOR + 0.25, z);
  barrel(b, -1.75, Y, -3.6);
  return b;
}

/** Niveau 4 : le fumoir, une tour de planches qui fume. */
function smokehouse() {
  const b = new Builder();
  const [x, z] = [-3.3, 2.1];
  court(b, 'stone', x, z, 2, 2.2);
  b.at(x, GROUND, z, 0, () => {
    b.box('stone', [1.3, 0.7, 1.3], 0, 0.33, 0);
    b.box('darkPlanks', [1.14, 1.7, 1.14], 0, 1.5, 0);
    for (const side of [-1, 1]) {
      for (let i = 0; i < 5; i++) {
        b.box('planks', [0.2, 1.66, 0.04], (i - 2) * 0.235, 1.5, side * 0.59);
        b.box('planks', [0.04, 1.66, 0.2], side * 0.59, 1.5, (i - 2) * 0.235);
      }
    }
    b.box('shadow', [0.03, 0.62, 0.5], 0.66, 0.36, 0);
    b.box('glow', [0.04, 0.14, 0.34], 0.665, 0.14, 0);
    // Le toit et son lanterneau, d'où sort la fumée.
    for (const side of [-1, 1]) {
      const foot = [[-0.85 * side, 2.25, 0.85 * side], [0.85 * side, 2.25, 0.85 * side]];
      const head = [[-0.85 * side, 3.05, 0.14 * side], [0.85 * side, 3.05, 0.14 * side]];
      shakes(b, foot, head);
      b.sheet('darkPlanks', [foot[1], foot[0], head[0], head[1]]);
      b.box('planks', [0.05, 0.7, 0.9], side * 0.57, 2.55, 0);
    }
    b.box('darkPlanks', [1.1, 0.26, 0.34], 0, 3.12, 0);
    b.box('greyPlanks', [1.3, 0.06, 0.6], 0, 3.29, 0);
    b.mark('smoke', 0, 3.34, 0);
  });
  return b;
}

/** Niveau 5 : la vigie qui guette les bancs, et ses grands filets. */
function lookout() {
  const b = new Builder();
  const [x, z] = [-3.3, -2.3];
  court(b, 'stone', x, z, 2.2, 2.4);
  b.at(x, GROUND, z, 0, () => {
    for (const i of [-1, 1]) {
      for (const k of [-1, 1]) b.beam('darkPlanks', [i * 0.8, 0, k * 0.8], [i * 0.5, 3.7, k * 0.5], 0.13);
      b.beam('planks', [i * 0.76, 0.4, -0.76], [i * 0.62, 2.2, 0.62], 0.07);
      b.beam('planks', [-0.76, 0.4, i * 0.76], [0.62, 2.2, i * 0.62], 0.07);
    }
    b.box('planks', [1.5, 0.1, 1.5], 0, 3.72, 0);
    for (const side of [-1, 1]) {
      b.box('planks', [1.5, 0.07, 0.07], 0, 4.3, side * 0.7);
      b.box('planks', [0.07, 0.07, 1.5], side * 0.7, 4.3, 0);
      for (const end of [-1, 1]) b.cylinder('darkPlanks', [0.05, 0.05, 1.7, 6], side * 0.66, 4.55, end * 0.66);
    }
    for (const side of [-1, 1]) {
      const foot = [[-0.95 * side, 5.3, 0.95 * side], [0.95 * side, 5.3, 0.95 * side]];
      const head = [[-0.95 * side, 5.95, 0], [0.95 * side, 5.95, 0]];
      shakes(b, foot, head);
      b.sheet('darkPlanks', [foot[1], foot[0], head[0], head[1]]);
    }
    for (const k of [-0.18, 0.18]) b.beam('planks', [1.15, 0, k], [0.72, 3.75, k], 0.055);
    for (let i = 1; i < 10; i++) b.box('planks', [0.05, 0.045, 0.4], 1.15 - 0.043 * i, i * 0.37, 0);
    b.cylinder('darkPlanks', [0.03, 0.04, 1, 5], 0, 6.35, 0);
    pennant(b, 0, 6.6, 0, 'whiteCloth', 1);
  });
  hungNet(b, 2.7, 2.2, 1.7, Math.PI / 2 - 0.1);
  lampPost(b, 2.2, Y, -0.2, 0.4);
  return b;
}

export const fishingUpgrades = [dryingYard, boathouse, smokehouse, lookout];

import * as THREE from 'three';
import { Builder } from './builder.js';
import { GROUND } from './ports.js';
import {
  barrel, cannon, cannonballs, coil, crate, lampPost, lantern, planksPile, pot, sacks, shrub,
} from './props.js';
import { dome } from './roofs.js';
import { gable } from './shared.js';
import { mast, pennant, terrace, Y } from './upgrade_parts.js';

/** Détails des niveaux 4 et 5, ajoutés à ceux des niveaux 2 et 3. Le niveau 4 bâtit
 *  derrière (-X), le niveau 5 devant (+X) ou en hauteur : chacun change la silhouette. */

/** Toit conique et sa boule. */
function cone(b, tile, x, y, z, radius, height, sides = 12) {
  b.cylinder('darkPlanks', [radius * 1.02, radius * 0.96, 0.08, sides], x, y, z);
  b.cylinder(tile, [0.05, radius * 1.06, height, sides], x, y + height / 2 + 0.03, z);
  b.add('gold', new THREE.SphereGeometry(0.08, 7, 5), x, y + height + 0.09, z);
}

/** Muret à créneaux le long de Z. */
function crenels(b, x, z, length, height = 0.55) {
  b.box('stone', [0.3, height, length], x, GROUND + height / 2, z);
  const count = Math.max(2, Math.round(length / 0.55));
  for (let i = 0; i < count; i++) {
    b.box('paleStone', [0.34, 0.26, 0.3], x, GROUND + height + 0.12, z + ((i + 0.5) / count - 0.5) * length);
  }
}

/** Pilier carré, sa corniche et sa lanterne. */
function pillar(b, x, z, height, tile = 'paleStone', side = 0.46) {
  b.box('stone', [side + 0.14, 0.3, side + 0.14], x, GROUND + 0.14, z);
  b.box(tile, [side, height, side], x, GROUND + height / 2, z);
  b.box('stone', [side + 0.16, 0.12, side + 0.16], x, GROUND + height, z);
}

/** Grenier sur piliers, à l'abri des rats. */
function warehouseFourth() {
  const b = new Builder();
  terrace(b, 'stone', -3.45, 0, 1.9, 3.6);
  b.at(-3.45, GROUND, 0, 0, () => {
    for (const x of [-0.6, 0.6]) {
      for (const z of [-1.25, 0, 1.25]) {
        b.cylinder('paleStone', [0.12, 0.17, 0.75, 8], x, 0.37, z);
        b.cylinder('stone', [0.24, 0.24, 0.08, 8], x, 0.77, z);
      }
    }
    b.box('darkPlanks', [1.62, 0.14, 3.15], 0, 0.88, 0);
    b.box('planks', [1.45, 1.75, 2.95], 0, 1.8, 0);
    for (const z of [-1.47, 0, 1.47]) b.box('darkPlanks', [1.52, 1.75, 0.1], 0, 1.8, z);
    b.at(0, 2.66, 0, Math.PI / 2, () => b.add('shingles', gable(3.45, 0.95, 2.05)));
    b.box('darkPlanks', [0.05, 0.9, 0.72], 0.75, 1.55, 0.72);
    for (const z of [0.5, 0.95]) b.beam('darkPlanks', [1.35, 0, z], [0.72, 1, z], 0.06);
    for (const share of [0.2, 0.45, 0.7, 0.95]) b.box('planks', [0.08, 0.05, 0.5], 1.35 - 0.63 * share, share, 0.72);
  });
  sacks(b, -2.7, Y, -1.1, 0.7);
  return b;
}

/** Grue à roue, assez forte pour les plus gros ballots. */
function warehouseFifth() {
  const b = new Builder();
  terrace(b, 'stone', 3.3, 0, 1.9, 4.4);
  b.at(3.25, GROUND, -0.7, 0, () => {
    for (const x of [-0.42, 0.42]) {
      for (const side of [-1, 1]) b.beam('darkPlanks', [x, 0, side * 0.85], [x, 1.6, 0], 0.12);
      b.add('darkPlanks', new THREE.TorusGeometry(1.15, 0.07, 5, 18), x * 0.75, 1.45, 0, 0, Math.PI / 2);
    }
    for (let i = 0; i < 12; i++) {
      const turn = (i * Math.PI) / 6;
      b.box('planks', [0.66, 0.05, 0.5], 0, 1.45 + Math.cos(turn) * 1.12, Math.sin(turn) * 1.12, turn);
      if (i % 3 === 0) b.beam('darkPlanks', [0.3, 1.45, 0], [0.3, 1.45 + Math.cos(turn) * 1.12, Math.sin(turn) * 1.12], 0.07);
    }
    b.cylinder('darkPlanks', [0.1, 0.1, 1.3, 8], 0, 1.45, 0, 0, 0, Math.PI / 2);
    b.beam('darkPlanks', [0, 1.4, 0.3], [0, 4.7, 2.2], 0.2);
    b.beam('darkPlanks', [0, 0, 1.15], [0, 2.9, 1.15], 0.16);
    b.line([0, 1.6, 0], [0, 4.7, 2.2], 0.03);
    b.line([0, 4.65, 2.2], [0, 1.75, 2.2], 0.03);
    b.cylinder('iron', [0.16, 0.16, 0.1, 10], 0, 4.65, 2.2, 0, 0, Math.PI / 2);
    crate(b, 0, 1.05, 2.2, 0.72, 0.3);
    pennant(b, 0, 4.9, 2.1, 'redCloth', 1.2);
  });
  for (const [z, up, size] of [[1.15, 0, 0.66], [1.95, 0, 0.6]]) crate(b, 2.75, Y + up, z, size, z);
  barrel(b, 3.95, Y, 1.7);
  barrel(b, 3.85, Y, 1.25);
  return b;
}

/** Bigue à trois jambes et bois de mâture. */
function shipyardFourth() {
  const b = new Builder();
  terrace(b, 'darkPlanks', -3.9, 0, 1.8, 4.2);
  b.at(-3.9, GROUND, 0, 0, () => {
    const top = [0.7, 5.6, 0];
    for (const foot of [[-0.5, 0, -1.3], [-0.5, 0, 1.3], [0.55, 0, 0]]) b.beam('planks', foot, top, 0.17);
    b.beam('darkPlanks', [-0.2, 1.6, -0.95], [-0.2, 1.6, 0.95], 0.1);
    b.cylinder('rope', [0.2, 0.2, 0.35, 8], 0.68, 5.45, 0);
    b.line([0.85, 5.4, 0], [0.95, 2.4, 0], 0.03);
    b.cylinder('planks', [0.13, 0.13, 2.4, 8], 0.95, 2.3, 0, Math.PI / 2);
    b.cylinder('planks', [0.18, 0.18, 1, 8], -0.35, 0.7, 0, Math.PI / 2);
    pennant(b, 0.7, 5.6, 0, 'blueCloth', 1.1);
  });
  for (const [x, up] of [[-4.45, 0.16], [-4.1, 0.16], [-4.28, 0.44]]) b.cylinder('planks', [0.15, 0.17, 3.4, 8], x, GROUND + up, 0.1, Math.PI / 2);
  return b;
}

/** Voile gonflée entre deux vergues, face à l'arrière. */
function sail(b, x, bottom, top, half) {
  const [steps, swell] = [4, 0.42];
  for (let i = 0; i < steps; i++) {
    const [low, high] = [i / steps, (i + 1) / steps];
    const at = (share) => [x + Math.sin(share * Math.PI) * swell, bottom + (top - bottom) * share, half * (1.12 - share * 0.2)];
    const [a, c] = [at(low), at(high)];
    b.sheet('linen', [[a[0], a[1], a[2]], [a[0], a[1], -a[2]], [c[0], c[1], -c[2]], [c[0], c[1], c[2]]]);
    b.sheet('linen', [[a[0], a[1], -a[2]], [a[0], a[1], a[2]], [c[0], c[1], c[2]], [c[0], c[1], -c[2]]]);
  }
}

/** Le navire en cale reçoit ses voiles, et une forge se monte à côté. */
function shipyardFifth() {
  const b = new Builder();
  const base = GROUND + 0.6;
  b.at(0, 0, 0.35, 0, () => {
    for (const [x, height] of [[-1.2, 4.4], [0.7, 5]]) {
      sail(b, x + 0.1, base + height * 0.24, base + height * 0.54, 0.95);
      sail(b, x + 0.1, base + height * 0.57, base + height * 0.81, 0.85);
    }
    b.beam('planks', [1.4, base + 0.6, 0], [3.3, base + 1.5, 0], 0.11);
    b.sheet('linen', [[0.95, base + 4, 0], [3.1, base + 1.5, 0], [1.6, base + 1.05, 0], [0.95, base + 4, 0]]);
    b.sheet('linen', [[0.95, base + 4, 0], [1.6, base + 1.05, 0], [3.1, base + 1.5, 0], [0.95, base + 4, 0]]);
    b.line([0.7, base + 4.6, 0], [3.3, base + 1.5, 0], 0.025);
    b.add('gold', new THREE.SphereGeometry(0.13, 8, 6), 3.35, base + 1.52, 0);
  });
  terrace(b, 'stone', 0.9, 3.2, 2.7, 1.5);
  b.at(0.9, GROUND, 3.2, 0, () => {
    b.box('stone', [0.95, 0.75, 0.8], -0.55, 0.37, 0);
    b.box('glow', [0.5, 0.06, 0.45], -0.55, 0.77, 0);
    b.box('stone', [0.5, 2.3, 0.5], -0.95, 1.2, -0.3);
    b.box('darkPlanks', [0.3, 0.5, 0.3], 0.55, 0.25, 0.1);
    b.box('iron', [0.62, 0.2, 0.24], 0.55, 0.6, 0.1);
  });
  return b;
}

/** Bastion devant la tour : trois canons derrière des créneaux. */
function towerFourth() {
  const b = new Builder();
  terrace(b, 'stone', 3, 0, 1.7, 4.6);
  crenels(b, 3.75, 0, 4.6);
  for (const z of [-1.5, 0, 1.5]) cannon(b, 3.05, Y, z);
  for (const side of [-1, 1]) mast(b, 3.6, GROUND, side * 2.15, 3.3, 'redCloth');
  cannonballs(b, 2.45, Y, 0.75);
  cannonballs(b, 2.45, Y, -0.75);
  return b;
}

/** Quatre échauguettes coiffées, aux coins de la batterie. */
function towerFifth() {
  const b = new Builder();
  for (const [x, z] of [[3.55, 2.75], [3.55, -2.75], [-1.5, 2.95], [-1.5, -2.95]]) {
    b.cylinder('stone', [0.62, 0.78, 4.2, 10], x, GROUND - 0.55, z);
    b.cylinder('paleStone', [0.78, 0.64, 0.24, 10], x, GROUND + 1.6, z);
    b.cylinder('paleStone', [0.66, 0.66, 0.9, 10], x, GROUND + 2.1, z);
    for (let i = 0; i < 5; i++) {
      const turn = i * 1.257 + 0.4;
      b.box('shadow', [0.12, 0.42, 0.1], x + Math.sin(turn) * 0.64, GROUND + 2.12, z + Math.cos(turn) * 0.64, 0, turn);
    }
    cone(b, 'redRoof', x, GROUND + 2.6, z, 0.8, 1.15, 10);
    pennant(b, x, GROUND + 4.1, z, 'yellowCloth', 0.95);
    b.cylinder('darkPlanks', [0.03, 0.04, 0.9, 5], x, GROUND + 4, z);
  }
  return b;
}

/** Deux alambics de cuivre et leurs serpentins, sous un auvent. */
function refineryFourth() {
  const b = new Builder();
  terrace(b, 'stone', -3.4, 0, 1.9, 4);
  for (const z of [-0.95, 0.95]) {
    b.at(-3.4, GROUND, z, 0, () => {
      b.cylinder('stone', [0.78, 0.84, 0.5, 12], 0, 0.25, 0);
      b.box('glow', [0.06, 0.22, 0.32], 0.8, 0.22, 0);
      b.add('bronze', new THREE.SphereGeometry(0.75, 14, 9).scale(1, 0.9, 1), 0, 1.05, 0);
      b.cylinder('gold', [0.77, 0.77, 0.07, 14], 0, 1.05, 0);
      b.cylinder('bronze', [0.14, 0.34, 0.75, 10], 0, 1.98, 0);
      b.beam('bronze', [0, 2.3, 0], [0, 2.42, Math.sign(z) * -0.42], 0.15);
      b.beam('bronze', [0, 2.42, Math.sign(z) * -0.42], [0, 0.9, Math.sign(z) * -0.86], 0.12);
    });
  }
  b.cylinder('planks', [0.34, 0.38, 0.9, 12], -3.4, GROUND + 0.45, 0);
  for (const y of [0.2, 0.7]) b.cylinder('iron', [0.39, 0.39, 0.05, 12], -3.4, GROUND + y, 0);
  return b;
}

/** Manège couvert : une meule tournée sous un grand toit rond. */
function refineryFifth() {
  const b = new Builder();
  terrace(b, 'stone', 3.45, 0, 2.7, 3.1);
  b.at(3.5, GROUND, 0, 0, () => {
    b.cylinder('paving', [1.5, 1.55, 0.12, 14], 0, 0.05, 0);
    for (let i = 0; i < 7; i++) {
      const turn = (i * Math.PI * 2) / 7;
      b.cylinder('darkPlanks', [0.07, 0.09, 1.7, 6], Math.sin(turn) * 1.42, 0.85, Math.cos(turn) * 1.42);
    }
    b.cylinder('shingles', [0.08, 1.85, 1.35, 14], 0, 2.35, 0);
    b.cylinder('darkPlanks', [0.3, 0.42, 0.22, 10], 0, 2.98, 0);
    b.cylinder('darkPlanks', [0.1, 0.1, 1.9, 8], 0, 0.95, 0);
    b.cylinder('stone', [0.5, 0.5, 0.22, 12], 0.45, 0.62, 0.25, 0, 0, Math.PI / 2);
    b.cylinder('paleStone', [0.85, 0.9, 0.22, 14], 0, 0.2, 0);
    b.beam('planks', [0, 0.95, 0], [-1.2, 0.9, 0.6], 0.09);
  });
  sacks(b, 2.5, Y, 1.35, 0.3);
  barrel(b, 2.6, Y, -1.35);
  pennant(b, 3.5, GROUND + 3.75, 0, 'yellowCloth', 1.1);
  b.cylinder('darkPlanks', [0.04, 0.05, 1.1, 5], 3.5, GROUND + 3.5, 0);
  return b;
}

/** Pigeonnier rond et ses pigeons. */
function houseFourth() {
  const b = new Builder();
  b.at(-3.3, 0, -1.2, 0, () => {
    b.cylinder('stone', [0.95, 1.05, 1.2, 12], 0, 0.1, 0);
    b.cylinder('whitePlaster', [0.86, 0.95, 2.7, 12], 0, 1.95, 0);
    b.cylinder('paleStone', [1.02, 1.02, 0.12, 12], 0, 2.5, 0);
    for (let i = 0; i < 6; i++) {
      const turn = i * 1.047 + 0.3;
      b.box('shadow', [0.16, 0.2, 0.06], Math.sin(turn) * 0.87, 2.85, Math.cos(turn) * 0.87, 0, turn);
      b.box('pale', [0.24, 0.05, 0.16], Math.sin(turn) * 0.93, 2.72, Math.cos(turn) * 0.93, 0, turn);
    }
    cone(b, 'redRoof', 0, 3.32, 0, 1.12, 1.15);
    for (const [x, y, z] of [[0.62, 3.95, 0.35], [-0.2, 4.1, 0.55], [0.98, 2.6, 0.1]]) {
      b.add('whiteCloth', new THREE.SphereGeometry(0.1, 6, 5).scale(1.6, 1, 1), x, y, z);
      b.add('whiteCloth', new THREE.SphereGeometry(0.06, 5, 4), x + 0.13, y + 0.09, z);
    }
    b.box('darkPlanks', [0.05, 0.75, 0.42], 0.98, 0.5, 0);
  });
  return b;
}

/** Arbre fruitier taillé en boule. */
function fruitTree(b, x, z, seed) {
  b.cylinder('darkPlanks', [0.07, 0.11, 1.1, 6], x, 0.5, z);
  shrub(b, x, 0.85, z, 1.05, seed);
  for (let i = 0; i < 9; i++) {
    const turn = i * 2.4 + seed;
    b.add('terracotta', new THREE.SphereGeometry(0.075, 6, 5), x + Math.cos(turn) * 0.5, 1.55 - i * 0.07, z + Math.sin(turn) * 0.5);
  }
}

/** Verger clos : un muret, un portail et des orangers. */
function houseFifth() {
  const b = new Builder();
  for (const side of [-1, 1]) {
    b.box('whitePlaster', [0.24, 1.7, 1.55], 4.05, -0.1, side * 1.5);
    b.box('terracotta', [0.36, 0.09, 1.65], 4.05, 0.78, side * 1.5);
    b.box('whitePlaster', [1.75, 1.7, 0.24], 3.1, -0.1, side * 2.3);
    b.box('terracotta', [1.85, 0.09, 0.36], 3.1, 0.78, side * 2.3);
    b.box('paleStone', [0.4, 2.7, 0.4], 4.05, 0.4, side * 0.72);
    b.add('terracotta', new THREE.SphereGeometry(0.2, 8, 6), 4.05, 1.88, side * 0.72);
    lantern(b, 4.3, 1.3, side * 0.72);
  }
  for (const [x, z, seed] of [[3.1, 1.5, 1], [3.1, -1.5, 2.2]]) fruitTree(b, x, z, seed);
  for (const [x, z, seed] of [[2.55, 0.85, 4], [2.55, -0.85, 5]]) shrub(b, x, 0, z, 0.42, seed, true);
  return b;
}

/** Kiosque à colonnes, sa coupole dorée au faîte. */
function landmarkFourth() {
  const b = new Builder();
  terrace(b, 'stone', -3.5, 0, 2.6, 2.9);
  b.at(-3.5, GROUND, 0, 0, () => {
    b.cylinder('paleStone', [1.25, 1.35, 0.3, 8], 0, 0.12, 0);
    for (let i = 0; i < 8; i++) {
      const turn = (i * Math.PI) / 4 + 0.39;
      b.cylinder('paleStone', [0.09, 0.11, 1.75, 8], Math.sin(turn) * 1.05, 1.12, Math.cos(turn) * 1.05);
    }
    b.cylinder('paleStone', [1.28, 1.2, 0.22, 8], 0, 2.08, 0);
    dome(b, 'orangeRoof', 0, 2.2, 0, 1.12);
    b.add('gold', new THREE.SphereGeometry(0.16, 8, 6), 0, 3.5, 0);
    lantern(b, 0, 1.75, 0);
  });
  return b;
}

/** Portique d'honneur : deux piliers, un arc et des bannières. */
function landmarkFifth() {
  const b = new Builder();
  terrace(b, 'stone', 3.4, 0, 1.6, 4.2);
  b.box('paving', [1.5, 0.06, 4.1], 3.4, GROUND, 0);
  for (const side of [-1, 1]) {
    pillar(b, 3.6, side * 1.15, 2.6, 'paleStone', 0.6);
    pillar(b, 3.6, side * 1.95, 1.3, 'paleStone', 0.4);
    b.add('gold', new THREE.SphereGeometry(0.18, 8, 6), 3.6, GROUND + 1.54, side * 1.95);
    b.box('redCloth', [0.04, 1.3, 0.42], 3.92, GROUND + 1.65, side * 1.15);
    b.box('gold', [0.05, 0.07, 0.5], 3.93, GROUND + 2.32, side * 1.15);
    lantern(b, 3.6, GROUND + 2.2, side * 0.62);
  }
  b.box('paleStone', [0.66, 0.42, 3.1], 3.6, GROUND + 2.86, 0);
  b.box('stone', [0.82, 0.12, 3.3], 3.6, GROUND + 3.12, 0);
  b.at(3.6, GROUND + 3.18, 0, 0, () => {
    b.at(0, 0, 0, Math.PI / 2, () => b.add('paleStone', gable(2.1, 0.62, 0.6)));
    b.cylinder('gold', [0.24, 0.24, 0.08, 12], 0.34, 0.24, 0, 0, 0, Math.PI / 2);
  });
  return b;
}

/** Tour de guet en charpente, sa cloche d'alarme et son échelle. */
function barracksFourth() {
  const b = new Builder();
  terrace(b, 'stone', -3.7, 0, 2, 2.4);
  b.at(-3.7, GROUND, 0, 0, () => {
    for (const x of [-1, 1]) {
      for (const z of [-1, 1]) b.beam('darkPlanks', [x * 0.85, 0, z * 0.85], [x * 0.62, 5.1, z * 0.62], 0.15);
      b.beam('darkPlanks', [x * 0.82, 0.4, -0.82], [x * 0.72, 2.7, 0.72], 0.08);
      b.beam('darkPlanks', [-0.82, 0.4, x * 0.82], [0.72, 2.7, x * 0.72], 0.08);
    }
    b.box('planks', [1.9, 0.12, 1.9], 0, 3.4, 0);
    for (const side of [-1, 1]) {
      b.box('planks', [1.9, 0.5, 0.08], 0, 3.8, side * 0.9);
      b.box('planks', [0.08, 0.5, 1.9], side * 0.9, 3.8, 0);
    }
    b.cylinder('shingles', [0.06, 1.55, 1.05, 4], 0, 5.55, 0, 0, Math.PI / 4);
    b.cylinder('bronze', [0.1, 0.24, 0.34, 9], 0, 4.75, 0);
    b.line([0, 5.1, 0], [0, 4.9, 0], 0.03);
    for (const z of [-0.18, 0.18]) b.beam('planks', [1.25, 0, z], [0.95, 3.45, z], 0.06);
    for (let i = 1; i < 9; i++) b.box('planks', [0.06, 0.05, 0.4], 1.25 - 0.034 * i, i * 0.38, 0);
    pennant(b, 0, 6.35, 0, 'redCloth', 1.1);
    b.cylinder('darkPlanks', [0.035, 0.04, 0.8, 5], 0, 6.3, 0);
  });
  return b;
}

/** Porte fortifiée, ses braseros et ses canons. */
function barracksFifth() {
  const b = new Builder();
  terrace(b, 'stone', 3.7, 0, 1.6, 5);
  for (const side of [-1, 1]) {
    pillar(b, 3.8, side * 1.05, 2.3, 'stone', 0.8);
    for (const [x, z] of [[-0.3, -0.3], [-0.3, 0.3], [0.3, -0.3], [0.3, 0.3]]) b.box('paleStone', [0.28, 0.32, 0.28], 3.8 + x, GROUND + 2.5, side * 1.05 + z);
    crenels(b, 3.95, side * 1.98, 1.05, 0.95);
    b.box('redCloth', [0.04, 1.15, 0.46], 4.22, GROUND + 1.5, side * 1.05);
    b.cylinder('iron', [0.24, 0.12, 0.26, 8], 3.8, GROUND + 2.82, side * 1.05);
    b.add('glow', new THREE.ConeGeometry(0.2, 0.55, 7), 3.8, GROUND + 3.18, side * 1.05);
    cannon(b, 3.35, Y, side * 2);
  }
  b.box('darkPlanks', [0.4, 0.3, 1.5], 3.8, GROUND + 2.05, 0);
  for (const z of [-0.42, -0.14, 0.14, 0.42]) b.box('iron', [0.06, 0.45, 0.06], 3.8, GROUND + 1.72, z);
  return b;
}

/** Maison de la douane sur un nouveau quai, son horloge et ses ballots. */
function portFourth() {
  const b = new Builder();
  terrace(b, 'stone', -2.4, 6.95, 6.6, 2.7);
  b.box('paving', [6.4, 0.06, 2.5], -2.4, GROUND, 6.95);
  b.at(-3.6, GROUND, 6.8, 0, () => {
    b.box('stone', [2.9, 0.3, 1.9], 0, 0.14, 0);
    b.box('whitePlaster', [2.7, 2.5, 1.7], 0, 1.4, 0);
    b.box('paleStone', [2.82, 0.12, 1.82], 0, 1.5, 0);
    for (const x of [-1.33, 1.33]) for (const z of [-0.83, 0.83]) b.box('paleStone', [0.18, 2.5, 0.18], x, 1.4, z);
    b.add('redRoof', gable(3.1, 0.95, 2.15), 0, 2.64, 0);
    for (const x of [-0.85, 0, 0.85]) {
      b.picture('window', 'spanish', 0.36, 0.55, x, 2.05, 0.87);
      if (x) b.picture('window', 'spanish', 0.36, 0.55, x, 0.9, 0.87);
    }
    b.box('darkPlanks', [0.55, 1, 0.06], 0, 0.75, 0.87);
    // Clocheton de l'horloge.
    b.box('whitePlaster', [0.8, 1.5, 0.8], 0.75, 3.6, 0);
    b.box('paleStone', [0.95, 0.12, 0.95], 0.75, 4.32, 0);
    for (const [x, z, turn] of [[0, 0.42, 0], [0.42, 0, Math.PI / 2]]) {
      b.cylinder('pale', [0.29, 0.29, 0.05, 14], 0.75 + x, 3.85, z, Math.PI / 2, 0, turn ? -Math.PI / 2 : 0);
      b.beam('coal', [0.75 + x * 1.1, 3.85, z * 1.1], [0.75 + x * 1.1, 4.06, z * 1.1], 0.04);
      b.beam('coal', [0.75 + x * 1.1, 3.85, z * 1.1], [0.75 + x * 1.1 + (turn ? 0 : 0.13), 3.88, z * 1.1 - (turn ? 0.13 : 0)], 0.04);
    }
    cone(b, 'redRoof', 0.75, 4.4, 0, 0.6, 0.95, 8);
    pennant(b, 0.75, 5.75, 0, 'yellowCloth', 1.1);
    b.cylinder('darkPlanks', [0.03, 0.04, 0.9, 5], 0.75, 5.65, 0);
  });
  for (const [x, up, z, size] of [[-1.35, 0, 6.3, 0.62], [-0.65, 0, 6.35, 0.62], [-1, 0.62, 6.3, 0.52], [-0.3, 0, 7.5, 0.56]]) crate(b, x, Y + up, z, size, x);
  for (const [x, z] of [[0.35, 6.3], [0.5, 6.8], [-1.4, 7.6]]) barrel(b, x, Y, z);
  sacks(b, -1, Y, 7.3, 0.4);
  lampPost(b, 0.65, GROUND, 7.9, 0.6);
  return b;
}

/** Fort de mer sur l'autre flanc : trois canons et le grand mât du port. */
function portFifth() {
  const b = new Builder();
  b.at(-2, 0, -6.6, 0, () => {
    b.cylinder('stone', [1.95, 2.35, 4.6, 16], 0, GROUND - 1.2, 0);
    b.cylinder('paleStone', [2.1, 2, 0.2, 16], 0, GROUND + 1.05, 0);
    b.cylinder('paving', [1.85, 1.85, 0.06, 16], 0, GROUND + 1.15, 0);
    for (let i = 0; i < 12; i++) {
      const turn = (i * Math.PI) / 6;
      b.box('paleStone', [0.55, 0.42, 0.26], Math.sin(turn) * 1.92, GROUND + 1.36, Math.cos(turn) * 1.92, 0, turn);
    }
    for (const turn of [-0.8, 0, 0.8]) cannon(b, Math.cos(turn) * 1.2, GROUND + 1.18, -Math.sin(turn) * 1.2, turn);
    b.at(-0.35, GROUND + 1.15, 0, 0, () => {
      b.cylinder('stone', [0.75, 0.82, 1.5, 12], 0, 0.75, 0);
      b.cylinder('paleStone', [0.9, 0.78, 0.18, 12], 0, 1.55, 0);
      cone(b, 'redRoof', 0, 1.68, 0, 0.92, 1.05);
      mast(b, 0, 2.6, 0, 3, 'redCloth');
      pennant(b, 0, 4.6, 0, 'yellowCloth', 1.3);
      b.box('darkPlanks', [0.06, 0.8, 0.42], 0.8, 0.42, 0);
      lantern(b, 0.9, 1.15, 0);
    });
  });
  for (const x of [-4.1, -4.55]) cannonballs(b, x, Y, -5.1);
  return b;
}

export const late = {
  barracks: [barracksFourth, barracksFifth],
  warehouse: [warehouseFourth, warehouseFifth],
  shipyard: [shipyardFourth, shipyardFifth],
  tower: [towerFourth, towerFifth],
  house: [houseFourth, houseFifth],
  refinery: [refineryFourth, refineryFifth],
  landmark: [landmarkFourth, landmarkFifth],
  port: [portFourth, portFifth],
};

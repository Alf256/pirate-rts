import * as THREE from 'three';
import { grid } from './builder.js';
import { GROUND } from './ports.js';
import {
  barrel, coil, crate, flagpole, lantern, rocks,
} from './props.js';
import { random } from './shared.js';

/** Repaire des pirates : le rocher du crâne, sa vigie et la palissade de pieux. */

const Y = GROUND + 0.02;
/** Le crâne regarde la mer. */
const SKULL = { x: -0.95, z: -0.1, width: 1.45, height: 1.5, depth: 1.5, middle: 1.85 };
/** Il lève un peu la face : d'en haut, on voit ses orbites. */
const LIFT = 0.3;
const EYE = { up: 0.14, out: 0.43 };

const bump = (value, wide) => Math.exp(-((value / wide) ** 2));

/**
 * Peau du crâne : `u` fait le tour depuis la nuque, `v` descend du sommet au menton.
 * Renvoie un point dont l'avant est vers +X.
 */
function skullPoint(u, v, noise) {
  const [turn, fall] = [u * Math.PI * 2 + Math.PI, v * Math.PI];
  const [x, y, z] = [Math.cos(turn) * Math.sin(fall), Math.cos(fall), Math.sin(turn) * Math.sin(fall)];
  const front = Math.max(0, x);
  let radius = 1;
  // Front bombé, orbites, arcades, trou du nez, pommettes.
  radius += 0.07 * front * bump(y - 0.55, 0.28);
  for (const side of [-1, 1]) {
    const [across, up] = [z - side * EYE.out, y - EYE.up];
    if (x > 0) {
      radius -= 0.42 * Math.exp(-(((across / 0.27) ** 2 + (up / 0.25) ** 2) ** 2));
      radius += 0.1 * bump(up - 0.33, 0.09) * bump(across, 0.26);
      radius += 0.12 * bump(up + 0.37, 0.1) * bump(across - side * 0.1, 0.2);
    }
  }
  if (x > 0) radius -= 0.26 * Math.exp(-(((z / (0.1 - Math.min(0, y + 0.18) * 0.34)) ** 2 + ((y + 0.26) / 0.15) ** 2) ** 2));
  // Sous les pommettes, la mâchoire se resserre et descend jusqu'au sol.
  const jaw = Math.min(1, Math.max(0, (-y - 0.28) / 0.35));
  const narrow = 1 - 0.3 * jaw;
  radius += noise(x, y, z);
  const low = y < -0.35 ? 1.12 : 1;
  return [
    x * radius * SKULL.depth * (1 - 0.1 * jaw), y * radius * SKULL.height * low, z * radius * SKULL.width * narrow,
  ];
}

/** Bosses de la roche, sans couture autour du crâne. */
const roughness = (x, y, z) => 0.022 * Math.sin(x * 9 + z * 5) * Math.sin(y * 8 + 1) + 0.016 * Math.sin(z * 17 + y * 6) + 0.012 * Math.sin(x * 21 - y * 13);

function skull(b) {
  const { x, z, middle } = SKULL;
  b.tilted([x, GROUND + middle, z], [0, 0, LIFT], () => {
    b.add('plaster', grid(72, 44, (u, v) => [skullPoint(u, v, roughness), [u, v]]));
    // Fond noir des orbites et du nez, et le feu qui y brûle.
    for (const side of [-1, 1]) {
      const at = [0.86, 0.2, side * 0.6];
      b.add('shadow', new THREE.SphereGeometry(0.37, 14, 10).scale(0.6, 0.95, 1), ...at);
      b.add('glow', new THREE.IcosahedronGeometry(0.12, 1), at[0] + 0.24, at[1] - 0.04, at[2]);
    }
    b.add('shadow', new THREE.ConeGeometry(0.22, 0.42, 3).scale(0.9, 1, 0.6), 1.12, -0.38, 0, 0, Math.PI / 2, 0);
    // Fissures.
    for (const path of [[[1.05, 1.2, 0.42], [1.24, 1.02, 0.36], [1.28, 0.86, 0.5], [1.38, 0.7, 0.42]], [[0.2, 1.5, -0.35], [0.5, 1.44, -0.5], [0.72, 1.28, -0.46]]]) {
      path.slice(1).forEach((point, i) => b.beam('shadow', path[i], point, 0.035));
    }
  });
}

/** Assise de roche : la mâchoire du bas, prise dans la falaise. */
function base(b) {
  b.at(SKULL.x, GROUND, SKULL.z, 0, () => {
    b.add('plaster', new THREE.LatheGeometry([[1.36, 0], [1.3, 0.3], [1.14, 0.62], [1.1, 1.1]].map((point) => new THREE.Vector2(...point)), 18).scale(0.92, 1, 1), -0.12, -0.02, 0);
  });
}

/** Bouche : des dents de roche au-dessus de l'entrée, un linteau et une porte de barreaux. */
function mouth(b) {
  b.at(SKULL.x + 1.06, GROUND, SKULL.z, 0, () => {
    b.box('shadow', [0.24, 0.98, 1.1], 0.1, 0.48, 0);
    for (let i = 0; i < 7; i++) {
      const across = (i - 3) * 0.165;
      const long = [0.24, 0.3, 0.27, 0.32, 0.18, 0.3, 0.22][i];
      b.add('bone', new THREE.CylinderGeometry(0.085, 0.06, long, 7), 0.27 - Math.abs(i - 3) * 0.025, 1.04 - long / 2, across, 0, 0, 0.06);
    }
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [0.14, 1.02, 0.12], 0.25, 0.5, side * 0.56);
      b.add('bone', new THREE.CylinderGeometry(0.05, 0.075, 0.2, 7), 0.28, 0.1, side * 0.42);
      lantern(b, 0.42, 0.98, side * 0.66);
    }
    b.box('darkPlanks', [0.16, 0.13, 1.4], 0.25, 1.09, 0, 0, 0, 0.05);
    // La porte est restée ouverte.
    b.at(0.3, 0, 0.5, -0.95, () => {
      for (let i = 0; i < 4; i++) b.box(i % 2 ? 'planks' : 'greyPlanks', [0.05, 0.86, 0.17], 0, 0.45, -0.09 - i * 0.175);
      for (const y of [0.2, 0.68]) b.box('iron', [0.07, 0.06, 0.68], 0, y, -0.35);
    });
    b.box('glow', [0.02, 0.4, 0.34], 0.225, 0.4, -0.16);
  });
}

/** Deux espars en croix derrière le crâne, liés d'une corde. */
function crossedSpars(b) {
  b.at(SKULL.x - 0.55, GROUND, SKULL.z, 0, () => {
    for (const side of [-1, 1]) {
      const [low, high] = [[-0.1 * side, 0.3, side * -1.95], [-0.1 * side, 4.05, side * 1.85]];
      b.beam(side > 0 ? 'planks' : 'greyPlanks', low, high, 0.2);
      for (const share of [0.06, 0.9]) {
        const at = low.map((value, i) => value + (high[i] - value) * share);
        b.add('iron', new THREE.TorusGeometry(0.15, 0.035, 4, 9), ...at, side * 0.76 + Math.PI / 2, 0, 0);
      }
      // Fers de hache d'abordage au bout des espars.
      b.at(high[0], high[1] - 0.12, high[2] - side * 0.12, 0, () => {
        b.add('steel', new THREE.ConeGeometry(0.12, 0.5, 4), 0, 0.28, side * 0.26, side * 0.76);
      });
    }
  });
}

/** Vigie de planches au sommet, son mât et le grand pavillon noir. */
function lookout(b) {
  const top = GROUND + SKULL.middle + SKULL.height - 0.08;
  const { range } = random(29);
  b.at(SKULL.x - 0.2, top, SKULL.z, 0.2, () => {
    for (const [i, k] of [[0.55, 0.55], [0.55, -0.55], [-0.55, 0.55], [-0.55, -0.55]]) b.beam('darkPlanks', [i * 1.15, -0.45, k * 1.15], [i, 0.2, k], 0.11);
    for (let i = 0; i < 7; i++) b.box(['planks', 'greyPlanks', 'darkPlanks'][i % 3], [1.5 + range(-0.12, 0.1), 0.06, 0.21], range(-0.05, 0.05), 0.22, (i - 3) * 0.215);
    const corners = [[-0.66, -0.66], [0.66, -0.66], [0.66, 0.66], [-0.66, 0.66]];
    corners.forEach(([i, k], n) => {
      b.beam('darkPlanks', [i, 0.2, k], [i * 1.03, 0.78, k * 1.03], 0.075);
      const next = corners[(n + 1) % 4];
      if (n === 3) return;
      for (const up of [0.46, 0.72]) b.beam('greyPlanks', [i, up, k], [next[0], up + range(-0.05, 0.05), next[1]], 0.045, 0.1);
    });
    flagpole(b, 'pirate', -0.35, 0.2, 0.1, 3.1);
    b.line([-0.35, 2.7, 0.1], [0.66, 0.75, 0.66], 0.018);
    b.line([-0.35, 2.7, 0.1], [0.66, 0.75, -0.66], 0.018);
    barrel(b, 0.38, 0.25, -0.4, 0.75);
    b.mark('stand_guard', 0.25, 0.26, 0.2, 0);
  });
  // Échelle sur le flanc.
  const [low, high] = [[SKULL.x - 0.1, GROUND, SKULL.z + 1.95], [SKULL.x - 0.15, top + 0.4, SKULL.z + 0.72]];
  for (const side of [-1, 1]) b.beam('planks', [low[0] + side * 0.17, low[1], low[2]], [high[0] + side * 0.17, high[1], high[2]], 0.055);
  for (let i = 1; i < 13; i++) {
    const at = low.map((value, k) => value + ((high[k] - value) * i) / 13);
    b.box('greyPlanks', [0.36, 0.045, 0.05], ...at);
  }
}

/** Pieux taillés en pointe, serrés le long d'une ligne brisée. */
function palisade(b, path) {
  const { range } = random(67);
  path.slice(1).forEach((to, k) => {
    const from = path[k];
    const length = Math.hypot(to[0] - from[0], to[1] - from[1]);
    const count = Math.round(length / 0.19);
    for (let i = 0; i < count; i++) {
      const share = (i + 0.5) / count;
      const [x, z] = [from[0] + (to[0] - from[0]) * share, from[1] + (to[1] - from[1]) * share];
      const height = range(1.02, 1.34);
      b.cylinder(['darkPlanks', 'greyPlanks', 'planks'][Math.floor(range(0, 2.99))], [0.085, 0.095, height, 6], x, Y + height / 2, z, range(-0.05, 0.05), 0, range(-0.05, 0.05));
      b.cylinder('planks', [0.01, 0.085, 0.2, 6], x, Y + height + 0.09, z);
    }
    const [nx, nz] = [((to[1] - from[1]) / length) * -0.1, ((to[0] - from[0]) / length) * 0.1];
    for (const y of [0.34, 0.84]) b.beam('rope', [from[0] + nx, Y + y, from[1] + nz], [to[0] + nx, Y + y, to[1] + nz], 0.05);
  });
}

/** Hamac sous une voile rouge rapiécée. */
function hammock(b, x, z, turn) {
  b.at(x, GROUND, z, turn, () => {
    const posts = [[-0.95, -0.5], [0.95, -0.5], [-0.95, 0.5], [0.95, 0.5]];
    for (const [i, k] of posts) b.cylinder('darkPlanks', [0.045, 0.06, 1.5, 6], i, 0.72, k, 0, 0, i * 0.05);
    const sag = (u, v) => 0.12 * Math.sin(u * Math.PI) * Math.sin(v * Math.PI);
    const cover = grid(6, 5, (u, v) => [[(u - 0.5) * 2.05, 1.46 - v * 0.2 - sag(u, v), -0.52 + v * 1.02], [u, v]]);
    b.hang(1.5, () => {
      b.add('wine', cover);
      b.add('wine', new THREE.BufferGeometry().copy(cover).scale(1, 1, 1).setIndex([...cover.index.array].reverse()), 0, -0.02, 0);
      for (const [i, y, k, tile] of [[-0.5, 1.33, -0.1, 'linen'], [0.45, 1.27, 0.2, 'sack']]) b.box(tile, [0.4, 0.03, 0.32], i, y, k, 0.2, 0.25, 0);
    });
    const bed = grid(7, 3, (u, v) => [[(u - 0.5) * 1.8, 0.86 - 0.36 * Math.sin(u * Math.PI) + 0.1 * Math.abs(v - 0.5), (v - 0.5) * 0.55 * Math.sin(0.25 + u * 2.64)], [u, v]]);
    b.add('linen', bed);
    b.add('linen', new THREE.BufferGeometry().copy(bed).setIndex([...bed.index.array].reverse()), 0, -0.02, 0);
  });
}

/** Feu de camp, son chaudron et des bûches pour s'asseoir. */
function campfire(b, x, z) {
  b.at(x, Y, z, 0.4, () => {
    for (let i = 0; i < 9; i++) {
      const angle = (i / 9) * Math.PI * 2;
      b.add('stone', new THREE.IcosahedronGeometry(0.09, 0), Math.cos(angle) * 0.32, 0.05, Math.sin(angle) * 0.32);
    }
    for (const turn of [0, 1.05, 2.1]) b.box('darkPlanks', [0.5, 0.07, 0.08], 0, 0.09, 0, 0, turn, 0.12);
    b.add('glow', new THREE.ConeGeometry(0.15, 0.36, 6), 0, 0.26, 0);
    b.add('glow', new THREE.ConeGeometry(0.09, 0.26, 5), 0.1, 0.2, 0.08);
    for (let i = 0; i < 3; i++) {
      const angle = (i / 3) * Math.PI * 2;
      b.beam('darkPlanks', [Math.cos(angle) * 0.46, 0, Math.sin(angle) * 0.46], [Math.cos(angle) * -0.03, 1.06, Math.sin(angle) * -0.03], 0.045);
    }
    b.line([0, 1, 0], [0, 0.74, 0], 0.014);
    b.add('iron', new THREE.SphereGeometry(0.19, 10, 6, 0, Math.PI * 2, Math.PI * 0.35, Math.PI * 0.65), 0, 0.62, 0);
    b.cylinder('wine', [0.16, 0.16, 0.02, 10], 0, 0.68, 0);
    b.mark('smoke', 0, 0.9, 0);
  });
}

/** Barils de poudre et leur mèche : le bien des artificiers. */
export function powderKegs(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    const places = [[0, 0, 0], [0.42, 0, 0.05], [0.2, 0, 0.4], [0.2, 0.5, 0.14]];
    for (const [i, up, k] of places) {
      barrel(b, i, up, k, 0.82);
      b.cylinder('redCloth', [0.215, 0.215, 0.1, 10], i, up + 0.26, k);
    }
    b.line([0.2, 1.02, 0.14], [0.36, 1.14, 0.2], 0.018);
    b.line([0.36, 1.14, 0.2], [0.44, 1.06, 0.32], 0.018);
  });
}

/** Râtelier de sabres d'abordage. */
function cutlasses(b, x, z, turn) {
  b.at(x, Y, z, turn, () => {
    for (const side of [-1, 1]) b.beam('darkPlanks', [side * 0.55, 0, 0], [side * 0.5, 1.1, 0], 0.09);
    for (const up of [0.9, 0.42]) b.box('darkPlanks', [1.24, 0.08, 0.08], 0, up, 0);
    for (let i = 0; i < 4; i++) {
      b.tilted([-0.36 + i * 0.24, 0.98, 0.08], [0, 0, 0.12 - i * 0.05], () => {
        b.box('leather', [0.045, 0.18, 0.045], 0, 0.06, 0);
        b.box('gold', [0.16, 0.045, 0.09], 0, -0.03, 0);
        b.box('steel', [0.07, 0.62, 0.02], 0.015, -0.36, 0, 0, 0, 0.06);
      });
    }
  });
}

/** Le rocher seul, celui qu'on taille pendant le chantier. */
export function hideoutShell(b) {
  base(b);
  skull(b);
}

export const hideoutAt = (b, draw) => b.at(SKULL.x, GROUND, SKULL.z, 0, draw);

export function hideout(b) {
  hideoutShell(b);
  mouth(b);
  crossedSpars(b);
  lookout(b);
  rocks(b, [[-2.3, GROUND + 0.12, -1.35, 0.6], [-1.6, GROUND + 0.1, -1.75, 0.45], [-2.35, GROUND + 0.12, 0.6, 0.55],
    [0.05, GROUND + 0.05, -1.5, 0.36], [0, GROUND + 0.05, 1.18, 0.34]], 23);
  palisade(b, [[-2.55, 2.02], [2.55, 2.02], [2.62, 0.72]]);
  palisade(b, [[2.62, -0.72], [2.55, -2.02], [-1.2, -2.02]]);
  hammock(b, 1.42, 1.42, 0);
  campfire(b, 1.1, -0.35);
  powderKegs(b, 1.9, Y, -1.62, 0.2);
  cutlasses(b, 0.72, -1.72, 0);
  crate(b, -0.55, Y, 1.7, 0.42, 0.3);
  barrel(b, 2.3, Y, 1.62);
  coil(b, 2.28, Y, -0.9, 0.8);
  // Deux torches gardent l'entrée de la palissade.
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.07, 0.09, 1.75, 6], 2.64, Y + 0.87, side * 0.62);
    b.cylinder('iron', [0.12, 0.07, 0.16, 7], 2.64, Y + 1.8, side * 0.62);
    b.add('glow', new THREE.ConeGeometry(0.1, 0.32, 6), 2.64, Y + 2, side * 0.62);
  }
  b.add('bone', new THREE.SphereGeometry(0.13, 9, 7).scale(1, 1.05, 0.9), 2.72, Y + 1.42, -0.62);
  b.add('bone', new THREE.SphereGeometry(0.13, 9, 7).scale(1, 1.05, 0.9), 2.72, Y + 1.42, 0.62);
  b.mark('stand_guard', 2.25, Y, 0.45, 0);
  b.route('guard', [[0.5, Y, 0.2], [1.75, Y, 0.25], [2.1, Y, -0.5]]);
}

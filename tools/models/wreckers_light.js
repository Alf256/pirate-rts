import * as THREE from 'three';
import { sawhorse } from './benches.js';
import { doorAt } from './houses.js';
import { GROUND } from './courts.js';
import { barrel, coil, crate, flagpole, lantern, rocks } from './props.js';
import { lump, random } from './shared.js';
import { netHeap } from './yards.js';

/**
 * Phare des naufrageurs : une tour bancale faite d'épaves, son grand feu, et les fausses
 * lanternes de navire qui attirent les autres sur les récifs.
 */

const Y = GROUND + 0.02;
/** Sol de la galerie, au-dessus du quai. */
const GALLERY = 5.1;
/** Tronçons de la tour : [bas, haut, rayon du bas, rayon du haut, matière, dévers]. */
const DRUMS = [
  [0, 1.55, 1.12, 0.96, 'stone', 0],
  [1.5, 3.25, 0.98, 0.84, 'darkPlanks', 0.035],
  [3.2, GALLERY, 0.86, 0.7, 'greyPlanks', -0.03],
];

/** Bordages cloués de travers, cerclés de fer. */
function drum(b, [low, high, wide, narrow, tile, lean], seed) {
  const { range } = random(seed);
  const height = high - low;
  b.tilted([0, low, 0], [lean * 0.6, 0, lean], () => {
    if (tile === 'stone') {
      b.cylinder('stone', [narrow, wide, height, 14], 0, height / 2, 0);
      for (let i = 0; i < 20; i++) {
        const [angle, up] = [range(0, Math.PI * 2), range(0.08, 0.92)];
        const radius = wide + (narrow - wide) * up;
        b.box('paleStone', [range(0.2, 0.34), range(0.12, 0.2), 0.08], Math.sin(angle) * radius, up * height, Math.cos(angle) * radius, 0, angle, 0);
      }
      return;
    }
    b.cylinder('shadow', [narrow - 0.05, wide - 0.05, height, 12], 0, height / 2, 0);
    const count = 16;
    for (let i = 0; i < count; i++) {
      const [from, to] = [range(-0.08, 0.05), height + range(-0.05, 0.08)];
      b.at(0, 0, 0, (i / count) * Math.PI * 2 + range(-0.02, 0.02), () => b.tilted(
        [0, 0, wide], [Math.atan2(narrow - wide, height), 0, range(-0.025, 0.025)],
        () => b.box(['planks', tile, tile, 'greyPlanks', tile][i % 5], [(wide * 2 * Math.PI) / count + 0.01, to - from, 0.08], 0, (from + to) / 2, 0),
      ));
    }
    for (const share of [0.16, 0.84]) {
      const radius = wide + (narrow - wide) * share + 0.07;
      b.add('iron', new THREE.TorusGeometry(radius, 0.035, 4, 18), 0, share * height, 0, Math.PI / 2);
    }
  });
}

/** Marches fichées dans le mur, qui montent en tournant, et leur garde-corps de corde. */
function spiralStairs(b) {
  const steps = 27;
  let last = null;
  for (let i = 0; i < steps; i++) {
    const [up, angle] = [0.18 + (i / steps) * (GALLERY - 0.3), 0.9 + i * 0.27];
    const radius = 1.12 - up * 0.085;
    const at = (reach) => [Math.sin(angle) * reach, up, Math.cos(angle) * reach];
    b.beam(i % 3 ? 'planks' : 'greyPlanks', at(radius - 0.1), at(radius + 0.46), 0.24, 0.07);
    if (i % 3) continue;
    const [px, py, pz] = at(radius + 0.4);
    b.cylinder('darkPlanks', [0.03, 0.035, 0.56, 5], px, py + 0.26, pz);
    const top = [px, py + 0.52, pz];
    if (last) b.line(last, top, 0.016);
    last = top;
  }
}

/** Feu dans sa cage de fer : braises, flammes et bûches. */
function brazier(b) {
  const { range } = random(37);
  b.cylinder('iron', [0.52, 0.34, 0.34, 10], 0, 0.42, 0);
  for (const angle of [0, 2.1, 4.2]) b.beam('iron', [Math.cos(angle) * 0.4, 0, Math.sin(angle) * 0.4], [Math.cos(angle) * 0.3, 0.34, Math.sin(angle) * 0.3], 0.06);
  for (let i = 0; i < 8; i++) {
    const angle = (i / 8) * Math.PI * 2;
    b.beam('iron', [Math.cos(angle) * 0.5, 0.55, Math.sin(angle) * 0.5], [Math.cos(angle) * 0.56, 0.86, Math.sin(angle) * 0.56], 0.035);
  }
  b.add('iron', new THREE.TorusGeometry(0.56, 0.03, 4, 14), 0, 0.84, 0, Math.PI / 2);
  for (let i = 0; i < 6; i++) {
    const angle = range(0, 6);
    b.beam('darkPlanks', [Math.cos(angle) * 0.38, 0.56, Math.sin(angle) * 0.38], [Math.cos(angle + 2.6) * 0.3, 0.84, Math.sin(angle + 2.6) * 0.3], 0.1);
  }
  b.add('glow', lump(3, 1, 0.3).scale(0.4, 0.2, 0.4), 0, 0.66, 0);
  for (const [x, z, radius, height] of [[0, 0, 0.34, 1.5], [0.24, 0.1, 0.21, 0.95], [-0.21, 0.15, 0.2, 1.1], [0.02, -0.25, 0.21, 0.85]]) {
    b.add('glow', new THREE.LatheGeometry([[0.5, 0], [1, 0.22], [0.72, 0.52], [0.26, 0.82], [0, 1]]
      .map(([r, h]) => new THREE.Vector2(r * radius, h * height)), 7), x, 0.62, z, range(-0.1, 0.1), 0, range(-0.1, 0.1));
  }
  b.mark('fire', 0, 0.6, 0);
  b.mark('smoke', 0, 3.6, 0);
}

/** Galerie, feu et auvent de voile rapiécée. */
function lamp(b) {
  const { range } = random(43);
  b.at(0, GALLERY, 0, 0.2, () => {
    b.cylinder('darkPlanks', [1.24, 0.78, 0.34, 12], 0, -0.17, 0);
    b.cylinder('greyPlanks', [1.3, 1.3, 0.09, 12], 0, 0.03, 0);
    const posts = 9;
    let last = null;
    for (let i = 0; i <= posts; i++) {
      const angle = (i / posts) * Math.PI * 2;
      const [x, z] = [Math.cos(angle) * 1.2, Math.sin(angle) * 1.2];
      const top = [x + range(-0.04, 0.04), 0.52 + range(-0.05, 0.05), z];
      if (i < posts) b.beam('darkPlanks', [x, 0.04, z], [top[0], top[1] + 0.07, z], 0.06);
      if (last) for (const down of [0, 0.24]) b.beam('greyPlanks', [last[0], last[1] - down, last[2]], [top[0], top[1] - down, top[2]], 0.05, 0.08);
      last = top;
    }
    brazier(b);
    // Quatre membrures d'épave portent un cône de bardeaux percé pour la fumée.
    for (let i = 0; i < 4; i++) {
      const angle = (i / 4) * Math.PI * 2 + 0.5;
      const [c, s] = [Math.cos(angle), Math.sin(angle)];
      b.beam('darkPlanks', [c * 1.04, 0.05, s * 1.04], [c * 1.16, 1.4, s * 1.16], 0.12);
      b.beam('darkPlanks', [c * 1.16, 1.36, s * 1.16], [c * 0.8, 2.72, s * 0.8], 0.11);
    }
    b.tilted([0, 2.62, 0], [0.05, 0, -0.06], () => {
      b.add('shingles', new THREE.LatheGeometry([[1.04, 0], [0.78, 0.24], [0.44, 0.7], [0.22, 0.94]]
        .map(([r, h]) => new THREE.Vector2(r, h)), 9), 0, 0, 0);
      b.add('shadow', new THREE.LatheGeometry([[0.22, 0.92], [0.42, 0.66], [0.75, 0.2], [1, -0.02]]
        .map(([r, h]) => new THREE.Vector2(r, h)), 9), 0, 0, 0);
      b.add('iron', new THREE.TorusGeometry(0.23, 0.04, 4, 9), 0, 0.94, 0, Math.PI / 2);
      for (const [angle, up, tile] of [[0.4, 0.42, 'wine'], [2.4, 0.36, 'greyPlanks'], [4.3, 0.46, 'wine']]) {
        b.at(0, up, 0, angle, () => b.box(tile, [0.42, 0.04, 0.36], 0, 0, 0.68, 0.85, 0.1, 0));
      }
    });
  });
}

/** Vergue de prise, sa voile rouge en lambeaux et deux fanaux : de loin, un navire à l'ancre. */
function falseShip(b) {
  b.at(0, 0, 0, 0.12, () => {
    const y = 4.05;
    b.beam('planks', [1.32, y - 0.3, -1.75], [1.32, y + 0.34, 1.75], 0.12);
    b.beam('darkPlanks', [0, y, 0], [1.4, y + 0.02, 0], 0.14);
    b.hang(y, () => {
      for (const [from, to, down, tile] of [[-1.5, -1, 1.25, 'redCloth'], [-0.98, -0.36, 1.6, 'linen'], [-0.32, 0.3, 1.15, 'redCloth'], [0.36, 0.96, 1.5, 'linen'], [1, 1.5, 0.95, 'redCloth']]) {
        const [a, c] = [from, to].map((z) => y + z * 0.183 - 0.05);
        b.sheet(tile, [[1.42, a - down, from + 0.08], [1.42, c - down * 0.82, to - 0.04], [1.36, c, to], [1.36, a, from]], true);
        b.sheet(tile, [[1.4, c - down * 0.82, to - 0.04], [1.4, a - down, from + 0.08], [1.34, a, from], [1.34, c, to]], true);
      }
    });
    for (const z of [-1.62, 1.62]) {
      b.line([1.34, y + z * 0.183, z], [1.36, y + z * 0.183 - 0.42, z], 0.014);
      lantern(b, 1.36, y + z * 0.183 - 0.52, z);
    }
  });
}

/** Membrures et tableau d'une coque éventrée, au pied de la tour. */
function wreck(b) {
  b.at(1.42, Y - 0.05, 1.18, 0.5, () => {
    b.beam('darkPlanks', [-1.15, 0.06, 0], [1.1, 0.02, 0], 0.18);
    for (let i = 0; i < 5; i++) {
      const x = -0.9 + i * 0.45;
      const reach = 0.62 - Math.abs(i - 1.5) * 0.07;
      for (const side of [-1, 1]) {
        const at = (share) => [x, 0.08 + share * share * (side > 0 || i % 2 ? 1.15 : 0.62), side * reach * Math.sin(share * 1.7)];
        for (const share of [0, 0.34, 0.67]) b.beam('darkPlanks', at(share), at(share + 0.335), 0.09);
      }
    }
    for (const [up, z, from, to] of [[0.17, 0.4, -1.05, 0.6], [0.34, 0.54, -1.1, 0.15], [0.17, -0.4, -1.1, 0.95]]) {
      b.beam('greyPlanks', [from, up + 0.05, z], [to, up, z], 0.05, 0.18);
    }
    b.at(-1.2, 0, 0, 0, () => {
      b.box('wine', [0.08, 0.72, 1], 0, 0.5, 0, 0, 0, 0.12);
      b.box('gold', [0.1, 0.07, 1.06], -0.05, 0.88, 0);
      for (const z of [-0.26, 0.26]) b.box('shadow', [0.1, 0.26, 0.24], 0, 0.56, z, 0, 0, 0.12);
    });
  });
}

/** La tour seule, celle qui monte pendant le chantier. */
export function lightTower(b, style) {
  b.at(-0.75, GROUND, -0.35, 0, () => {
    rocks(b, [[-0.9, 0.1, 0.65, 0.5], [0.75, 0.08, -0.85, 0.52], [-0.95, 0.12, -0.6, 0.55], [0.2, 0.06, 1.1, 0.4], [1.05, 0.06, 0.55, 0.34]], 19);
    DRUMS.forEach((piece, i) => drum(b, piece, 51 + i));
    b.at(0, 0, 0, Math.PI / 2, () => b.at(0, 0, 1.02, 0, () => doorAt(b, style, 0, { w: 0.52, h: 0.92 })));
    spiralStairs(b);
    falseShip(b);
    lamp(b);
    flagpole(b, 'pirate', -0.85, GALLERY + 0.05, -0.75, 4.6);
  });
}

export function wreckersLight(b, style) {
  lightTower(b, style);
  wreck(b);
  for (const [x, z] of [[0.75, -1.65], [1.12, -1.6]]) barrel(b, x, Y, z);
  crate(b, 1.55, Y, -1.5, 0.5, 0.3);
  crate(b, 1.5, Y + 0.48, -1.5, 0.36, 0.8);
  netHeap(b, -1.95, Y, 1.35, 0.4);
  coil(b, 0.55, Y, 1.65);
  // Bois pour nourrir le feu.
  for (const [k, up] of [[0, 0], [0.2, 0], [0.4, 0], [0.1, 0.17], [0.3, 0.17], [0.2, 0.34]]) {
    b.cylinder('planks', [0.095, 0.1, 0.85, 7], -2.05, Y + 0.1 + up, -1.7 + k, 0, 0, Math.PI / 2 + 0.03);
  }
  b.mark('stand_guard', -0.75 + 0.85, GROUND + GALLERY + 0.08, -0.35 + 0.35, 0);
  sawhorse(b, 2.15, 0.2, Math.PI / 2);
  b.route('docker', [[1.95, Y, -1.05], [1.4, Y, -0.8], [0.95, Y, -0.6]]);
}

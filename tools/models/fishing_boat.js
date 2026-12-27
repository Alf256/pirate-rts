import * as THREE from 'three';
import { Builder, grid } from './builder.js';
import { barrel, coil, lantern, pot } from './props.js';
import { gaffSail, jib, lateenSail, mast, spar } from './rigs.js';
import { sized } from './ships.js';
import { fish, netHeap } from './yards.js';

/**
 * Barques de pêche, une par camp : la chaloupe des Français, le falucho des Espagnols et la
 * pirogue à balancier des Pirates. +X vers l'avant, 0 à la ligne d'eau. Le jeu peint les voiles.
 */

/** Aussi longues que les autres modèles de navires : `ModelScale` donne la taille de chaque classe. */
const LENGTH = 1.43;
/** Le fond où marchent les pêcheurs (`FishingCrew`). */
const FLOOR = 0.33;

/**
 * Coque ouverte. `half` : sa demi-longueur ; `beam` : sa demi-largeur ; `bow` et `stern` : ce que
 * montent ses bouts ; `transom` : la demi-largeur de son tableau arrière ; `strakes` : les teintes de
 * ses virures, du bas vers le haut.
 */
function hull(b, { half, beam, side = 1.25, bow, stern, transom = 0, fullness = 2.4, strakes, rail }) {
  const width = (u) => {
    const round = beam * Math.max(0, 1 - Math.abs(u) ** fullness) ** 0.6;
    return 0.04 + (u < 0 ? Math.max(round, transom * Math.min(1, -u * 1.6)) : round);
  };
  const rim = (u) => side + (u > 0 ? bow : stern) * Math.abs(u) ** 2.6;
  const keel = (u) => -0.45 + (u > 0 ? 0.95 : transom ? 0.3 : 0.95) * Math.abs(u) ** 3.5;
  const at = (u, t, out, flank) => [
    u * half * (0.9 + 0.1 * t), keel(u) + (rim(u) - keel(u)) * t, flank * (width(u) * t ** 0.45 + out),
  ];
  for (const flank of [-1, 1]) {
    strakes.forEach((tile, i) => {
      const [low, high] = [i / strakes.length, (i + 1) / strakes.length];
      // Chaque virure recouvre un peu celle du dessous.
      b.add(tile, grid(14, 1, (s, t) => {
        const u = (s * 2 - 1) * flank;
        return [at(u, low + (high - low) * t, 0.05 * (1 - t), flank), [s * 2, (i + 1 - t) / strakes.length]];
      }));
    });
    b.add('planks', grid(14, 3, (s, t) => {
      const u = (1 - s * 2) * flank;
      return [at(u, 0.25 + 0.75 * t, -0.06, flank), [s * 2, 1 - t]];
    }));
    for (let i = 0; i < 14; i++) {
      const [from, to] = [i / 7 - 1, (i + 1) / 7 - 1];
      b.beam(rail, at(from, 1, 0, flank), at(to, 1, 0, flank), 0.15, 0.12);
    }
    for (let u = -0.7; u < 0.75; u += 0.2) b.beam('darkPlanks', at(u, 0.4, -0.1, flank), at(u, 0.97, -0.1, flank), 0.08);
  }
  if (transom) {
    b.add(strakes.at(-1), grid(2, 2, (s, t) => {
      const [x, y, z] = at(-1, t, 0, 1);
      return [[x, y, z * (1 - s * 2)], [s, 1 - t]];
    }));
  }
  // Planchers et bancs s'arrêtent au bordé.
  const inside = (u, y) => 2 * width(u) * Math.max(0, (y - keel(u)) / (rim(u) - keel(u))) ** 0.45 - 0.2;
  for (let u = -0.72; u < 0.7; u += 0.12) b.box('planks', [half * 0.115, 0.05, inside(Math.abs(u) + 0.05, FLOOR)], u * half, FLOOR, 0);
  for (const u of [-0.42, 0.08, 0.62]) b.box('planks', [0.42, 0.07, inside(Math.abs(u) + 0.05, 0.86)], u * half, 0.86, 0);
  return { width, rim, at };
}

/** Étrave ou étambot, d'un bout de quille au-dessus du plat-bord. */
const post = (b, points, thick) => points.slice(1).forEach((to, i) => spar(b, points[i], to, thick, thick * 0.9));

function rudder(b, x, height) {
  b.box('darkPlanks', [0.5, height + 0.6, 0.1], x - 0.24, height / 2 - 0.35, 0);
  b.beam('darkPlanks', [x - 0.15, height + 0.05, 0], [x + 1.3, height + 0.15, 0.1], 0.08);
}

function basketOfFish(b, x, y, z) {
  b.cylinder('straw', [0.42, 0.32, 0.45, 10], x, y + 0.22, z);
  sized(b, [x, y + 0.42, z], 0, 1.8, () => { for (const turn of [0.2, 1.4, 2.5]) fish(b, 0, 0.02 * turn, 0, turn); });
}

/** Casier à homards : une cage d'osier. */
function lobsterPot(b, x, y, z) {
  b.box('darkPlanks', [0.95, 0.06, 0.62], x, y + 0.03, z);
  for (let i = 0; i < 5; i++) b.add('straw', new THREE.TorusGeometry(0.3, 0.035, 4, 9, Math.PI), x - 0.42 + i * 0.21, y + 0.06, z, 0, Math.PI / 2, 0);
  for (const angle of [0.4, 1.1, 1.9, 2.7]) {
    const [up, out] = [y + 0.06 + 0.3 * Math.sin(angle), z + 0.3 * Math.cos(angle)];
    b.line([x - 0.44, up, out], [x + 0.44, up, out], 0.025);
  }
}

/** Français : chaloupe ventrue à tableau arrière, liston bleu, deux mâts et un foc. */
function chaloupe(b) {
  const half = 3.9;
  hull(b, {
    half, beam: 1.75, side: 1.2, bow: 0.75, stern: 0.35, transom: 1.15,
    strakes: ['darkPlanks', 'planks', 'planks', 'whiteCloth', 'blueCloth'], rail: 'planks',
  });
  post(b, [[3.5, 0.45, 0], [3.85, 1.2, 0], [3.95, 2.1, 0]], 0.13);
  rudder(b, -3.9, 1.5);
  spar(b, [3.1, 1.75, 0], [4.85, 2.35, 0], 0.11, 0.06);
  mast(b, [1.25, 0.2, 0], [1.05, 6.4, 0], 0.13);
  mast(b, [-1.05, 0.2, 0], [-1.25, 5, 0], 0.11);
  gaffSail(b, 'english', [[1, 4.3], [-0.65, 6], [1.1, 1.75], [-0.75, 1.9]], 0.3, false);
  gaffSail(b, 'english', [[-1.3, 3.6], [-2.5, 4.8], [-1.2, 1.95], [-2.5, 2.1]], 0.34, false);
  jib(b, 'english', [[1.05, 5.6], [4.7, 2.35], [1.5, 2]]);
  for (const side of [-1, 1]) b.line([1.1, 5, 0], [0.65, 1.25, side * 1.6], 0.03);
  lobsterPot(b, 0.35, FLOOR + 0.02, 0.75);
  lobsterPot(b, 0.35, FLOOR + 0.4, 0.75);
  lobsterPot(b, 0.3, FLOOR + 0.02, -0.75);
  basketOfFish(b, -0.8, FLOOR, -0.75);
  sized(b, [-3.7, 1.7, 0.75], 0, 2.2, () => lantern(b, 0, 0, 0));
}

/** Espagnols : falucho effilé à haute étrave courbe, rouge et or, voile latine et taud à l'arrière. */
function falucho(b) {
  const half = 4.2;
  const { width } = hull(b, {
    half, beam: 1.45, side: 1.1, bow: 1.1, stern: 0.9, fullness: 1.9,
    strakes: ['darkPlanks', 'darkPlanks', 'planks', 'yellowCloth', 'redCloth'], rail: 'darkPlanks',
  });
  post(b, [[3.75, 0.45, 0], [4.12, 1.4, 0], [4.25, 2.5, 0], [4, 3.05, 0]], 0.13);
  b.add('gold', new THREE.SphereGeometry(0.2, 8, 6), 3.95, 3.12, 0);
  post(b, [[-3.75, 0.45, 0], [-4.12, 1.4, 0], [-4.2, 2.3, 0]], 0.12);
  rudder(b, -4.1, 1.75);
  mast(b, [1, 0.2, 0], [1.25, 5.4, 0], 0.15);
  lateenSail(b, 'english', [[4.1, 1.9], [-1.6, 7.6], [-1.05, 2.3]], 0.3);
  // Le taud, sur ses arceaux, laisse voir l'homme de barre.
  for (const x of [-2.5, -1.35]) {
    b.add('darkPlanks', new THREE.TorusGeometry(1.15, 0.045, 5, 10, Math.PI), x, 1.35, 0, 0, Math.PI / 2, 0);
  }
  for (let i = 0; i < 6; i++) {
    b.add(i % 2 ? 'yellowCloth' : 'redCloth', grid(1, 4, (s, t) => {
      const angle = Math.PI * (0.5 + 0.16 * (i - 3 + t));
      return [[-2.6 + s * 1.35, 1.38 + 1.17 * Math.sin(angle), 1.17 * Math.cos(angle)], [s, t]];
    }));
  }
  for (const [x, z] of [[0, 0.7], [-0.45, -0.65]]) sized(b, [x, FLOOR, z], 0, 1.6, () => pot(b, 0, 0, 0, 3));
  basketOfFish(b, 2.65, FLOOR + 0.1, -0.35);
  sized(b, [0.3, FLOOR, -0.4], 0.4, 1.8, () => netHeap(b, 0, 0, 0));
  // Avirons posés sur le plat-bord.
  for (const side of [-1, 1]) spar(b, [-2.8, 1.35, side * width(0.4)], [2.6, 1.5, side * width(0.55)], 0.06, 0.05, 'planks');
}

/** Pirates : pirogue creusée dans un tronc, balancier, voile carrée en lambeaux et requin pendu. */
function piragua(b) {
  const half = 4.3;
  hull(b, {
    half, beam: 1.05, side: 1.05, bow: 0.6, stern: 0.6, fullness: 3.2,
    strakes: ['darkPlanks', 'leather', 'darkPlanks', 'leather'], rail: 'greyPlanks',
  });
  for (const end of [-1, 1]) post(b, [[end * 3.85, 0.5, 0], [end * 4.3, 1.55, 0], [end * 4.45, 2.2, 0]], 0.17);
  // Le balancier, à deux bras liés de corde.
  const out = 2.75;
  spar(b, [-2.7, 0.08, out], [0.2, 0.08, out], 0.24, 0.22, 'greyPlanks');
  spar(b, [3, 0.35, out], [0.1, 0.08, out], 0.1, 0.22, 'greyPlanks');
  for (const x of [-1.7, 1.2]) {
    spar(b, [x, 1.2, -1.1], [x, 1.25, 1.1], 0.09, 0.09);
    spar(b, [x, 1.25, 1.1], [x, 0.25, out], 0.09, 0.08);
    for (const z of [-0.95, 0.95]) b.cylinder('rope', [0.13, 0.13, 0.3, 7], x, 1.2, z, Math.PI / 2);
  }
  mast(b, [0.7, 0.2, 0], [0.55, 5.6, 0], 0.13);
  gaffSail(b, 'english', [[0.45, 3.2], [-2.4, 6], [0.6, 1.8], [-2.4, 2.1]], 0.32, true);
  b.line([0.55, 5.5, 0], [4.2, 1.9, 0], 0.03);
  // Le requin, pendu par la queue à une potence de l'avant.
  spar(b, [2.6, 0.9, -0.5], [2.6, 3, -0.5], 0.08, 0.07);
  spar(b, [2.6, 2.95, -0.5], [2.6, 2.95, -1.5], 0.07, 0.06);
  b.line([2.6, 2.95, -1.4], [2.6, 2.7, -1.4], 0.03);
  b.add('steel', new THREE.SphereGeometry(0.3, 9, 8).scale(0.8, 3, 1), 2.6, 1.8, -1.4);
  b.add('steel', new THREE.ConeGeometry(0.2, 0.5, 4).scale(0.3, 1, 1.6), 2.6, 2.65, -1.4, Math.PI);
  b.add('steel', new THREE.ConeGeometry(0.2, 0.5, 4).scale(0.3, 1, 1), 2.6, 1.95, -1.75, -1);
  // Harpons, tonneau et crâne de l'étrave.
  for (const z of [-0.25, 0.1]) {
    spar(b, [-2.6, 1.15, z], [0.2, 1.35, z + 0.1], 0.05, 0.04, 'greyPlanks');
    b.cylinder('steel', [0, 0.09, 0.4, 5], 0.4, 1.36, z + 0.11, 0, 0, -Math.PI / 2);
  }
  sized(b, [-0.6, FLOOR, 0.35], 0, 1.25, () => barrel(b, 0, 0, 0, 1));
  sized(b, [3, 0.55, 0.1], 0, 1.8, () => coil(b, 0, 0, 0));
  b.add('bone', new THREE.SphereGeometry(0.19, 8, 7), 4.5, 2.35, 0);
  b.box('bone', [0.16, 0.14, 0.2], 4.58, 2.18, 0);
  for (const side of [-1, 1]) b.add('shadow', new THREE.SphereGeometry(0.055, 5, 4), 4.66, 2.37, side * 0.08);
}

export const boats = Object.fromEntries(
  Object.entries({ french: chaloupe, spanish: falucho, pirate: piragua }).map(([name, draw]) => [`fishing_boat_${name}`, () => {
    const b = new Builder();
    sized(b, [0, 0, 0], 0, LENGTH, () => draw(b));
    return b.build(1);
  }]),
);

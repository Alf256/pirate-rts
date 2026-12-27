import * as THREE from 'three';
import { Builder, grid } from './builder.js';
import { barrel, coil, lantern, rowboat } from './props.js';
import { gaffSail, lateenSail, mast, spar } from './rigs.js';
import { sized } from './ships.js';
import { netHeap } from './yards.js';

/**
 * Barques de pêche : une coque à rames sous une voile latine pour les Français et les Espagnols,
 * une pirogue à balancier pour les Pirates. +X vers l'avant, 0 à la ligne d'eau. Le jeu peint les voiles.
 */

/** Aussi longues que les autres modèles de navires : `ModelScale` donne la taille de chaque classe. */
const LENGTH = 1.43;
/** Le fond où marchent les pêcheurs (`FishingCrew`). */
const FLOOR = 0.33;
/** La coque des canots de quai, agrandie. */
const HULL = 4.1;

/** Avec son filet et ses paniers. */
function rowingBoat(b) {
  sized(b, [0, 0.25, 0], 0, HULL, () => rowboat(b, 0, 0, 0));
  mast(b, [0.9, 0.2, 0], [0.75, 6.3, 0], 0.13);
  lateenSail(b, 'english', [[3.4, 1.9], [-1.9, 7.3], [-2.9, 1.7]], 0.3);
  b.line([0.75, 6.2, 0], [4.1, 1.5, 0], 0.03);
  sized(b, [-1.9, 0.5, 0], 0.4, 2.2, () => netHeap(b, 0, 0, 0));
  sized(b, [2.7, 0.5, 0.15], 0, 1.8, () => coil(b, 0, 0, 0));
  for (const [x, z] of [[-3.1, 0.35], [2, -0.55]]) b.cylinder('straw', [0.42, 0.32, 0.5, 10], x, 0.75, z);
  sized(b, [-4, 2.1, 0], 0, 2.4, () => lantern(b, 0, 0, 0));
  b.cylinder('darkPlanks', [0.04, 0.06, 1.5, 6], -4, 1.4, 0);
}

/**
 * Coque ouverte. `half` : sa demi-longueur ; `beam` : sa demi-largeur ; `bow` et `stern` : ce que
 * montent ses bouts ; `strakes` : les teintes de ses virures, du bas vers le haut.
 */
function hull(b, { half, beam, side, bow, stern, fullness, strakes, rail }) {
  const width = (u) => 0.04 + beam * Math.max(0, 1 - Math.abs(u) ** fullness) ** 0.6;
  const rim = (u) => side + (u > 0 ? bow : stern) * Math.abs(u) ** 2.6;
  const keel = (u) => -0.45 + 0.95 * Math.abs(u) ** 3.5;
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
  // Planchers et bancs s'arrêtent au bordé.
  const inside = (u, y) => 2 * width(u) * Math.max(0, (y - keel(u)) / (rim(u) - keel(u))) ** 0.45 - 0.2;
  for (let u = -0.72; u < 0.7; u += 0.12) b.box('planks', [half * 0.115, 0.05, inside(Math.abs(u) + 0.05, FLOOR)], u * half, FLOOR, 0);
  for (const u of [-0.42, 0.08, 0.62]) b.box('planks', [0.42, 0.07, inside(Math.abs(u) + 0.05, 0.86)], u * half, 0.86, 0);
}

/** Étrave ou étambot, d'un bout de quille au-dessus du plat-bord. */
const post = (b, points, thick) => points.slice(1).forEach((to, i) => spar(b, points[i], to, thick, thick * 0.9));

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
  Object.entries({ fishing_boat: rowingBoat, fishing_boat_pirate: piragua }).map(([name, draw]) => [name, () => {
    const b = new Builder();
    sized(b, [0, 0, 0], 0, LENGTH, () => draw(b));
    return b.build(1);
  }]),
);

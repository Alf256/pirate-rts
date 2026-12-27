import { Builder } from './builder.js';
import { coil, lantern, rowboat } from './props.js';
import { lateenSail, mast } from './rigs.js';
import { sized } from './ships.js';
import { netHeap } from './yards.js';

/**
 * Barque de pêche : une coque à rames sous une voile latine, avec son filet et ses paniers.
 * Une seule pour tous : le jeu en peint la voile aux couleurs du camp. +X vers l'avant, 0 à la ligne d'eau.
 */

/** La coque est celle des canots de quai, agrandie. */
const HULL = 4.1;
/** Aussi longue que les autres modèles de navires : `ModelScale` donne la taille de chaque classe. */
const LENGTH = 1.43;

function fishingBoat() {
  const b = new Builder();
  sized(b, [0, 0, 0], 0, LENGTH, () => drawBoat(b));
  return b.build(1);
}

function drawBoat(b) {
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

export const boats = { fishing_boat: fishingBoat };

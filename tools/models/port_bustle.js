import { pile as groundPile, worker as groundWorker } from './benches.js';
import { GROUND as COURT } from './courts.js';
import {
  barrel, crate, lampPost, sacks,
} from './props.js';
import { GROUND } from './ports.js';

/**
 * Ce qu'un port gagne en animation à chaque niveau : appontements, chalands à décharger, porteurs
 * et métiers. Tout tient sur l'eau devant le quai, à la même place pour tous les camps.
 *
 * Chacun a sa file : deux chemins ne se croisent jamais, et `port_bustle_test.gd` le vérifie.
 */
const Y = GROUND + 0.02;
/** Pont d'un chaland, à hauteur du ponton. */
const DECK = 1;
const TOWARDS_LAND = Math.PI;

/** Les postes de `benches.js` se tiennent au sol d'une cour : ceux-ci montent sur le quai. */
const onQuay = (post) => (b, ...rest) => b.at(0, GROUND - COURT, 0, 0, () => post(b, ...rest));
const worker = onQuay(groundWorker);
const pile = onQuay(groundPile);

/** Les repères d'un niveau gardent des noms à eux, à côté de ceux du port. */
export function numbered(b, level) {
  b.routes = level * 20;
  b.firstMark = level * 100;
}

/** Appontement de planches sur pieux, au niveau du quai. */
function jetty(b, [x1, x2], [z1, z2]) {
  const [width, depth, x, z] = [x2 - x1, z2 - z1, (x1 + x2) / 2, (z1 + z2) / 2];
  const count = Math.round(width / 0.32);
  for (let i = 0; i < count; i++) {
    b.box(i % 5 ? 'planks' : 'greyPlanks', [width / count - 0.02, 0.1, depth + (i % 3) * 0.05], x1 + ((i + 0.5) * width) / count, GROUND - 0.03, z);
  }
  for (const side of [-1, 1]) {
    b.box('darkPlanks', [width, 0.16, 0.12], x, GROUND - 0.16, z + side * (depth / 2 - 0.15));
    for (let i = 0; i <= 2; i++) {
      b.cylinder('darkPlanks', [0.1, 0.12, 3.3, 7], x1 + 0.2 + (i / 2) * (width - 0.3), GROUND - 1.45 + (i % 2) * 0.1, z + side * (depth / 2 + 0.06));
    }
  }
}

/** Chaland à fond plat, amarré le long du quai : le bordé, ses deux bouts relevés et son plat-bord. */
function lighter(b, x, z, length, width) {
  b.at(x, 0, z, 0, () => {
    b.box('greyPlanks', [length - 0.5, 0.08, width - 0.1], 0, DECK - 0.04, 0);
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [length - 0.4, 1.1, 0.09], 0, DECK - 0.5, side * (width / 2 - 0.03));
      b.box('planks', [length - 0.2, 0.07, 0.15], 0, DECK + 0.05, side * (width / 2 - 0.02));
      for (const end of [-1, 1]) {
        b.beam('planks', [end * (length / 2 - 0.25), DECK - 1, side * width * 0.24], [end * (length / 2 + 0.12), DECK + 0.02, side * width * 0.24], width * 0.5, 0.09);
      }
      b.cylinder('darkPlanks', [0.05, 0.05, 0.32, 6], length / 2 - 0.3, DECK + 0.16, side * (width / 2 - 0.05));
    }
  });
}

/** Planche à débarquer, du quai au chaland. */
function gangplank(b, [x, y, z], to) {
  const length = Math.hypot(to[0] - x, to[2] - z);
  b.at(x, y, z, Math.atan2(z - to[2], to[0] - x), () => {
    b.beam('planks', [0, 0, 0], [length, to[1] - y, 0], 0.5, 0.05);
    for (const share of [0.2, 0.4, 0.6, 0.8]) b.box('darkPlanks', [0.04, 0.03, 0.5], length * share, (to[1] - y) * share + 0.03, 0);
  });
}

/** Niveau 2 : on décharge aussi au second appontement, sous l'œil d'un commis. */
export function secondBerth(b) {
  b.route('docker', [[3.65, Y - 0.05, 4.62], [1.5, Y, 4.62], [0.5, Y, 4.6]]);
  worker(b, 'clerk', 2.25, 5.45);
}

/** Niveau 3 : un premier chaland le long du quai, un arrimeur, et on balaie. */
export function firstLighter(b) {
  lighter(b, 4.1, -1.5, 3.1, 1.2);
  gangplank(b, [1.68, GROUND + 0.05, -1.45], [2.85, DECK + 0.02, -1.45]);
  for (const [x, z, size, turn, up] of [[4.75, -1.85, 0.46, 0.1, 0], [4.25, -1.88, 0.42, 0.4, 0], [4.7, -1.85, 0.36, 0.5, 0.44]]) crate(b, x, DECK + up, z, size, turn);
  barrel(b, 3.75, DECK, -1.9, 0.9);
  b.route('docker', [[4.2, DECK, -1.4], [2.85, DECK + 0.04, -1.45], [1.68, Y + 0.06, -1.45], [0.55, Y, -1.4]]);
  b.at(5.15, DECK - Y, -1.35, 0, () => worker(b, 'stacker', 0, 0, Math.PI / 2));
  for (const [x, z, size, turn, up] of [[0.05, -1.1, 0.46, 0.15, 0], [0.02, -1.65, 0.42, 0.7, 0], [0.05, -1.15, 0.36, 0.5, 0.45]]) crate(b, x, Y + up, z, size, turn);
  worker(b, 'sweeper', -1.1, -0.8, 0.3);
}

/** Niveau 4 : un troisième appontement, où l'on roule les barriques et où l'on empile. */
export function thirdBerth(b) {
  jetty(b, [1.75, 5.2], [-4.45, -2.98]);
  b.route('docker', [[4.4, Y - 0.05, -3.35], [1.9, Y - 0.05, -3.35], [1.5, Y, -3.4], [0.3, Y, -3.5]]);
  for (const [x, z, up] of [[4.9, -4.1, 0], [4.55, -4.2, 0], [4.72, -4.12, 0.52]]) barrel(b, x, GROUND + 0.03 + up, z, 0.95);
  worker(b, 'cooper', 3.65, -4.05);
  pile(b, 2.12, -4.05, 0);
  // Au bout du ponton, un second pêcheur et des paniers de poisson.
  b.mark('stand_fisher', 5.5, DECK + 0.05, 2.35, TOWARDS_LAND + 0.2);
}

/** Niveau 5 : un second chaland, d'autres bras, et l'on commerce jusque sur le quai. */
export function secondLighter(b) {
  lighter(b, 3.8, -5.15, 3.2, 1.15);
  gangplank(b, [3.05, DECK + 0.02, -5.0], [3.05, GROUND + 0.04, -4.35]);
  sacks(b, 4.35, DECK, -5.5, 0.1);
  barrel(b, 5.05, DECK, -5.4, 0.9);
  crate(b, 3.5, DECK, -5.5, 0.44, 0.3);
  b.route('docker', [[4.1, DECK, -5.0], [3.05, DECK + 0.04, -5.0], [3.05, Y + 0.04, -4.35], [3.05, Y, -3.95]]);
  b.at(4.75, DECK - Y, -4.95, 0, () => worker(b, 'stacker', 0, 0, Math.PI / 2));
  lampPost(b, 5.05, GROUND, -3.05, 2.4);
  worker(b, 'merchant', 4.88, -3.45, TOWARDS_LAND);
  worker(b, 'guard', 1.5, -0.9, 0);
}

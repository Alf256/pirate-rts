import { Builder } from './builder.js';
import { coil, lantern } from './props.js';
import { FACTIONS } from './textures.js';
import { scan } from './scans.js';

/**
 * Ce qui donne à une charrette les couleurs de son camp : ridelles peintes, ferrures, bâche
 * roulée, blason à l'arrière, et de quoi faire la route. Cotes de `cart.glb`, comme dans
 * `cart_loads.js` : l'essieu à l'origine, l'avant vers +X.
 */
const PAINTS = {
  english: ['redCloth', 'pale'], french: ['blueCloth', 'gold'], spanish: ['yellowCloth', 'redCloth'],
  pirate: ['darkCloth', 'redCloth'],
};
/** Face extérieure des ridelles et du hayon, puis haut des montants. */
const SIDE = 0.7;
const [BACK, FRONT] = [-1.04, 0.93];
const TOP = 1.45;

function dress(b, faction) {
  const [main, trim] = PAINTS[faction];
  const [length, middle] = [FRONT - BACK, (FRONT + BACK) / 2];
  for (const side of [-1, 1]) {
    const z = side * (SIDE + 0.02);
    b.box(main, [length, 0.24, 0.035], middle, 1.27, z);
    for (const y of [1.14, 1.4]) b.box(trim, [length, 0.035, 0.045], middle, y, z);
    b.box('planks', [length + 0.08, 0.06, 0.13], middle, TOP + 0.03, side * SIDE);
    for (const x of [-0.98, -0.08, 0.8]) {
      b.box('iron', [0.07, 0.98, 0.03], x, 0.98, side * (SIDE + 0.045));
      for (const y of [0.62, 0.9, 1.27]) b.box('steel', [0.04, 0.04, 0.03], x, y, side * (SIDE + 0.06));
    }
    // Bout ferré des brancards, là où `cart.gdshader` les monte.
    b.box('iron', [0.2, 0.12, 0.09], 2.36, 0.88, side * 0.51);
  }
  // Hayon : le blason du camp entre deux pentures.
  b.box('planks', [0.13, 0.06, SIDE * 2 + 0.13], BACK, TOP + 0.03, 0);
  b.box(main, [0.035, 0.24, SIDE * 2], BACK - 0.02, 1.27, 0);
  b.at(BACK - 0.05, 0, 0, -Math.PI / 2, () => b.picture('banner', faction, 0.5, 0.72, 0, 1.0, 0));
  for (const z of [-0.5, 0.5]) b.box('iron', [0.03, 0.8, 0.07], BACK - 0.045, 1, z);
  // Bâche roulée et sanglée sur l'avant.
  b.cylinder(main, [0.12, 0.12, 1.3, 9], FRONT + 0.1, 1.42, 0, Math.PI / 2);
  for (const z of [-0.4, 0, 0.4]) b.cylinder('leather', [0.13, 0.13, 0.06, 9], FRONT + 0.1, 1.42, z, Math.PI / 2);
  // Sa lanterne, son seau et sa corde.
  b.beam('iron', [BACK, 1.45, SIDE], [BACK - 0.2, 1.62, SIDE], 0.03);
  lantern(b, BACK - 0.2, 1.42, SIDE);
  scan(b, 'bucket', -0.85, 0.22, -0.3, 0.4, 0.75);
  b.at(0.56, 0.99, SIDE + 0.07, 0, () => b.tilted([0, 0, 0], [Math.PI / 2, 0, 0], () => coil(b, 0, 0, 0, 0.8)));
}

export const cartDresses = Object.fromEntries(FACTIONS.map((faction) => [`cart_dress_${faction}`, () => {
  const b = new Builder();
  dress(b, faction);
  return b.build(1);
}]));

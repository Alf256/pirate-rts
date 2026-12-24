import { Builder } from './builder.js';
import { barrel, crate, GROUND, house, SCALE, STYLES, tower } from './ports.js';

/** Bâtiments ajoutés à côté d'un port. +X regarde la mer, comme lui. */
function platform(b, style, width, depth) {
  b.box(style.ground, [width, 4.6, depth], 0, GROUND - 2.3, 0);
  b.box('sand', [width - 0.3, 0.04, depth - 0.3], 0, GROUND + 0.01, 0);
}

function warehouse(b, style) {
  platform(b, style, 5.4, 3.8);
  house(b, style, [-0.6, 0], { w: 3.6, h: 1.7, d: 2.5 }, { chimney: false });
  // Marchandises qui attendent dehors.
  crate(b, 1.9, GROUND, -1, 0.62, 0.2);
  crate(b, 2, GROUND, -0.25, 0.55, 0.5);
  crate(b, 1.9, GROUND + 0.62, -0.9, 0.45, 0.7);
  for (const z of [0.5, 1, 1.45]) barrel(b, 2, GROUND, z);
}

/** Coque en construction sur sa cale, l'avant vers la mer. */
function shipyard(b, style) {
  platform(b, style, 7, 3.8);
  for (const x of [-1.6, 0, 1.6]) b.box('darkPlanks', [0.3, 0.5, 1.5], x, GROUND + 0.25, 0.3);
  b.box('planks', [5, 0.2, 0.22], 0, GROUND + 0.6, 0.3);
  const ribs = 9;
  for (let i = 0; i < ribs; i++) {
    const place = i / (ribs - 1);
    const x = -2.3 + place * 4.4;
    const half = 0.95 * Math.sqrt(Math.max(1 - (place * 2 - 1) ** 4, 0.12));
    for (const side of [-1, 1]) {
      b.line([x, GROUND + 0.65, 0.3], [x, GROUND + 1, 0.3 + side * half * 0.8], 0.07);
      b.line([x, GROUND + 1, 0.3 + side * half * 0.8], [x, GROUND + 2, 0.3 + side * half], 0.07);
      // Bordage posé seulement sur l'arrière : le chantier avance.
      if (i < 5) {
        for (const y of [1.1, 1.38, 1.66]) {
          b.box('planks', [0.6, 0.26, 0.08], x + 0.27, GROUND + y, 0.3 + side * half * 0.95);
        }
      }
    }
  }
  b.line([2.1, GROUND + 0.65, 0.3], [2.8, GROUND + 2.1, 0.3], 0.09);
  // Grue et réserve de planches.
  b.cylinder('darkPlanks', [0.1, 0.13, 3, 6], -2.9, GROUND + 1.5, -1.4);
  b.cylinder('darkPlanks', [0.07, 0.09, 2.6, 6], -2, GROUND + 2.9, -1.1, 0, 0, -1.1);
  for (let i = 0; i < 4; i++) {
    b.box('planks', [2.4, 0.12, 0.3], 1.4, GROUND + 0.08 + (i >> 1) * 0.13, -1.5 + (i % 2) * 0.33);
  }
  b.box(style.banner, [0.06, 0.9, 0.6], -2.9, GROUND + 2.4, -1.4);
}

function watchtower(b, style, faction) {
  platform(b, style, 3.9, 3.9);
  tower(b, faction, style, [0, 0], faction !== 'french');
}

/** Maisons de la ville, posées à même le sol, qui commence à GROUND. */
function townHouse(b, style, faction, size) {
  b.at(0, -GROUND, 0, 0, () => {
    house(b, style, [0, 0], size, { hipped: faction === 'french' || faction === 'spanish' });
  });
}

const cottage = (b, style, faction) => townHouse(b, style, faction, { w: 3, h: 1.9, d: 2.1 });
const manor = (b, style, faction) => townHouse(b, style, faction, { w: 4, h: 2.3, d: 2.4 });

const KINDS = { warehouse, shipyard, tower: watchtower, cottage, manor };

export const buildings = Object.fromEntries(
  Object.entries(KINDS).flatMap(([kind, draw]) => Object.keys(STYLES).map((faction) => [
    `building_${kind}_${faction}`,
    () => {
      const b = new Builder();
      draw(b, STYLES[faction], faction);
      return b.build(SCALE);
    },
  ])),
);

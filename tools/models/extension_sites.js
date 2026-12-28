import { bakehouse, OVENS } from './bakeries.js';
import { mill, SIZES } from './farm_mills.js';
import { STYLES } from './houses.js';
import { atWorks, drawWorks, SPREAD } from './indigo_works.js';
import { SCALE } from './ports.js';
import { DEPTH, piles, PLACES, reserve, WIDTH } from './reserves.js';
import { carpentry } from './carpentries.js';
import { outpost } from './runners.js';
import { school } from './schools.js';
import { atNursery, atSaw, nursery, waterSaw } from './sawmill_extensions.js';
import { footings, layered, scaffold, stakes, supplies } from './worksite_parts.js';

/**
 * Chantiers des extensions d'une exploitation, aux quatre stades de `worksites.js`. Chacun est
 * dans le repère de l'extension finie de niveau 1, qui monte peu à peu.
 */

const FACTIONS = ['french', 'spanish', 'pirate'];

/**
 * `cuts` : hauteur de l'ouvrage aux trois derniers stades. `frame` : ses échafaudages.
 * `supply` : où sont posés ses matériaux.
 */
function risingExtension({ at = (b, draw) => draw(), size: [w, d], cuts, draw, frame, supply }, scale = SCALE) {
  const rising = (height) => (b) => b.below(height, () => at(b, () => draw(b)));
  return layered({
    '1_1': (b) => at(b, () => stakes(b, w, d)),
    '1_2': (b) => at(b, () => footings(b, w, d)),
    '1_4': (b) => at(b, () => supplies(b, ...supply)),
    '2_2': rising(cuts[0]),
    '3_3': rising(cuts[1]),
    '4_4': rising(cuts[2]),
    '2_4': (b) => at(b, () => frame(b)),
  }, scale);
}

/** Les ailes ne se posent qu'à la fin. */
function millSite(style) {
  const { height, radius } = SIZES[0];
  const side = radius * 2;
  return risingExtension({
    size: [side, side],
    cuts: style.faction === 'pirate' ? [height * 0.42, height * 0.72, height + 0.2] : [height * 0.3, height * 0.68, height + 0.12],
    draw: (b) => mill(b, style, 1),
    frame: (b) => {
      for (const turn of [-Math.PI / 2, Math.PI / 2]) {
        b.at(0, 0, 0, turn, () => b.at(0, 0, radius, 0, () => scaffold(b, side, height - 0.4, { hasLadder: turn > 0, reach: 0.4 })));
      }
    },
    // Derrière : les ouvriers se tiennent devant.
    supply: [0.1, 0, -radius - 1.05, 0],
  });
}

/** Le four monte avec l'abri de sa table. */
function bakerySite() {
  const { radius, tall } = OVENS[0];
  const rising = (height) => (b) => b.below(height, () => bakehouse(b, 1, true));
  return layered({
    '1_1': (b) => b.at(-0.15, 0, -0.95, 0, () => stakes(b, 3.3, 1.5)),
    '1_2': (b) => b.at(-0.15, 0, -0.95, 0, () => footings(b, 3.3, 1.5)),
    '1_4': (b) => supplies(b, -1.7, 0, 0.75),
    '2_2': rising(0.62),
    '3_3': rising(1.1),
    '4_4': rising(1.7),
    '2_4': (b) => b.at(OVENS[0].x + radius, 0, OVENS[0].z, Math.PI / 2, () => scaffold(b, radius * 2, tall + 0.2, { reach: 0.42 })),
  }, SCALE);
}

function reserveSite(style, load) {
  const [x, z] = PLACES[load];
  const at = (b, draw) => b.at(x, 0, z, 0, draw);
  const cuts = load === 'food' ? [0.8, 1.6, 2.05] : [0.62, 1.32, 1.7];
  const rising = (height) => (b) => b.below(height, () => reserve(b, style, load, true));
  const frame = (b) => at(b, () => b.at(WIDTH / 2, 0, 0, Math.PI / 2, () => scaffold(b, DEPTH, 1.4, { reach: 0.4 })));
  // Une réserve de pêcheur est au bord de l'eau : ses pieux tiennent lieu de fondations.
  const ground = load === 'fish' ? { '1_4': (b) => at(b, () => piles(b)) } : {
    '1_1': (b) => at(b, () => stakes(b, WIDTH, DEPTH)),
    '1_2': (b) => at(b, () => footings(b, WIDTH, DEPTH)),
    '1_4': (b) => at(b, () => supplies(b, -0.1, 0, DEPTH / 2 + 0.6)),
  };
  return layered({
    ...ground, '2_2': rising(cuts[0]), '3_3': rising(cuts[1]), '4_4': rising(cuts[2]), '2_4': frame,
  }, SCALE);
}

/** Les cuves montent, vides ; ni plants ni toiles avant la fin. */
function indigoSite() {
  return risingExtension({
    at: atWorks,
    size: [4, 1.8],
    cuts: [0.3, 0.68, 1.06],
    draw: (b) => drawWorks(b, 1, true),
    frame: (b) => b.at(-2.35, 0, -0.75, -Math.PI / 2, () => scaffold(b, 1.5, 1.05, { reach: 0.4 })),
    supply: [0.2, 0, 1, 0],
  }, SCALE * SPREAD);
}

/** La roue et la lame ne se posent qu'à la fin. */
function sawSite(style) {
  return risingExtension({
    at: atSaw,
    size: [2.6, 1.9],
    cuts: [0.45, 0.95, 1.45],
    draw: (b) => waterSaw(b, style, 1),
    frame: (b) => b.at(-0.95, 0, -0.95, -Math.PI / 2, () => scaffold(b, 1.1, 1.3, { reach: 0.4 })),
    supply: [-1.2, 0, 0.75, Math.PI / 2],
  });
}

/** Le terrain se borde, se remplit de terre, puis se plante. Ses matériaux laissent la place des niveaux suivants. */
function nurserySite(style) {
  const at = (stage) => (b) => atNursery(b, () => nursery(b, style, 1, stage));
  return layered({
    '1_1': (b) => atNursery(b, () => stakes(b, 2.8, 1.3)),
    '1_4': (b) => atNursery(b, () => supplies(b, 3.25, 0, 0.1, -Math.PI / 2)),
    '2_2': at(2),
    '3_3': at(3),
    '4_4': at(4),
  }, SCALE);
}

/** La charpenterie monte avec son atelier : la maison, puis le séchoir, puis les fermes assemblées. */
function carpentrySite() {
  return risingExtension({
    size: [4.4, 3.8],
    cuts: [1.3, 2.2, 3.4],
    draw: (b) => carpentry(b, 1),
    frame: (b) => b.at(-2.0, 0, -0.9, 0, () => scaffold(b, 1.75, 1.5, { reach: 0.4 })),
    supply: [-1.2, 0, 1.6, 0],
  });
}

/** Le poste des coureurs des bois monte avec sa cabane de rondins, puis son toit et sa cheminée. */
function runnersSite() {
  const cabin = (b, draw) => b.at(-1.15, 0, -0.75, 0, draw);
  const rising = (height) => (b) => b.below(height, () => outpost(b, 1));
  return layered({
    '1_1': (b) => cabin(b, () => stakes(b, 2.9, 1.9)),
    '1_2': (b) => cabin(b, () => footings(b, 2.9, 1.9)),
    '1_4': (b) => supplies(b, 1.3, 0, -0.4, Math.PI / 2),
    '2_2': rising(0.55),
    '3_3': rising(1.12),
    '4_4': rising(1.75),
    '2_4': (b) => cabin(b, () => b.at(0, 0, -0.85, Math.PI, () => scaffold(b, 2.5, 1.4, { reach: 0.4 }))),
  }, SCALE);
}

/** L'école monte avec son mât : maison, puis clocheton, puis le mât d'exercice et ses vergues. */
function schoolSite() {
  return risingExtension({
    size: [5.3, 4.2],
    cuts: [1.3, 2.9, 4.9],
    draw: (b) => school(b, 1),
    frame: (b) => b.at(-2.4, 0, -0.75, -Math.PI / 2, () => scaffold(b, 1.75, 1.5, { reach: 0.4 })),
    supply: [-0.3, 0, 2.7, 0],
  });
}

/** Les gisements de roche, les épices et les fourrures ont la même réserve vide. */
const RESERVES = { food: 'food', yard: 'stone', wood: 'wood', fish: 'fish' };

export const extensionSites = {
  site_indigo_works: indigoSite,
  site_bakery: bakerySite,
  site_school: schoolSite,
  site_carpentry: carpentrySite,
  site_runners: runnersSite,
  ...Object.fromEntries(FACTIONS.flatMap((faction) => [
    [`site_farm_mill_${faction}`, () => millSite(STYLES[faction])],
    [`site_water_saw_${faction}`, () => sawSite(STYLES[faction])],
    [`site_nursery_${faction}`, () => nurserySite(STYLES[faction])],
    ...Object.entries(RESERVES).map(([title, load]) => [
      `site_reserve_${title}_${faction}`, () => reserveSite(STYLES[faction], load),
    ]),
  ])),
};

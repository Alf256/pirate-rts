import {
  addYards, figurehead, gaffSail, gaffTopsail, jib, lateenSail, mast, shrouds, spar,
} from './rigs.js';
import { sternGalleries } from './galleries.js';
import {
  addCasks, addHarpoonGun, addTryworks, addWhaleboats,
} from './whaling.js';

/**
 * Plan de chaque navire : la coque libre dont il part, comment on la refaçonne, son
 * gréement et ce qu'il porte. `stormJib` : coins [x, y] de la voile des voiles renforcées,
 * que le jeu ajoute ; `hold` : place [x, z] des caisses d'une cargaison ; `helm` : place [x, z]
 * du capitaine, derrière une roue, ou à droite d'une barre franche si `hasTiller`. Cotes en mètres : +X vers l'avant, 0 au niveau de la
 * quille d'origine.
 */

/** Une vergue : ses deux bouts, de bâbord à tribord. */
const yard = (x, y, half, brace = 0, z = 0) => [[x - brace, y, z - half], [x + brace, y, z + half]];

const GALLEON_IMAGE = 'galleon';

/** Coque commune des petits navires, dont chacun a son gréement à lui. */
const SMALL_HULL = {
  source: 'dutch_ship_medium',
  image: GALLEON_IMAGE,
  hasOwnRig: true,
  isStaffDrawn: true,
  gun: 0.75,
  water: -0.25,
  share: 0.85,
  staff: [-10.3, 7.8],
  bower: [6.6, 2],
  guns: [[-5.2, 1.6], [-2.6, 1.32], [0.4, 1.22], [3.4, 1.28]],
  crew: [[-8.8, 0], [-7.2, 0.8], [-6.6, -0.9], [-3.6, 1], [1.6, 1.4], [2.4, -1.4], [5.4, -0.9]],
  scale: 0.9,
  helm: [-7.15, 0.5],
  hasTiller: true,
  deckGuns: [-1.6, 2.2],
  gear: 2,
  lanterns: { stern: null, sides: [-6.6, 5.2] },
};
/** Hauteurs entre lesquelles on abaisse ses gaillards. */
const SMALL_SHEER = { from: 1.75, cap: 8 };

/** Un plan par type de navire. `stretch` : hauteur et largeur, pour la silhouette. */
export const PLANS = {
  // Galion : le plus haut et le plus large.
  galleon: {
    stormJib: [[20.2, 9.1], [10.5, 22.9], [12.1, 8.7]],
    hold: [2.1, 1.0],
    source: 'dutch_ship_large_01',
    image: GALLEON_IMAGE,
    stretch: [1.14, 1.3],
    size: [-13.8, 20.4],
    middle: 0.7,
    water: 0.55,
    share: 0.85,
    rope: 0.02,
    ropeShare: 0.75,
    yards: {
      main: yard(-0.55, 12.9, 4.1, 1.05, 0.03),
      mainTop: yard(-0.77, 22.85, 3, 0.8, 0.1),
      fore: yard(10.34, 9.35, 3.6, 0.95, 0.02),
      foreTop: yard(10.5, 19.15, 2.95, 0.8, -0.1),
    },
    sails: [['main', 7.7], ['mainTop', 'main'], ['fore', 6.4], ['foreTop', 'fore']],
    lateen: [[-12.7, 20.7, 0.35], [-5.1, 10.7, 0.35], [-12.3, 10.6, 0.7]],
    heads: { main: [-0.8, 30], fore: [10.35, 21.9], mizzen: [-8.7, 19] },
    staff: [-13.65, 14.3],
    bower: [10.6, 4.6],
    guns: [[-5.55, 3.7], [-3.1, 3.47], [-1.1, 3.25], [1.4, 3.13], [3.87, 3.1], [6.4, 3.13], [8.7, 3.3],
      [-4.45, 2.2], [-2.1, 1.98], [0.3, 1.9], [2.7, 1.9], [5.2, 1.95], [7.5, 2.1]],
    crew: [[-10.6, 0.9], [-7, -1.2], [-3.4, -1.5], [2.6, 1.9], [3.4, -2], [7.2, -1.4], [9.2, 1.1]],
    scale: 1,
    helm: [-7.6, 0],
    deckGuns: [-0.2, 6.4],
    lanterns: { stern: null, sides: [-9, 7.4] },
  },
  // Frégate : longue et basse, trois mâts à trois étages de voiles très gonflées, et deux
  // voiles carrées sur un petit mât au bout du beaupré.
  frigate: {
    stormJib: [[19.6, 9.9], [9.9, 24.4], [11.1, 8.7]],
    hold: [1.3, 1.4],
    source: 'ship_pinnace',
    image: 'pinnace',
    size: [-18.9, 20.9],
    middle: -0.25,
    water: 0.45,
    share: 0.6,
    rope: 0.02,
    ropeShare: 0.5,
    bowsprit: [12.2, 0.24],
    full: 1.45,
    yards: {
      main: yard(-1.42, 11.55, 4.65),
      mainTop: yard(-1.28, 18.2, 3.8),
      mainHigh: yard(-1.5, 23.9, 2.75),
      fore: yard(9.47, 10.75, 4.05),
      foreTop: yard(9.74, 16.7, 3.45),
      foreHigh: yard(9.72, 20.65, 2.45),
      mizzen: yard(-11.3, 12.05, 3.85),
      mizzenTop: yard(-11.22, 17.75, 3.3),
      mizzenHigh: yard(-11.4, 21.55, 2.35),
      sprit: yard(20.2, 13.2, 2.5),
      spritTop: yard(20.2, 16.6, 1.9),
    },
    sails: [['main', 7.6], ['mainTop', 'main'], ['mainHigh', 'mainTop'], ['fore', 7.6], ['foreTop', 'fore'],
      ['foreHigh', 'foreTop'], ['mizzenTop', 'mizzen'], ['mizzenHigh', 'mizzenTop'],
      ['sprit', 9.9], ['spritTop', 'sprit']],
    marked: ['mainTop', 'foreTop', 'mizzenTop'],
    draw(b, faction, rail) {
      const { sprit, spritTop } = this.yards;
      mast(b, [19.7, 9.5, 0], [19.9, 18, 0], 0.16);
      addYards(b, { sprit, spritTop });
      b.flag(faction, 19.9, 18, 0, 2.6, 1.7, Math.PI - 0.5);
      jib(b, faction, [[9.9, 19.6], [19.2, 9.7], [14, 8.6]]);
      gaffSail(b, faction, [[-11.7, 11.3], [-17.6, 14.5], [-11.7, 8.5], [-19, 9.1]], 0.24, false);
      // Haubans, et étais d'un mât à l'autre.
      shrouds(b, rail, [-1.6, 3, 0], [-1.6, 25, 0], 0.55, [-0.4, -1.3, -2.2, -3.1]);
      shrouds(b, rail, [9.2, 4, 0], [9.6, 22, 0], 0.5, [-0.4, -1.2, -2]);
      shrouds(b, rail, [-11.2, 6, 0], [-11.4, 22, 0], 0.5, [-0.4, -1.1, -1.8]);
      for (const [from, to] of [
        [[-1.6, 25], [9.4, 14.4]], [[-1.7, 29], [9.6, 21.6]], [[-11.4, 21.8], [-1.7, 15.2]],
        [[9.6, 24.6], [19.9, 17.6]], [[19.9, 17], [9.5, 14.6]],
      ]) b.line([...from, 0], [...to, 0], 0.045);
      figurehead(b, [16.6, 4.7], 1.25);
    },
    heads: { main: [-1.66, 30], fore: [9.5, 22.55], mizzen: [-11.45, 23.35] },
    staff: [-18.75, 14.3],
    bower: [11.8, 4.6],
    guns: [[-11.66, 4.17], [-8.85, 3.85], [-5.97, 3.63], [-3.1, 3.44], [-0.22, 3.41], [2.4, 3.39], [4.9, 3.36],
      [7.43, 3.36], [10, 3.44], [-10.34, 2.29], [-1.64, 1.75], [6.19, 1.78]],
    crew: [[-15, 1.2], [-9.6, 1.6], [-4.6, 1.5], [1.6, 2.4], [2.6, -2.5], [6.8, -1.8], [10.8, 1.5]],
    scale: 1,
    helm: [-10.15, 0],
    deckGuns: [-7, 5.6],
    lanterns: { stern: null, sides: [-12, 8.6] },
  },
  // Brigantin : petit, deux mâts, une grande voile à l'arrière du second.
  brig: {
    stormJib: [[13.6, 6.1], [6.5, 16.8], [7.2, 5.7]],
    hold: [0.6, 0.9],
    source: 'dutch_ship_medium',
    image: GALLEON_IMAGE,
    isKept: ({ box }) => box.max.x > -3.4,
    stretch: [0.95, 0.88],
    size: [-10, 13.75],
    middle: -0.3,
    gun: 0.75,
    water: -0.25,
    share: 1,
    rope: 0.012,
    ropeShare: 0.6,
    yards: {
      main: yard(-0.03, 8.62, 3.35, 0.86, -0.14),
      mainTop: yard(-0.8, 16.72, 2.42, 0.62),
      fore: yard(6.6, 7.7, 2.9, 0.75),
      foreTop: yard(6.7, 15.68, 2.4, 0.62, -0.1),
    },
    sails: [['main', 5], ['mainTop', 'main'], ['fore', 5.2], ['foreTop', 'fore']],
    lateen: [[-7.8, 14.6, 0.3], [-1.4, 6.2, 0.3], [-9.2, 5.6, 0.6]],
    heads: { main: [-1.06, 22.5], fore: [6.42, 17.95] },
    staff: [-9.95, 9.45],
    bower: [7, 2.6],
    guns: [[-5.8, 1.75], [-4.2, 1.5], [-2.6, 1.32], [-1, 1.25], [0.7, 1.22], [2.4, 1.22], [4.1, 1.3], [5.6, 1.5]],
    crew: [[-8.8, 0], [-7.2, 0.8], [-6.6, -0.9], [-3.6, 1], [1.6, 1.5], [2.4, -1.5], [5.4, -0.9]],
    scale: 0.72,
    helm: [-7.15, 0],
    deckGuns: [-4.6, 3.2],
    gear: 3,
    lanterns: { stern: null, sides: [-6.6, 5.2] },
  },
  // Vaisseau de ligne : la coque de la frégate, à la muraille relevée pour trois rangées de
  // canons, la poupe haute à galeries, des hunes rondes, une latine et des voiles d'étai.
  shipOfTheLine: {
    stormJib: [[19.6, 12.4], [9.9, 26.4], [11.3, 11.4]],
    hold: [1.3, 1.4],
    source: 'ship_pinnace',
    image: 'pinnace',
    paint: 'line',
    raise: { from: 4, over: 0.45, by: 2.4, sheer: 0.005, poop: [-12.5, -17, 1.3] },
    stretch: [1, 1.14],
    size: [-18.9, 20.9],
    middle: -0.25,
    water: 0.75,
    share: 0.6,
    rope: 0.02,
    ropeShare: 0.5,
    bowsprit: [12.2, 0.24],
    full: 1.3,
    yards: {
      main: yard(-1.42, 11.55, 4.65),
      mainTop: yard(-1.28, 18.2, 3.8),
      mainHigh: yard(-1.5, 23.9, 2.75),
      fore: yard(9.47, 10.75, 4.05),
      foreTop: yard(9.74, 16.7, 3.45),
      foreHigh: yard(9.72, 20.65, 2.45),
      mizzen: yard(-11.3, 12.05, 3.85),
      mizzenTop: yard(-11.22, 17.75, 3.3),
      mizzenHigh: yard(-11.4, 21.55, 2.35),
      sprit: yard(20.1, 12.6, 2),
      spritTop: yard(20.1, 15.4, 1.5),
    },
    sails: [['main', 9.6], ['mainTop', 'main'], ['mainHigh', 'mainTop'], ['fore', 9.6], ['foreTop', 'fore'],
      ['foreHigh', 'foreTop'], ['mizzenTop', 'mizzen'], ['mizzenHigh', 'mizzenTop'],
      ['sprit', 12.4], ['spritTop', 'sprit']],
    marked: ['main', 'mainTop', 'foreTop', 'mizzenTop'],
    draw(b, faction, rail) {
      const { sprit, spritTop } = this.yards;
      mast(b, [19.7, 12, 0], [19.9, 19.2, 0], 0.16);
      addYards(b, { sprit, spritTop });
      b.flag(faction, 19.9, 19.2, 0, 2.6, 1.7, Math.PI - 0.5);
      jib(b, faction, [[9.9, 22], [18.9, 12], [13.4, 10.9]]);
      // Voiles d'étai entre les mâts, et latine d'artimon.
      jib(b, faction, [[1.9, 20.6], [8.7, 14.2], [2.6, 13.4]]);
      jib(b, faction, [[-8.6, 19.4], [-2.6, 14.4], [-8, 13.2]]);
      lateenSail(b, faction, [[-7.4, 11.6], [-17.4, 20.2], [-18, 12.4]], 0.24);
      shrouds(b, rail, [-1.6, 3, 0], [-1.6, 27.4, 0], 0.55, [-0.4, -1.3, -2.2, -3.1]);
      shrouds(b, rail, [9.2, 4, 0], [9.6, 24.4, 0], 0.5, [-0.4, -1.2, -2]);
      shrouds(b, rail, [-11.2, 6, 0], [-11.4, 24.4, 0], 0.5, [-0.4, -1.1, -1.8]);
      // Hunes rondes.
      for (const [x, y] of [[-1.7, 17.5], [9.35, 15], [-11.3, 16.6]]) {
        b.cylinder('darkPlanks', [1.25, 0.85, 0.8, 14], x, y, 0);
        b.cylinder('planks', [1.32, 1.32, 0.14, 14], x, y + 0.42, 0);
      }
      sternGalleries(b);
      figurehead(b, [16.6, 7], 1.25);
    },
    heads: { main: [-1.66, 30], fore: [9.5, 22.55], mizzen: [-11.45, 23.35] },
    staff: [-18.75, 14.3],
    bower: [11.8, 5.2],
    // Trois rangées ; celle du haut s'arrête au passavant, où la muraille est ouverte.
    guns: [[2.5, -12.1, 10], [4, -13.2, 10], [5.55, -12.1, 11]].flatMap(([height, aft, fore]) => (
      Array.from({ length: Math.floor((fore - aft) / 2.1 + 1.01) }, (_, i) => aft + i * 2.1)
        .filter((x) => height < 5 || x < -1 || x > 2)
        .map((x) => [x, height + 0.0055 * x * x]))),
    crew: [[-15, 1.2], [-9.6, 1.6], [-4.6, 1.5], [1.6, 2.4], [2.6, -2.5], [6.8, -1.8], [10.8, 1.5]],
    scale: 0.82,
    helm: [-10.15, 0],
    deckGuns: [-7, 5.6],
    lanterns: { stern: [-18.7, 14.2], sides: [-14.6, -6, 8.6] },
  },
  // Baleinier : ventru et ras, trois mâts, ses chaloupes pendues aux flancs.
  whaler: {
    stormJib: [[16.1, 6.2], [10.4, 18.6], [11.4, 5.8]],
    hold: [-1.4, 1.4],
    source: 'dutch_ship_large_02',
    image: GALLEON_IMAGE,
    // Une corne remplace la longue antenne de l'artimon.
    isKept: ({ box: { min, max } }) => max.x - min.x < 3 || (max.x > -2 && min.x > -6),
    sheer: { from: 2.2, cap: 10, shares: [[-13, 0.62], [-6, 0.66], [-1, 0.86], [1, 1], [5, 1], [8, 0.86], [12, 0.84]] },
    beak: [11.2, 0.55],
    size: [-13.9, 16.4],
    middle: 0.6,
    water: 0.3,
    share: 0.7,
    rope: 0.016,
    ropeShare: 0.75,
    yards: {
      main: yard(-0.55, 12.95, 4.1, 1.05, 0.03),
      mainTop: yard(-0.77, 22.93, 3, 0.8, 0.1),
      fore: yard(10.36, 9.41, 3.6, 0.95, 0.02),
      foreTop: yard(10.52, 19.2, 2.95, 0.8, -0.1),
    },
    sails: [['main', 7.6], ['mainTop', 'main'], ['fore', 6], ['foreTop', 'fore']],
    draw(b, faction) {
      gaffSail(b, faction, [[-8.5, 9.6], [-13.4, 13], [-8.2, 6.1], [-14, 6.6]], 0.26, false);
    },
    fit(b, rail, floor) {
      const on = (x, z = 0) => [x, floor(x, z), z];
      addWhaleboats(b, rail, [-5.4, 2.6]);
      return [
        addTryworks(b, on(4.6)),
        addHarpoonGun(b, [12.2, floor(12.2, 0) + 0.5, 0]),
        ...addCasks(b, [on(-3.6, 1.9), on(-3.6, -1.9)]),
      ];
    },
    heads: { main: [-0.8, 30], fore: [10.35, 21.9], mizzen: [-8.7, 20.6] },
    staff: [-13.65, 13.6],
    bower: [10.2, 3.2],
    guns: [[-7.6, 2.3], [7.4, 2.3]],
    crew: [[-10.6, 0.9], [-6.6, -1.2], [1.8, 2.2], [2.2, -2.2], [7.6, -1.4], [8.6, 1.1]],
    scale: 0.86,
    helm: [-9.6, 0],
    deckGuns: null,
    gear: 4,
    lanterns: { stern: [-13.4, 7.6], sides: [-9.6, 7.4] },
  },
  // Goélette : basse et fine, deux mâts penchés et des voiles à corne.
  schooner: {
    ...SMALL_HULL,
    stormJib: [[2.6, 14.2], [-3.5, 18.2], [-1.4, 11.4]],
    hold: [0.7, 0.7],
    sheer: { ...SMALL_SHEER, shares: [[-10.5, 0.5], [-7, 0.56], [-3.5, 0.78], [-1, 1], [3, 0.9], [5, 0.66], [8, 0.9], [12, 1]] },
    stretch: [1, 0.9],
    size: [-12.4, 16.2],
    middle: 0.9,
    yards: { fore: yard(3.15, 12.3, 3.5), foreTop: yard(2.95, 15.6, 2.6) },
    sails: [['foreTop', 'fore']],
    masts: [[[3.7, 1], [2.7, 17.2]], [[-2.2, 1], [-3.7, 19]]],
    draw(b, faction, rail) {
      const [fore, main] = this.masts.map((ends) => ends.map((point) => [...point, 0]));
      mast(b, ...fore, 0.24);
      mast(b, ...main, 0.26);
      spar(b, [5.6, 2.3, 0], [16, 6.1, 0], 0.22, 0.1);
      shrouds(b, rail, ...fore, 0.64, [-0.1, -0.8, -1.5]);
      shrouds(b, rail, ...main, 0.64, [-0.1, -0.8, -1.5]);
      addYards(b, this.yards);
      gaffSail(b, faction, [[-3, 12.2], [-8.6, 15.8], [-2.5, 3.9], [-12.2, 4.6]], 0.3);
      gaffSail(b, faction, [[3, 11.2], [-1.4, 13.6], [3.5, 3.8], [-1.6, 4.1]], 0.42, false);
      gaffTopsail(b, faction, [[-3.6, 18.2], [-3.1, 12.9], [-8, 16]]);
      jib(b, faction, [[2.75, 15.4], [15.6, 6], [7.2, 4.3]]);
      jib(b, faction, [[2.95, 12.2], [11.4, 4.5], [5.4, 3.7]]);
      b.line([-3.7, 18.7, 0], [2.7, 16.9, 0], 0.04);
      b.line([2.7, 16.8, 0], [16, 6.1, 0], 0.04);
    },
    heads: { main: [-3.7, 19], fore: [2.7, 17.2] },
  },
  // Chébec : long et ras, trois voiles latines.
  xebec: {
    ...SMALL_HULL,
    stormJib: [[15.3, 4.9], [7.7, 12.3], [10.6, 5.2]],
    hold: [2.2, 0.6],
    sheer: { ...SMALL_SHEER, shares: [[-10.5, 0.62], [-7, 0.6], [-3.5, 0.7], [-1, 0.9], [3, 0.82], [5, 0.62], [8, 0.8], [12, 0.8]] },
    stretch: [1, 0.92],
    gear: 0,
    size: [-14.2, 15.8],
    middle: 0.8,
    masts: [[[6.1, 1], [7.7, 12.4]], [[-0.2, 1], [-0.4, 15.4]], [[-6.9, 1], [-7.3, 11.8]]],
    draw(b, faction, rail) {
      const [fore, main, mizzen] = this.masts.map((ends) => ends.map((point) => [...point, 0]));
      for (const [foot, head, thick] of [[...fore, 0.27], [...main, 0.31], [...mizzen, 0.22]]) {
        spar(b, foot, head, thick, thick * 0.55);
        b.box('planks', [thick * 2, 0.5, thick * 2], head[0], head[1] - 0.2, 0);
      }
      shrouds(b, rail, ...main, 0.92, [-0.5, -1.2, -1.9]);
      shrouds(b, rail, ...fore, 0.92, [-0.9, -1.5]);
      shrouds(b, rail, ...mizzen, 0.92, [-0.5, -1.1]);
      // Éperon à l'avant, plate-forme au-dessus du sillage.
      spar(b, [6.4, 2.6, 0], [15.6, 4.7, 0], 0.24, 0.12);
      for (const side of [-1, 1]) b.beam('darkPlanks', [-8.6, 3.5, side * 1.7], [-14, 4.7, side * 0.45], 0.16, 0.2);
      for (let i = 0; i < 7; i++) b.box('planks', [0.6, 0.07, 2.9 - i * 0.32], -10 - i * 0.64, 3.92 + i * 0.145, 0, 0, 0, -0.22);
      lateenSail(b, faction, [[12.4, 4.2], [2.6, 16], [1.6, 4.6]], 0.3);
      lateenSail(b, faction, [[6.2, 4.1], [-6.6, 20.4], [-6.4, 4.8]], 0.3, true);
      lateenSail(b, faction, [[-3.4, 4.6], [-10.8, 15], [-12.2, 5.6]], 0.3);
    },
    heads: { main: [-0.4, 15.4], fore: [7.7, 12.4], mizzen: [-7.3, 11.8] },
    staff: [-13.4, 9],
  },
  // Patache : courte et haute sur l'eau, une grande voile carrée et un artimon latin.
  patache: {
    ...SMALL_HULL,
    stormJib: [[13.6, 7.4], [1.5, 17.6], [6.4, 6.6]],
    hold: [-1.4, 0.9],
    sheer: { ...SMALL_SHEER, shares: [[-10.5, 0.94], [-5, 0.94], [-3, 1], [12, 1]] },
    stretch: [1.06, 1.06],
    size: [-11.4, 14],
    middle: 0.2,
    yards: { main: yard(1.95, 10.6, 4.5), mainTop: yard(1.85, 16.4, 3), sprit: yard(12, 6.1, 2.4) },
    sails: [['main', 4.7], ['mainTop', 'main'], ['sprit', 3.4]],
    marked: ['main'],
    masts: [[[1.6, 1], [1.4, 19.2]], [[-6.2, 2], [-6.6, 13]]],
    draw(b, faction, rail) {
      const [main, mizzen] = this.masts.map((ends) => ends.map((point) => [...point, 0]));
      mast(b, ...main, 0.33);
      mast(b, ...mizzen, 0.2);
      spar(b, [5.8, 2.6, 0], [13.8, 7.3, 0], 0.24, 0.12);
      // Hune ronde du grand mât.
      b.cylinder('darkPlanks', [0.95, 0.7, 0.75, 12], main[1][0] + 0.05, 12.6, 0);
      shrouds(b, rail, ...main, 0.6, [0.2, -0.6, -1.4, -2.2]);
      shrouds(b, rail, ...mizzen, 0.62, [-0.3, -1]);
      addYards(b, this.yards);
      lateenSail(b, faction, [[-3.2, 5.6], [-10.8, 15.2], [-11.2, 7.2]], 0.26);
      b.line([1.4, 18.6, 0], [13.8, 7.3, 0], 0.045);
      b.line([-6.6, 12.8, 0], [1.4, 12.2, 0], 0.04);
    },
    heads: { main: [1.4, 19.2], mizzen: [-6.6, 13] },
    staff: [-10.3, 10.4],
  },
  // Aviso : un seul grand mât, une voile à corne immense et trois focs.
  aviso: {
    ...SMALL_HULL,
    stormJib: [[1.35, 14.4], [1.2, 21], [-5.6, 18]],
    hold: [-1, 0.8],
    sheer: { ...SMALL_SHEER, shares: [[-10.5, 0.56], [-7, 0.6], [-3.5, 0.8], [-1, 1], [3, 0.9], [5, 0.68], [8, 0.9], [12, 1]] },
    stretch: [1, 0.96],
    size: [-11.9, 17.6],
    middle: 1.5,
    yards: { main: yard(1.75, 14.8, 3.7), mainTop: yard(1.6, 19, 2.6) },
    sails: [['mainTop', 'main']],
    masts: [[[1.9, 1], [1.2, 21.6]]],
    draw(b, faction, rail) {
      const [main] = this.masts.map((ends) => ends.map((point) => [...point, 0]));
      mast(b, ...main, 0.33);
      spar(b, [5, 2.2, 0], [17.4, 6.3, 0], 0.24, 0.1);
      shrouds(b, rail, ...main, 0.6, [0, -0.8, -1.6, -2.4]);
      addYards(b, this.yards);
      gaffSail(b, faction, [[1.4, 13.2], [-6, 17.4], [1.7, 3.9], [-11.7, 4.7]], 0.3);
      jib(b, faction, [[1.3, 18.4], [17, 6.2], [8, 4.6]]);
      jib(b, faction, [[1.4, 15.4], [12.8, 4.9], [5.8, 4]]);
      jib(b, faction, [[1.5, 12.2], [9, 3.7], [4, 3.6]]);
    },
    heads: { main: [1.2, 21.6] },
  },
};

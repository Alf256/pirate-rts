import * as THREE from 'three';
import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { doorAt, onWalls, STYLES, windowAt } from './houses.js';
import { SCALE } from './ports.js';
import { barrel, flagpole, lantern, pot, sacks, shrub } from './props.js';
import { chimney } from './chimneys.js';
import { cover, dormer, gableRoof } from './roofs.js';
import { cone } from './upgrade_parts.js';
import { fence, laundry, vegetables, woodpile } from './yards.js';

/**
 * La ferme française, à la place de la maison des autres exploitations (`farmhouses.js`) : pierre
 * claire et ardoise, une cour qui se ferme de niveau en niveau, puis un pigeonnier et un porche.
 * Mêmes places que ces maisons : sa porte regarde +Z et le côté -X reste libre (`trades.js`).
 */

const FRENCH = STYLES.french;
const ASHLAR = { ...FRENCH, wall: 'paleStone', roof: 'blueRoof', trim: 'pale' };
const PLINTH = 0.16;

/** Chaînes d'angle, une pierre longue puis une courte. */
function quoins(b, w, d, from, tall) {
  for (const [x, z] of [[-1, -1], [-1, 1], [1, -1], [1, 1]]) {
    for (let i = 0; i < Math.floor(tall / 0.2); i++) {
      const [long, deep] = i % 2 ? [0.3, 0.18] : [0.18, 0.3];
      b.box('paleStone', [long, 0.18, deep], x * (w / 2 - long / 2 + 0.03), from + 0.11 + i * 0.2, z * (d / 2 - deep / 2 + 0.03));
    }
  }
}

function barnDoor(b, x, h) {
  b.box('shadow', [0.96, h, 0.03], x, h / 2 + 0.05, 0.02);
  for (const side of [-1, 1]) {
    b.box('darkPlanks', [0.1, h + 0.06, 0.12], x + side * 0.52, h / 2 + 0.05, 0.05);
    b.at(x + side * 0.54, 0, 0.1, side * -0.4, () => {
      b.box('planks', [0.46, h - 0.06, 0.04], side * 0.24, h / 2 + 0.05, 0);
      b.beam('darkPlanks', [side * 0.04, 0.2, 0.03], [side * 0.44, h - 0.1, 0.03], 0.06, 0.03);
    });
  }
  b.box('darkPlanks', [1.2, 0.13, 0.16], x, h + 0.1, 0.05);
}

/** Corps de bâtiment à deux pans. `doors`, `barns` et `windows` : leurs places sur la façade. */
function body(b, { w, d, tall, storeys = 1, pitch = 0.88, over = 0.16, doors = [0], windows = [], barns = [], chimneys = [], dormers = [] }) {
  b.box('stone', [w + 0.12, 0.7, d + 0.12], 0, PLINTH - 0.35, 0);
  let from = PLINTH;
  for (let level = 0; level < storeys; level++) {
    b.box('paleStone', [w, tall, d], 0, from + tall / 2, 0);
    onWalls(b, w, d, (length, name) => {
      const isFront = name === 'front';
      if (isFront && !level) {
        for (const x of doors) doorAt(b, FRENCH, x, { w: 0.56, h: 0.94 });
        for (const x of barns) barnDoor(b, x, Math.min(1.12, tall - 0.12));
      }
      const row = isFront || name === 'back' ? windows : [0];
      for (const x of row) windowAt(b, FRENCH, x, from + tall * 0.56, { w: 0.28, h: 0.44, hasShutters: isFront });
      if (isFront && level) for (const x of doors) windowAt(b, FRENCH, x, from + tall * 0.56, { w: 0.28, h: 0.44 });
    });
    quoins(b, w, d, from, tall);
    from += tall;
  }
  const { ridge } = gableRoof(b, ASHLAR, w, d, from, { pitch, over });
  for (const x of chimneys) chimney(b, 'stone', x, from + 0.2, 0, ridge + 0.42, 0.42);
  for (const x of dormers) dormer(b, ASHLAR, 'french', x, from + 0.03, d / 2 - 0.09);
}

function well(b, x, z) {
  b.at(x, 0, z, 0.3, () => {
    b.cylinder('stone', [0.42, 0.46, 0.75, 10], 0, 0.25, 0);
    b.cylinder('paleStone', [0.47, 0.47, 0.08, 10], 0, 0.62, 0);
    b.cylinder('iron', [0.32, 0.32, 0.03, 10], 0, 0.66, 0);
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.045, 0.045, 1.2, 5], side * 0.4, 1, 0);
    cover(b, 'blueRoof', [[-0.6, 1.5, 0.45], [0.6, 1.5, 0.45]], [[-0.6, 1.86, 0], [0.6, 1.86, 0]]);
    cover(b, 'blueRoof', [[0.6, 1.5, -0.45], [-0.6, 1.5, -0.45]], [[0.6, 1.86, 0], [-0.6, 1.86, 0]]);
    b.cylinder('planks', [0.07, 0.07, 0.75, 6], 0, 1.32, 0, 0, 0, Math.PI / 2);
    b.line([0, 1.32, 0], [0, 0.85, 0], 0.014);
    b.cylinder('planks', [0.11, 0.08, 0.16, 8], 0, 0.8, 0);
  });
}

/** Mur de la cour entre deux points [x, z], chaperonné. Planté bas : le sol descend parfois dessous. */
function wall(b, [x1, z1], [x2, z2], height = 0.6) {
  const length = Math.hypot(x2 - x1, z2 - z1);
  b.at((x1 + x2) / 2, 0, (z1 + z2) / 2, Math.atan2(z1 - z2, x2 - x1), () => {
    b.box('paleStone', [length, height + 0.6, 0.2], 0, height / 2 - 0.3, 0);
    b.box('stone', [length + 0.06, 0.08, 0.3], 0, height + 0.03, 0);
  });
}

/** Tour ronde du pigeonnier. `rise` : ce que son fût gagne en hauteur. */
function dovecote(b, x, z, rise = 0) {
  b.at(x, 0, z, 0, () => {
    b.cylinder('stone', [0.72, 0.78, 1, 16], 0, 0.05, 0);
    b.cylinder('paleStone', [0.66, 0.72, 2 + rise, 16], 0, 1.5 + rise / 2, 0);
    b.cylinder('pale', [0.76, 0.76, 0.09, 16], 0, 1.55 + rise, 0);
    for (let i = 0; i < 7; i++) {
      const turn = i * 0.9;
      b.box('shadow', [0.13, 0.17, 0.06], Math.sin(turn) * 0.66, 2 + rise, Math.cos(turn) * 0.66, 0, turn);
      b.box('pale', [0.2, 0.04, 0.14], Math.sin(turn) * 0.71, 1.88 + rise, Math.cos(turn) * 0.71, 0, turn);
    }
    cone(b, 'blueRoof', 0, 2.48 + rise, 0, 0.86, 1.2, 14);
    for (const [px, y, pz] of [[0.52, 2.92, 0.33], [-0.2, 3.18, 0.42]]) {
      b.add('whiteCloth', new THREE.SphereGeometry(0.08, 6, 5).scale(1.6, 1, 1), px, y + rise, pz);
    }
  });
}

/** Porche couvert d'ardoise, centré en (x, z). */
function porchway(b, x, z) {
  b.at(x, 0, z, 0, () => {
    for (const side of [-1, 1]) {
      b.box('paleStone', [0.4, 1.9, 0.5], side * 0.72, 0.75, 0);
      lantern(b, side * 0.72, 1.1, 0.34);
    }
    b.box('paleStone', [1.84, 0.34, 0.5], 0, 1.72, 0);
    b.box('pale', [1.96, 0.08, 0.62], 0, 1.9, 0);
    gableRoof(b, ASHLAR, 1.7, 0.6, 1.92, { pitch: 0.8, over: 0.14 });
  });
}

/** Autant de poules que de `places`, libres d'aller partout entre ces `corners`. */
function hens(b, places, corners, y = 0) {
  for (const [x, z, turn] of places) b.mark('stand_hen', x, y, z, turn);
  b.pen('hen', y, corners);
}

/** Une petite maison de pierre et le premier mur de sa cour. */
function smallholding(b) {
  b.at(0.7, 0, -0.2, 0, () => {
    body(b, { w: 1.95, d: 1.5, tall: 1.05, pitch: 0.8, doors: [0] });
    woodpile(b, 1.4, 0.1, Math.PI / 2);
  });
  barrel(b, 1.95, 0, 0.9, 0.8);
  sacks(b, -0.7, 0, 0.75, 0.5);
  shrub(b, 1.9, 0, -1.2, 0.45, 4);
  wall(b, [1.1, 1.95], [2.75, 1.95], 0.45);
  fence(b, [2.8, 1.8], [2.8, 0.1], 3);
  hens(b, [[0.2, 1.4, 0.6], [1.5, 1.35, 2.4]],
    [[-1.4, 1.46], [0.08, 1.25], [1.7, 1.25], [1.7, 1.46], [0.58, 1.7], [-1.2, 2]]);
  b.rounds('gardener', [[-0.82, 0, 1.25, Math.PI / 2], [0.2, 0, 1.25, Math.PI / 2], [1.55, 0, 1.25, 0.6]]);
}

/** Le logis s'allonge, avec sa cheminée et son potager. */
function cottage(b) {
  b.at(0.8, 0, -0.5, 0, () => body(b, { w: 2.7, d: 1.75, tall: 1.2, doors: [-0.15], windows: [-0.95, 0.85], chimneys: [1.02] }));
  woodpile(b, -0.95, -0.7, Math.PI / 2);
  vegetables(b, 2.35, 1.4, 1.3, 1.1);
  barrel(b, -0.7, 0, 0.35, 0.9);
  shrub(b, 0.05, 0, 0.75, 0.42, 5, true);
  wall(b, [1.2, 2.4], [3.3, 2.4], 0.5);
  wall(b, [3.35, 2.45], [3.35, 0.4], 0.5);
  fence(b, [3.35, 0.2], [3.35, -1.4], 4);
  hens(b, [[0.2, 1.7, 0.6], [0.9, 1.4, 2.5], [-0.6, 1.6, 1.9]],
    [[-1.17, 1.42], [-0.83, 1.25], [1.5, 1.17], [1.4, 2.05], [0.9, 2.2], [-1, 2.67]]);
  b.rounds('gardener', [[1.46, 0, 1.25, 0.1], [1.46, 0, 1.92, -0.1], [-0.7, 0, 1.15, Math.PI / 2]]);
}

/** Lucarnes, deux cheminées et un puits : la cour a deux murs. */
function farm(b) {
  b.at(0.75, 0, -0.75, 0, () => body(b, {
    w: 3.4, d: 1.9, tall: 1.35, windows: [-1.1, 1.1], chimneys: [-1.4, 1.4], dormers: [-0.75, 0.75],
  }));
  well(b, -0.75, 1.75);
  vegetables(b, 2.35, 1.5, 1.5, 1.15);
  vegetables(b, 0.2, -2.55, 1.9, 0.9, 8);
  laundry(b, 2.95, -1.1, 1.8, 'french');
  shrub(b, 1.35, 0, 0.75, 0.42, 8, true);
  barrel(b, -1.25, 0, 0.15);
  wall(b, [1.35, 2.6], [3.45, 2.6], 0.65);
  wall(b, [3.5, 2.65], [3.5, -2.3], 0.65);
  fence(b, [3.45, -2.4], [1.4, -3.2], 5);
  fence(b, [1.4, -3.2], [-0.95, -3.15], 6);
  hens(b, [[0.2, 1.5, 0.6], [0.7, 2, 2.5], [0.3, 2.3, 1.9], [1.2, 1.6, 0.4]],
    [[0.08, 1.29], [1.42, 1.29], [1.42, 2.25], [0.5, 2.38], [-0.17, 2.38]]);
  b.rounds('gardener', [[1.38, 0, 1.42, 0.1], [1.38, 0, 2.15, -0.1], [-0.7, 0, 2.4, Math.PI / 2]]);
}

/** Un étage, l'étable en retour d'équerre et le pigeonnier. */
function greatFarm(b) {
  b.at(0.6, 0, -1.15, 0, () => body(b, {
    w: 3.5, d: 2, tall: 1.02, storeys: 2, pitch: 0.8, windows: [-1.15, 1.15], chimneys: [1.45],
  }));
  b.at(2.75, 0, 1.05, -Math.PI / 2, () => body(b, { w: 2, d: 1.35, tall: 1.15, doors: [], barns: [0.05], over: 0.14 }));
  dovecote(b, -0.85, 2.3);
  court(b, 'stone', 0.75, 1.05, 2.5, 2);
  well(b, -0.6, 0.6);
  vegetables(b, 0.7, -2.95, 2.6, 0.9, 8);
  woodpile(b, -1.35, -1.3, -Math.PI / 2);
  wall(b, [1.45, 2.75], [3.4, 2.75], 0.8);
  fence(b, [-1.1, -3.55], [2.3, -3.55], 5);
  fence(b, [2.3, -3.55], [3.5, -2.1], 6);
  fence(b, [3.5, -2.1], [3.55, -0.1], 7);
  hens(b, [[0.4, 1.7, 0.6], [0.8, 2, 2.5], [1.3, 1.1, 1.9], [0.4, 0.9, 0.4]],
    [[0.15, 0.6], [1.33, 0.6], [1.6, 0.95], [1.6, 1.7], [1.3, 1.95], [0.3, 1.85]], GROUND + 0.04);
  b.rounds('gardener', [[2.3, 0, -3, Math.PI], [2.75, 0, -2.5, Math.PI], [2.9, 0, -1.55, 0]]);
}

/** La cour est fermée : grand logis à lucarnes, étable, pigeonnier et porche. */
function courtyard(b) {
  b.at(0.55, 0, -1.6, 0, () => body(b, {
    w: 3.6, d: 1.8, tall: 1.08, storeys: 2, pitch: 0.9, windows: [-1.2, 1.2], chimneys: [-1.5, 1.5], dormers: [-0.8, 0.8],
  }));
  b.at(2.8, 0, 0.6, -Math.PI / 2, () => body(b, { w: 2.7, d: 1.35, tall: 1.2, doors: [], barns: [-0.55, 0.65], over: 0.14 }));
  dovecote(b, -0.85, 2.3, 0.4);
  court(b, 'stone', 0.7, 0.9, 2.8, 2.8);
  porchway(b, 0.95, 2.75);
  wall(b, [-0.2, 2.75], [0.05, 2.75], 1);
  wall(b, [1.85, 2.75], [3.45, 2.75], 1);
  // Le potager de derrière, clos lui aussi.
  vegetables(b, 0.6, -3.05, 2.8, 0.7, 8);
  wall(b, [-1.25, -3.6], [3.45, -3.6], 0.6);
  wall(b, [3.5, -3.6], [3.5, -0.9], 0.6);
  well(b, -0.55, 0.75);
  for (const [x, seed] of [[-0.05, 4], [1.15, 5]]) pot(b, x, GROUND, -0.35, seed);
  // Le drapeau flotte plus haut que les cheminées.
  flagpole(b, 'french', 3.62, 0, 2.78, 6);
  hens(b, [[0.3, 1.5, 0.6], [0.8, 1.8, 2.5], [1.2, 1.2, 1.9]],
    [[0.2, 0.5], [1.5, 0.5], [1.6, 1.8], [0.3, 1.9]], GROUND + 0.04);
  b.rounds('gardener', [[0.2, GROUND, 0.1, Math.PI], [1.15, GROUND, 0.1, Math.PI], [1.4, GROUND, 1.6, -Math.PI / 2]]);
  b.route('woman', [[1.45, GROUND, 0.9], [0.8, GROUND, 1.2], [0.95, GROUND, 2.2]]);
}

export const frenchFarms = Object.fromEntries(
  [smallholding, cottage, farm, greatFarm, courtyard].map((draw, i) => [`farm_french_${i + 1}`, () => {
    const b = new Builder();
    draw(b);
    return b.build(SCALE);
  }]),
);

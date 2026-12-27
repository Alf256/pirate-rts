import * as THREE from 'three';
import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { house, porch, STYLES, windowAt } from './houses.js';
import { SCALE } from './ports.js';
import { banner, barrel, crate, flagpole, lantern, pot, sacks, shrub } from './props.js';
import { cover, hipRoof } from './roofs.js';
import { gable } from './shared.js';
import { cone, shed } from './upgrade_parts.js';
import { fence, laundry, vegetables, woodpile } from './yards.js';

/**
 * Maison d'une exploitation, un modèle complet par camp et par niveau : cabane, chaumière,
 * ferme, grande ferme et manoir. Sa porte regarde +Z. Le côté -X reste libre pour ce que
 * fait l'exploitation (`trades.js`).
 */

/** Cabane de chaque camp : des planches, ou les murs blanchis d'une barraca. */
const CABINS = {
  english: { style: { ...STYLES.pirate, faction: 'english', wall: 'greyPlanks', ground: 'stone' }, roof: 'thatch' },
  french: { style: { ...STYLES.pirate, wall: 'planks', ground: 'stone' }, roof: 'thatch' },
  spanish: { style: STYLES.spanish, roof: 'thatch' },
  pirate: { style: STYLES.pirate, roof: 'canvas' },
};

/** Autant de poules que de `places`, libres d'aller partout entre ces `corners`. */
function hens(b, places, corners, y = 0) {
  for (const [x, z, turn] of places) b.mark('stand_hen', x, y, z, turn);
  b.pen('hen', y, corners);
}

/** Puits de pierre et son petit toit. */
function well(b, style, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    b.cylinder('stone', [0.42, 0.46, 0.75, 10], 0, 0.25, 0);
    b.cylinder('iron', [0.32, 0.32, 0.03, 10], 0, 0.64, 0);
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.045, 0.045, 1.2, 5], side * 0.4, 1, 0);
    b.add(style.roof, gable(1.15, 0.34, 0.8), 0, 1.55, 0);
    b.cylinder('planks', [0.07, 0.07, 0.75, 6], 0, 1.32, 0, 0, 0, Math.PI / 2);
    b.line([0, 1.32, 0], [0, 0.85, 0], 0.014);
    b.cylinder('planks', [0.11, 0.08, 0.16, 8], 0, 0.8, 0);
  });
}

/** Arbre fruitier taillé en boule. */
function fruitTree(b, x, z, seed, size = 0.95) {
  b.cylinder('darkPlanks', [0.06, 0.1, 1.1, 6], x, 0.5, z);
  shrub(b, x, 0.85, z, size, seed);
  for (let i = 0; i < 9; i++) {
    const turn = i * 2.4 + seed;
    b.add('terracotta', new THREE.SphereGeometry(0.07, 6, 5), x + Math.cos(turn) * size * 0.46,
      0.85 + size * (0.62 - i * 0.06), z + Math.sin(turn) * size * 0.46);
  }
}

/** Pigeonnier rond, assez haut pour dépasser les toits de la ferme. */
function dovecote(b, style, x, z) {
  b.at(x, 0, z, 0, () => {
    b.cylinder('stone', [0.68, 0.76, 1, 12], 0, 0.1, 0);
    b.cylinder(style.isBoarded ? 'greyPlanks' : style.wall, [0.6, 0.68, 2.5, 12], 0, 1.8, 0);
    b.cylinder('paleStone', [0.74, 0.74, 0.1, 12], 0, 2.3, 0);
    for (let i = 0; i < 6; i++) {
      const turn = i * 1.047 + 0.3;
      b.box('shadow', [0.14, 0.18, 0.06], Math.sin(turn) * 0.61, 2.62, Math.cos(turn) * 0.61, 0, turn);
      b.box('pale', [0.2, 0.04, 0.14], Math.sin(turn) * 0.67, 2.5, Math.cos(turn) * 0.67, 0, turn);
    }
    cone(b, style.roof, 0, 3.06, 0, 0.82, 0.95);
    for (const [px, y, pz] of [[0.5, 3.5, 0.3], [-0.2, 3.7, 0.4], [0.68, 2.42, 0.1]]) {
      b.add('whiteCloth', new THREE.SphereGeometry(0.08, 6, 5).scale(1.6, 1, 1), px, y, pz);
      b.add('whiteCloth', new THREE.SphereGeometry(0.05, 5, 4), px + 0.1, y + 0.07, pz);
    }
  });
}

/** Belvédère d'une hacienda, qui dépasse du toit. */
function belvedere(b, style, x, y) {
  const [side, height] = [1.15, 1.15];
  b.at(x, y, 0, 0, () => {
    b.box(style.wall, [side, height, side], 0, height / 2, 0);
    b.box('ochrePlaster', [side + 0.08, 0.08, side + 0.08], 0, height - 0.02, 0);
    for (let i = 0; i < 4; i++) {
      b.at(0, 0, 0, (i * Math.PI) / 2, () => b.at(0, 0, side / 2, 0, () => windowAt(b, style, 0, 0.72, { hasShutters: false })));
    }
    hipRoof(b, style, side, side, height, { pitch: 0.4, over: 0.22 });
  });
}

/** Véranda le long de +Z, son mur au point 0 : des arcades chez les Espagnols, du bois ailleurs. */
function veranda(b, style, length, { depth = 0.72, height = 1.12, count = 5 } = {}) {
  if (style.faction === 'spanish') {
    porch(b, style, length, { depth, count });
    return;
  }
  const wood = style.faction === 'french' ? 'pale' : 'darkPlanks';
  b.box(style.isBoarded ? 'planks' : 'paving', [length + 0.1, 0.1, depth + 0.1], 0, 0.03, depth / 2);
  const gap = length / (count - 1);
  for (let i = 0; i < count; i++) {
    const x = -length / 2 + i * gap;
    b.box(wood, [0.1, height, 0.1], x, height / 2 + 0.05, depth);
    for (const side of [-1, 1]) {
      if (i + side < 0 || i + side >= count) continue;
      b.beam(wood, [x, height - 0.2, depth], [x + side * 0.2, height, depth], 0.05);
    }
  }
  b.box(wood, [length + 0.14, 0.1, 0.12], 0, height + 0.05, depth);
  // Garde-corps, ouvert devant la porte.
  for (let i = 0; i + 1 < count; i++) {
    const x = -length / 2 + (i + 0.5) * gap;
    if (Math.abs(x) < gap * 0.6) continue;
    b.box(wood, [gap - 0.1, 0.05, 0.05], x, 0.46, depth);
    for (let k = 0; k < 5; k++) b.box(wood, [0.03, 0.36, 0.03], x + (k / 4 - 0.5) * (gap - 0.2), 0.26, depth);
  }
  const [low, high, half, out] = [height + 0.08, height + 0.42, length / 2 + 0.16, depth + 0.2];
  cover(b, style.roof, [[-half, low, out], [half, low, out]], [[-half, high, 0], [half, high, 0]]);
  b.sheet('darkPlanks', [[half, low - 0.05, out], [-half, low - 0.05, out], [-half, high - 0.05, 0], [half, high - 0.05, 0]]);
}

/** Muret de l'enclos entre deux points [x, z], chaperonné comme les murs du camp. */
function lowWall(b, style, [x1, z1], [x2, z2], height = 0.62) {
  const length = Math.hypot(x2 - x1, z2 - z1);
  b.at((x1 + x2) / 2, 0, (z1 + z2) / 2, Math.atan2(z1 - z2, x2 - x1), () => {
    const [wall, cap] = style.faction === 'spanish' ? ['whitePlaster', 'orangeRoof'] : ['stone', 'paleStone'];
    // Planté bas : le sol de l'île descend parfois dessous.
    b.box(wall, [length, height + 0.6, 0.2], 0, height / 2 - 0.3, 0);
    b.box(cap, [length + 0.06, 0.08, 0.3], 0, height + 0.03, 0);
  });
}

/** Portail : deux piliers et leurs lanternes, centrés en (x, z). */
function gate(b, style, x, z, width = 1.1) {
  const isPirate = style.faction === 'pirate';
  for (const side of [-1, 1]) {
    const at = x + side * (width / 2 + 0.16);
    b.box(isPirate ? 'darkPlanks' : 'paleStone', [0.32, 1.9, 0.32], at, 0.35, z);
    if (isPirate) lantern(b, at, 1.42, z);
    else {
      b.box('stone', [0.42, 0.1, 0.42], at, 1.32, z);
      b.add('paleStone', new THREE.SphereGeometry(0.16, 8, 6), at, 1.5, z);
      lantern(b, at, 1, z + 0.24);
    }
  }
}

/** Clôture qui suit ces points [x, z]. */
function fences(b, points, seed) {
  points.slice(1).forEach((point, i) => fence(b, points[i], point, seed + i));
}

function cabin(b, style) {
  const { style: walls, roof } = CABINS[style.faction];
  b.at(0.7, 0, -0.2, 0, () => {
    house(b, walls, { w: 1.95, d: 1.5, storeys: 1, tall: 1.12, roof, chimney: false });
    woodpile(b, 1.35, 0.1, Math.PI / 2);
  });
  barrel(b, 1.95, 0, 0.9, 0.8);
  sacks(b, -0.7, 0, 0.75, 0.5);
  shrub(b, 1.9, 0, -1.2, 0.45, 4);
  fences(b, [[0.9, 1.9], [2.6, 1.7], [2.8, 0.2]], 3);
  hens(b, [[0.2, 1.4, 0.6], [1.5, 1.35, 2.4]],
    [[-1.5, 1.46], [0.08, 1.25], [1.83, 1.25], [1.83, 1.46], [0.58, 1.79], [-1.33, 2.08]]);
  b.rounds('gardener', [[-0.82, 0, 1.2, Math.PI / 2], [0.2, 0, 1.25, Math.PI / 2], [1.55, 0, 1.25, 0.6]]);
}

function thatchedCottage(b, style) {
  b.at(0.8, 0, -0.5, 0, () => {
    house(b, style, { w: 2.7, d: 1.75, storeys: 1, tall: 1.4, roof: 'thatch', chimney: false, dress: style.faction === 'spanish' ? 0 : 1 });
    // Le chaume n'a pas de souche à lui : celle-ci monte le long du pignon.
    b.box('stone', [0.42, 2.7, 0.5], 1.5, 1.3, -0.1);
    b.box('stone', [0.54, 0.1, 0.62], 1.5, 2.6, -0.1);
    b.mark('smoke', 1.5, 2.8, -0.1);
  });
  woodpile(b, -0.95, -0.7, Math.PI / 2);
  vegetables(b, 2.35, 1.5, 1.3, 1.25);
  barrel(b, -0.7, 0, 0.35, 0.9);
  shrub(b, 0.05, 0, 0.75, 0.42, 5, true);
  fences(b, [[1.45, 2.4], [3.3, 2.35], [3.35, -1.4]], 4);
  hens(b, [[0.2, 1.7, 0.6], [0.9, 1.4, 2.5], [-0.6, 1.6, 1.9]],
    [[-1.17, 1.42], [-0.83, 1.25], [1.58, 1.17], [1.5, 2.08], [-1, 2.67]]);
  b.rounds('gardener', [[1.46, 0, 1.25, 0.1], [1.46, 0, 1.92, -0.1], [-0.7, 0, 1.15, Math.PI / 2]]);
}

function farm(b, style) {
  const { faction } = style;
  b.at(0.75, 0, -0.75, 0, () => {
    house(b, style, {
      w: 3.4, d: 1.9, storeys: 1, chimney: true, dormers: [-1, 1], dress: faction === 'spanish' ? 0 : 1,
      ...(faction === 'french' && { roof: 'steep', tall: 1.42 }),
    });
    if (faction === 'spanish') b.at(0, 0, 0.95, 0, () => porch(b, style, 3, { depth: 0.55, count: 3 }));
  });
  well(b, style, -0.75, 1.75, 0.3);
  vegetables(b, 2.35, 1.6, 1.5, 1.3);
  vegetables(b, 0.2, -2.55, 1.9, 0.9, 8);
  laundry(b, 2.95, -1.1, 1.8, faction);
  shrub(b, 1.35, 0, 0.75, 0.42, 8, true);
  barrel(b, -1.25, 0, 0.15);
  fences(b, [[0.95, 2.6], [3.4, 2.5], [3.5, -2.3], [1.4, -3.2], [-0.95, -3.15]], 5);
  hens(b, [[0.2, 1.5, 0.6], [0.7, 2, 2.5], [0.3, 2.3, 1.9], [1.2, 1.6, 0.4]],
    [[0.08, 1.29], [1.42, 1.29], [1.42, 2.25], [0.5, 2.38], [-0.17, 2.38]]);
  b.rounds('gardener', [[1.38, 0, 1.42, 0.1], [1.38, 0, 2.15, -0.1], [-0.7, 0, 2.4, Math.PI / 2]]);
}

function greatFarm(b, style) {
  const { faction } = style;
  b.at(0.6, 0, -1.15, 0, () => {
    house(b, style, { w: 3.5, d: 2, storeys: 2, chimney: true, dress: 1, ...(faction === 'french' && { roof: 'steep' }) });
  });
  // Dépendance en retour d'équerre : l'étable, sa grande porte sur la cour.
  b.at(2.65, 0, 1, -Math.PI / 2, () => {
    house(b, style, {
      w: 2, d: 1.35, storeys: 1, isBarn: true, isPlain: true, chimney: false,
      ...(faction === 'french' && { roof: 'steep' }), ...(faction === 'pirate' && { roof: 'thatch' }),
    });
  });
  court(b, style.isBoarded ? 'wood' : style.ground, 0.55, 1.25, 2.4, 1.9);
  well(b, style, -0.55, 1.9, 0.3);
  vegetables(b, 0.7, -2.95, 2.6, 0.9, 8);
  woodpile(b, -1.35, -1.3, -Math.PI / 2);
  shrub(b, -0.55, 0, 0.3, 0.45, 8, true);
  fences(b, [[-1.1, -3.55], [2.3, -3.55], [3.5, -2.1], [3.55, 0]], 5);
  lowWall(b, style, [1.35, 2.65], [3.3, 2.45]);
  // Elles marchent sur le pavage de l'étable, un peu plus haut que la cour.
  hens(b, [[0.2, 1.5, 0.6], [0.8, 2, 2.5], [1.3, 1.1, 1.9], [0.1, 0.9, 0.4]],
    [[0, 0.76], [1.33, 0.76], [1.54, 0.95], [1.54, 1.83], [1.33, 2.08], [0.27, 2.12], [-0.17, 1.08]], GROUND + 0.04);
  b.rounds('gardener', [[2.3, 0, -3, Math.PI], [2.65, 0, -2.5, Math.PI], [2.65, 0, -1.2, 0]]);
  b.route('woman', [[1.35, 0, 1.15], [0.7, 0, 1.25], [0.35, 0, 1.75]]);
}

function manor(b, style) {
  const { faction } = style;
  const isPirate = faction === 'pirate';
  b.at(0.55, 0, -1.45, 0, () => {
    house(b, style, { w: 4, d: 2, storeys: 2, chimney: true, dormers: [-1.3, 0, 1.3], ...(isPirate && { roof: 'hull' }) });
    b.at(0, 0, 1 + 0.01, 0, () => veranda(b, style, 3.8));
    if (faction === 'spanish') belvedere(b, style, -1.15, 2.5);
    for (const side of [-1, 1]) {
      b.at(side * 1.25, 0, 1 + style.grow, 0, () => banner(b, faction, 0, 2.12, 0.03, 0.36, 0.62));
    }
  });
  // Pavillon d'angle : un étage de plus que l'étable qu'il remplace.
  b.at(2.75, 0, 1, -Math.PI / 2, () => {
    house(b, style, { w: 1.9, d: 1.4, storeys: 2, tall: 0.98, isPlain: true, chimney: true });
  });
  // Assez loin du moulin d'un champ (`farm_mills.js`) pour que ses ailes passent.
  dovecote(b, style, -1.2, -3.26);
  court(b, style.isBoarded ? 'wood' : style.ground, 0.4, 1.35, 3, 2.3);
  // Jardin : une allée d'orangers entre la véranda et le portail.
  for (const [x, z, seed] of [[-0.75, 1.05, 1], [-0.8, 2.15, 2.2], [1.5, 2.3, 3.1]]) fruitTree(b, x, z, seed, 0.8);
  for (const [x, seed] of [[-0.35, 4], [1.05, 5]]) pot(b, x, GROUND, 0.75, seed);
  for (const [x, z, seed] of [[-0.3, 2.45, 4], [1, 2.5, 6]]) shrub(b, x, 0, z, 0.42, seed, true);
  lowWall(b, style, [-1.35, 2.95], [-0.45, 2.95]);
  lowWall(b, style, [1.05, 2.95], [3.4, 2.75]);
  lowWall(b, style, [3.55, 2.65], [3.7, -1.9]);
  gate(b, style, 0.3, 2.95, 1.05);
  flagpole(b, faction, 1.85, 0, 2.3, 2.7);
  hens(b, [[0.1, 1.9, 0.6], [0.7, 1.5, 2.5], [1.5, 1.4, 1.9]],
    [[-0.67, 1.46], [0.08, 1.08], [1.75, 1.25], [1.75, 1.67], [0.75, 2.08], [0.08, 2.25], [-0.67, 1.79]], GROUND);
  b.rounds('gardener', [[-0.25, 0, 1.25, Math.PI], [0.28, 0, 0.64, Math.PI], [1.35, 0, 1.7, -Math.PI / 2]]);
  b.route('woman', [[1.6, 0, 1.2], [0.4, 0, 1.4], [0.3, 0, 2.6]]);
}

const LEVELS = [cabin, thatchedCottage, farm, greatFarm, manor];

/**
 * Logis du scieur, derrière la halle et dans le repère de la scierie. La cour est pleine :
 * il prend de la hauteur, pour qu'on le voie par-dessus le toit.
 */
const SAWYERS = [
  { w: 1.9, d: 1.2, tall: 1.2, roof: 'thatch', chimney: false },
  { w: 2.4, d: 1.25, tall: 1.5, roof: 'thatch', chimney: false },
  { w: 2.7, d: 1.3, tall: 1.75, chimney: true, french: { roof: 'steep' } },
  { w: 2.9, d: 1.35, storeys: 2, chimney: true, french: { roof: 'steep' } },
  { w: 3.2, d: 1.45, storeys: 2, tall: 1.3, chimney: true, dormers: [-1, 0, 1], pirate: { roof: 'hull' } },
];

function sawyersHouse(b, style, level) {
  const { faction } = style;
  const { style: planks, roof } = CABINS[faction];
  const plan = { storeys: 1, ...SAWYERS[level], ...SAWYERS[level][faction] };
  b.at(-3.35, 0, 0.25, Math.PI / 2, () => {
    house(b, level ? style : planks, { ...plan, ...(!level && { roof }) });
    if (level === 1) {
      b.box('stone', [0.4, 3, 0.45], 1.35, 1.4, -0.1);
      b.box('stone', [0.52, 0.1, 0.57], 1.35, 2.85, -0.1);
      b.mark('smoke', 1.35, 3.05, -0.1);
    }
    if (level === 4 && faction === 'spanish') belvedere(b, style, -0.85, 2.9);
  });
  if (level > 1) {
    // Hangar des grumes, puis celui des planches.
    shed(b, 2.02, GROUND, 1.6, 2.1, 1.9, 2);
    if (level > 3) shed(b, 1.72, GROUND, -1.72, 2.1, 1.15, 1.5);
  }
  if (level < 4) return;
  flagpole(b, faction, -3.2, 0, 2.45, 4.2);
  shrub(b, -2.6, 0, 2.55, 0.5, 4, true);
}

const built = (draw) => () => {
  const b = new Builder();
  draw(b);
  return b.build(SCALE);
};

export const farmhouses = Object.fromEntries(
  ['french', 'spanish', 'pirate'].flatMap((faction) => LEVELS.flatMap((draw, i) => [
    [`farmhouse_${faction}_${i + 1}`, built((b) => draw(b, STYLES[faction]))],
    [`sawyer_${faction}_${i + 1}`, built((b) => sawyersHouse(b, STYLES[faction], i))],
  ])),
);

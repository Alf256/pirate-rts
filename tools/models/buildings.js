import * as THREE from 'three';
import { royalArsenal } from './arsenal.js';
import { loom, mortar, pile, sawhorse, vat, worker } from './benches.js';
import { Builder, grid } from './builder.js';
import { countingHouse } from './counting_house.js';
import { house, porch, STYLES } from './houses.js';
import { landmarks } from './landmarks.js';
import { atMagazine, magazine } from './magazines.js';
import { mint } from './mint.js';
import { musketeersHall } from './musketeers_hall.js';
import { GROUND, platform } from './courts.js';
import { SCALE } from './ports.js';
import { presidio } from './presidio.js';
import {
  anchor, banner, barrel, cannonballs, cart, coil, crate, lampPost, planksPile, pot, sacks, shrub,
} from './props.js';
import { dormer } from './roofs.js';
import { scan } from './scans.js';
import { gable } from './shared.js';
import { sawmillParts, sawmillYard } from './sawmill.js';
import { tower } from './towers.js';
import { slipway, SLIP } from './slipways.js';
import { tavern } from './tavern.js';
import { wreckersLight } from './wreckers_light.js';
import { cask, fence, laundry, vegetables, woodpile } from './yards.js';

/** Bâtiments ajoutés à côté d'un port. +X regarde la mer, comme lui. */
const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;

/**
 * Corps de logis de chaque bâtiment, sa place dans la cour et la taille de celle-ci.
 * Une civilisation change ce qui la distingue : `plan` complète alors celui de tous.
 */
const HALLS = {
  warehouse: {
    deck: [5.4, 3.8], x: -0.85, z: 0, plan: { w: 3, d: 2.9, storeys: 1, isBarn: true, isPlain: true, chimney: false },
    french: { x: -1, plan: { w: 3.2, d: 2.4, roof: 'steep' } },
    spanish: { x: -1.35, plan: { w: 3.4, d: 1.9 } },
    pirate: { x: -1, plan: { d: 2.3, roof: 'hull' } },
  },
  distillery: {
    deck: [5.4, 3.9], x: -1.2, z: -0.1, plan: { w: 3, d: 2.1, storeys: 1, isBarn: true, isPlain: true, chimney: true },
    spanish: { plan: { w: 3.1, roof: 'flat', chimney: false } },
    pirate: { x: -1.15, plan: { d: 1.9, tall: 1.6, roof: 'thatch', chimney: false } },
  },
  cloth_workshop: {
    deck: [5.4, 3.9], x: -1.25, z: 0, plan: { w: 2.9, d: 1.9, storeys: 1, dress: 1, isPlain: true, chimney: false },
    french: { plan: { w: 3.3, isPlain: false } },
    spanish: { plan: { w: 2.3, d: 1.8, storeys: 2 } },
    pirate: { x: -1.5, plan: { w: 2.9, d: 1.7, roof: 'canvas' } },
  },
  sawmill: {
    deck: [6, 5], x: -1.35, z: 0.35, plan: { w: 3.7, d: 1.7, storeys: 1, tall: 1.75, isOpen: true, chimney: false },
    french: { plan: { roof: 'steep' } },
    pirate: { plan: { roof: 'thatch' } },
  },
  cottage: {
    plan: { w: 2.9, d: 1.9, chimney: true, dress: 1 },
    spanish: { plan: { w: 3.2, d: 1.8, dress: 0 } },
    pirate: { plan: { roof: 'thatch' } },
  },
  manor: { plan: { w: 3.9, d: 2.1, chimney: true, dormers: [-1.2, 1.2], dress: 2 } },
  trading_post: {
    deck: [5.6, 4.1], x: -1.5, z: 0.55, plan: { w: 2.8, d: 1.7, storeys: 2, isPlain: true, hasDoor: false, chimney: true },
  },
  fur_house: {
    deck: [5.4, 3.9], x: -1.35, z: 0, plan: { w: 3.5, d: 1.8, storeys: 2, chimney: true },
  },
  // Sa nef s'allonge vers la mer : la façade est au bout.
  mission: {
    deck: [5.4, 3.9], x: -0.75, z: 0.55, turn: 0,
    plan: { w: 3.1, d: 1.9, storeys: 1, tall: 1.75, roof: 'nave', hasDoor: false, chimney: false },
  },
  tavern: {
    deck: [5.9, 4.6], x: -1.6, z: -0.42, plan: { w: 3.1, d: 1.9, storeys: 2, base: 'stone', chimney: false },
  },
  royal_arsenal: {
    deck: [5.6, 4.3], x: -1.6, z: 0, plan: { w: 4, d: 1.7, storeys: 1, tall: 1.5, hasDoor: false, chimney: false },
  },
  mint: {
    deck: [5.6, 4.4], x: -1.3, z: 0, plan: { w: 3.1, d: 2.6, storeys: 1, tall: 2, roof: 'flat', hasDoor: false, isPlain: true, chimney: false },
  },
  musketeers_hall: {
    deck: [5.9, 4.5], x: -1.55, z: 0.4, plan: { w: 3.3, d: 1.75, storeys: 2, hasDoor: false, chimney: true, dormers: [-1.05, 0.75] },
  },
};

export const HALL_KINDS = Object.keys(HALLS);

/** Le corps de logis de ce bâtiment, à la façon d'une civilisation. */
export function hallOf(kind, { faction }) {
  const { plan, ...hall } = HALLS[kind];
  const own = hall[faction] ?? {};
  return { turn: TOWARDS_SEA, ...hall, ...own, plan: { ...plan, ...own.plan } };
}

/** Cours des bâtiments sans corps de logis. */
export const DECKS = {
  shipyard: [7, 3.8], tower: [3.9, 3.9], powder_mill: [5.4, 3.9], wreckers_light: [5, 4.1],
  presidio: [5.8, 4.5],
};

/** Dessine dans le repère du corps de logis : sa porte vers la mer s'il a une cour. */
export function atHall(b, { deck, x, z, turn }, draw) {
  if (deck) b.at(x, GROUND, z, turn, draw);
  else draw();
}

/** Corps de logis et sa cour. `draw` complète la façade, dans son repère. */
function hallBuilding(b, kind, style, draw = () => {}) {
  const hall = hallOf(kind, style);
  if (hall.deck) platform(b, style, ...hall.deck);
  atHall(b, hall, () => {
    house(b, style, hall.plan);
    draw(hall.plan);
  });
}

/** Lucarne de levage d'un grenier : sa poutre, son palan et la caisse qui monte. */
function hoist(b, style, x, y, front) {
  dormer(b, style, style.faction, x, y, front - 0.06);
  b.beam('darkPlanks', [x, y + 0.72, front - 0.6], [x, y + 0.72, front + 0.75], 0.09);
  // Assez haut pour qu'on passe dessous.
  b.line([x, y + 0.7, front + 0.68], [x, y - 0.02, front + 0.68], 0.018);
  crate(b, x, y - 0.4, front + 0.68, 0.36, 0.4);
}

function warehouse(b, style) {
  hallBuilding(b, 'warehouse', style, ({ w, d }) => {
    if (style.faction === 'spanish') {
      b.at(0, 0, d / 2, 0, () => porch(b, style, w - 0.1, { depth: 0.7, count: 4 }));
      return;
    }
    if (style.faction === 'french') hoist(b, style, 1, 1.5, d / 2);
    const [y, z] = [style.faction === 'french' ? 1.3 : 1.36, d / 2 + 0.03];
    b.at(style.faction === 'english' ? 0 : -w / 2 + 0.42, 0, z, 0, () => banner(b, style.faction, 0, y, 0, 0.4, 0.9));
  });
  // Marchandises qui attendent dehors, de chaque côté du passage.
  for (const [x, z, size, turn, up] of [[2.1, -1.4, 0.6, 0.2, 0], [1.45, -1.5, 0.46, 0.1, 0], [2, -1.35, 0.44, 0.7, 0.6]]) crate(b, x, Y + up, z, size, turn);
  for (const [x, z] of [[2.3, 1.05], [1.85, 1.15], [2.3, 1.5], [1.85, 1.6]]) barrel(b, x, Y, z);
  sacks(b, 1.3, Y, 1, 0.3);
  if (style.faction === 'english') cart(b, -0.2, Y, 1.62, 3.1);
  b.route('docker', [[1.15, Y, -0.85], [1.5, Y, -0.3], [2.3, Y, 0]]);
  worker(b, 'clerk', 1.75, 0.62, TOWARDS_SEA);
  pile(b, 1.25, 1.6, Math.PI);
}

function shipyard(b, style) {
  platform(b, style, ...DECKS.shipyard);
  slipway(b, style);
  planksPile(b, 1.5, Y, -1.4, 0.03, 2.2);
  barrel(b, 3.1, Y, -1.55);
  barrel(b, 2.85, Y, -1.2);
  b.mark('stand_carpenter', 0.88, GROUND + 0.03, SLIP - 1.25, -Math.PI / 2);
  b.mark('stand_carpenter', -0.9, GROUND + 1.39, SLIP + 1.35, Math.PI / 2);
  sawhorse(b, 2.55, 0.72, -TOWARDS_SEA);
  b.route('docker', [[2.6, Y, -0.4], [2.2, Y, -0.1], [1.6, Y, -0.12], [1.15, Y, -0.45]]);
  coil(b, 3.2, Y, 1.5);
  anchor(b, 3.1, Y, -0.4, 1.3);
  lampPost(b, -3.2, Y, 1.55, 0.6);
}

/** Dessine au pied de la tour, sa porte vers la mer. */
export const atTower = (b, draw) => b.at(-0.1, GROUND, 0, TOWARDS_SEA, draw);

function watchtower(b, style) {
  platform(b, style, ...DECKS.tower);
  atTower(b, () => tower(b, style));
  if (style.faction !== 'pirate') {
    shrub(b, -1.6, GROUND, -1.6, 0.5, 4);
    shrub(b, 1.55, GROUND, -1.6, 0.42, 6, true);
  }
  barrel(b, 1.6, Y, 1.6);
  crate(b, 1.55, Y, 1.1, 0.4, 0.3);
  cannonballs(b, 1.4, Y, -1.15);
  b.mark('stand_guard', 1.62, Y, -0.72, 0);
}

/** Alambic de cuivre sur son foyer, et le serpentin qui rejoint un tonneau. */
function still(b, x, z, turn) {
  b.at(x, GROUND, z, turn, () => {
    b.cylinder('stone', [0.5, 0.56, 0.5, 10], 0, 0.25, 0);
    b.box('glow', [0.3, 0.2, 0.05], 0, 0.2, 0.53);
    b.add('bronze', new THREE.SphereGeometry(0.5, 12, 8), 0, 0.9, 0);
    b.cylinder('bronze', [0.12, 0.28, 0.55, 9], 0, 1.5, 0);
    b.beam('bronze', [0, 1.72, 0], [0.95, 1.3, 0], 0.12);
    b.beam('bronze', [0.95, 1.35, 0], [0.95, 0.75, 0], 0.1);
    barrel(b, 0.95, 0.02, 0);
  });
}

/** Four à coupole, blanchi à la chaux, sa bouche vers la mer. */
function oven(b, style, x, z) {
  b.at(x, GROUND, z, 0, () => {
    b.cylinder('ochrePlaster', [0.82, 0.86, 0.34, 14], 0, 0.17, 0);
    b.add(style.wall, new THREE.SphereGeometry(0.76, 14, 8, 0, Math.PI * 2, 0, Math.PI / 2), 0, 0.34, 0);
    b.box('shadow', [0.06, 0.42, 0.42], 0.74, 0.54, 0);
    b.box('glow', [0.08, 0.13, 0.3], 0.75, 0.42, 0);
    for (const side of [-1, 1]) b.box('terracotta', [0.12, 0.44, 0.1], 0.76, 0.55, side * 0.26);
    b.box('terracotta', [0.12, 0.1, 0.62], 0.76, 0.8, 0);
    b.box(style.wall, [0.26, 0.8, 0.26], -0.36, 1.2, 0);
    b.box('terracotta', [0.34, 0.08, 0.34], -0.36, 1.62, 0);
    b.mark('smoke', -0.36, 1.75, 0);
  });
}

/** Distillerie : une halle, deux alambics et le rhum qui vieillit dehors. */
function distillery(b, style) {
  hallBuilding(b, 'distillery', style);
  if (style.faction === 'pirate') {
    still(b, 0.95, 1.25, -0.2);
    b.at(1.05, GROUND, -1.35, 0, () => cask(b, 0.6, 1.1));
  } else {
    // La porte s'ouvre entre les deux.
    still(b, 1.15, -1.35, 0.5);
    if (style.faction === 'spanish') oven(b, style, 1, 1.15);
    else still(b, 0.95, 1.2, -0.2);
  }
  if (style.faction === 'french') {
    // Lanterne d'aération sur le faîte.
    const y = GROUND + 2.28;
    b.box('pale', [0.5, 0.4, 0.8], -1.2, y, -0.1);
    for (const side of [-1, 1]) for (const up of [-0.08, 0.06]) b.box('darkPlanks', [0.04, 0.06, 0.6], -1.2 + side * 0.26, y + up, -0.1);
    b.at(-1.2, y + 0.2, -0.1, TOWARDS_SEA, () => b.add(style.roof, gable(1, 0.3, 0.75), 0, 0, 0));
  }
  for (const [x, up, z] of [[2.44, 0, -1.2], [2.44, 0, -1.68], [2.44, 0.62, -1.44], [2.4, 0, 1.6], [2, 0, 1.72]]) barrel(b, x, Y + up, z);
  b.route('docker', [[2.1, Y, -0.95], [1.6, Y, -0.45], [1, Y, -0.1]]);
  vat(b, 2.2, 0.75, TOWARDS_SEA);
}

/** Toiles tendues sur des portiques, face à la mer. */
function racks(b, tiles) {
  tiles.forEach((tile, i) => {
    b.at(0.7 + i * 0.75, GROUND, 1.3, 0, () => {
      for (const z of [-0.64, 0.64]) b.cylinder('darkPlanks', [0.05, 0.06, 1.7, 6], 0, 0.85, z);
      b.beam('darkPlanks', [0, 1.65, -0.72], [0, 1.65, 0.72], 0.07);
      b.box(tile, [0.05, 1.25, 1.1], 0, 0.98, 0, 0, 0, i % 2 ? 0.05 : -0.05);
    });
  });
}

/** Longues pièces teintes qui pendent de fils, de la maison au bord de la cour. */
function clothesLines(b) {
  const tiles = ['redCloth', 'yellowCloth', 'whiteCloth'];
  [-1.5, 0.95, 1.6].forEach((z, row) => {
    const [from, to, height] = [-0.25, 2.4, 2.45 - row * 0.25];
    b.cylinder('darkPlanks', [0.05, 0.07, height, 6], to, GROUND + height / 2, z, 0.02, 0, -0.05);
    b.line([from, GROUND + height, z], [to, GROUND + height - 0.05, z], 0.02);
    for (let i = 0; i < 3; i++) {
      const length = 1.5 - ((i + row) % 3) * 0.22;
      b.box(tiles[(i + row) % 3], [0.58, length, 0.035], from + 1 + i * 0.63, GROUND + height - 0.06 - length / 2, z, row * 0.03 - 0.03, 0, 0);
    }
  });
}

/** Grande voile rapiécée qui pend de sa vergue, entre deux mâts de fortune. */
function mendedSail(b) {
  b.at(1, GROUND, 1.36, 0.12, () => {
    for (const side of [-1, 1]) b.beam('darkPlanks', [0.1, 0, side * 0.78], [-0.05, 3.1, side * 0.66], 0.13);
    b.beam('planks', [0, 2.85, -0.9], [0, 2.85, 0.9], 0.11);
    const at = (u, v) => [0.34 * Math.sin(v * Math.PI) + 0.12 * v, 2.8 - v * 2.15, (u - 0.5) * (1.2 + v * 0.2)];
    const sail = grid(8, 8, (u, v) => [at(u, v), [u, v]]);
    b.add('linen', sail);
    for (const [u, v, size, tile] of [[0.3, 0.3, 0.45, 'wine'], [0.68, 0.55, 0.5, 'sack'], [0.35, 0.72, 0.42, 'sack'], [0.75, 0.2, 0.36, 'wine']]) {
      const [x, y, z] = at(u, v);
      b.box(tile, [0.03, size, size * 0.9], x + 0.03, y, z, 0.12, 0, (0.5 - v) * 0.8);
    }
    for (const side of [0, 1]) b.line(at(side, 1), [0.6, 0.05, (side - 0.5) * 1.6], 0.018);
  });
}

/** Atelier de toile : chaque civilisation sèche ses pièces à sa façon. */
function clothWorkshop(b, style) {
  hallBuilding(b, 'cloth_workshop', style);
  if (style.faction === 'pirate') {
    mendedSail(b);
    worker(b, 'weaver', 1.95, 1.05, Math.PI);
  } else {
    if (style.faction === 'spanish') clothesLines(b);
    else racks(b, style.faction === 'french' ? ['blueCloth', 'whiteCloth', 'blueCloth'] : ['whiteCloth', 'yellowCloth', 'whiteCloth']);
    loom(b, 2.05, -0.95, Math.PI, style.faction === 'spanish' ? 'redCloth' : 'linen');
  }
  for (const [y, z] of [[0.18, 0], [0.18, 0.37], [0.5, 0.185]]) {
    b.cylinder('whiteCloth', [0.18, 0.18, 1.5, 9], 1.2, GROUND + y, z - 1.8, 0, 0, Math.PI / 2);
  }
  scan(b, 'basket', 0.4, Y, 1.35, 0.4, 1.2);
  scan(b, 'basket', 0.05, Y, 1.6, 1.9, 1.1);
  b.route('woman', [[0.9, Y, -1.05], [1.1, Y, -0.35], [1.5, Y, 0.1]]);
}

/** Poudrière : son magasin, loin de tout feu, et sa meule. */
function powderMill(b, style) {
  platform(b, style, ...DECKS.powder_mill);
  magazine(b, style);
  atMagazine(b, () => {
    b.at(1.36, 0, 0.95, TOWARDS_SEA, () => banner(b, style.faction, 0, 1.4, 0.02, 0.36, 0.8));
  });
  b.at(1.35, GROUND, -0.95, 0.4, () => {
    b.cylinder('stone', [0.75, 0.8, 0.3, 14], 0, 0.15, 0);
    b.cylinder('paleStone', [0.42, 0.42, 0.2, 14], 0.35, 0.72, 0, 0, 0, Math.PI / 2);
    b.cylinder('darkPlanks', [0.06, 0.06, 1.35, 6], 0, 0.85, 0);
    b.beam('darkPlanks', [-0.95, 0.74, 0], [0.75, 0.74, 0], 0.08);
  });
  for (const [x, up, z] of [[1, 0, 0.95], [1.5, 0, 0.95], [1.25, 0, 1.4], [1.25, 0.62, 1.1], [1.74, 0, 1.44]]) barrel(b, x, Y + up, z);
  cannonballs(b, 2.3, Y, 1.6);
  sacks(b, 2.35, Y, -1.4, 0.8);
  b.route('docker', [[0.75, Y, 0.1], [1.7, Y, 0.1], [0.75, Y, 0.45]]);
  mortar(b, 2, 0.78, -TOWARDS_SEA);
}

/** Comptoir commercial, où la métropole vient acheter. */
function tradingPost(b, style) {
  hallBuilding(b, 'trading_post', style);
  countingHouse(b, style, hallOf('trading_post', style));
}

/** Clôture autour d'une maison, ouverte devant la porte. */
function yard(b, [left, right], front, back) {
  const gate = 0.5;
  fence(b, [left, back], [left, front], 3);
  fence(b, [left, front], [-gate, front], 4);
  fence(b, [gate, front], [right, front], 5);
  fence(b, [right, front], [right, back], 6);
  fence(b, [right, back], [left, back], 7);
}

/** Maisons de la ville, posées à même le sol. */
function cottage(b, style) {
  hallBuilding(b, 'cottage', style, ({ w, d }) => {
    if (style.faction === 'spanish') b.at(0, 0, d / 2, 0, () => porch(b, style, w - 0.3, { depth: 0.5 }));
  });
  barrel(b, 1.68, 0, 0.62);
  shrub(b, 1.75, 0, -0.75, 0.5, 5, true);
  woodpile(b, -1.72, -0.15, -TOWARDS_SEA);
  vegetables(b, 2.75, 0.35, 1.25, 1.9);
  vegetables(b, -0.75, -1.95, 1.9, 1.1, 8);
  laundry(b, -2.7, 0.2, 2, style.faction);
  yard(b, [-3.2, 3.6], 1.72, -2.75);
  for (const [x, z, turn] of [[-1.05, 1.42, 0.6], [-1.7, 1.2, 2.5], [1.55, 1.35, 1.9]]) b.mark('stand_hen', x, 0, z, turn);
  for (const [x, z, turn] of [[1, -1.6, 0.6], [1.5, -2.1, 3.4]]) b.mark('stand_hen', x, 0, z, turn);
  b.mark('stand_gardener', 2, 0, 0.5, 0.1);
  b.mark('stand_gardener', -0.6, 0, -2.6, TOWARDS_SEA);
}

function manor(b, style) {
  hallBuilding(b, 'manor', style);
  shrub(b, -2.2, 0, 0.8, 0.5, 8, true);
  pot(b, 1.6, 0, 1.35, 3);
  barrel(b, 2.3, 0, -0.85);
  woodpile(b, 2.3, 0.15, TOWARDS_SEA);
  vegetables(b, -3.05, 0.35, 1.05, 1.9, 9);
  laundry(b, 3.1, 0.25, 1.9, style.faction, 11);
  vegetables(b, 1.55, -2, 2.1, 1.1, 12);
  b.at(-1.3, 0, -1.95, TOWARDS_SEA, () => laundry(b, 0, 0, 2.2, style.faction, 15));
  yard(b, [-3.75, 3.6], 1.72, -2.75);
  for (const [x, z, turn] of [[1.2, 1.5, 0.4], [1.95, 1.3, 2.9], [0, -1.6, 0.8], [-0.2, -2.3, 2.6]]) b.mark('stand_hen', x, 0, z, turn);
  b.mark('stand_gardener', -2.25, 0, 0.1, Math.PI);
  b.route('woman', [[2.75, 0, 0.4], [2.6, 0, 1.45], [0.35, 0, 1.45], [-2.2, 0, 1.45]]);
}

/** Scierie : une halle ouverte, sa grande scie et ses grumes. */
function sawmill(b, style) {
  const hall = hallOf('sawmill', style);
  hallBuilding(b, 'sawmill', style);
  sawmillYard(b, style, (draw) => atHall(b, hall, () => draw(hall.plan)));
}

const KINDS = {
  sawmill, warehouse, shipyard, tower: watchtower, cottage, manor,
  distillery, cloth_workshop: clothWorkshop, powder_mill: powderMill, trading_post: tradingPost,
};

/** Bâtiments que chaque civilisation est seule à construire. */
export const LANDMARKS = {
  french: ['fur_house', 'royal_arsenal', 'musketeers_hall'], spanish: ['mission', 'mint', 'presidio'],
  pirate: ['tavern', 'wreckers_light'],
};

const COMPLETE = {
  ...landmarks, tavern, royal_arsenal: royalArsenal, mint, wreckers_light: wreckersLight, musketeers_hall: musketeersHall, presidio,
};

export const buildings = {
  ...sawmillParts(SCALE),
  ...Object.fromEntries(
    Object.entries(KINDS).flatMap(([kind, draw]) => Object.keys(STYLES).map((faction) => [
      `building_${kind}_${faction}`,
      () => {
        const b = new Builder();
        draw(b, STYLES[faction]);
        return b.build(SCALE);
      },
    ])),
  ),
  ...Object.fromEntries(Object.entries(LANDMARKS).flatMap(([faction, kinds]) => kinds.map((kind) => [
    `building_${kind}_${faction}`,
    () => {
      const [b, style] = [new Builder(), STYLES[faction]];
      if (HALLS[kind]) hallBuilding(b, kind, style);
      else platform(b, style, ...DECKS[kind]);
      COMPLETE[kind](b, style, HALLS[kind] && hallOf(kind, style));
      return b.build(SCALE);
    },
  ]))),
};

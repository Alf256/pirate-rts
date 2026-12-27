import * as THREE from 'three';
import { Builder, grid, PAVERS } from './builder.js';
import { harpedCorners } from './hacienda.js';
import { arcade, doorAt, house, STYLES, windowAt, onWalls } from './houses.js';
import {
  anchor, barrel, cannon, cannonballs, cart, coil, crate, lampPost, planksPile, pot, rocks,
  rowboat, sacks, shrub, stall, tent,
} from './props.js';
import { dome, hipRoof } from './roofs.js';
import { fortPiece, scan } from './scans.js';
import { random } from './shared.js';
import { tower } from './towers.js';
import { fishRack, netHeap, sign } from './yards.js';

/** +X regarde la mer. Les cotes sont en mètres de maquette, multipliées par SCALE. */
export const SCALE = 1.2;
export const GROUND = 1.65;
const PIER = 1;
/** Quai : du côté des terres au bord de l'eau, puis demi-largeur. */
export const QUAY = { back: -6.3, front: 1.7, half: 5.7 };
const { back: BACK, front: FRONT, half: HALF } = QUAY;
const TOWARDS_SEA = Math.PI / 2;
/** Largeur du tablier de bois. */
const DECK = 1.5;
/** Place de la porte dans le rempart ou la palissade : `Doorway.PORT_GATE` dans le jeu. */
const GATE = -1.75;
/** Où des porteurs débarquent, aux niveaux 2 à 4 : voir `port_bustle.js`. */
const PASSAGES = [4.62, -1.45, -3.4];

/** Soubassement, dallage, bordures et pontons d'accostage. */
export function quay(b, style, [back, front, half], { hasFenders = true, sides = [-1, 1], passages = [] } = {}) {
  const [width, middle] = [front - back, (front + back) / 2];
  const isWooden = style.faction === 'pirate';
  const wall = isWooden ? 'darkPlanks' : style.ground;
  b.box(wall, [width, 4.6, half * 2], middle, GROUND - 2.32, 0);
  const deck = hasFenders ? DECK : 0;
  const top = (tile, from, to, y, isUpright) => b.sheet(tile, [
    [from, y, half], [to, y, half], [to, y, -half], [from, y, -half],
  ], isUpright, isWooden ? undefined : PAVERS);
  top(isWooden ? 'greyPlanks' : 'paving', back, front - deck, GROUND);
  const edge = isWooden ? 'darkPlanks' : 'paleStone';
  // Muret du côté des terres et sur les flancs.
  for (const side of sides) quayEdge(b, style, [back, front, half], side, deck);
  b.box(edge, [0.34, 0.16, half * 2], back + 0.13, GROUND + 0.03, 0);
  if (!hasFenders) {
    b.box(edge, [0.34, 0.16, half * 2], front - 0.13, GROUND + 0.03, 0);
    return;
  }
  wharfDeck(b, style, front, half, DECK, passages);
}

/** Tablier de bois au bord de l'eau, sur ses pieux. `passages` : où l'on débarque, sans pieu. */
export function wharfDeck(b, style, front, half, deck = DECK, passages = []) {
  const isWooden = style.faction === 'pirate';
  const { range } = random(13);
  const count = Math.round((half * 2) / 0.4);
  for (let i = 0; i < count; i++) {
    b.box(isWooden ? 'greyPlanks' : 'planks', [deck + 0.14, 0.09, (half * 2) / count - 0.025],
      front - deck / 2 + 0.07, GROUND + 0.02 + range(-0.012, 0.012), ((i + 0.5) / count - 0.5) * half * 2);
  }
  b.box('darkPlanks', [0.16, 0.2, half * 2], front + 0.1, GROUND - 0.14, 0);
  b.box('darkPlanks', [0.12, 0.16, half * 2], front + 0.08, GROUND - 0.95, 0);
  const posts = Math.round((half * 2) / 1.05);
  for (let i = 0; i <= posts; i++) {
    const z = (i / posts - 0.5) * (half * 2 - 0.2);
    if (Math.abs(z) < 0.9 || passages.some((at) => Math.abs(z - at) < 0.4)) continue;
    const height = range(2.3, 2.65);
    b.cylinder('darkPlanks', [0.12, 0.14, height, 7], front + 0.2, GROUND + 0.42 - height / 2, z);
    if (i % 3 === 0) b.cylinder('rope', [0.145, 0.145, 0.16, 7], front + 0.2, GROUND + 0.2, z);
  }
}

/** Bordure d'un flanc du quai. */
function quayEdge(b, style, [back, front, half], side, deck = DECK) {
  b.box(style.faction === 'pirate' ? 'darkPlanks' : 'paleStone', [front - back - deck, 0.16, 0.34],
    (back + front - deck) / 2, GROUND + 0.03, side * (half - 0.13));
}

/** Ponton de bois en L : deux travées et demie vers le large, puis une le long du bord. */
function pier(b, style) {
  for (const [kind, x, z, turn] of [['pier_2', 2.55, 0, 1], ['pier_3', 4.75, 0, 1], ['pier_2', 6.15, 0, 1], ['pier_3', 6.2, 2.02, 0]]) {
    scan(b, kind, x, PIER + 0.03, z, turn * TOWARDS_SEA, 0.78);
  }
  const wood = style.faction === 'pirate' ? 'greyPlanks' : 'planks';
  for (let i = 0; i < 3; i++) b.box(wood, [0.32, 0.1, 1.5], 1.6 + i * 0.24, GROUND - 0.12 - i * 0.18, 0);
  barrel(b, 6.68, PIER + 0.05, 3.2);
  barrel(b, 6.3, PIER + 0.05, 3.35);
  crate(b, 5.85, PIER + 0.05, 3.1, 0.4, 0.3);
  sacks(b, 6.45, PIER + 0.05, -0.55, 0.4);
  coil(b, 4.9, PIER + 0.05, 0.62);
  lampPost(b, 6.75, PIER, 0.98, 2.4);
  rowboat(b, 4.05, 0.12, 2.15, 0.25, true);
  netHeap(b, 5.95, PIER + 0.05, 1.45, 0.5);
  b.mark('stand_fisher', 6.95, PIER + 0.05, 2.35, -0.15);
}

/** Grue de levage, ses poulies et sa charge. */
export function crane(b, x, z) {
  b.at(x, GROUND, z, 0, () => {
    b.box('darkPlanks', [0.95, 0.14, 0.95], 0, 0.1, 0, 0, 0.2);
    b.beam('darkPlanks', [0, 0, 0], [0, 2.3, 0], 0.17);
    for (const [i, k] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) b.beam('darkPlanks', [i * 0.42, 0.15, k * 0.42], [0, 0.95, 0], 0.09);
    b.beam('darkPlanks', [-0.55, 1.75, 0], [1.55, 3, 0], 0.14);
    b.beam('darkPlanks', [0, 1.1, 0], [0.8, 2.5, 0], 0.09);
    b.line([-0.5, 1.8, 0], [0, 2.3, 0], 0.02);
    b.line([0, 2.3, 0], [1.5, 3, 0], 0.02);
    b.cylinder('iron', [0.1, 0.1, 0.07, 8], 1.5, 2.94, 0, Math.PI / 2);
    // Treuil.
    b.cylinder('planks', [0.13, 0.13, 0.5, 8], -0.3, 0.62, 0, Math.PI / 2);
    b.line([-0.3, 0.7, 0], [1.42, 2.9, 0], 0.018);
    b.line([1.58, 2.92, 0], [1.58, 1.5, 0], 0.022);
    for (const [i, k] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) b.line([1.58, 1.5, 0], [1.58 + i * 0.2, 1.14, k * 0.2], 0.014);
    crate(b, 1.58, 0.68, 0, 0.44, 0.3);
  });
}

const place = (b, x, z, turn, draw) => b.at(x, GROUND, z, turn, draw);

/** Clocher blanc à la croix dorée. */
export function bellTower(b, style) {
  const [side, height] = [1.25, 3.2];
  b.box(style.wall, [side, height, side], 0, height / 2, 0);
  b.box('paleStone', [side + 0.14, 0.36, side + 0.14], 0, 0.1, 0);
  b.hemAround(side + 0.14, side + 0.14);
  for (const y of [1.55, height]) b.box('paleStone', [side + 0.16, 0.12, side + 0.16], 0, y, 0);
  onWalls(b, side, side, (length, name) => {
    windowAt(b, style, 0, 2.3, { w: 0.24, h: 0.5, hasShutters: false });
    if (name === 'front') doorAt(b, style, 0, { w: 0.5, h: 0.82, isArched: true, hasLantern: false });
  });
  for (const [from, to] of [[0.3, 1.48], [1.62, height - 0.06]]) harpedCorners(b, side, side, from, to - from);
  // Chambre des cloches, ouverte sur quatre arcs.
  b.at(0, height + 0.06, 0, 0, () => {
    onWalls(b, side - 0.16, side - 0.16, (length) => arcade(b, style, length, 0.95, 1));
    b.cylinder('bronze', [0.09, 0.2, 0.3, 8], 0, 0.55, 0);
    b.box('darkPlanks', [side - 0.2, 0.07, 0.07], 0, 0.74, 0);
    b.box('paleStone', [side + 0.08, 0.12, side + 0.08], 0, 1, 0);
    dome(b, 'orangeRoof', 0, 1.06, 0, 0.54);
  });
}

/** Lanternon et coupole d'un pavillon français. */
export function cupola(b, style, y) {
  b.cylinder('paleStone', [0.52, 0.56, 0.12, 8], 0, y, 0);
  b.cylinder(style.wall, [0.4, 0.4, 0.62, 8], 0, y + 0.34, 0);
  for (let i = 0; i < 4; i++) {
    b.at(0, 0, 0, (i * Math.PI) / 2, () => {
      b.picture('window', 'french', 0.24, 0.42, 0, y + 0.36, 0.42);
      for (const side of [-1, 1]) b.box('pale', [0.05, 0.56, 0.06], side * 0.16, y + 0.34, 0.4);
    });
  }
  b.cylinder('paleStone', [0.5, 0.46, 0.1, 8], 0, y + 0.68, 0);
  dome(b, style.roof, 0, y + 0.72, 0, 0.42);
}

/** Bords du port. Une aile bâtie contre l'un d'eux le remplace : le jeu cache alors son mur. */
const [WALL_X, WALL_Y] = [BACK - 0.05, GROUND - 0.32];
const wallOf = (b, style) => (kind, at, z, turn) => fortPiece(b, style, kind, at, WALL_Y, z, turn, 0.2);

/** Rempart du côté des terres, percé d'une porte. */
function landWall(b, style) {
  const [x, base, wall] = [WALL_X, WALL_Y, wallOf(b, style)];
  wall('wall_thin_gate_01', x, GATE, Math.PI);
  for (const [kind, z] of [
    ['wall_thin_straight_03', GATE + 1.48], ['wall_thin_straight_04', GATE - 1.48],
    ['wall_thin_straight_01', GATE + 3.7], ['wall_thin_straight_04', GATE + 5.92], ['wall_thin_straight_03', GATE - 2.96],
  ]) wall(kind, x, z, Math.PI);
  // Porte de bois, ou grille chez les Français.
  scan(b, style.faction === 'french' ? 'gate' : 'door', x, base + 0.05, GATE, TOWARDS_SEA, style.faction === 'french' ? 0.29 : 0.37);
}

/** Palissade de pieux des pirates, percée d'une porte entre deux grands poteaux. */
function palisade(b, style) {
  const { range } = random(23);
  const [door, post] = [1.15, 0.78];
  for (let i = 0; i < 30; i++) {
    const height = range(1.4, 1.95);
    const z = -HALF + 0.15 + i * 0.385;
    if (Math.abs(z - GATE) < post) continue;
    b.cylinder('greyPlanks', [0.17, 0.19, height, 6], BACK + 0.2, GROUND + height / 2 - 0.1, z);
    b.cylinder('greyPlanks', [0, 0.17, 0.36, 6], BACK + 0.2, GROUND + height + 0.08, z);
  }
  for (const y of [0.5, 1.1]) {
    for (const [from, to] of [[-HALF + 0.1, GATE - post], [GATE + post, HALF - 0.1]]) {
      b.box('darkPlanks', [0.08, 0.12, to - from], BACK + 0.42, GROUND + y, (from + to) / 2);
    }
  }
  b.at(BACK + 0.2, GROUND, GATE, -TOWARDS_SEA, () => {
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.17, 0.21, 2.5, 8], side * post, 1.15, 0);
    b.box('darkPlanks', [post * 2 + 0.5, 0.2, 0.24], 0, 2.05, 0);
    b.box('greyPlanks', [post * 2, 0.42, 0.1], 0, 1.74, 0);
    doorAt(b, style, 0, { w: door, h: 1.42, hasLantern: false });
  });
}

/** Muret et tours d'angle d'un flanc. */
function flankWall(b, style, side) {
  wallOf(b, style)('wall_thin_straight_01', WALL_X + 1.4, side * (HALF + 0.05), side * TOWARDS_SEA);
}

function cornerTowers(b, style) {
  for (const side of [-1, 1]) fortPiece(b, style, 'tower_round', WALL_X, WALL_Y, side * (HALF + 0.02), side, [0.1, 0.165, 0.1]);
}

const quarters = {
  english(b, style) {
    place(b, -4.75, 0.75, TOWARDS_SEA, () => house(b, style, { w: 3.9, d: 1.9, chimney: true, dormers: [-0.9], dress: 2, hasSign: true }));
    place(b, -3, -0.95, 0, () => house(b, style, { w: 2.1, d: 1.55, hasDoor: false }));
    place(b, -5, 4.35, 0.06, () => house(b, style, { w: 1.9, d: 1.55, storeys: 1, chimney: true, dress: 1 }));
    place(b, -1.35, 4, TOWARDS_SEA, () => house(b, style, { w: 2.7, d: 2.1, storeys: 1, isBarn: true }));
    place(b, -4.1, -4, TOWARDS_SEA, () => tower(b, style, false));
  },
  french(b, style) {
    place(b, -4.85, 1, TOWARDS_SEA, () => house(b, style, { w: 5.6, d: 1.75, hasDoor: false, chimney: true }));
    place(b, -4.55, 1, TOWARDS_SEA, () => {
      house(b, style, { w: 1.9, d: 2.1, storeys: 3, dress: 2, hasSign: true, isPlain: true });
      cupola(b, style, 4.1);
    });
    place(b, -1.3, 4.1, TOWARDS_SEA, () => house(b, style, { w: 2.6, d: 1.9, storeys: 1, isBarn: true, isPlain: true }));
    place(b, -4.1, -4, TOWARDS_SEA, () => tower(b, style, false));
  },
  spanish(b, style) {
    place(b, -4.75, 3.35, TOWARDS_SEA, () => house(b, style, { w: 3.9, d: 1.9, chimney: true, dress: 2, hasSign: true }));
    place(b, -4.9, 0.2, TOWARDS_SEA, () => bellTower(b, style));
    place(b, -1.75, 3.7, TOWARDS_SEA, () => {
      const [w, d, h] = [3.4, 1.9, 1.35];
      b.box('paleStone', [w + 0.2, 0.2, d + 0.3], 0, 0.02, 0.05);
      b.at(0, 0, 0.05, 0, () => b.hemAround(w + 0.2, d + 0.3));
      b.box(style.wall, [w, h, d * 0.55], 0, h / 2, -d * 0.22);
      b.at(0, 0.1, d / 2, 0, () => arcade(b, style, w, h - 0.1, 4));
      for (const side of [-1, 1]) {
        b.at(side * (w / 2), 0.1, d * 0.27, side * TOWARDS_SEA, () => arcade(b, style, d * 0.46, h - 0.1, 1));
      }
      b.at(0, 0, d * 0.055, 0, () => doorAt(b, style, 0, { w: 0.6, h: 0.85 }));
      hipRoof(b, style, w, d, h + 0.04, { pitch: 0.36, over: 0.3 });
    });
    place(b, -4.1, -4, TOWARDS_SEA, () => tower(b, style, false));
  },
  pirate(b, style) {
    place(b, -4.7, 0.9, TOWARDS_SEA + 0.05, () => {
      house(b, style, { w: 3.5, d: 2, chimney: true, dress: 2, hasSign: true });
    });
    place(b, -4.9, 4.2, 0.12, () => house(b, style, { w: 2, d: 1.6, storeys: 1, dress: 1 }));
    place(b, -1.35, 3.85, TOWARDS_SEA - 0.07, () => house(b, style, { w: 2.8, d: 2, storeys: 1, isBarn: true }));
    place(b, -4.1, -3.9, 0.08, () => tower(b, style, false));
  },
};

/** Marchandises et mobilier du quai, communs à toutes les civilisations. */
function goodsOnQuay(b, style) {
  crane(b, 0.45, -2.6);
  const y = GROUND + 0.02;
  place(b, -1.2, 1.35, TOWARDS_SEA, () => stall(b, style.faction, 0, 0, 0));
  place(b, -1.45, -2.2, TOWARDS_SEA - 0.25, () => stall(b, style.faction, 0, 0, 0));
  for (const [x, z, size, turn, up] of [[0.75, 2.4, 0.5, 0.2, 0], [0.7, 2.95, 0.42, 0.5, 0], [0.75, 2.5, 0.38, 0.7, 0.5],
    [-1.9, -3.6, 0.5, 0.3, 0], [-1.35, -3.75, 0.44, 0.9, 0], [-1.7, -3.65, 0.36, 0.1, 0.5]]) crate(b, x, y + up, z, size, turn);
  for (const [x, z] of [[1.15, 1.75], [1.4, 2.1], [-2.3, -2.95], [-1.95, -2.9]]) barrel(b, x, y, z);
  sacks(b, 0.95, y, -4.15, 0.3);
  sacks(b, -2.2, y, 2.3, 1.3);
  fishRack(b, -0.55, y, -4.95, 0.05);
  scan(b, 'bucket', 0.35, y, -4.6, 0.4, 0.75);
  scan(b, 'basket', 0.1, y, -5.35, 1.2, 1.1);
  scan(b, 'basket', -1.05, y, 0.35, 0.3, 1.1);
  scan(b, 'box', -0.95, y, -3.35, 1.1, 0.75);
  scan(b, 'chest', -2.05, y, 3.05 - (style.faction === 'pirate' ? 5.2 : 0), 1.9, style.faction === 'pirate' ? 0.8 : 0.6);
  coil(b, 1.35, y + 0.04, -2.75);
  planksPile(b, 0.75, y + 0.04, 5.1, 0.04, 1.4);
  cart(b, -2.35, y, -0.35, -0.7);
  anchor(b, 0.8, y + 0.04, 3.8, 1.2);
  lampPost(b, 1.55, y, 1.45, 0.4);
  lampPost(b, 1.4, y, -2.2, 0.4);
  b.mark('stand_merchant', -1.95, y, 1.35);
  b.mark('stand_merchant', style.faction === 'pirate' ? -2.45 : -2.15, y, -2.05);
  // Du navire à la grange, entre les piles du stock (`port_node.tscn`), et d'un étal à l'autre.
  for (const [z, x, end] of [[0.35, 0.28, 3.3], [-0.35, -0.12, 2.15]]) {
    b.route('docker', [[6.1, PIER + 0.05, z], [2.5, PIER + 0.05, z], [1.95, y, z], [x, y, z], [x, y, end]]);
  }
  b.route('woman', [[-0.55, y, 1.2], [-0.5, y, -1.9], [-0.35, y, -4.2]]);
  // Verdure au pied des murs.
  if (style.faction !== 'pirate') {
    [[-5.75, -1.95, 0.75], [-5.7, 2.95, 0.55], [-2.4, -5.35, 0.6], [-1.5, -5.4, 0.45], [-3.1, 5.3, 0.6], [-5.8, -5.2, 0.7]]
      .forEach(([x, z, size], i) => shrub(b, x, GROUND, z, size, i + 2, i % 2 === 0));
    pot(b, -0.25, GROUND, 5.35, 4);
  }
  rocks(b, [[1.9, -0.1, 5.5, 0.6], [1.2, -0.1, 6.1, 0.75], [-0.4, 0, 6.05, 0.6], [2, -0.1, -5.6, 0.65], [1, -0.05, -6, 0.7],
    [-1.3, 0.1, -6, 0.6], [2.5, -0.2, 5, 0.35]]);
}

function port(faction) {
  const style = STYLES[faction];
  const isWooden = faction === 'pirate';
  const model = new THREE.Group();
  const layer = (name, draw) => {
    const b = new Builder();
    b.paving = isWooden ? null : GROUND;
    draw(b);
    const part = b.build(SCALE);
    part.name = name;
    model.add(part);
  };
  layer('port', (b) => {
    quay(b, style, [BACK, FRONT, HALF], { sides: [], passages: PASSAGES });
    if (!isWooden) cornerTowers(b, style);
    quarters[faction](b, style);
    pier(b, style);
    goodsOnQuay(b, style);
  });
  layer('edge_land', (b) => (isWooden ? palisade(b, style) : landWall(b, style)));
  for (const [name, side] of [['edge_left', -1], ['edge_right', 1]]) {
    layer(name, (b) => {
      quayEdge(b, style, [BACK, FRONT, HALF], side);
      if (!isWooden) flankWall(b, style, side);
    });
  }
  return model;
}

/** Campement d'un emplacement encore libre. */
function portSite() {
  const b = new Builder();
  const { range } = random(31);
  const floor = 0.98;
  for (let i = 0; i < 14; i++) {
    const x = (i - 6.5) * 0.43;
    const width = 2 * Math.sqrt(Math.max(0.6, 9.3 - x ** 2)) * range(0.9, 1.02);
    b.box('planks', [0.4, 0.1, width], x, floor - 0.04 + range(-0.015, 0.015), 0, 0, range(-0.015, 0.015));
  }
  for (const z of [-1.6, 0, 1.6]) b.box('darkPlanks', [5.2, 0.16, 0.16], 0, floor - 0.17, z);
  for (let i = 0; i < 10; i++) {
    const angle = (i / 10) * Math.PI * 2;
    const height = range(2.3, 2.8);
    b.cylinder('darkPlanks', [0.11, 0.14, height, 7], Math.cos(angle) * 2.85, floor + 0.35 - height / 2, Math.sin(angle) * 2.85);
  }
  tent(b, 'english', -1.2, floor, -1, 0.5, 1.15);
  crate(b, 0.9, floor, 1.5, 0.52, 0.3);
  crate(b, 1.5, floor, 1, 0.42, 0.8);
  crate(b, 0.95, floor + 0.52, 1.45, 0.36, 0.6);
  barrel(b, -0.2, floor, 1.95);
  barrel(b, 0.2, floor, 2.15);
  sacks(b, 1.4, floor, -0.9, 0.5);
  coil(b, -1.5, floor, 1.4, 1.1);
  planksPile(b, 0.5, floor, -1.9, 0.2, 1.6);
  rowboat(b, 3.6, 0.1, 1.6, 1.3);
  b.cylinder('darkPlanks', [0.06, 0.1, 6, 7], 0, 4, 0);
  b.add('whiteCloth', flagCloth(), 0, 6.3, 0, 0, -Math.PI / 4);
  return b.build(SCALE);
}

/** Pile de trois caisses : une cargaison sur un quai ou sur un pont. */
function crates() {
  const b = new Builder();
  for (const [x, y, z, turn] of [[0, 0, -0.7, 0.06], [0, 0, 0.7, -0.05], [0.04, 1.28, 0.02, 0.3]]) crate(b, x, y, z, 1.25, turn);
  return b.build();
}

/** Pavillon du navire qui porte l'explorateur. */
function explorerFlag() {
  const b = new Builder();
  b.cylinder('darkPlanks', [0.07, 0.1, 3.6, 7], 0, 1.8, 0);
  b.cylinder('gold', [0.03, 0.13, 0.2, 7], 0, 3.68, 0);
  b.add('greenCloth', flagCloth(), 0, 2.8, 0, 0, Math.PI);
  return b.build();
}

/** Drapeau blanc, gonflé par le vent. */
const flagCloth = () => grid(8, 3, (u, v) => [
  [u * 2.4, (v - 0.5) * 1.4, Math.sin(u * 5) * 0.16 * u], [u, 1 - v],
]);

export const ports = {
  ...Object.fromEntries(
    Object.keys(STYLES).map((faction) => [`port_${faction}`, () => port(faction)]),
  ),
  port_site: portSite,
  crates,
  explorer_flag: explorerFlag,
};

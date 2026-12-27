import * as THREE from 'three';
import { sawhorse } from './benches.js';
import { Builder, PAVERS } from './builder.js';
import { GROUND as FLOOR } from './courts.js';
import { arcade, house, levelsOf, STYLES } from './houses.js';
import { wayDecks, wayFrame, wayPiles } from './launchways.js';
import { bellTower, crane, cupola, GROUND, QUAY, SCALE, wharfDeck } from './ports.js';
import {
  anchor, banner, barrel, cannonballs, cart, coil, crate, flagpole, lampPost, lantern, planksPile, pot,
  rowboat, sacks, shrub, stall,
} from './props.js';
import { dormer, gableRoof } from './roofs.js';
import { random } from './shared.js';
import { MOUTH, slipway, SLIP } from './slipways.js';
import { mast, pennant, shed } from './upgrade_parts.js';
import { footings, layered, scaffold, stakes, supplies, wallTop } from './worksite_parts.js';
import { fishRack, netHeap, woodpile } from './yards.js';

/**
 * Ailes du port : l'entrepôt d'un côté du quai, le chantier naval de l'autre. Chaque aile
 * est une suite de tronçons de quai, dans l'axe du port : +X vers la mer, +Z en s'éloignant
 * de lui. Le jeu choisit leur ordre pour chaque port et les pose le long du rivage
 * (`PortWing`) : le tablier `quay_*` se courbe avec la côte, les murs `body_*` la suivent.
 * Le sol n'est pas ici : le jeu le découpe pour chaque côte (`WingFloor`).
 */
const TOWARDS_SEA = Math.PI / 2;
const { back: BACK, front: FRONT, half: HALF } = QUAY;
/** La plage, au pied du quai. */
const LAND = 1.22;
const TOP = GROUND + 0.02;

/**
 * Longueur de chaque tronçon et fond de ses murs, comme dans `PortWing.PIECES`. Au bord de
 * l'eau, le quai de tous a le même fond ; au deuxième rang, une rue les en sépare.
 */
const PIECES = {
  warehouse: {
    wharf: { length: 5.2, back: -2.7 },
    long: { length: 7.4, back: -6.8 },
    gate: { length: 3.6, back: -4.9 },
    twin: { length: 7.8, back: -6.4 },
    tip: { length: 2.6, back: -2.7 },
  },
  shipyard: {
    wharf: { length: 4.8, back: -2.7 },
    hall: { length: 7.6, back: -5.5 },
    ways: { length: 7.2, back: -4.7 },
    timber: { length: 5, back: -5.8 },
    tip: { length: 2.4, back: -2.7 },
  },
};
const QUAY_BACK = -6.4;

/** Tablier d'un tronçon de quai, par petites longueurs qui se courbent ensemble. */
function strip(b, style, { length }) {
  const count = Math.round(length / 1.3);
  for (let i = 0; i < count; i++) {
    b.at(0, 0, ((i + 0.5) / count - 0.5) * length, 0, () => wharfDeck(b, style, FRONT, length / count / 2));
  }
}

/** Lucarne de levage d'un grenier : sa poutre, son palan et la caisse qui monte. */
function hoist(b, style, x, y, front) {
  dormer(b, style, style.faction, x, y, front - 0.06);
  b.beam('darkPlanks', [x, y + 0.72, front - 0.6], [x, y + 0.72, front + 0.75], 0.09);
  // Assez haut pour qu'on passe dessous.
  b.line([x, y + 0.7, front + 0.68], [x, y - 0.02, front + 0.68], 0.018);
  crate(b, x, y - 0.4, front + 0.68, 0.36, 0.4);
}

/** Quelques marches du quai à la plage, vers +Z. */
function steps(b, style, x, z, width = 1.5) {
  const tile = style.faction === 'pirate' ? 'greyPlanks' : 'paleStone';
  for (let i = 0; i < 3; i++) b.box(tile, [width, 0.7, 0.3], x, GROUND - 0.36 - i * 0.14, z + 0.15 + i * 0.28);
}

/** Fond d'un quai ouvert : un arbre, le puits ou des marchandises, à l'ombre des magasins. */
function backOf(b, style, seed) {
  const { range } = random(seed);
  shrub(b, -5.3, GROUND, -1.5, 0.75, seed, true);
  pot(b, -5.5, GROUND, 1.9, seed + 2);
  cart(b, -4.1, TOP, 0.4, range(-0.4, 0.4) + 1.3);
  for (const [x, z] of [[-5.4, 0.9], [-5.6, 0.45], [-5.2, 0.5]]) barrel(b, x, TOP, z);
  crate(b, -4.9, TOP, 1.9, 0.56, range(0, 0.6));
}

// --- Quais ouverts, un visage différent d'un port à l'autre -------------------------------

const WHARVES = {
  /** Marché : deux étals, leurs paniers et leurs barils. */
  market(b, style) {
    stall(b, style.faction, -1.35, GROUND, -1.2, TOWARDS_SEA);
    stall(b, style.faction, -1.5, GROUND, 1.15, TOWARDS_SEA);
    for (const [x, z] of [[-2.2, 0], [-1.9, 0.25], [0.2, -2]]) barrel(b, x, TOP, z);
    sacks(b, -0.3, TOP, 2.1, 0.5);
    crate(b, -2.2, TOP, -2.1, 0.5, 0.3);
    lampPost(b, 0.95, TOP, 0.05, 0.4);
    b.rounds('merchant', [[-0.35, TOP, -0.05, 0], [-0.35, TOP, -1.2, Math.PI], [-0.35, TOP, 1.15, Math.PI]]);
    b.route('woman', [[0.3, TOP, -1.6], [0.35, TOP, 0.9]]);
  },
  /** Pêche : barque sur ses chantiers, claies de poisson et filets. */
  fishing(b, style) {
    b.at(-1.15, GROUND + 0.32, -0.9, 0, () => rowboat(b, 0, 0, 0, 0.12));
    for (const x of [-1.9, -0.4]) b.box('darkPlanks', [0.16, 0.34, 0.9], x, GROUND + 0.17, -0.9);
    fishRack(b, -1.7, GROUND, 1.45, 0.05);
    netHeap(b, 0.3, TOP, 1.35, 0.5);
    barrel(b, -2.3, TOP, 0.3);
    coil(b, 0.8, TOP + 0.03, -2);
    lampPost(b, 0.95, TOP, 2.2, 0.6);
    b.mark('stand_carpenter', -0.9, TOP, 0.2, TOWARDS_SEA);
    if (style.faction !== 'pirate') anchor(b, 0.4, GROUND, 0.1, 0.4);
  },
  /** Placette : un jardin, un banc et le drapeau. */
  garden(b, style) {
    flagpole(b, style.faction, -0.7, GROUND, 0, 4.4);
    for (const side of [-1, 1]) {
      b.box(style.faction === 'pirate' ? 'darkPlanks' : 'paleStone', [1.5, 0.3, 1.4], -1.75, GROUND + 0.14, side * 1.45);
      b.box('strawBand', [1.3, 0.06, 1.2], -1.75, GROUND + 0.3, side * 1.45);
      shrub(b, -1.95, GROUND + 0.32, side * 1.2, 0.5, side + 5, true);
      shrub(b, -1.4, GROUND + 0.32, side * 1.75, 0.42, side + 9, true);
      b.box('planks', [0.34, 0.07, 1.2], -0.5, GROUND + 0.34, side * 1.5);
      for (const k of [-1, 1]) b.box('darkPlanks', [0.28, 0.32, 0.08], -0.5, GROUND + 0.16, side * 1.5 + k * 0.45);
      pot(b, 0.75, GROUND, side * 2.1, side + 3);
    }
    lampPost(b, 0.95, TOP, 0.9, 0.5);
    cannonballs(b, 0.7, GROUND, -1);
    b.rounds('gardener', [[-2.35, TOP, 0.35, -TOWARDS_SEA], [-1.4, TOP, 0.35, -TOWARDS_SEA], [-1.4, TOP, -0.35, TOWARDS_SEA]]);
    b.route('merchant', [[0.4, TOP, -1.7], [0.45, TOP, 1.6]]);
  },
};

const wharf = (name) => (b, style) => {
  WHARVES[name](b, style);
  backOf(b, style, name.length);
};

/** Bout du quai : son fanal, ses amarres et des marches vers la plage. */
function tip(b, style, { length }) {
  lampPost(b, 0.9, TOP, length / 2 - 0.45, 0.8);
  barrel(b, -1.9, TOP, 0.3);
  barrel(b, -1.5, TOP, 0.65);
  crate(b, -1.8, TOP, -0.5, 0.56, 0.2);
  coil(b, 0.2, TOP + 0.03, -0.4);
  mast(b, -0.6, GROUND, length / 2 - 0.4, 3.4, { french: 'blueCloth', spanish: 'yellowCloth' }[style.faction] ?? 'redCloth');
  steps(b, style, QUAY_BACK / 2, length / 2);
  sacks(b, -5.5, TOP, -0.2, 0.5);
  crate(b, -5.1, TOP, 0.55, 0.5, 0.4);
}

// --- Entrepôt ---------------------------------------------------------------------------

/** Corps de logis de chaque tronçon : { x, y, z, turn, plan }, la porte vers le quai. */
const BODIES = {
  long: ({ faction }) => [{
    x: -3.85, y: GROUND, z: 0, turn: TOWARDS_SEA,
    plan: {
      w: 6.7, d: 2.5, storeys: 2, isBarn: true, isPlain: true, chimney: true,
      ...(faction === 'pirate' && { storeys: 1, tall: 1.9, roof: 'hull' }),
    },
  }],
  twin: ({ faction }) => [-1, 1].map((side) => ({
    x: -3.45, y: GROUND, z: side * 2.55, turn: side > 0 ? Math.PI : 0,
    plan: {
      w: 4.9, d: 2.1, storeys: 1, tall: 1.6, isBarn: true, isPlain: true,
      ...(faction === 'pirate' && { roof: side > 0 ? 'thatch' : 'canvas' }),
    },
  })),
  hall: ({ faction }) => [{
    x: -3.95, y: GROUND, z: 0, turn: TOWARDS_SEA,
    plan: {
      w: 6.9, d: 2.3, storeys: 2, isBarn: true, isPlain: true, chimney: true,
      ...(faction === 'pirate' && { storeys: 1, tall: 1.9, roof: 'canvas' }),
    },
  }],
  // La grande halle au-dessus de la cale, et l'atelier par où l'on entre.
  ways: ({ faction }) => [
    {
      x: FACADE - 2.05, y: GROUND, z: 0, turn: TOWARDS_SEA,
      plan: {
        w: 4.5, d: 4.1, storeys: 2, tall: 1.45, hasDoor: false, isPlain: true,
        ...(faction === 'pirate' && { storeys: 1, tall: 2.9 }),
      },
    },
    {
      x: FACADE - 1.7, y: GROUND, z: -2.72, turn: TOWARDS_SEA,
      plan: { w: 1.65, d: 2.5, storeys: 1, tall: 1.5, isPlain: true, ...(faction === 'pirate' && { roof: 'canvas' }) },
    },
  ],
};

const raise = (b, style, bodies) => {
  for (const { x, y, z, turn, plan } of bodies) b.at(x, y, z, turn, () => house(b, style, plan));
};

/** Long magasin parallèle au quai, son palan et ses marchandises prêtes à partir. */
function long(b, style) {
  raise(b, style, BODIES.long(style));
  for (const [x, z, size, turn, up] of [[-1.5, 2.6, 0.62, 0.2, 0], [-0.85, 2.75, 0.56, 0.1, 0], [-1.2, 2.7, 0.5, 0.7, 0.62], [-1.6, -2.9, 0.58, 0.4, 0]]) {
    crate(b, x, TOP + up, z, size, turn);
  }
  for (const [x, z] of [[-1.3, -2.3], [-0.9, -2.65], [0.4, 3]]) barrel(b, x, TOP, z);
  b.route('docker', [[0.55, TOP, -2.8], [0.5, TOP, 0], [0.45, TOP, 2.2]]);
}

/** Pavillon de la porte : on entre sous son arche, et il domine les magasins. */
function gatehouse(b, style) {
  const [w, d, h] = [2.5, 2.3, 1.75];
  b.at(-5.75, LAND, 0, TOWARDS_SEA, () => {
    if (style.faction === 'pirate') {
      const { range } = random(37);
      for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.13, 0.16, 5.2, 7], x * 1.12, 2.6, z * 0.95, range(-0.03, 0.03), 0, range(-0.03, 0.03));
      for (const y of [h + 0.1, 3.6]) {
        b.box('greyPlanks', [w + 0.5, 0.12, d + 0.4], 0, y, 0);
        for (const z of [-1, 1]) b.box('darkPlanks', [w + 0.7, 0.14, 0.14], 0, y - 0.12, z * 0.95);
      }
      for (const z of [-1, 1]) {
        b.box('greyPlanks', [w + 0.3, 0.5, 0.07], 0, h + 0.45, z * (d / 2 + 0.08));
        b.beam('darkPlanks', [-1.1, h + 0.7, z * 1], [1.1, 3.5, z * 1], 0.09);
      }
      b.at(0, 3.66, 0, 0, () => house(b, style, { w: 2.2, d: 1.9, storeys: 1, tall: 0.9, hasDoor: false }));
      banner(b, 'pirate', 0, 3.4, -d / 2 - 0.3, 0.9, 1.3);
      return;
    }
    for (const side of [-1, 1]) {
      b.box(style.wall, [0.3, h, d - 0.3], side * (w / 2 - 0.15), h / 2, 0);
      b.at(0, 0, side * (d / 2), side > 0 ? 0 : Math.PI, () => arcade(b, style, w, h, 1));
    }
    b.box('darkPlanks', [w - 0.2, 0.08, d - 0.2], 0, h - 0.06, 0);
    b.at(0, h, 0, 0, () => {
      const plan = { w: w + 0.05, d: d + 0.05, storeys: style.faction === 'english' ? 1 : 2, hasDoor: false, isPlain: true };
      house(b, style, plan);
      const { from, height } = levelsOf(style, plan).at(-1);
      if (style.faction === 'french') cupola(b, style, from + height + 0.95);
      for (const side of [-1, 1]) {
        b.at(0, 0, (side * d) / 2, side > 0 ? 0 : Math.PI, () => banner(b, style.faction, 0, 0.55, 0.12, 0.62, 1.15));
      }
    });
  });
}

/** Porte de l'entrepôt : on entre des terres sous l'arche, et une rampe monte au quai. */
function gatePiece(b, style) {
  gatehouse(b, style);
  const tile = style.faction === 'pirate' ? 'greyPlanks' : 'paving';
  b.sheet(tile, [[-5.9, LAND, 0.85], [-4.75, TOP, 0.85], [-4.75, TOP, -0.85], [-5.9, LAND, -0.85]], false, style.faction === 'pirate' ? undefined : PAVERS);
  if (style.faction === 'pirate') b.box('sand', [1.6, 0.06, 1.7], -6.6, LAND, 0);
  else b.paved([1.6, 0.06, 1.7], -6.6, LAND, 0);
  cart(b, -2.7, TOP, 1, 0.35);
  lampPost(b, 0.9, TOP, -1.2, 0.6);
  b.mark('stand_clerk', -3.3, TOP, -0.7, 0.4);
}

/** Deux magasins, pignons sur la mer, et leur cour de déchargement. */
function twin(b, style) {
  raise(b, style, BODIES.twin(style));
  for (const [x, z] of [[-3.8, 0.75], [-4.2, 0.45], [-3.9, -0.85], [-5, 0.8]]) barrel(b, x, TOP, z);
  sacks(b, -2.7, TOP, -0.9, 0.3);
  crate(b, -5.4, TOP, -0.6, 0.62, 0.2);
  crate(b, 0.1, TOP, -1.5, 0.5, 0.5);
  b.mark('stand_stacker', -4.6, TOP, 0, 0);
  b.route('docker', [[0.4, TOP, 0], [-1.4, TOP, 0], [-3, TOP, 0]]);
}

/** La grue des deux magasins, quand ils sont au bord de l'eau. */
function twinDock(b) {
  crane(b, -0.35, 2.4);
  coil(b, 0.3, TOP + 0.03, -2.4);
}

// --- Chantier naval ---------------------------------------------------------------------

/** Halle des charpentiers et son entrée, de plain-pied avec la plage. */
function hall(b, style) {
  raise(b, style, BODIES.hall(style));
  b.at(BACK + 0.55, LAND, 0, -TOWARDS_SEA, () => {
    house(b, style, { w: 2.1, d: 1.7, storeys: 2, tall: style.faction === 'pirate' ? 1.3 : 1.42, isBarn: true, isPlain: true });
    banner(b, style.faction, 0, 2.9, 0.95, 0.55, 1.05);
  });
  planksPile(b, -0.6, TOP, -2.6, 0.03, 2.2);
  sawhorse(b, -1.3, 0.6, 0.2);
  barrel(b, -2, TOP, 3.2);
  lampPost(b, 1, TOP, 3.2, 0.6);
  b.mark('stand_carpenter', -0.4, TOP, 0.6, Math.PI);
  b.route('docker', [[0.6, TOP, -1.6], [0.6, TOP, 2.6]]);
}

/** Place de la coque sur son quai : la cale en suit le milieu. */
const HULL = [-0.6, GROUND - FLOOR, -SLIP];
const atHull = (b, draw) => b.at(...HULL, 0, draw);
/** Façade de la halle, vers la mer. */
const FACADE = HULL[0] + MOUTH - 0.25;

/** Avant-corps de la halle : la grande porte d'où sort le navire, sous son pignon. */
function portal(b, style) {
  const [reach, width, height] = [0.5, 3.5, 3.05];
  const [open, spring] = [1.38, 1.62];
  const { faction } = style;
  const frame = faction === 'pirate' ? 'darkPlanks' : style.frame;
  b.at(FACADE, GROUND, 0, TOWARDS_SEA, () => {
    // Le fond, sombre, et deux lanternes allumées sur les côtés.
    b.box('shadow', [open * 2, height - 0.1, 0.02], 0, height / 2, reach - 0.24);
    for (const side of [-1, 1]) {
      const pier = width / 2 - open;
      b.box(style.wall, [pier, height, reach], side * (open + pier / 2), height / 2, reach / 2);
      b.box(frame, [0.16, spring, 0.12], side * (open + 0.02), spring / 2, reach);
      b.box(frame, [pier + 0.1, 0.24, reach + 0.1], side * (open + pier / 2), 0.12, reach / 2);
      lantern(b, side * (open + pier / 2 + 0.06), 1.5, reach + 0.04);
    }
    // Le mur au-dessus de l'arche, par tranches.
    const count = 10;
    const rise = height - 0.2 - spring;
    const over = (x) => spring + rise * Math.sqrt(Math.max(1 - (x / open) ** 2, 0));
    for (let i = 0; i < count; i++) {
      const [from, to] = [i, i + 1].map((k) => -open + (k / count) * open * 2);
      b.sheet(style.wall, [[from, over(from), reach], [to, over(to), reach], [to, height, reach], [from, height, reach]], style.isBoarded);
      b.beam(frame, [from, over(from), reach], [to, over(to), reach], 0.15, 0.14);
    }
    b.box(frame, [width + 0.1, 0.12, 0.12], 0, height, reach);
    // Son toit à deux pans entre dans celui de la halle.
    const depth = reach + 2;
    b.at(0, 0, reach - depth / 2, -TOWARDS_SEA, () => gableRoof(b, style, depth, width, height, { pitch: 0.42, over: 0.22 }));
    banner(b, faction, 0, height + 0.95, reach + 0.08, 0.7, 0.95);
  });
}

/** Halle de construction : ses murs, son toit, sa grande porte et l'entrée de l'atelier. */
function covered(b, style) {
  raise(b, style, BODIES.ways(style));
  portal(b, style);
}

function ways(b, style) {
  covered(b, style);
  atHull(b, () => {
    slipway(b);
    wayPiles(b);
    wayFrame(b);
    wayDecks(b, style);
    b.mark('stand_carpenter', 0.88, 0.07, SLIP - 1.25, -TOWARDS_SEA);
    b.mark('stand_carpenter', 1.3, 1.43, SLIP + 1.35, TOWARDS_SEA);
  });
}

/** Parc à bois : mâts, planches et l'appentis où elles sèchent. */
function timber(b) {
  shed(b, -2.55, GROUND, -1.2, 2.4, 1.7, 1.7);
  planksPile(b, -2.9, TOP, -1.35, 0, 1.8);
  planksPile(b, -2.2, TOP, -0.95, 0.05, 1.5);
  const { range } = random(29);
  for (const [z, y] of [[1.2, 0.2], [1.62, 0.2], [2.04, 0.2], [1.41, 0.55], [1.83, 0.55]]) {
    b.cylinder('greyPlanks', [0.16, 0.2, 4.6, 8], -1.1 + range(-0.2, 0.2), GROUND + y, z, 0, range(-0.02, 0.02), Math.PI / 2);
  }
  b.at(0, GROUND, 0, 0, () => woodpile(b, 0.4, -2.2, 0.2));
  coil(b, 0.8, TOP + 0.03, -0.6);
}

// --- Tronçons finis ---------------------------------------------------------------------

/** Murs de chaque tronçon. Un quai ouvert a trois visages : le jeu en garde un. */
const SHELLS = {
  warehouse: { ...open(), long, gate: gatePiece, twin, tip },
  shipyard: { ...open(), hall, ways, timber, tip },
};

function open() {
  return Object.fromEntries(Object.keys(WHARVES).map((name) => [`wharf_${name}`, wharf(name)]));
}

/** Ce qu'un tronçon n'a qu'au bord de l'eau. */
const DOCKS = { warehouse: { twin: twinDock }, shipyard: {} };
/** Tronçons qui peuvent être au bord de l'eau. */
const BERTHS = { warehouse: ['wharf', 'long', 'twin', 'tip'], shipyard: ['wharf', 'ways', 'tip'] };

/** Le tablier de chaque tronçon, s'il est au bord de l'eau : [nom, dessin]. */
const decksOf = (kind, style) => BERTHS[kind].map((name) => [`quay_${name}`, (b) => strip(b, style, PIECES[kind][name])]);

/** Tronçon auquel appartiennent ces murs. */
const pieceOf = (name) => name.split('_')[0];

/** Milieu de chaque tronçon, dans l'ordre où la liste les donne. */
function middles(kind) {
  let edge = HALF;
  return Object.fromEntries(Object.entries(PIECES[kind]).map(([name, { length }]) => {
    edge += length;
    return [name, edge - length / 2];
  }));
}

/** Range `draw(nom, tronçon)` par tronçon. Chaque dessin rend un modèle, ou rien. */
function assemble(kind, parts) {
  const model = new THREE.Group();
  const places = middles(kind);
  for (const [name, part] of parts) {
    part.name = name;
    part.position.z = places[name.split('_')[1]] * SCALE;
    model.add(part);
  }
  return model;
}

/** `rank` : chaque tronçon numérote ses chemins à part, car le jeu les réunit. */
const built = (draw, rank = 0) => {
  const b = new Builder();
  b.paving = GROUND;
  b.routes = rank * 10;
  draw(b);
  return b.build(SCALE);
};

function wing(kind, style) {
  return assemble(kind, [
    ...decksOf(kind, style).map(([name, draw]) => [name, built(draw)]),
    ...Object.entries(DOCKS[kind]).map(([name, draw]) => [`dock_${name}`, built((b) => draw(b, style))]),
    ...Object.entries(SHELLS[kind]).map(([name, draw], i) => [`body_${name}`, built((b) => draw(b, style, PIECES[kind][pieceOf(name)]), i)]),
  ]);
}

// --- Niveaux ----------------------------------------------------------------------------

/** Tour carrée du camp, au coin d'une aile. */
function cornerTower(b, style, x, y, z, side = 1.75) {
  const isPirate = style.faction === 'pirate';
  b.at(x, y, z, isPirate ? 0.06 : 0, () => {
    house(b, style, { w: side, d: side, storeys: 3, tall: 1.4, hasDoor: false, isPlain: true, ...(isPirate && { roof: 'thatch' }) });
    pennant(b, 0, isPirate ? 6.5 : 6, 0, { french: 'blueCloth', spanish: 'yellowCloth' }[style.faction] ?? 'redCloth', 1.1);
    b.cylinder('darkPlanks', [0.03, 0.05, 1.4, 5], 0, isPirate ? 5.9 : 5.5, 0);
  });
}

/** Appentis pleins à craquer, derrière le long magasin. */
function longSecond(b) {
  b.at(-5.95, 0, 0, TOWARDS_SEA, () => {
    shed(b, 0, GROUND, 0, 5.2, 1.35, 1.6);
    for (const [x, up, size] of [[-2, 0, 0.62], [-1.3, 0, 0.62], [-1.65, 0.62, 0.55], [-0.4, 0, 0.56]]) crate(b, x, TOP + up, 0, size, x);
    for (const x of [0.5, 0.95, 1.4]) barrel(b, x, TOP, 0.1);
    sacks(b, 2.1, TOP, 0, 0.4);
  });
}

/** Grand mât de charge dans la cour des deux magasins. */
function twinThird(b) {
  b.at(-1.5, GROUND, -0.5, 0, () => {
    b.beam('darkPlanks', [0, 0, 0], [0, 6.2, 0], 0.22);
    b.beam('darkPlanks', [0, 1.6, 0], [2.4, 5.2, 0], 0.15);
    b.line([0, 6, 0], [2.35, 5.15, 0], 0.03);
    b.line([2.35, 5.15, 0], [2.35, 2.1, 0], 0.03);
    crate(b, 2.35, 1.5, 0, 0.6, 0.4);
    pennant(b, 0, 6, 0, 'yellowCloth');
  });
}

/** Le pavillon de la porte devient une tour : l'entrepôt domine alors la ville. */
function gateFifth(b, style) {
  b.at(-5.75, LAND + 1.75, 0, TOWARDS_SEA, () => {
    if (style.faction === 'spanish') {
      b.at(0, 2.7, 0, 0, () => bellTower(b, style));
      return;
    }
    const isPirate = style.faction === 'pirate';
    b.at(0, isPirate ? 2.9 : 2.5, 0, 0, () => {
      house(b, style, { w: 1.7, d: 1.6, storeys: 2, tall: 1.15, hasDoor: false, isPlain: true, ...(isPirate && { roof: 'thatch' }) });
      if (style.faction === 'french') cupola(b, style, 3);
      else mast(b, 0, 2.8, 0, 3.2, 'redCloth');
    });
  });
}

/** Bois de mâture sous un second appentis. */
function timberSecond(b) {
  b.at(-4.95, 0, 0, TOWARDS_SEA, () => {
    shed(b, 0, GROUND, 0, 4, 1.4, 1.7);
    planksPile(b, -0.9, TOP, 0, 0, 1.8);
    planksPile(b, 1, TOP, 0.1, 0.05, 1.5);
  });
}

/** Machine à mâter devant la halle, et les mâts qui attendent. */
function waysThird(b) {
  const top = [1.5, GROUND + 5.4, 0];
  for (const side of [-1, 1]) {
    b.beam('planks', [0.5, GROUND, side * 2.4], [top[0], top[1], side * 0.1], 0.17);
    b.box('iron', [0.3, 0.14, 0.3], 0.5, GROUND + 0.07, side * 2.4);
    b.line(top, [FACADE, GROUND + 3.2, side * 1.7], 0.022);
  }
  for (const share of [0.5, 0.75]) {
    const [x, y, half] = [0.5 + share, GROUND + 5.4 * share, 2.4 * (1 - share) + 0.12];
    b.beam('planks', [x, y, -half], [x, y, half], 0.11);
  }
  b.line(top, [top[0], GROUND + 3.3, 0], 0.025);
  b.cylinder('planks', [0.09, 0.12, 2.6, 8], top[0], GROUND + 3.2, 0, 0.1, 0, 1.2);
  pennant(b, top[0], top[1], 0, 'yellowCloth', 0.9);
  for (const [y, z] of [[0.13, 2.75], [0.13, 3], [0.33, 2.87]]) b.cylinder('planks', [0.1, 0.13, 3.6, 8], -2.6, GROUND + y, z, 0, 0, Math.PI / 2);
}

/** Forge contre la halle, et un lanterneau au milieu du grand toit. */
function waysFifth(b, style) {
  const isPirate = style.faction === 'pirate';
  const [{ x, plan }] = BODIES.ways(style);
  b.at(FACADE - 3, GROUND, 2.75, TOWARDS_SEA, () => {
    house(b, style, { w: 1.6, d: 1.9, storeys: 1, tall: 1.4, hasDoor: false, isPlain: true, ...(isPirate && { roof: 'canvas' }) });
    b.box('stone', [0.6, 3.6, 0.6], -0.35, 1.8, -0.5);
    b.box('paleStone', [0.72, 0.14, 0.72], -0.35, 3.6, -0.5);
    b.mark('smoke', -0.35, 3.75, -0.5);
  });
  const { from, height } = levelsOf(style, plan).at(-1);
  const ridge = GROUND + from + height + plan.d * { pirate: 0.56, french: 0.46, spanish: 0.36, english: 0.58 }[style.faction];
  if (isPirate) mast(b, x, ridge - 0.3, 0, 2.6, 'redCloth');
  else b.at(x, ridge, 0, TOWARDS_SEA, () => cupola(b, style, 0));
}

/** Détails du niveau 2 au dernier. `isStyled` : chaque civilisation a le sien. */
const LEVELS = {
  warehouse: [
    { long: longSecond }, { twin: twinThird },
    { long: (b, style) => cornerTower(b, style, -3.85, GROUND, 2.55), isStyled: true },
    { gate: gateFifth, isStyled: true },
  ],
  shipyard: [
    { timber: timberSecond }, { ways: waysThird },
    { hall: (b, style) => cornerTower(b, style, -3.95, GROUND, 2.6, 1.95), isStyled: true },
    { ways: waysFifth, isStyled: true },
  ],
};

const detail = (kind, { isStyled, ...pieces }, style) => assemble(
  kind, Object.entries(pieces).map(([name, draw]) => [`body_${name}`, built((b) => draw(b, style))]),
);

// --- Chantiers --------------------------------------------------------------------------

/** Hauteur des murs à chaque stade, au-dessus du quai. */
const CUTS = { 2: 0.55, 3: 1.35, 4: 2.6 };

/** Couches d'un tronçon en travaux. `Godot` veut un nom par couche. */
function siteLayers(style, name, draw) {
  const bodies = BODIES[name]?.(style) ?? [];
  const each = (part) => (b) => {
    for (const { x, y, z, turn, plan } of bodies) b.at(x, y, z, turn, () => part(b, plan));
  };
  const rising = (stage) => (b) => {
    const cut = GROUND + CUTS[stage];
    b.below(cut, () => (name === 'ways' ? covered : draw)(b, style, {}));
    for (const { x, y, z, turn, plan } of bodies) {
      const { from, height } = levelsOf(style, plan).at(-1);
      if (y + from + height < cut) continue;
      b.at(x, y, z, turn, () => wallTop(b, style.isBoarded ? 'darkPlanks' : style.wall, plan.w, plan.d, cut - y));
    }
  };
  if (!bodies.length) return name === 'gate' ? { '2_2': rising(2), '3_3': rising(3), '4_4': rising(4) } : {};
  return {
    '1_1': each((b, { w, d }) => stakes(b, w, d)),
    '1_2': each((b, { w, d }) => footings(b, w, d)),
    '1_4': (b) => {
      if (name === 'ways') atHull(b, () => wayPiles(b));
      else supplies(b, -0.6, TOP, 1.8, 0.4);
    },
    // La rampe avance avec les murs de la halle : un navire peut déjà s'y construire.
    ...(name === 'ways' && {
      '2_4_frame': (b) => atHull(b, () => wayFrame(b)),
      '3_4': (b) => atHull(b, () => wayDecks(b, style)),
    }),
    '2_2': rising(2),
    '3_3': rising(3),
    '4_4': rising(4),
    '2_4': each((b, plan) => {
      const { from, height } = levelsOf(style, plan).at(-1);
      b.at(0, 0, plan.d / 2, 0, () => scaffold(b, plan.w - 0.4, from + height - 0.3));
    }),
  };
}

/** Le quai s'allonge d'abord, un tronçon à chaque stade, puis les murs montent. */
function site(kind, style) {
  const parts = decksOf(kind, style).map(([name, draw]) => [name, layered({ [`1_4_${kind}_${name}`]: draw }, SCALE)]);
  for (const name of Object.keys(PIECES[kind])) {
    const draw = SHELLS[kind][name];
    if (!draw) continue;
    const layers = Object.entries(siteLayers(style, name, draw)).map(([stages, part]) => [`${stages}_${name}`, part]);
    if (layers.length) parts.push([`body_${name}`, layered(Object.fromEntries(layers), SCALE)]);
  }
  return assemble(kind, parts);
}

export const wings = Object.fromEntries(Object.keys(PIECES).flatMap((kind) => [
  ...LEVELS[kind].flatMap((level, i) => (level.isStyled
    ? Object.entries(STYLES).map(([faction, style]) => [`upgrade_${kind}_${i + 2}_${faction}`, () => detail(kind, level, style)])
    : [[`upgrade_${kind}_${i + 2}`, () => detail(kind, level)]])),
  ...Object.entries(STYLES).flatMap(([faction, style]) => [
    [`building_${kind}_${faction}`, () => wing(kind, style)],
    [`site_${kind}_${faction}`, () => site(kind, style)],
  ]),
]));

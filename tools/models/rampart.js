import * as THREE from 'three';
import { Builder, PAVERS } from './builder.js';
import { STYLES } from './houses.js';
import { banner, cannonballs, lantern } from './props.js';
import { GROUND } from './ports.js';
import { coneRoof, hipRoof } from './roofs.js';
import { random } from './shared.js';
import { sentryBox } from './towers.js';
import { cone, pennant } from './upgrade_parts.js';

/**
 * Enceinte d'un port devenu Fort. Le jeu la pose morceau par morceau autour du quai et des
 * ailes (`game/ports/fort_walls.gd`) : ici, chaque morceau, l'extérieur vers +X et la
 * longueur sur Z. Un nœud finit par le premier niveau du Fort qui le montre.
 */

/** Longueur d'un pan, que le jeu étire un peu : `FortWalls.LENGTH`. */
export const LENGTH = 2;
/** Demi-largeur de la porte : `FortWalls.GATE`. */
const GATE = 1.45;
/** Une image de pierre couvre cette longueur : des pierres à la taille des soldats. */
export const STONES = 1.5;
const FOOT = -2.95;
const TOP = GROUND + 1.45;
const THICK = 0.62;

export const wallOf = ({ faction, wall }) => (faction === 'english' ? 'stone' : wall);
export const trimOf = ({ faction }) => (faction === 'spanish' ? 'ochrePlaster' : 'paleStone');

/** Bloc à pierres fines, sans dessous : sa base et son sommet peuvent différer. */
export function block(b, tile, [x0, x1], [z0, z1], [low, high], lean = 0, size = STONES) {
  const ring = (y, out) => [[x1 + out, y, z1], [x1 + out, y, z0], [x0, y, z0], [x0, y, z1]];
  const [foot, head] = [ring(low, lean), ring(high, 0)];
  for (let i = 0; i < 4; i++) {
    const k = (i + 1) % 4;
    b.sheet(tile, [foot[i], foot[k], head[k], head[i]], false, size);
  }
  b.sheet(tile, [head[0], head[1], head[2], head[3]], false, size);
}

/** Tour ronde à pans, en pierres fines. */
export function drum(b, tile, [top, bottom], [low, high], sides = 12, size = STONES) {
  const at = (radius, y, i) => [Math.sin((i / sides) * Math.PI * 2) * radius, y, Math.cos((i / sides) * Math.PI * 2) * radius];
  for (let i = 0; i < sides; i++) {
    b.sheet(tile, [at(bottom, low, i), at(bottom, low, i + 1), at(top, high, i + 1), at(top, high, i)], false, size);
  }
}

export function merlons(b, style, x, from, to, y) {
  const count = Math.max(1, Math.round((to - from) / 0.66));
  const step = (to - from) / count;
  for (let i = 0; i < count; i++) {
    const z = from + (i + 0.5) * step;
    b.box(wallOf(style), [0.24, 0.34, step * 0.62], x, y + 0.17, z);
    b.box(trimOf(style), [0.3, 0.06, step * 0.62 + 0.06], x, y + 0.37, z);
  }
}

// --- Pierre -----------------------------------------------------------------------------

function stoneWall(b, style, top = TOP) {
  const half = LENGTH / 2;
  const tile = wallOf(style);
  const lean = 0.26;
  b.sheet(tile, [[THICK + lean, FOOT, half], [THICK + lean, FOOT, -half], [THICK, top, -half], [THICK, top, half]], false, STONES);
  b.sheet(tile, [[0, FOOT, -half], [0, FOOT, half], [0, top, half], [0, top, -half]], false, STONES);
  b.sheet('paving', [[0, top, half], [THICK, top, half], [THICK, top, -half], [0, top, -half]], false, PAVERS);
  if (top < TOP) return;
  b.hem([[0, -half], [0, half]], GROUND);
  b.box(trimOf(style), [0.1, 0.09, LENGTH], THICK + 0.02, TOP - 0.06, 0);
  merlons(b, style, THICK - 0.1, -half, half, TOP);
}

function stoneTower(b, style, top = TOP + 0.75) {
  const isSquare = style.faction === 'spanish';
  const tile = wallOf(style);
  b.at(THICK / 2, 0, 0, 0, () => {
    if (isSquare) {
      const half = 0.82;
      block(b, tile, [-half, half], [-half, half], [FOOT, top]);
      if (top < TOP) return;
      // Du côté de la ville seulement : dehors, le sol est plus bas.
      b.hem([[0, -half], [-half, -half], [-half, half], [0, half]], GROUND);
      for (const y of [GROUND + 0.3, top - 0.05]) b.box(trimOf(style), [half * 2 + 0.12, 0.1, half * 2 + 0.12], 0, y, 0);
      for (let i = 0; i < 4; i++) b.at(0, 0, 0, (i * Math.PI) / 2, () => merlons(b, style, half - 0.1, -half, half, top));
      return;
    }
    drum(b, tile, [0.88, 1.08], [FOOT, top]);
    b.cylinder('paving', [0.9, 0.9, 0.05, 12], 0, top - 0.02, 0);
    if (top < TOP) return;
    b.hem(Array.from({ length: 8 }, (_, i) => {
      const angle = -Math.PI / 2 - (i / 7) * Math.PI;
      return [Math.cos(angle) * 0.94, Math.sin(angle) * 0.94];
    }), GROUND);
    b.cylinder(trimOf(style), [0.96, 0.92, 0.1, 12], 0, top - 0.05, 0);
    for (let i = 0; i < 8; i++) {
      b.at(0, 0, 0, ((i + 0.5) / 8) * Math.PI * 2, () => {
        b.box(tile, [0.22, 0.34, 0.4], 0.8, top + 0.17, 0);
        b.box(trimOf(style), [0.28, 0.06, 0.46], 0.8, top + 0.37, 0);
      });
    }
  });
}

/** Toits du niveau 3. */
function stoneTowerThird(b, style) {
  const top = TOP + 0.75;
  b.at(THICK / 2, 0, 0, 0, () => {
    if (style.faction === 'spanish') {
      sentryBox(b, style, 0, top + 0.05, 0, 1.25);
      return;
    }
    for (let i = 0; i < 6; i++) {
      const angle = (i / 6) * Math.PI * 2;
      b.cylinder('darkPlanks', [0.05, 0.06, 0.95, 6], Math.cos(angle) * 0.6, top + 0.48, Math.sin(angle) * 0.6);
    }
    coneRoof(b, style.roof, top + 0.95, 1, 1.35);
  });
}

function stoneGate(b, style) {
  const tile = wallOf(style);
  const [open, top] = [0.72, TOP + 0.65];
  // Deux piles et le passage sous l'arche.
  for (const side of [-1, 1]) {
    block(b, tile, [-0.25, THICK + 0.25], side > 0 ? [open, GATE] : [-GATE, -open], [FOOT, top]);
    b.hem([[-0.25, side > 0 ? open : -GATE], [-0.25, side > 0 ? GATE : -open]], GROUND);
    b.box(trimOf(style), [THICK + 0.62, 0.09, GATE - open + 0.1], THICK / 2, GROUND + 0.2, side * ((GATE + open) / 2));
  }
  const spring = GROUND + 0.95;
  const steps = 8;
  const arch = Array.from({ length: steps + 1 }, (_, i) => {
    const angle = (i / steps) * Math.PI;
    return [spring + Math.sin(angle) * 0.5, -Math.cos(angle) * open];
  });
  for (const [x, turn] of [[THICK + 0.25, 1], [-0.25, -1]]) {
    for (let i = 0; i < steps; i++) {
      const [[y0, z0], [y1, z1]] = [arch[i], arch[i + 1]];
      const quad = [[x, y1, z1], [x, y0, z0], [x, top, z0], [x, top, z1]];
      b.sheet(tile, turn > 0 ? quad : quad.reverse(), false, STONES);
      const [mid, wide] = [[(y0 + y1) / 2, (z0 + z1) / 2], Math.hypot(y1 - y0, z1 - z0) + 0.02];
      b.box(trimOf(style), [0.07, 0.13, wide], x + turn * 0.02, mid[0] + 0.05, mid[1], -Math.atan2(y1 - y0, z1 - z0));
    }
  }
  for (let i = 0; i < steps; i++) {
    const [[y0, z0], [y1, z1]] = [arch[i], arch[i + 1]];
    b.sheet(tile, [[-0.25, y0, z0], [THICK + 0.25, y0, z0], [THICK + 0.25, y1, z1], [-0.25, y1, z1]].reverse(), false, STONES);
  }
  b.sheet('paving', [[-0.25, top, GATE], [THICK + 0.25, top, GATE], [THICK + 0.25, top, -GATE], [-0.25, top, -GATE]], false, PAVERS);
  b.box(trimOf(style), [THICK + 0.62, 0.1, GATE * 2 + 0.12], THICK / 2, top - 0.05, 0);
  merlons(b, style, THICK + 0.13, -GATE, GATE, top);
  merlons(b, style, -0.13, -GATE, GATE, top);
  // Les deux battants, ouverts vers la ville.
  for (const side of [-1, 1]) {
    b.box('darkPlanks', [0.62, 1.1, 0.07], -0.5, GROUND + 0.58, side * (open - 0.02), 0, side * 0.12);
    for (const y of [0.35, 0.85]) b.box('iron', [0.6, 0.06, 0.09], -0.5, GROUND + y, side * (open - 0.02), 0, side * 0.12);
    b.at(THICK + 0.3, 0, side * 1.08, Math.PI / 2, () => lantern(b, 0, GROUND + 1.1, 0.04));
  }
  causeway(b, 'paving');
}

/** Le sol passe sous la porte et rejoint la route. */
function causeway(b, tile) {
  if (tile === 'paving') b.paved([2.6, 0.1, 1.44], 0.75, GROUND - 0.03, 0);
  else b.box(tile, [2.6, 0.1, 1.44], 0.75, GROUND - 0.03, 0);
  b.box(tile === 'paving' ? 'paleStone' : 'darkPlanks', [2.5, 1.2, 1.36], 0.75, GROUND - 0.68, 0);
}

/** Bannières du camp au-dessus de la porte. */
function gateSecond(b, style) {
  b.at(style.faction === 'pirate' ? THICK / 2 + 0.24 : THICK + 0.27, 0, 0, Math.PI / 2, () => {
    for (const side of [-1, 1]) banner(b, style.faction, side * 1.08, TOP + 0.5, 0.02, 0.4, 0.95);
  });
}

/** Un corps de garde couvert au-dessus de la porte. */
function gateFourth(b, style) {
  if (style.faction === 'pirate') {
    b.at(THICK / 2, 0, 0, Math.PI / 2, () => {
      for (const x of [-1, 1]) for (const z of [-0.45, 0.45]) b.cylinder('darkPlanks', [0.06, 0.07, 1.3, 6], x * 1.1, TOP + 1.2, z);
      hipRoof(b, { ...style, roof: 'thatch' }, 2.4, 1.1, TOP + 1.8, { pitch: 0.55, over: 0.22 });
    });
    return;
  }
  const top = TOP + 0.65;
  b.at(THICK / 2, 0, 0, Math.PI / 2, () => {
    b.box(wallOf(style), [GATE * 1.5, 0.95, 0.72], 0, top + 0.47, 0);
    b.box(trimOf(style), [GATE * 1.5 + 0.1, 0.08, 0.82], 0, top + 0.92, 0);
    for (const face of [0, Math.PI]) {
      b.at(0, 0, 0, face, () => {
        for (const x of [-0.6, 0, 0.6]) b.box('shadow', [0.14, 0.42, 0.04], x, top + 0.5, 0.36);
      });
    }
    hipRoof(b, style, GATE * 1.5, 0.72, top + 0.95, { pitch: 0.6, over: 0.16 });
  });
}

/** Fanions du dernier niveau. */
function towerFifth(b, style) {
  const tile = { french: 'blueCloth', spanish: 'yellowCloth' }[style.faction] ?? 'redCloth';
  const top = { spanish: TOP + 2.05, pirate: TOP + 2.35 }[style.faction] ?? TOP + 2.85;
  b.cylinder('darkPlanks', [0.03, 0.04, 1.1, 5], THICK / 2, top + 0.45, 0);
  pennant(b, THICK / 2, top + 0.72, 0, tile, 0.85);
}

// --- Bois -------------------------------------------------------------------------------

/** Pieux inégaux, comme ceux du donjon. */
function stakesAlong(b, from, to, top = TOP, seed = 31) {
  const { range } = random(seed);
  const count = Math.round((to - from) / 0.29);
  const step = (to - from) / count;
  for (let i = 0; i < count; i++) {
    const height = Math.min(top, TOP + range(-0.12, 0.42)) - FOOT;
    const z = from + (i + 0.5) * step;
    const tile = i % 5 === 2 ? 'darkPlanks' : 'greyPlanks';
    b.cylinder(tile, [0.145, 0.17, height, 6], 0.3 + range(-0.03, 0.03), FOOT + height / 2, z, range(-0.03, 0.03), 0, range(-0.02, 0.02));
    if (top >= TOP) b.cylinder(tile, [0, 0.145, 0.3, 6], 0.3, FOOT + height + 0.14, z);
  }
}

function woodWall(b, style, top = TOP) {
  const half = LENGTH / 2;
  stakesAlong(b, -half, half, top);
  if (top < TOP) return;
  for (const y of [0.45, 1.05]) b.box('darkPlanks', [0.1, 0.11, LENGTH], 0.1, GROUND + y, 0, 0.012);
  // Une planche d'épave rapportée.
  b.box('planks', [0.05, 0.2, 1.1], 0.5, GROUND + 0.8, 0.2, 0.09);
}

function woodTower(b, style, top = TOP + 0.75) {
  b.at(THICK / 2, 0, 0, 0, () => {
    const height = Math.min(top + 1.35, top < TOP ? top : 99) - FOOT;
    for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.1, 0.13, height, 7], x * 0.68, FOOT + height / 2, z * 0.68);
    if (top < TOP) return;
    for (let i = 0; i < 4; i++) {
      b.at(0, 0, 0, (i * Math.PI) / 2, () => {
        b.beam('greyPlanks', [0.7, GROUND + 0.1, -0.68], [0.7, top - 0.1, 0.68], 0.08);
        b.beam('greyPlanks', [0.72, GROUND + 0.1, 0.68], [0.72, top - 0.1, -0.68], 0.08);
        for (let k = 0; k < 5; k++) b.box(k % 3 ? 'greyPlanks' : 'planks', [0.05, 0.46 + (k % 2) * 0.08, 0.3], 0.8, top + 0.26, (k - 2) * 0.31, 0, 0, (k % 3 - 1) * 0.03);
      });
    }
    b.box('greyPlanks', [1.62, 0.1, 1.62], 0, top, 0);
  });
}

function woodTowerThird(b) {
  b.at(THICK / 2, 0, 0, 0, () => cone(b, 'thatch', 0, TOP + 2.05, 0, 1.1, 0.8, 8));
}

function woodGate(b, style) {
  const top = TOP + 0.65;
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.17, 0.21, top + 0.35 - FOOT, 8], THICK / 2, (top + 0.35 + FOOT) / 2, side * 0.86);
    b.cylinder('darkPlanks', [0.12, 0.15, top - FOOT, 8], THICK / 2, (top + FOOT) / 2, side * 1.36);
    b.box('greyPlanks', [0.09, 1.3, 0.5], THICK / 2, GROUND + 0.75, side * 1.12, side * 0.03);
    b.box('greyPlanks', [0.6, 1.15, 0.07], -0.05, GROUND + 0.6, side * 0.72, 0, side * 0.16);
    b.at(THICK / 2 + 0.2, 0, side * 0.86, Math.PI / 2, () => lantern(b, 0, GROUND + 1.15, 0.04));
  }
  b.box('darkPlanks', [0.24, 0.2, 2.95], THICK / 2, TOP + 0.05, 0, 0.02);
  b.box('greyPlanks', [0.08, 0.42, 1.9], THICK / 2 + 0.12, TOP + 0.36, 0, -0.03);
  causeway(b, 'greyPlanks');
}

/** Petite tour d'un port, un peu plus basse que celles de l'enceinte. */
const GUN_FLOOR = TOP + 0.55;
export function gunTower(b, style) {
  const draw = style.faction === 'pirate' ? woodTower : stoneTower;
  b.at(-THICK / 2, 0, 0, 0, () => draw(b, style, GUN_FLOOR));
  cannonballs(b, -0.5, GUN_FLOOR + 0.02, 0.32);
  // Le jeu y pose le canon : `PortCannon`.
  b.mark('gun', 0, GUN_FLOOR + 0.02, 0);
}

// --- Assemblage -------------------------------------------------------------------------

/** Hauteur des murs au deuxième tiers du chantier. */
const HALFWAY = GROUND + 0.55;
const STONE = { wall: stoneWall, tower: stoneTower, gate: stoneGate, tower_3: stoneTowerThird };
const WOOD = { wall: woodWall, tower: woodTower, gate: woodGate, tower_3: woodTowerThird };

function rampart(style) {
  const kit = style.faction === 'pirate' ? WOOD : STONE;
  const model = new THREE.Group();
  const pieces = {
    wall_1: kit.wall, tower_1: kit.tower, gate_1: kit.gate,
    gate_2: gateSecond, tower_3: kit.tower_3, gate_4: gateFourth, tower_5: towerFifth,
    wall_0: (b) => kit.wall(b, style, HALFWAY),
    tower_0: (b) => kit.tower(b, style, HALFWAY),
  };
  for (const [name, draw] of Object.entries(pieces)) {
    const b = new Builder();
    b.paving = GROUND;
    draw(b, style);
    const piece = b.build();
    piece.name = name;
    model.add(piece);
  }
  return model;
}

export const ramparts = Object.fromEntries(Object.entries(STYLES)
  .map(([faction, style]) => [`fort_walls_${faction}`, () => rampart(style)]));

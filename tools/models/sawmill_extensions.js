import * as THREE from 'three';
import { Builder } from './builder.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import { barrel, crate, pot } from './props.js';
import { gableRoof } from './roofs.js';
import { lump, random } from './shared.js';
import { fence } from './yards.js';

/**
 * Le domaine d'une scierie (`SawmillYard`), dans le repère de celle-ci : sa clôture, la scie à
 * eau d'un côté de la cour et la pépinière de l'autre, un modèle par camp et par niveau.
 */

/** Sous le sol, pour suivre la pente. */
const ROOT = -0.45;
const FACTIONS = ['french', 'spanish', 'pirate'];
const SAW_AT = [0.3, -4.95];
const SAW_SCALE = 1.12;
const NURSERY_AT = [-0.5, 4.85];
export const atSaw = (b, draw) => b.at(SAW_AT[0], 0, SAW_AT[1], 0, () => {
  b.matrix.scale(new THREE.Vector3(SAW_SCALE, SAW_SCALE, SAW_SCALE));
  draw();
});
export const atNursery = (b, draw) => b.at(NURSERY_AT[0], 0, NURSERY_AT[1], 0, draw);
/** La clôture : l'arrière, la façade, les côtés seuls, les côtés agrandis, et l'entrée. */
const FENCE = { back: -5.4, front: 3.35, sides: [-3.55, 3.2], wide: [-7.25, 6.6], gate: 1.35 };

/** Rayon de la roue à chaque niveau. `town_life.gd` l'accroche au repère `water_<niveau>`. */
const RADII = [0.8, 0.88, 0.96, 1.05, 1.15];
const WHEEL_WIDTH = 0.42;
const STORE_X = -1.35;
/** La roue et la lame sont côte à côte, devant : rien ne les cache au joueur. */
const WHEEL_ASIDE = -0.62;

/** Roue à augets, de rayon 1, son essieu selon X. */
function waterWheel(b) {
  const point = (turn, out, x) => [x, Math.sin(turn) * out, Math.cos(turn) * out];
  const half = WHEEL_WIDTH / 2;
  const [arms, buckets] = [8, 16];
  for (const x of [-half, half]) {
    for (const [out, thick] of [[0.96, 0.05], [0.76, 0.03]]) {
      b.add('darkPlanks', new THREE.TorusGeometry(out, thick, 5, 28), x, 0, 0, 0, Math.PI / 2);
    }
    for (let i = 0; i < arms; i++) {
      const turn = (i * Math.PI * 2) / arms;
      b.beam('planks', point(turn, 0.06, x), point(turn, 0.93, x), 0.055);
    }
  }
  for (let i = 0; i < buckets; i++) {
    const turn = (i * Math.PI * 2) / buckets;
    // Une planche en biais, que l'eau remplit.
    const [inner, outer] = [turn, turn + 0.2];
    const corners = [point(inner, 0.74, -half), point(inner, 0.74, half), point(outer, 1.02, half), point(outer, 1.02, -half)];
    b.sheet('greyPlanks', corners);
    b.sheet('greyPlanks', corners.slice().reverse());
  }
  b.cylinder('darkPlanks', [0.09, 0.09, WHEEL_WIDTH + 0.5, 8], 0, 0, 0, 0, 0, Math.PI / 2);
  for (const x of [-half - 0.06, half + 0.06]) b.cylinder('iron', [0.12, 0.12, 0.05, 8], x, 0, 0, 0, 0, Math.PI / 2);
}

/** Gouttière de bois pleine d'eau, d'un point à l'autre. */
function flume(b, from, to) {
  const [dx, dz] = [to[0] - from[0], to[2] - from[2]];
  const length = Math.hypot(dx, dz);
  const middle = [(from[0] + to[0]) / 2, (from[1] + to[1]) / 2, (from[2] + to[2]) / 2];
  b.at(middle[0], middle[1], middle[2], -Math.atan2(dz, dx), () => {
    b.box('planks', [length, 0.04, 0.26], 0, -0.08, 0);
    for (const side of [-1, 1]) b.box('greyPlanks', [length, 0.18, 0.035], 0, 0, side * 0.13);
    b.box('tealShutter', [length - 0.02, 0.02, 0.22], 0, 0.02, 0);
  });
}

/** Le réservoir, plus haut que la roue : une cuve cerclée, puis une citerne de maçonnerie. */
function tank(b, style, level, x, z, top) {
  const isPirate = style.faction === 'pirate';
  const radius = 0.36 + level * 0.03;
  if (level >= 4 && !isPirate) {
    const wall = style.faction === 'spanish' ? 'whitePlaster' : 'stone';
    b.box('stone', [radius * 2.2, 0.7, radius * 2.2], x, -0.05, z);
    b.box(wall, [radius * 2, top + 0.1, radius * 2], x, (top + 0.1) / 2, z);
    b.box('paleStone', [radius * 2.2, 0.1, radius * 2.2], x, top + 0.14, z);
    b.box('tealShutter', [radius * 1.7, 0.02, radius * 1.7], x, top + 0.2, z);
    return;
  }
  const floor = top - 0.42;
  for (const [i, k] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    b.beam('darkPlanks', [x + i * radius * 0.95, ROOT, z + k * radius * 0.95], [x + i * radius * 0.7, floor, z + k * radius * 0.7], 0.1);
  }
  for (const k of [-1, 1]) b.beam('darkPlanks', [x - radius * 0.88, 0.25, z + k * radius * 0.88], [x + radius * 0.74, floor - 0.1, z + k * radius * 0.74], 0.055);
  b.box('darkPlanks', [radius * 1.9, 0.08, radius * 1.9], x, floor, z);
  b.cylinder('planks', [radius, radius * 0.94, 0.66, 14], x, floor + 0.36, z);
  for (const y of [0.16, 0.54]) b.cylinder('iron', [radius * 1.02, radius * 1.01, 0.05, 14], x, floor + y, z);
  b.cylinder('tealShutter', [radius * 0.88, radius * 0.88, 0.02, 14], x, floor + 0.7, z);
}

/** Grume couchée selon X. */
function trunk(b, x, y, z, length, radius) {
  b.cylinder('darkPlanks', [radius * 0.92, radius, length, 9], x, y, z, 0, 0, Math.PI / 2);
  for (const side of [-1, 1]) b.cylinder('straw', [radius * 0.86, radius * 0.86, 0.02, 9], x + side * (length / 2 + 0.008), y, z, 0, 0, Math.PI / 2);
}

/** Le bâti de la lame et le chariot qui pousse la grume, selon X. */
function sawFrame(b, x, z, length) {
  for (const side of [-1, 1]) {
    b.box('darkPlanks', [length, 0.09, 0.09], x, 0.36, z + side * 0.24);
    for (const end of [-0.44, 0, 0.44]) b.box('darkPlanks', [0.09, 0.36 - ROOT, 0.09], x + end * length, (0.36 + ROOT) / 2, z + side * 0.24);
    b.box('darkPlanks', [0.11, 1.62 - ROOT, 0.11], x, (1.62 + ROOT) / 2, z + side * 0.44);
  }
  b.box('darkPlanks', [0.13, 0.12, 1.06], x, 1.62, z);
  b.mark('saw_blades', x, 0.96, z);
  trunk(b, x - length * 0.17, 0.62, z, length * 0.6, 0.2);
  for (const side of [-0.13, 0, 0.13]) b.box('planks', [length * 0.34, 0.32 - Math.abs(side) * 0.7, 0.06], x + length * 0.25, 0.6, z + side);
}

function boards(b, x, z, rows) {
  const { range } = random(29);
  for (let row = 0; row < rows; row++) {
    for (const end of [-0.5, 0.5]) b.box('darkPlanks', [0.06, 0.05, 0.6], x + end, 0.03 + row * 0.11, z);
    for (let i = 0; i < 3; i++) b.box(row % 2 ? 'planks' : 'tan', [range(1.25, 1.4), 0.055, 0.18], x + range(-0.03, 0.03), 0.08 + row * 0.11, z + (i - 1) * 0.2);
  }
}

/** Toit sur quatre poteaux, au-dessus de la lame. */
function canopy(b, style, x, z, width, depth, tall) {
  b.at(x, 0, z, 0, () => {
    for (const i of [-1, 1]) {
      for (const k of [-1, 1]) {
        b.box('darkPlanks', [0.1, tall - ROOT, 0.1], (i * (width - 0.12)) / 2, (tall + ROOT) / 2, (k * (depth - 0.12)) / 2);
        b.beam('darkPlanks', [(i * (width - 0.12)) / 2, tall - 0.34, (k * (depth - 0.12)) / 2], [i * (width / 2 - 0.36), tall - 0.02, (k * (depth - 0.12)) / 2], 0.055);
      }
    }
    for (const k of [-1, 1]) b.box('darkPlanks', [width, 0.09, 0.09], 0, tall, (k * (depth - 0.12)) / 2);
    const roof = style.faction === 'pirate' ? 'thatch' : style.roof;
    gableRoof(b, { ...style, roof, wall: 'planks' }, width, depth, tall + 0.03, { over: 0.14 });
  });
}

export function waterSaw(b, style, level) {
  const radius = RADII[level - 1];
  const axle = radius * 0.86;
  const [wheelX, sawX] = [0.95, 0.75];
  const top = axle + radius + 0.2;
  b.at(0, 0, WHEEL_ASIDE, 0, () => {
    // Le coursier où l'eau repart, sous la roue.
    b.box('stone', [WHEEL_WIDTH + 0.5, 0.5, radius * 2.1], wheelX, ROOT + 0.23, 0);
    b.box('tealShutter', [WHEEL_WIDTH + 0.16, 0.02, radius * 2], wheelX, 0.045, 0);
    for (const side of [-1, 1]) {
      const x = wheelX + side * (WHEEL_WIDTH / 2 + 0.17);
      if (level >= 3 && style.faction !== 'pirate') {
        const wall = style.faction === 'spanish' ? 'whitePlaster' : 'stone';
        b.box(wall, [0.15, axle - ROOT, 0.42], x, (axle + ROOT) / 2 - 0.08, 0);
        b.box('paleStone', [0.2, 0.08, 0.5], x, axle - 0.12, 0);
      } else {
        for (const lean of [-1, 1]) b.beam('darkPlanks', [x, ROOT, lean * 0.52], [x, axle + 0.05, lean * 0.03], 0.1);
      }
    }
    b.mark(`water_${level}`, wheelX, axle, 0);
    // Le réservoir derrière, puis la gouttière, qui verse sur le haut de la roue.
    const tankX = wheelX - 1.15;
    const back = -radius * 0.55;
    tank(b, style, level, tankX, back, top);
    flume(b, [tankX + 0.3, top + 0.03, back], [wheelX, top, back]);
    flume(b, [wheelX, top, back - 0.12], [wheelX, top - 0.03, -0.02]);
    for (const z of [0.05, 0.12]) b.box('tealShutter', [0.2, 0.3, 0.02], wheelX, top - 0.16, z, 0.25);
    // Le rouet qui mène la lame, derrière la roue.
    b.beam('darkPlanks', [wheelX - 0.62, axle, 0], [wheelX, axle, 0], 0.1);
    b.cylinder('planks', [0.3, 0.3, 0.07, 12], wheelX - 0.52, axle, 0, 0, 0, Math.PI / 2);
    for (let i = 0; i < 10; i++) {
      const turn = (i * Math.PI) / 5;
      b.box('darkPlanks', [0.13, 0.05, 0.05], wheelX - 0.52, axle + Math.sin(turn) * 0.31, Math.cos(turn) * 0.31, turn);
    }
  });
  sawFrame(b, sawX, 0.5, 1.4 + level * 0.1);
  b.add('straw', new THREE.ConeGeometry(0.28, 0.16, 10), sawX + 0.25, 0.07, 0.92);
  // Les planches derrière, puis leur abri, et les grumes qui attendent.
  if (level >= 2) boards(b, STORE_X, 0.35, level + 1);
  if (level >= 3) canopy(b, style, STORE_X, 0.35, 1.5, 1.1, 1.25);
  if (level >= 4) for (const [y, z] of [[0.14, -0.62], [0.14, -0.94], [0.42, -0.78]]) trunk(b, STORE_X - 0.25, y, z, 1.5, 0.16);
}

/** Jeune plant : une tige et deux houppes, ou une couronne de palmes. */
function seedling(b, x, y, z, tall, seed, isPalm) {
  const { range } = random(seed);
  b.beam('darkPlanks', [x, y, z], [x + range(-0.02, 0.02), y + tall, z], 0.03 + tall * 0.025);
  if (isPalm) {
    for (let i = 0; i < 7; i++) {
      const turn = (i / 7) * Math.PI * 2 + range(-0.2, 0.2);
      const reach = 0.2 + tall * 0.34;
      const spot = (out, up, aside) => [x + Math.cos(turn) * out - Math.sin(turn) * aside, y + tall + up, z + Math.sin(turn) * out + Math.cos(turn) * aside];
      const [root, wide, tip] = [spot(0, 0, 0), reach * 0.24, spot(reach, -reach * 0.25, 0)];
      const [left, right] = [spot(reach * 0.55, reach * 0.3, -wide), spot(reach * 0.55, reach * 0.3, wide)];
      b.sheet(i % 3 ? 'leaf' : 'leafDark', [root, left, tip, right]);
      b.sheet(i % 3 ? 'leaf' : 'leafDark', [right, tip, left, root]);
    }
    return;
  }
  const round = 0.1 + tall * 0.24;
  b.add(seed % 5 ? 'leaf' : 'leafDark', lump(seed, 1, 0.35).scale(round, round * 1.1, round), x, y + tall, z);
  b.add('leaf', lump(seed + 1, 1, 0.35).scale(round * 0.75, round * 0.8, round * 0.75), x + round * 0.3, y + tall + round * 0.7, z);
}

/**
 * Planche de terre bordée de bois ou de pierre, et ses plants en rangs. `stage` : en chantier, elle
 * est bordée au deuxième stade, remplie au troisième, et plantée au dernier.
 */
function bed(b, style, x, z, width, depth, tall, seed, isPalm, stage) {
  const edge = style.faction === 'spanish' ? 'paleStone' : 'greyPlanks';
  if (stage > 2) b.box('brownCloth', [width, 0.5, depth], x, -0.13, z);
  for (const side of [-1, 1]) {
    b.box(edge, [width + 0.08, 0.55, 0.05], x, -0.12, z + (side * depth) / 2);
    b.box(edge, [0.05, 0.55, depth], x + (side * width) / 2, -0.12, z);
  }
  if (stage < 4) return;
  const step = 0.2 + tall * 0.2;
  const [columns, rows] = [Math.max(2, Math.floor(width / step)), Math.max(1, Math.floor(depth / step))];
  const { range } = random(seed);
  for (let i = 0; i < columns; i++) {
    for (let j = 0; j < rows; j++) {
      seedling(b, x + ((i + 0.5) / columns - 0.5) * width, 0.1, z + ((j + 0.5) / rows - 0.5) * depth, tall * range(0.8, 1.15), seed * 31 + i * 7 + j, isPalm);
    }
  }
}

/** Claie qui donne de l'ombre aux plus jeunes. */
function shade(b, x, z, width, depth, tall) {
  for (const i of [-1, 1]) {
    for (const k of [-1, 1]) b.beam('darkPlanks', [x + (i * width) / 2, ROOT, z + (k * depth) / 2], [x + (i * width) / 2, tall + (k < 0 ? 0.16 : 0), z + (k * depth) / 2], 0.06);
  }
  for (const k of [-1, 1]) b.beam('darkPlanks', [x - width / 2 - 0.1, tall + (k < 0 ? 0.16 : 0), z + (k * depth) / 2], [x + width / 2 + 0.1, tall + (k < 0 ? 0.16 : 0), z + (k * depth) / 2], 0.05);
  const slats = Math.round(width / 0.2);
  for (let i = 0; i <= slats; i++) {
    const at = x - width / 2 + (i / slats) * width;
    b.beam(i % 3 ? 'greyPlanks' : 'planks', [at, tall + 0.05, z + depth / 2 + 0.1], [at, tall + 0.21, z - depth / 2 - 0.1], 0.045);
  }
}

/** D'un seul tenant autour du domaine, et plus grande du côté de chaque extension bâtie. */
function enclosure(b, hasSaw, hasNursery) {
  const { back, front, sides, wide, gate } = FENCE;
  const [low, high] = [hasSaw ? wide[0] : sides[0], hasNursery ? wide[1] : sides[1]];
  // À l'envers, pour que les jambes de force et les traverses tombées soient dehors.
  const line = [[front, gate], [front, high], [back, high], [back, low], [front, low], [front, -gate]];
  line.slice(1).forEach((from, i) => fence(b, from, line[i], 5 + i * 2));
}

/** Cabane du pépiniériste. */
function shed(b, style, x, z) {
  const [width, depth, tall] = [0.95, 0.9, 1.15];
  const wall = style.faction === 'spanish' ? 'whitePlaster' : 'greyPlanks';
  b.at(x, 0, z, Math.PI / 2, () => {
    b.box('stone', [width + 0.08, 0.5, depth + 0.08], 0, -0.17, 0);
    b.box(wall, [width, tall, depth], 0, tall / 2 + 0.05, 0);
    b.box('darkPlanks', [0.34, 0.8, 0.05], 0.14, 0.44, depth / 2);
    b.box('shadow', [0.2, 0.2, 0.05], -0.26, 0.72, depth / 2);
    const roof = style.faction === 'pirate' ? 'thatch' : style.roof;
    gableRoof(b, { ...style, roof, wall: style.faction === 'spanish' ? 'whitePlaster' : 'planks' }, width, depth, tall + 0.05, { over: 0.12 });
  });
}

export function nursery(b, style, level, stage = 4) {
  // Le terrain de chaque niveau, et ses planches.
  const width = [2.8, 3.8, 4.8, 5.6, 6.2][level - 1];
  const depth = [1.3, 1.9, 2.1, 2.4, 2.6][level - 1];
  const across = depth / 2 - 0.42;
  const rows = level === 1 ? [0] : [-across, across];
  const start = -width / 2 + (level >= 4 ? 1.35 : 0);
  const length = width / 2 - start;
  for (const [k, z] of rows.entries()) {
    const parts = level >= 3 ? 2 : 1;
    for (let i = 0; i < parts; i++) {
      const wide = length / parts - 0.18;
      const tall = [[0.3, 0.42], [0.28, 0.72]][(i + k) % 2][level >= 2 ? k : 0] + level * 0.05;
      bed(b, style, start + (i + 0.5) * (length / parts), z, wide, 0.84, tall, 3 + i * 5 + k * 11, (i + k) % 2 === 1, stage);
    }
  }
  if (level >= 3) shade(b, start + length * (level === 5 ? 0.75 : 0.25), across, length / 2 - 0.1, 0.95, 1.05);
  if (level >= 4) shed(b, style, -width / 2 + 0.55, 0);
  barrel(b, width / 2 + 0.25, 0, -0.3, 0.8);
  if (level >= 2) pot(b, width / 2 + 0.22, 0, 0.35);
  if (level === 5) crate(b, -width / 2 + 0.5, 0, 0.85, 0.3, 0.2);
}

const built = (scale, draw) => () => {
  const b = new Builder();
  draw(b);
  return b.build(scale);
};

export const sawmillExtensions = {
  water_wheel: built(SCALE, waterWheel),
  ...Object.fromEntries([0, 1, 2, 3].map((sides) => [`sawmill_fence_${sides}`, built(SCALE, (b) => enclosure(b, sides & 1, sides & 2))])),
  ...Object.fromEntries(FACTIONS.flatMap((faction) => [1, 2, 3, 4, 5].flatMap((level) => [
    [`water_saw_${faction}_${level}`, built(SCALE, (b) => atSaw(b, () => waterSaw(b, STYLES[faction], level)))],
    [`nursery_${faction}_${level}`, built(SCALE, (b) => atNursery(b, () => nursery(b, STYLES[faction], level)))],
  ]))),
};

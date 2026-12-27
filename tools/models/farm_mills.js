import { Builder } from './builder.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import { barrel, flagpole, sacks } from './props.js';
import { gable } from './shared.js';
import { driftBoards, raggedLathe, shakes } from './shanty.js';
import { pennant } from './upgrade_parts.js';

/**
 * Moulin à vent d'une ferme, dans sa cour agrandie : de grandes ailes sur un petit bâtiment, un
 * modèle par niveau, d'après de vrais moulins : tour de moellons des Antilles chez les Français,
 * tour à la chaux de la Manche chez les Espagnols, moulin de planches sur pivot chez les Pirates,
 * avec les focs des moulins de Méditerranée.
 * `town_life.gd` accroche les ailes au repère `vane`, à la taille du niveau, et les fait tourner.
 */

/** Du sol au toit, et rayon du pied, à chaque niveau. */
export const SIZES = [
  { height: 2.05, radius: 0.62 }, { height: 2.3, radius: 0.68 }, { height: 2.55, radius: 0.74 },
  { height: 2.8, radius: 0.8 }, { height: 3.05, radius: 0.86 },
];
/** Rayon des ailes du dernier niveau, qui descendent presque jusqu'au sol. */
const SPAN = 2.7;
const FACTIONS = ['french', 'spanish', 'pirate'];

/** Meurtrière dans l'épaisseur du mur, son linteau et son appui, sur la face +Z. */
function slit(b, frame, y, z) {
  b.box('shadow', [0.2, 0.3, 0.06], 0, y, z);
  b.box(frame, [0.34, 0.07, 0.09], 0, y + 0.18, z);
  b.box(frame, [0.32, 0.05, 0.11], 0, y - 0.17, z);
}

/** Balcon de bois autour de la tour, sur ses consoles. */
function gallery(b, radius, y) {
  const reach = radius + 0.32;
  b.cylinder('greyPlanks', [reach, reach, 0.05, 14], 0, y, 0);
  const posts = 12;
  for (let i = 0; i < posts; i++) {
    const spot = (turn, out, up) => [Math.sin(turn) * out, up, Math.cos(turn) * out];
    const [turn, next] = [(i * Math.PI * 2) / posts, ((i + 1) * Math.PI * 2) / posts];
    b.beam('darkPlanks', spot(turn, radius - 0.06, y - 0.36), spot(turn, reach - 0.04, y - 0.02), 0.05);
    b.beam('greyPlanks', spot(turn, reach - 0.03, y), spot(turn, reach - 0.03, y + 0.3), 0.035);
    for (const up of [0.16, 0.29]) b.beam('greyPlanks', spot(turn, reach - 0.03, y + up), spot(next, reach - 0.03, y + up), 0.03);
  }
}

/** Appentis où l'on range la farine, contre le côté de la tour. */
function leanTo(b, style, radius) {
  b.at(-radius - 0.22, 0, -0.1, 0, () => {
    b.box(style.wall, [0.72, 0.86, 0.95], 0, 0.43, 0);
    b.box('greyPlanks', [0.34, 0.62, 0.05], -0.04, 0.31, 0.48);
    b.box('shingles', [0.98, 0.06, 1.15], -0.06, 0.98, 0, 0, 0, 0.34);
  });
}

/** La lucarne d'où sort l'arbre des ailes, faîte selon Z. */
function dormer(b, hub, reach) {
  b.box('greyPlanks', [0.36, 0.36, reach], 0, hub + 0.02, reach / 2);
  b.box('shadow', [0.22, 0.24, 0.04], 0, hub, reach);
  for (const side of [-1, 1]) b.box('shingles', [0.34, 0.045, reach + 0.12], side * 0.13, hub + 0.27, reach / 2, 0, 0, -side * 0.72);
}

/** La queue : la longue perche qui tourne le toit face au vent, et le pieu où on l'attache. */
function tailPole(b, top, back) {
  const end = back + 1.05;
  b.beam('greyPlanks', [0, top, -back * 0.5], [0, 0.42, -end], 0.09);
  for (const side of [-1, 1]) b.beam('greyPlanks', [side * back * 0.8, top, -0.1], [0, 0.95, -end + 0.33], 0.05);
  b.cylinder('darkPlanks', [0.06, 0.07, 0.6, 6], 0.16, 0.2, -end);
  b.line([0.16, 0.42, -end], [0, 0.46, -end], 0.03);
}

/** Tour de moellons ou de chaux, qui se resserre à peine vers son toit de bardeaux. */
function roundTower(b, style, level, { height, radius }) {
  const top = radius * 0.8;
  const at = (y) => radius - (radius - top) * (y / height);
  const isSpanish = style.faction === 'spanish';
  const wall = isSpanish ? 'whitePlaster' : 'stone';
  const trim = isSpanish ? 'stone' : 'paleStone';
  b.cylinder('stone', [radius * 1.05, radius * 1.13, 0.42, 18], 0, 0.06, 0);
  b.cylinder(wall, [top, radius, height, 18], 0, height / 2, 0);
  b.cylinder('darkPlanks', [top * 1.04, top * 1.04, 0.1, 18], 0, height - 0.04, 0);
  // La porte du meunier sous son linteau, et sa marche usée.
  b.box(trim, [0.5, 0.92, 0.14], 0, 0.44, radius * 0.95);
  b.box('greyPlanks', [0.36, 0.8, 0.16], 0, 0.4, radius * 0.955);
  b.box('stone', [0.6, 0.09, 0.3], 0, 0.03, radius + 0.1);
  slit(b, trim, 1.42, at(1.42) - 0.01);
  if (level >= 3) gallery(b, at(1.08), 1.08);
  if (level >= 4) leanTo(b, style, radius);
  b.at(0, height, 0, 0, () => raggedLathe(b, shakes, [[top * 1.2, -0.02], [top * 0.66, 0.42], [0.05, 0.86]], 12));
  b.cylinder('darkPlanks', [0.03, 0.05, 0.22, 6], 0, height + 0.92, 0);
  if (level === 5) pennant(b, 0, height + 1.02, 0, isSpanish ? 'redCloth' : 'blueCloth', 0.45);
}

/** Cage de planches d'épave sur son pivot, sous un toit à deux pans : elle tourne tout entière. */
function postMill(b, level, { height, radius }) {
  const floor = height * 0.38;
  const eaves = height - 0.1;
  const [wide, deep] = [radius * 1.35, radius * 1.65];
  b.cylinder('darkPlanks', [0.12, 0.16, floor + 0.3, 8], 0, floor / 2 - 0.1, 0);
  // Le chevalet : deux soles croisées sur des pierres, et quatre jambes de force.
  for (const [x, z] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const foot = [x * radius * 0.88, 0.16, z * radius * 0.88];
    b.beam('darkPlanks', [0, 0.16, 0], foot, 0.13);
    b.beam('darkPlanks', foot, [x * 0.1, floor - 0.06, z * 0.1], 0.11);
    b.box('stone', [0.32, 0.22, 0.32], foot[0], 0.03, foot[2], 0, 0.3);
  }
  b.box('darkPlanks', [wide + 0.08, 0.1, deep + 0.08], 0, floor, 0);
  for (const [x, z, turn, length] of [
    [0, deep / 2, 0, wide], [wide / 2, 0, Math.PI / 2, deep], [0, -deep / 2, Math.PI, wide], [-wide / 2, 0, -Math.PI / 2, deep],
  ]) {
    b.at(x, 0, z, turn, () => {
      driftBoards(b, length, floor, eaves - floor, 5 + Math.round(turn * 3) + level);
      for (const side of [-1, 1]) b.box('darkPlanks', [0.08, eaves - floor, 0.08], (side * length) / 2, (floor + eaves) / 2, 0);
    });
  }
  b.at(wide / 2, 0, 0, Math.PI / 2, () => {
    b.box('shadow', [0.24, 0.24, 0.04], 0.1, floor + 0.62, 0.02);
    b.box('planks', [0.26, 0.26, 0.03], 0.1, floor + 0.8, 0.12, -0.9);
  });
  // Pignons, puis les deux pans de bardeaux.
  const ridge = eaves + wide * 0.52;
  b.add('greyPlanks', gable(deep, ridge - eaves, wide), 0, eaves, 0, 0, Math.PI / 2);
  for (const side of [-1, 1]) {
    const [low, high] = [[side * (wide / 2 + 0.13), eaves - 0.12], [0, ridge + 0.04]];
    const corner = ([x, y], end) => [x, y, end * side * (deep / 2 + 0.12)];
    shakes(b, [corner(low, 1), corner(low, -1)], [corner(high, 1), corner(high, -1)]);
  }
  // L'échelle de meunier, à l'arrière, et sa queue.
  const back = -deep / 2;
  for (const x of [-0.17, 0.17]) b.beam('greyPlanks', [x, floor, back], [x, 0, back - 0.75], 0.05);
  for (let i = 1; i < 7; i++) b.box('greyPlanks', [0.34, 0.03, 0.09], 0, (floor * i) / 7, back - 0.75 * (1 - i / 7));
  if (level >= 4) barrel(b, -radius - 0.15, 0, -0.45, 1);
  if (level === 5) flagpole(b, 'pirate', 0, ridge - 0.1, back + 0.15, 1.3);
}

export function mill(b, style, level) {
  const size = SIZES[level - 1];
  const { height, radius } = size;
  const isPirate = style.faction === 'pirate';
  if (isPirate) postMill(b, level, size);
  else roundTower(b, style, level, size);
  const hub = isPirate ? height - 0.12 : height + 0.16;
  // Devant le balcon, que les ailes frôlent.
  const front = isPirate ? radius * 0.83 + 0.14 : radius * 1.06 + (level >= 3 ? 0.2 : 0);
  if (!isPirate) {
    dormer(b, hub, radius * 0.95);
    tailPole(b, height + 0.12, radius);
  }
  b.beam('darkPlanks', [0, hub, 0], [0, hub, front + 0.22], 0.13);
  b.mark(`vane_${level}`, 0, hub, front + 0.22);
  if (level > 1) sacks(b, radius + 0.45, 0, -0.35, 0.4);
}

/** Le bout de l'arbre et ses frettes de fer, où passent les bras. */
function boss(b) {
  b.box('darkPlanks', [0.2, 0.2, 0.26], 0, 0, 0);
  for (const depth of [-0.09, 0.11]) b.box('iron', [0.215, 0.215, 0.03], 0, 0, depth);
}

/** Un point à cette distance du moyeu, le long d'un bras et à côté de lui. */
const along = (spin) => (out, aside, depth = 0) => [
  Math.cos(spin) * out - Math.sin(spin) * aside, Math.sin(spin) * out + Math.cos(spin) * aside, depth,
];

/** Toile vue des deux côtés, posée sur cette surface : `at(s, t)`, de 0 à 1. */
function canvas(b, tile, at, columns, rows) {
  for (let i = 0; i < columns; i++) {
    for (let k = 0; k < rows; k++) {
      const [s, t, u, v] = [i / columns, k / rows, (i + 1) / columns, (k + 1) / rows];
      const corners = [at(s, t), at(u, t), at(u, v), at(s, v)];
      b.sheet(tile, corners);
      b.sheet(tile, corners.reverse());
    }
  }
}

/**
 * Quatre ailes de lattes, vrillées comme une hélice. La toile écrue creuse derrière les lattes ; le
 * meunier en a roulé une partie sur deux bras.
 */
function latticeSails(b) {
  boss(b);
  const [start, end] = [0.52, SPAN - 0.04];
  const [lead, trail] = [-0.14, 0.52];
  for (let arm = 0; arm < 4; arm++) {
    const spot = along((arm * Math.PI) / 2);
    const twist = (out) => 0.42 - 0.3 * ((out - start) / (end - start));
    const slat = (out, aside, sag = 0) => spot(out, aside * Math.cos(twist(out)), -aside * Math.sin(twist(out)) - sag);
    b.beam('darkPlanks', spot(0, 0), spot(SPAN * 0.5, 0), 0.1);
    b.beam('darkPlanks', spot(SPAN * 0.5, 0), spot(SPAN, 0), 0.07);
    const bars = 9;
    for (let i = 0; i <= bars; i++) {
      const out = start + ((end - start) * i) / bars;
      b.beam('greyPlanks', slat(out, lead), slat(out, trail), 0.022);
      if (i === bars) continue;
      const next = start + ((end - start) * (i + 1)) / bars;
      for (const aside of [lead, trail / 2, trail]) b.beam('greyPlanks', slat(out, aside), slat(next, aside), 0.022);
    }
    const reach = [1, 0.72, 1, 0.86][arm];
    const spread = (s, t) => slat(
      start + 0.03 + (end - start - 0.06) * reach * s, lead + (trail - lead) * t, 0.03 + 0.035 * Math.sin(Math.PI * t),
    );
    canvas(b, 'bone', spread, 8, 3);
    // Le reste de la toile, roulé et ficelé.
    if (reach < 1) b.beam('bone', spread(1, 0), spread(1, 1), 0.075);
    b.beam('rope', spread(0, 0), spread(0, 1), 0.03);
  }
}

/** Huit focs de vieille toile sur des vergues, comme aux moulins de Méditerranée. */
function jibSails(b) {
  boss(b);
  const arms = 8;
  b.beam('darkPlanks', [0, 0, 0], [0, 0, 0.62], 0.07);
  for (let arm = 0; arm < arms; arm++) {
    const spot = along((arm * Math.PI * 2) / arms);
    const next = along(((arm + 1) * Math.PI * 2) / arms);
    b.beam('darkPlanks', spot(0, 0), spot(SPAN, 0), 0.055);
    // Les haubans : d'un bras à l'autre, et vers le beaupré devant le moyeu.
    b.line(spot(SPAN - 0.06, 0), next(SPAN - 0.06, 0), 0.012);
    b.line(spot(SPAN - 0.06, 0), [0, 0, 0.6], 0.01);
    const [tip, heel, clew] = [spot(SPAN - 0.14, 0.02, 0.02), spot(0.5, 0.03, 0.02), spot(SPAN * 0.78, SPAN * 0.33, -0.16)];
    const isFurled = arm % 4 === 3;
    if (isFurled) {
      b.beam('linen', heel, tip, 0.1);
      continue;
    }
    const tile = arm % 4 === 1 ? 'bone' : 'linen';
    canvas(b, tile, (s, t) => {
      const edge = heel.map((value, axis) => value + (tip[axis] - value) * s);
      const point = edge.map((value, axis) => value + (clew[axis] - value) * t * 0.97);
      point[2] -= 0.12 * Math.sin(Math.PI * s) * Math.sin(Math.PI * t);
      return point;
    }, 5, 4);
    b.line(clew, next(SPAN - 0.35, 0), 0.012);
    if (arm % 4 === 0) {
      canvas(b, 'brownCloth', (s, t) => spot(1.5 + 0.3 * s, 0.14 + 0.26 * t, 0), 1, 1);
    }
  }
}

const built = (draw) => () => {
  const b = new Builder();
  draw(b);
  return b.build(SCALE);
};

export const farmMills = {
  ...Object.fromEntries(FACTIONS.flatMap((faction) => SIZES.map((_, i) => [
    `farm_mill_${faction}_${i + 1}`, built((b) => mill(b, STYLES[faction], i + 1)),
  ]))),
  farm_mill_sails: built(latticeSails),
  farm_mill_sails_pirate: built(jibSails),
};

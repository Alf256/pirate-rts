import * as THREE from 'three';
import { Builder, grid } from './builder.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import { barrel, pot, sacks } from './props.js';
import { gableRoof } from './roofs.js';
import { lump, random } from './shared.js';

/**
 * Indigoterie des Français, à côté de leur carrière, un modèle par niveau, d'après celles des
 * Antilles : l'eau descend de bassin en bassin. Dans la trempoire macèrent les plants, dans la
 * batterie on bat l'eau jusqu'à ce qu'elle bleuisse, dans le reposoir la pâte se dépose. Elle
 * sèche ensuite en pains sous un hangar, et les toiles teintes sèchent au vent.
 */

/** Elle remplit la place que la cour lui garde. */
export const SPREAD = 1.2;
const WALL = 0.13;
/** Sous le sol, pour suivre la pente. */
const ROOT = -0.45;
/** Du plus haut au plus bas : milieu, largeur, profondeur, hauteur et couleur de l'eau. */
const BASINS = [
  { x: -1.62, width: 1.35, depth: 1.5, top: 1.12, water: 'olive' },
  { x: -0.33, width: 1.2, depth: 1.35, top: 0.76, water: 'tealShutter' },
  { x: 0.8, width: 1.02, depth: 1.15, top: 0.42, water: 'blueShutter' },
];
const BACK = -0.75;
const FRENCH = STYLES.french;

/** Cuve de maçonnerie : un massif, une margelle claire, et l'eau un peu plus bas. */
function basin(b, { x, width, depth, top, water }) {
  const z = BACK;
  b.box('stone', [width, top - ROOT - 0.1, depth], x, (top + ROOT - 0.1) / 2, z);
  for (const side of [-1, 1]) {
    b.box('paleStone', [width + 0.06, 0.14, WALL], x, top - 0.04, z + (side * (depth - WALL)) / 2);
    b.box('paleStone', [WALL, 0.14, depth], x + (side * (width - WALL)) / 2, top - 0.04, z);
  }
  b.box(water, [width - 2 * WALL, 0.02, depth - 2 * WALL], x, top - 0.07, z);
}

/** Le goulot par où une cuve se vide dans la suivante, et son filet d'eau. */
function spout(b, from, to, tile) {
  const x = from.x + from.width / 2;
  b.box('paleStone', [0.24, 0.07, 0.24], x + 0.06, to.top + 0.16, BACK);
  b.box(tile, [0.2, 0.02, 0.12], x + 0.08, to.top + 0.2, BACK);
  b.box(tile, [0.03, 0.26, 0.12], x + 0.19, to.top + 0.07, BACK);
}

/** Les plants qui macèrent, tenus sous l'eau par des perches. */
function steeping(b, { x, width, top }, seed) {
  const { range } = random(seed);
  for (let i = 0; i < 9; i++) {
    b.add(i % 3 ? 'leafDark' : 'leaf', lump(seed + i, 1, 0.3).scale(0.2, 0.08, 0.17),
      x + range(-0.36, 0.36), top - 0.04, BACK + range(-0.42, 0.42), 0, range(0, 3), 0);
  }
  for (const z of [-0.3, 0.05, 0.38]) b.beam('greyPlanks', [x - width / 2 + 0.04, top + 0.05, BACK + z], [x + width / 2 - 0.04, top + 0.05, BACK + z + 0.05], 0.05);
}

/** Les battoirs : de longues perches sur un chevalet, un baquet percé au bout. */
function beaters(b, { x, top, depth }, count) {
  const front = BACK + depth / 2;
  const height = top + 0.72;
  const reach = count > 1 ? 0.34 : 0;
  for (const side of [-1, 1]) {
    b.beam('darkPlanks', [x + side * (reach + 0.16), ROOT, front + 0.14], [x + side * (reach + 0.16), height, front + 0.14], 0.08);
  }
  b.beam('darkPlanks', [x - reach - 0.26, height, front + 0.14], [x + reach + 0.26, height, front + 0.14], 0.08);
  for (let i = 0; i < count; i++) {
    const place = x + (count > 1 ? (i / (count - 1) - 0.5) * 2 * reach : 0);
    const lift = i % 2 ? 0.2 : -0.14;
    const [head, tail] = [[place, height + lift + 0.12, BACK + 0.1], [place, height - lift * 0.8, front + 0.95]];
    b.beam('planks', head, tail, 0.055);
    b.beam('greyPlanks', head, [place, top + (i % 2 ? 0.26 : -0.02), BACK + 0.1], 0.04);
    b.box('darkPlanks', [0.22, 0.2, 0.3], place, top + (i % 2 ? 0.28 : 0.02), BACK + 0.1);
  }
}

/** Un carré d'indigotiers : des touffes en rangs, à petites fleurs roses. */
function plants(b, x, z, columns, rows) {
  const { range } = random(17);
  const step = 0.36;
  const [width, depth] = [columns * step, rows * step];
  b.box('brownCloth', [width + 0.1, 0.5, depth + 0.1], x, -0.2, z);
  for (let i = 0; i < columns; i++) {
    for (let j = 0; j < rows; j++) {
      const [px, pz] = [x + (i + 0.5) * step - width / 2 + range(-0.03, 0.03), z + (j + 0.5) * step - depth / 2 + range(-0.03, 0.03)];
      const tall = range(0.2, 0.27);
      b.add((i + j) % 3 ? 'leaf' : 'leafDark', lump(i * 7 + j, 1, 0.35).scale(0.17, tall, 0.17), px, 0.05 + tall * 0.7, pz);
      for (let k = 0; k < 2; k++) b.box('flower', [0.035, 0.09, 0.035], px + range(-0.11, 0.11), 0.05 + tall * 1.62, pz + range(-0.11, 0.11));
    }
  }
}

/** Étendoir de teinturier : des toiles longues sur de hautes perches, le long de X. */
function cloths(b, x, z, count) {
  const width = 0.52;
  const length = count * width + 0.1;
  const top = 1.42;
  for (let i = 0; i <= count; i += 2) {
    const post = x - length / 2 + (i / count) * length;
    b.beam('darkPlanks', [post, ROOT, z], [post, top + 0.08, z], 0.065);
    b.beam('greyPlanks', [post, 0.75, z], [post, ROOT, z - 0.42], 0.045);
  }
  b.beam('greyPlanks', [x - length / 2 - 0.12, top, z], [x + length / 2 + 0.12, top, z], 0.05);
  for (let i = 0; i < count; i++) {
    const middle = x + (i + 0.5 - count / 2) * width;
    const drop = [1.08, 0.94, 1.12, 1][i % 4];
    const tile = ['blueCloth', 'blueShutter', 'blueCloth', 'whiteCloth'][i % 4];
    for (const back of [false, true]) {
      b.hang(top, () => b.add(tile, grid(5, 5, (u, v) => {
        const across = back ? 0.5 - u : u - 0.5;
        const fold = Math.sin(across * 16 + i * 2) * 0.035 * v;
        return [[middle + across * (width - 0.07), top + 0.03 - v * drop, z + (back ? -0.02 : 0.03) + 0.07 * v + fold], [u, v]];
      })));
    }
  }
}

/** Hangar ouvert où sèchent les pains d'indigo, sur leurs claies. */
function dryingShed(b, x, z, width, roof) {
  const [depth, tall] = [1.25, 1.5];
  b.at(x, 0, z, 0, () => {
    b.box('stone', [width + 0.12, 0.55, depth + 0.12], 0, -0.18, 0);
    const bays = Math.round(width / 0.9);
    for (let i = 0; i <= bays; i++) {
      for (const side of [-1, 1]) {
        const post = (i / bays - 0.5) * (width - 0.1);
        b.box('darkPlanks', [0.1, tall, 0.1], post, tall / 2, side * (depth / 2 - 0.05));
      }
    }
    b.box('planks', [width, tall * 0.62, 0.06], 0, tall * 0.31 + 0.08, -depth / 2 + 0.05);
    b.box('darkPlanks', [width, 0.09, 0.09], 0, tall, depth / 2 - 0.05);
    for (const [y, tray] of [[0.38, 0.12], [0.74, 0], [1.08, -0.12]]) {
      b.box('planks', [width - 0.3, 0.035, 0.46], 0, y, tray);
      const count = Math.floor((width - 0.4) / 0.17);
      for (let i = 0; i < count; i++) {
        for (const row of [-0.12, 0.1]) {
          b.box((i * 3 + row * 50) % 4 < 2 ? 'blueShutter' : 'blueCloth', [0.12, 0.08, 0.14], (i + 0.5 - count / 2) * 0.17, y + 0.055, tray + row);
        }
      }
    }
    gableRoof(b, { ...FRENCH, roof, wall: 'planks' }, width, depth, tall, { over: 0.18 });
  });
}

/** Pompe à bras et son réservoir : au niveau 5, l'eau monte toute seule jusqu'à la trempoire. */
function cistern(b, x, z) {
  b.cylinder('stone', [0.42, 0.46, 1.95, 14], x, 0.5, z);
  b.cylinder('paleStone', [0.48, 0.48, 0.12, 14], x, 1.5, z);
  b.cylinder('tealShutter', [0.36, 0.36, 0.02, 14], x, 1.57, z);
  b.beam('darkPlanks', [x + 0.36, 1.42, z + 0.1], [x + 0.95, 1.24, z + 0.35], 0.12);
}

/** Son milieu est celui de la place que la cour lui garde. */
export const atWorks = (b, draw) => b.at(0.42, 0, 0.6, 0, draw);

function works(level) {
  const b = new Builder();
  atWorks(b, () => drawWorks(b, level));
  return b.build(SCALE * SPREAD);
}

/** `isBare` : encore en chantier, ses cuves sont vides et rien n'y pousse. */
export function drawWorks(b, level, isBare = false) {
  const vats = BASINS.slice(0, level > 1 ? 3 : 2);
  for (const vat of vats) basin(b, isBare ? { ...vat, water: 'shadow' } : vat);
  if (isBare) return;
  for (let i = 1; i < vats.length; i++) spout(b, vats[i - 1], vats[i], vats[i - 1].water);
  steeping(b, vats[0], 5);
  beaters(b, vats[1], [1, 1, 2, 3, 3][level - 1]);
  plants(b, 0.95, 1.0, [4, 5, 6, 6, 7][level - 1], [2, 3, 3, 4, 4][level - 1]);
  cloths(b, -1.75, 0.62, [2, 3, 4, 4, 5][level - 1]);
  if (level >= 4) dryingShed(b, 0.15, -2.35, level === 5 ? 3.5 : 2.4, level === 5 ? 'blueRoof' : 'shingles');
  else if (level === 3) dryingShed(b, 0.15, -2.35, 1.7, 'shingles');
  if (level === 5) cistern(b, -2.1, -2.1);
  barrel(b, level > 1 ? 1.62 : 0.52, 0, -0.75, 0.9);
  if (level > 2) barrel(b, 1.68, 0, -0.28, 0.8);
  if (level > 3) sacks(b, 1.95, 0, -1.35, 0.4);
  if (level > 1) pot(b, -0.95, 0, 0.35);
}

export const indigoWorks = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`indigo_works_${level}`, () => works(level)]));

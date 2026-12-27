import * as THREE from 'three';
import { Builder } from './builder.js';
import { FLOOR, LOADS } from './cart_loads.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import { barrel, crate, sacks } from './props.js';
import { gableRoof } from './roofs.js';
import { fish } from './yards.js';

/**
 * La réserve d'une exploitation, où ses cargaisons attendent la charrette : un grenier sur
 * pilotis au champ, un abri ouvert ailleurs, garni de ce que l'on y range. Un par camp :
 * ardoise, tuiles ou planches de récupération. Dans le repère de la maison ou du bâtiment.
 */

/** Le coin libre de la cour d'une maison, derrière une scierie, à côté d'une cabane de pêcheur. */
const YARD = [-3.6, 3.14];
export const PLACES = {
  food: [-3.5, -3.1], spices: YARD, stone: YARD, gold: YARD, furs: YARD, wood: [-4.4, -2.7], fish: [3.7, -1.5],
};
export const [WIDTH, DEPTH] = [1.4, 1.1];
/** Sous le sol, pour suivre la pente. */
const ROOT = -0.45;
/** Taille des chargements d'une charrette, une fois rangés. */
const STOWED = 0.56;

const corners = (width, depth) => [[-1, -1], [1, -1], [-1, 1], [1, 1]].map(([x, z]) => [(x * width) / 2, (z * depth) / 2]);

/** Grenier fermé, hors de portée des rats : chaque pilotis porte une pierre plate. */
function granary(b, style, isEmpty) {
  const isSpanish = style.faction === 'spanish';
  const isPirate = style.faction === 'pirate';
  const [floor, tall] = [0.72, 0.95];
  const post = isPirate ? 'darkPlanks' : 'stone';
  for (const [x, z] of corners(WIDTH - 0.2, DEPTH - 0.2)) {
    b.cylinder(post, [0.09, 0.13, floor - ROOT, 8], x, (floor + ROOT) / 2, z);
    b.cylinder(isPirate ? 'greyPlanks' : 'paleStone', [0.21, 0.21, 0.07, 10], x, floor - 0.06, z);
  }
  b.box('darkPlanks', [WIDTH + 0.12, 0.1, DEPTH + 0.12], 0, floor + 0.03, 0);
  const wall = isSpanish ? style.wall : isPirate ? 'greyPlanks' : 'planks';
  b.box(wall, [WIDTH, tall, DEPTH], 0, floor + tall / 2 + 0.06, 0);
  for (const [x, z] of corners(WIDTH, DEPTH)) b.box('darkPlanks', [0.09, tall, 0.09], x, floor + tall / 2 + 0.06, z);
  if (!isSpanish) b.box('darkPlanks', [WIDTH + 0.03, 0.07, DEPTH + 0.03], 0, floor + tall * 0.62, 0);
  if (isPirate) {
    b.box('planks', [0.5, 0.3, 0.04], -0.42, floor + 0.36, DEPTH / 2 + 0.03, 0, 0, 0.14);
    b.box('redCloth', [0.34, 0.26, 0.03], 0.48, floor + 0.7, DEPTH / 2 + 0.03, 0, 0, -0.1);
  }
  // La trappe ouverte, le grain derrière, et l'échelle.
  b.box('shadow', [0.42, 0.62, 0.05], 0, floor + 0.42, DEPTH / 2 + 0.01);
  b.add('straw', new THREE.SphereGeometry(0.19, 8, 5).scale(1, 0.7, 0.5), 0, floor + 0.2, DEPTH / 2 + 0.03);
  b.box(style.frame ?? 'planks', [0.05, 0.66, 0.38], 0.24, floor + 0.42, DEPTH / 2 + 0.18, 0, 0.35, 0);
  const foot = DEPTH / 2 + 0.42;
  for (const x of [-0.15, 0.15]) b.beam('planks', [x, -0.1, foot], [x, floor + 0.12, DEPTH / 2 + 0.06], 0.045);
  for (let i = 1; i < 5; i++) b.box('planks', [0.32, 0.035, 0.05], 0, (floor * i) / 5, foot - (0.36 * i) / 5);
  if (!isEmpty) sacks(b, -0.05, 0, -0.1, 0.3);
  return floor + tall + 0.06;
}

/** Au bord de l'eau, ses pieux descendent aussi bas que ceux du ponton. */
export function piles(b) {
  for (const [x, z] of corners(WIDTH, DEPTH)) b.cylinder('darkPlanks', [0.09, 0.09, 1.6, 7], x, -0.75, z);
}

/** Abri ouvert devant, fermé au fond et à mi-hauteur sur les côtés. */
function shelter(b, style, load, isEmpty) {
  const isSpanish = style.faction === 'spanish';
  const tall = 1.35;
  const wall = isSpanish ? style.wall : style.faction === 'pirate' ? 'greyPlanks' : 'planks';
  b.box('stone', [WIDTH + 0.14, 0.5, DEPTH + 0.14], 0, -0.17, 0);
  b.box('planks', [WIDTH, 0.04, DEPTH], 0, 0.1, 0);
  for (const [x, z] of corners(WIDTH - 0.04, DEPTH - 0.04)) {
    if (isSpanish && z > 0) b.cylinder('stone', [0.09, 0.11, tall, 9], x, tall / 2, z);
    else b.box('darkPlanks', [0.1, tall, 0.1], x, tall / 2, z);
  }
  b.box(wall, [WIDTH, tall, 0.07], 0, tall / 2, -DEPTH / 2 + 0.03);
  for (const side of [-1, 1]) {
    b.box(wall, [0.06, 0.62, DEPTH - 0.1], (side * (WIDTH - 0.04)) / 2, 0.42, 0);
    b.beam('darkPlanks', [(side * WIDTH) / 2, tall - 0.34, DEPTH / 2 - 0.02], [side * (WIDTH / 2 - 0.3), tall - 0.02, DEPTH / 2 - 0.02], 0.06);
  }
  b.box('darkPlanks', [WIDTH, 0.09, 0.09], 0, tall - 0.02, DEPTH / 2 - 0.02);
  if (load === 'fish') piles(b);
  if (isEmpty) return tall;
  if (load === 'fish') {
    for (const [x, z] of [[-0.42, -0.2], [0.02, -0.24], [0.44, -0.18]]) barrel(b, x, 0.12, z, 0.85);
    crate(b, -0.3, 0.12, 0.3, 0.36, 0.1);
    crate(b, 0.3, 0.12, 0.3, 0.36, -0.12);
    for (const [x, z, turn] of [[-0.36, 0.25, 0.3], [-0.24, 0.34, -0.2], [0.26, 0.26, 0.1], [0.36, 0.35, 0.5]]) fish(b, x, 0.52, z, turn);
  } else {
    b.at(0, 0.12 - FLOOR * STOWED, 0.02, 0, () => {
      b.matrix.scale(new THREE.Vector3(STOWED, STOWED, STOWED));
      LOADS[load](b);
    });
  }
  return tall;
}

/** `isEmpty` : encore en chantier, rien n'y est rangé. */
export function reserve(b, style, load, isEmpty = false) {
  const [x, z] = PLACES[load];
  b.at(x, 0, z, 0, () => {
    const top = load === 'food' ? granary(b, style, isEmpty) : shelter(b, style, load, isEmpty);
    const roof = style.faction === 'pirate' ? { ...style, roof: load === 'food' ? 'thatch' : 'shingles' } : style;
    gableRoof(b, { ...roof, wall: style.faction === 'spanish' ? style.wall : 'planks' }, WIDTH, DEPTH, top, { over: 0.16 });
  });
}

export const reserves = Object.fromEntries(['french', 'spanish', 'pirate'].flatMap((faction) => Object.keys(PLACES).map((load) => [
  `reserve_${load}_${faction}`,
  () => {
    const b = new Builder();
    reserve(b, STYLES[faction], load);
    return b.build(SCALE);
  },
])));

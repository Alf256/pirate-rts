import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { doorAt, STYLES, windowAt } from './houses.js';
import { bale, pelt } from './landmarks.js';
import { barrel, lampPost, rocks } from './props.js';
import { cover } from './roofs.js';
import { gable, lump, random } from './shared.js';
import { SCALE } from './ports.js';

/**
 * Le poste des coureurs des bois, l'extension française du camp de trappeurs, un modèle par
 * niveau : une cabane de rondins et son feu, puis le canot et les ballots contre un premier rang de
 * pieux, une palissade fermée par un portail, une guérite de guet, et enfin la halle aux peaux et
 * le pavillon. La façade regarde +Z ; le milieu du modèle est celui de sa cour.
 */

const F = STYLES.french;
const HIDES = ['leather', 'tan', 'brownCloth'];

/** Mur de rondins le long de X, leurs bouts clairs aux angles. */
function logWall(b, x, z, length, height, turn = 0) {
  b.at(x, 0, z, turn, () => {
    const radius = 0.09;
    for (let y = radius; y < height; y += radius * 1.85) {
      b.cylinder('darkPlanks', [radius, radius, length, 8], 0, y, 0, 0, 0, Math.PI / 2);
      for (const side of [-1, 1]) b.cylinder('straw', [radius * 0.85, radius * 0.85, 0.02, 8], side * (length / 2 + 0.005), y, 0, 0, 0, Math.PI / 2);
    }
  });
}

/** Toit à deux pentes, le faîte le long de X. */
function pitched(b, tile, w, d, y, rise, over = 0.3) {
  const [reach, eave, low] = [w / 2 + over, d / 2 + over, y - (rise * over) / (d / 2)];
  for (const s of [-1, 1]) {
    cover(b, tile, [[-s * reach, low, s * eave], [s * reach, low, s * eave]], [[-s * reach, y + rise, 0], [s * reach, y + rise, 0]]);
    b.sheet('darkPlanks', [[s * reach, low - 0.05, s * eave], [-s * reach, low - 0.05, s * eave], [-s * reach, y + rise - 0.05, 0], [s * reach, y + rise - 0.05, 0]]);
    for (const k of [-1, 1]) b.beam('darkPlanks', [s * reach, low, k * eave], [s * reach, y + rise, 0], 0.07);
  }
  b.beam('darkPlanks', [-reach, y + rise + 0.03, 0], [reach, y + rise + 0.03, 0], 0.09);
}

/** Cheminée de pierre brute contre un pignon. */
function stack(b, x, z, height) {
  b.box('stone', [0.62, height * 0.5, 0.7], x, height * 0.25, z);
  b.box('stone', [0.42, height, 0.46], x, height / 2, z);
  b.box('paleStone', [0.52, 0.09, 0.56], x, height, z);
  b.box('coal', [0.26, 0.03, 0.3], x, height + 0.05, z);
}

/** Cabane de rondins : porte et fenêtres françaises, toit d'ardoise, cheminée de pierre. */
function cabin(b, w, d, h) {
  b.box('stone', [w + 0.2, 0.5, d + 0.2], 0, -0.15, 0);
  b.box('darkPlanks', [w - 0.06, h, d - 0.06], 0, h / 2, 0);
  for (const s of [-1, 1]) {
    logWall(b, 0, (s * d) / 2, w + 0.34, h - 0.25);
    logWall(b, (s * w) / 2, 0, d + 0.34, h - 0.2, Math.PI / 2);
    b.add('greyPlanks', gable(0.08, d * 0.42, d), (s * w) / 2, h, 0);
  }
  b.at(0, 0, d / 2 + 0.09, 0, () => {
    doorAt(b, F, 0, { w: 0.6, h: 0.94 });
    if (w > 2.4) for (const s of [-1, 1]) windowAt(b, F, s * w * 0.34, h * 0.52, { w: 0.3, h: 0.42 });
  });
  pitched(b, 'blueRoof', w, d, h, d * 0.42);
  stack(b, -(w / 2 + 0.2), -0.05, h + d * 0.42 + 0.42);
}

/** Rang de peaux pendues sous une traverse, le long de X. */
function hides(b, x, y, z, length, count, turn = 0) {
  b.at(x, 0, z, turn, () => {
    b.beam('darkPlanks', [-length / 2, y, 0], [length / 2, y, 0], 0.05);
    for (let i = 0; i < count; i++) {
      const at = ((i + 0.5) / count - 0.5) * (length - 0.1);
      const wide = (length / count) * 0.8;
      b.box(HIDES[i % 3], [wide, 0.56, 0.05], at, y - 0.3, 0);
      b.box(HIDES[i % 3], [wide * 0.45, 0.2, 0.05], at, y - 0.64, 0);
    }
  });
}

/** Canot d'écorce, long de deux mètres : flancs relevés aux bouts, plats-bords et barrots. */
function canoe(b, x, y, z, turn = 0, length = 2.6, roll = 0) {
  b.at(x, y, z, turn, () => b.tilted([0, 0, 0], [roll, 0, 0], () => {
    const steps = 12;
    const wide = (u) => 0.33 * Math.sqrt(Math.max(0, 1 - u * u)) + 0.012;
    const rim = (u) => 0.3 + 0.24 * Math.abs(u) ** 4;
    const keel = (u) => 0.16 * Math.abs(u) ** 6;
    const at = (u, side, t) => [(u * length) / 2, keel(u) + (rim(u) - keel(u)) * t, side * wide(u) * t ** 0.45];
    for (let i = 0; i < steps; i++) {
      const [u, v] = [(i / steps) * 2 - 1, ((i + 1) / steps) * 2 - 1];
      for (const side of [-1, 1]) {
        for (let k = 0; k < 3; k++) {
          const quad = [at(u, side, k / 3), at(v, side, k / 3), at(v, side, (k + 1) / 3), at(u, side, (k + 1) / 3)];
          b.sheet('tan', quad);
          b.sheet('planks', [...quad].reverse());
        }
        b.beam('darkPlanks', at(u, side, 1), at(v, side, 1), 0.045);
      }
      if (i % 3 === 1) b.box('planks', [0.07, 0.03, wide(u) * 1.9], (u * length) / 2, rim(u) - 0.03, 0);
    }
  }));
}

/** Canot sur ses tréteaux. */
function dryCanoe(b, x, z, turn, length = 2.6) {
  b.at(x, 0, z, turn, () => {
    for (const s of [-0.28, 0.28]) {
      for (const k of [-1, 1]) b.beam('darkPlanks', [s * length, 0, k * 0.34], [s * length, 0.52, k * 0.12], 0.05);
      b.box('darkPlanks', [0.08, 0.07, 0.62], s * length, 0.44, 0);
    }
    canoe(b, 0, 0.46, 0, 0, length);
  });
}

/** Feu de camp dans son cercle de pierres. */
function campfire(b, x, z, size = 1) {
  b.at(x, 0, z, 0.3, () => {
    rocks(b, Array.from({ length: 9 }, (_, i) => [Math.cos(i * 0.7) * 0.36 * size, 0.05, Math.sin(i * 0.7) * 0.36 * size, 0.1]), 23);
    for (let i = 0; i < 4; i++) b.beam('darkPlanks', [Math.cos(i * 1.57) * 0.3, 0.05, Math.sin(i * 1.57) * 0.3], [0, 0.26, 0], 0.06);
    b.add('glow', lump(8, 1, 0.4).scale(0.17 * size, 0.12, 0.15 * size), 0, 0.12, 0);
  });
}

function bales(b, x, z, turn = 0) {
  b.at(x, GROUND, z, turn, () => {
    bale(b, 0, 0, 0, 0);
    bale(b, 0.62, 0, 0.05, 0.12, 'leather');
    bale(b, 0.3, 0.39, 0.02, -0.08, 'tan');
  });
}

/** Pieux d'une palissade de `from` à `to`. */
function stakes(b, from, to, height, seed) {
  const { range } = random(seed);
  const length = Math.hypot(to[0] - from[0], to[1] - from[1]);
  const count = Math.round(length / 0.17);
  for (let i = 0; i <= count; i++) {
    const [x, z] = [0, 1].map((k) => from[k] + ((to[k] - from[k]) * i) / count);
    const tall = height + range(-0.07, 0.07);
    b.cylinder('darkPlanks', [0.085, 0.09, tall, 6], x, tall / 2, z);
    b.cylinder('planks', [0.005, 0.085, 0.17, 6], x, tall + 0.08, z);
  }
}

/** Guérite de guet sur ses quatre pieds, son échelle vers +Z. */
function watchtower(b, x, z) {
  b.at(x, 0, z, 0, () => {
    for (const s of [-1, 1]) for (const k of [-1, 1]) b.beam('darkPlanks', [s * 0.68, 0, k * 0.68], [s * 0.52, 3.6, k * 0.52], 0.1);
    b.box('planks', [1.4, 0.09, 1.4], 0, 1.95, 0);
    for (const s of [-1, 1]) {
      b.box('greyPlanks', [1.35, 0.4, 0.06], 0, 2.2, s * 0.64);
      b.box('greyPlanks', [0.06, 0.4, 1.35], s * 0.64, 2.2, 0);
      b.beam('darkPlanks', [-0.64, 0.3, s * 0.62], [0.58, 1.8, s * 0.58], 0.05);
    }
    pitched(b, 'blueRoof', 1.2, 1.2, 3.6, 0.5, 0.12);
    for (const s of [-0.16, 0.16]) b.beam('planks', [s, 0, 1.05], [s, 1.98, 0.7], 0.045);
    for (let i = 1; i < 8; i++) b.box('planks', [0.34, 0.04, 0.04], 0, i * 0.25, 1.05 - i * 0.043);
    b.mark('stand_guard', 0, 2.0, 0.1, 0.4);
  });
}

/** Petite halle ouverte où pendent les peaux. */
function hideShed(b, x, z) {
  b.at(x, 0, z, 0, () => {
    const [w, d, h] = [1.9, 1.0, 1.55];
    for (const s of [-1, 1]) for (const k of [-1, 1]) b.cylinder('darkPlanks', [0.06, 0.08, h, 7], (s * w) / 2, h / 2 - 0.05, (k * d) / 2);
    for (const k of [-1, 1]) hides(b, 0, h - 0.24, k * 0.3, w - 0.15, 5);
    for (const s of [-1, 1]) b.add('greyPlanks', gable(0.06, 0.4, d), (s * w) / 2, h - 0.06, 0);
    pitched(b, 'blueRoof', w, d, h - 0.02, 0.42, 0.16);
  });
}

const [LEFT, RIGHT, BACK, FRONT] = [-3.0, 3.0, -2.0, 2.0];

/** Le fond d'abord, puis tout le tour et son portail. */
function palisade(b, isClosed) {
  stakes(b, [LEFT, BACK], [isClosed ? RIGHT : 0.9, BACK], 1.15, 3);
  stakes(b, [LEFT, BACK], [LEFT, isClosed ? FRONT : -0.2], 1.05, 4);
  if (!isClosed) return;
  stakes(b, [RIGHT, BACK], [RIGHT, FRONT], 1.05, 5);
  for (const [from, to] of [[LEFT, -0.9], [0.9, RIGHT]]) stakes(b, [from, FRONT], [to, FRONT], 0.72, 6);
  for (const s of [-0.85, 0.85]) b.cylinder('darkPlanks', [0.12, 0.13, 1.8, 8], s, 0.9, FRONT);
  b.box('darkPlanks', [2.1, 0.13, 0.15], 0, 1.72, FRONT);
}

/** Le niveau `level` (1 à 5) du poste, dans le repère de sa cour. */
export function outpost(b, level) {
  if (level >= 3) court(b, 'wood', 0, 0.1, 6.5, 4.5);
  else court(b, 'wood', level === 1 ? -1.0 : -0.2, 0.1, level === 1 ? 4.2 : 5.6, 4.0);
  b.at(-1.15, 0, -0.75, 0, () => cabin(b, 2.7, 1.7, 1.4));
  campfire(b, -0.1, 1.15);
  pelt(b, -2.45, 0.85, 0.5, 'tan');
  // Le tanneur tourne le dos au joueur, face à sa peau.
  b.mark('stand_tanner', -2.15, 0, 1.4, Math.PI + 0.5);
  if (level >= 2) {
    palisade(b, level >= 3);
    dryCanoe(b, 1.75, 1.2, 0.1, 2.2);
    bales(b, 0.75, level >= 5 ? -0.35 : -1.35, 0.1);
    b.mark('stand_stacker', 0.75, 0, level >= 5 ? 0.35 : -0.6, 0.3);
  }
  if (level >= 3) {
    lampPost(b, -1.35, 0, 1.6, 0);
    barrel(b, 0.45, GROUND, 1.65, 0.9);
  }
  if (level >= 4) watchtower(b, 2.15, -1.05);
  if (level >= 5) {
    hideShed(b, 0.95, -1.45);
    pelt(b, -1.75, 1.5, 0.25, 'leather');
    b.cylinder('darkPlanks', [0.04, 0.05, 1.9, 7], 2.15, 4.8, -1.05);
    b.flag('french', 2.19, 5.4, -1.05, 1.0, 0.62);
    b.mark('stand_guard', 1.25, 0, 2.35, 0.2);
  }
}

function built(level) {
  const b = new Builder();
  outpost(b, level);
  return b.build(SCALE);
}

export const runners = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`runners_${level}`, () => built(level)]));

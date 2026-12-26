import { grid } from './builder.js';
import { arcade } from './houses.js';
import { GROUND } from './courts.js';
import { barrel, coil, crate } from './props.js';
import { gableRoof, hipRoof } from './roofs.js';
import { gable } from './shared.js';

/** Chantiers navals : la même coque sur sa cale, l'outillage de chaque civilisation. */

/** Axe de la cale. */
export const SLIP = 0.35;

/** Coque en construction sur sa cale, l'avant vers la mer, puis la grue et l'atelier du camp. */
export function slipway(b, style) {
  const center = SLIP;
  for (const x of [-1.9, -0.6, 0.7, 1.9]) {
    b.box('darkPlanks', [0.26, 0.4, 0.3], x, GROUND + 0.22, center);
    for (const side of [-1, 1]) b.beam('darkPlanks', [x, GROUND + 0.05, center + side * 1.35], [x, GROUND + 1.05, center + side * 0.72], 0.1);
  }
  b.box('planks', [4.9, 0.2, 0.2], 0, GROUND + 0.55, center);
  const ribs = 13;
  const half = (s) => 0.95 * Math.sqrt(Math.max(1 - Math.abs(s * 2 - 1) ** 3.4, 0.1));
  const at = (s, side, t) => {
    // De la quille (t = 0) à la lisse (t = 1).
    const width = half(s) * Math.sin((Math.min(1, t * 1.25) * Math.PI) / 2);
    return [-2.35 + s * 4.6, GROUND + 0.62 + t * 1.35 + 0.25 * Math.abs(s * 2 - 1) ** 3, center + side * width];
  };
  for (let i = 0; i < ribs; i++) {
    const s = i / (ribs - 1);
    for (const side of [-1, 1]) {
      for (let k = 0; k < 4; k++) b.beam('planks', at(s, side, k / 4), at(s, side, (k + 1) / 4), 0.075, 0.09);
    }
  }
  // Bordage posé seulement sur l'arrière : le chantier avance.
  for (const side of [-1, 1]) {
    for (let row = 0; row < 6; row++) {
      const t = 0.18 + row * 0.145;
      for (let i = 0; i < 8 - row; i++) {
        const [from, to] = [at(i / 12, side, t), at((i + 1) / 12, side, t)];
        for (const point of [from, to]) point[2] += side * 0.06;
        b.beam('planks', from, to, 0.05, 0.185);
      }
    }
    for (let i = 0; i < 12; i++) b.beam('darkPlanks', at(i / 12, side, 1), at((i + 1) / 12, side, 1), 0.09, 0.07);
  }
  b.beam('planks', [2.25, GROUND + 0.6, center], [2.85, GROUND + 2.35, center], 0.15);
  b.beam('planks', [-2.35, GROUND + 0.6, center], [-2.6, GROUND + 2.2, center], 0.15);
  // Échafaudage.
  for (const x of [-1.9, -0.4, 1.1]) b.cylinder('darkPlanks', [0.05, 0.05, 1.9, 5], x, GROUND + 0.95, center + 1.42);
  b.box('planks', [3.3, 0.06, 0.4], -0.4, GROUND + 1.35, center + 1.28);
  b.box('planks', [0.06, 0.9, 0.06], 0.2, GROUND + 1.75, center + 1.3, 0.3);
  WORKSHOPS[style.faction](b, style);
}

/** Atelier ouvert sur poteaux : établi, tréteaux et outils. */
function bench(b) {
  b.box('planks', [1.1, 0.08, 0.45], 0, 0.55, 0);
  for (const x of [-0.4, 0.4]) b.box('darkPlanks', [0.08, 0.52, 0.4], x, 0.27, 0);
  b.box('iron', [0.3, 0.05, 0.07], 0.1, 0.62, 0.05, 0, 0.5);
  b.box('planks', [0.34, 0.05, 0.05], -0.25, 0.62, -0.05, 0, -0.3);
}

function hangar(b, height, { tile = 'darkPlanks', depth = 0.4 } = {}) {
  for (const x of [-0.75, 0.75]) for (const z of [-depth, depth]) b.cylinder(tile, [0.05, 0.06, height, 5], x, height / 2, z);
}

/** Place de l'atelier, derrière la cale : les chantiers s'en servent aussi. */
const atWorkshop = (b, draw) => b.at(-1, GROUND, -1.35, 0, draw);

const WORKSHOPS = {
  english(b, style) {
    // Grue à flèche.
    b.at(-2.95, GROUND, -1.25, 0.25, () => {
      b.beam('darkPlanks', [0, 0, 0], [0, 3, 0], 0.17);
      b.beam('darkPlanks', [-0.5, 2.5, 0], [2.2, 3.5, 0], 0.13);
      b.beam('darkPlanks', [0, 1.7, 0], [1, 2.95, 0], 0.09);
      b.line([0, 3, 0], [2.1, 3.48, 0], 0.02);
      b.line([2.15, 3.45, 0], [2.15, 2.2, 0], 0.02);
      b.box('planks', [0.8, 0.08, 0.2], 2.15, 2.15, 0, 0, 0.4);
    });
    atWorkshop(b, () => {
      hangar(b, 1.3);
      b.add(style.roof, gable(1.9, 0.42, 1.25), 0, 1.28, 0);
      bench(b);
    });
  },
  /** Machine à mâter : deux longues bigues au-dessus de la coque, et une loge d'ardoise. */
  french(b, style) {
    const top = [-0.5, GROUND + 5.1, SLIP];
    for (const side of [-1, 1]) {
      const foot = [-1.9, GROUND, SLIP + side * 1.62];
      b.beam('pale', foot, [top[0], top[1], top[2] + side * 0.1], 0.16);
      b.box('iron', [0.3, 0.14, 0.3], foot[0], GROUND + 0.07, foot[2]);
    }
    for (const share of [0.45, 0.72]) {
      const [x, y, half] = [-1.9 + 1.4 * share, GROUND + 5.1 * share, 1.62 * (1 - share) + 0.12];
      b.beam('pale', [x, y, SLIP - half], [x, y, SLIP + half], 0.11);
    }
    for (const side of [-1, 1]) b.line(top, [-3.35, GROUND + 0.1, SLIP + side * 1.3], 0.022);
    b.line(top, [top[0], GROUND + 3.1, SLIP], 0.025);
    b.cylinder('planks', [0.09, 0.12, 2.6, 8], -0.5, GROUND + 3, SLIP, 0.1, 0, 1.2);
    atWorkshop(b, () => {
      b.box(style.wall, [1.7, 1.15, 0.75], 0, 0.57, -0.08);
      for (const x of [-0.45, 0.45]) b.box('shadow', [0.5, 0.75, 0.04], x, 0.42, 0.3);
      for (const x of [-0.45, 0.45]) b.box('pale', [0.62, 0.09, 0.07], x, 0.84, 0.32);
      gableRoof(b, style, 1.7, 0.75, 1.15, { pitch: 1, over: 0.14 });
    });
  },
  /** Grue à roue d'écureuil, et un atelier blanc à deux arcades. */
  spanish(b, style) {
    b.at(-2.85, GROUND, -1.15, 0.35, () => {
      for (const z of [-0.36, 0.36]) {
        b.beam('darkPlanks', [-0.75, 0, z], [0, 1.35, z], 0.13);
        b.beam('darkPlanks', [0.75, 0, z], [0, 1.35, z], 0.13);
        for (let i = 0; i < 14; i++) {
          const at = (k) => [Math.cos((k / 14) * Math.PI * 2) * 1.1, 1.35 + Math.sin((k / 14) * Math.PI * 2) * 1.1, z * 0.72];
          b.beam('planks', at(i), at(i + 1), 0.1, 0.08);
          if (i % 2) b.beam('planks', [0, 1.35, z * 0.72], at(i), 0.06);
        }
      }
      for (let i = 0; i < 14; i++) {
        const angle = (i / 14) * Math.PI * 2;
        b.box('greyPlanks', [0.06, 0.4, 0.5], Math.cos(angle) * 1.06, 1.35 + Math.sin(angle) * 1.06, 0, 0, 0, angle);
      }
      b.beam('darkPlanks', [0, 1.3, 0], [0, 3.3, 0], 0.2);
      b.beam('darkPlanks', [-0.4, 2.7, 0], [2.5, 4.2, 0], 0.15);
      b.beam('darkPlanks', [0, 2.1, 0], [1.2, 3.45, 0], 0.1);
      b.line([2.45, 4.15, 0], [2.45, 2.5, 0], 0.024);
      b.box('planks', [0.9, 0.1, 0.24], 2.45, 2.45, 0, 0, 0.4);
    });
    b.at(-0.75, GROUND, -1.45, 0, () => {
      b.box(style.wall, [1.8, 1.05, 0.5], 0, 0.52, -0.16);
      b.at(0, 0, 0.36, 0, () => arcade(b, style, 1.8, 1.05, 2));
      hipRoof(b, style, 1.8, 0.85, 1.08, { pitch: 0.4, over: 0.16 });
    });
  },
  /** Un vieux mât penché sert de grue, une voile abrite l'arrière de la coque. */
  pirate(b) {
    b.at(-2.95, GROUND, -1.3, 0.35, () => {
      b.beam('greyPlanks', [-0.2, 0, 0], [1.5, 4.1, 0.1], 0.2);
      b.beam('darkPlanks', [0.9, 0, -0.2], [0.5, 1.75, 0], 0.13);
      b.beam('greyPlanks', [0.95, 3, -0.75], [0.95, 3, 0.85], 0.1);
      b.line([1.5, 4.05, 0.1], [-0.4, 0.1, -0.35], 0.022);
      b.line([1.5, 4.05, 0.1], [1.55, 2.4, 0.1], 0.024);
      b.box('greyPlanks', [0.8, 0.08, 0.2], 1.55, 2.35, 0.1, 0, 0.5);
    });
    const shelter = grid(8, 6, (u, v) => [[-2.75 + u * 2.3, GROUND + 2.75 + 0.5 * Math.sin(u * 2.6) - 0.34 * Math.sin(v * Math.PI) - v * 0.35,
      SLIP - 1.75 + v * 3.4], [u, v]]);
    b.add('linen', shelter);
    for (const [x, z, size, tile] of [[-2, 0.1, 0.55, 'wine'], [-1.1, 0.9, 0.45, 'sack']]) b.box(tile, [size, 0.03, size], x, GROUND + 2.86 - (z > 0.5 ? 0.02 : 0), z, 0.1, 0.2, 0);
    for (const [x, z, height] of [[-2.75, SLIP - 1.75, 2.8], [-0.45, SLIP - 1.75, 3.05], [-2.75, SLIP + 1.65, 2.45], [-0.45, SLIP + 1.65, 2.7]]) {
      b.cylinder('darkPlanks', [0.05, 0.08, height, 6], x, GROUND + height / 2, z);
    }
    b.at(0.6, GROUND, -1.35, 0, () => bench(b));
    crate(b, 1.6, GROUND + 0.02, -1.5, 0.5, 0.3);
    barrel(b, -0.6, GROUND + 0.02, -1.5);
    coil(b, -0.05, GROUND + 0.04, -1.62);
  },
};

import { GROUND } from './courts.js';

/** Coque en construction, dont l'avant sort de la halle du chantier naval. */

/** Axe de la cale. */
export const SLIP = 0.35;
/** La façade de la halle, vue de la coque : tout ce qui est derrière reste caché. */
export const MOUTH = 0.35;

/** Avant de la coque sur ses tins, l'étrave vers la mer, et son échafaudage. */
export function slipway(b) {
  const center = SLIP;
  for (const x of [0.7, 1.9]) {
    b.box('darkPlanks', [0.26, 0.4, 0.3], x, GROUND + 0.22, center);
    for (const side of [-1, 1]) b.beam('darkPlanks', [x, GROUND + 0.05, center + side * 1.35], [x, GROUND + 1.05, center + side * 0.72], 0.1);
  }
  b.box('planks', [2.4, 0.2, 0.2], 1.25, GROUND + 0.55, center);
  const ribs = 13;
  const half = (s) => 0.95 * Math.sqrt(Math.max(1 - Math.abs(s * 2 - 1) ** 3.4, 0.1));
  const at = (s, side, t) => {
    // De la quille (t = 0) à la lisse (t = 1).
    const width = half(s) * Math.sin((Math.min(1, t * 1.25) * Math.PI) / 2);
    return [-2.35 + s * 4.6, GROUND + 0.62 + t * 1.35 + 0.25 * Math.abs(s * 2 - 1) ** 3, center + side * width];
  };
  const first = Math.floor(((MOUTH + 2.35) / 4.6) * (ribs - 1));
  for (let i = first; i < ribs; i++) {
    const s = i / (ribs - 1);
    for (const side of [-1, 1]) {
      for (let k = 0; k < 4; k++) b.beam('planks', at(s, side, k / 4), at(s, side, (k + 1) / 4), 0.075, 0.09);
    }
  }
  // Le bordage monte depuis la quille, moins haut vers l'étrave : le chantier avance.
  for (const side of [-1, 1]) {
    for (let row = 0; row < 6; row++) {
      const t = 0.18 + row * 0.145;
      for (let i = first; i < 12 - row; i++) {
        const [from, to] = [at(i / 12, side, t), at((i + 1) / 12, side, t)];
        for (const point of [from, to]) point[2] += side * 0.06;
        b.beam('planks', from, to, 0.05, 0.185);
      }
    }
    for (let i = first; i < 12; i++) b.beam('darkPlanks', at(i / 12, side, 1), at((i + 1) / 12, side, 1), 0.09, 0.07);
  }
  b.beam('planks', [2.25, GROUND + 0.6, center], [2.85, GROUND + 2.35, center], 0.15);
  // Échafaudage.
  for (const x of [0.75, 1.9]) b.cylinder('darkPlanks', [0.05, 0.05, 1.9, 5], x, GROUND + 0.95, center + 1.42);
  b.box('planks', [1.5, 0.06, 0.4], 1.3, GROUND + 1.35, center + 1.28);
  b.box('planks', [0.06, 0.9, 0.06], 1.8, GROUND + 1.75, center + 1.3, 0.3);
}

import { GROUND } from './courts.js';
import { barrel, coil, crate, lampPost, rowboat } from './props.js';
import { SLIP } from './slipways.js';

/**
 * Avant-cale d'un chantier naval : ses rails descendent de la cour jusque sous l'eau, entre
 * deux appontements sur pilotis. +X regarde la mer, et son bord est entre 4,8 et 8,4 mètres.
 */

const [TOP, END] = [3.1, 11.2];
const [HIGH, LOW] = [0.14, -1.75];
/** Niveau de la mer, vu d'une cour posée sur la plage. */
const SEA = -1.15;
const DEPTH = 3.6;
const heightAt = (x) => HIGH + ((x - TOP) / (END - TOP)) * (LOW - HIGH);

/** Appontements : début, fin, milieu et largeur. */
const JETTIES = [[3.3, 9.6, -1.5, 0.95], [3.3, 7.4, 2.15, 0.8]];

/** Pilotis de la cale et des appontements. */
export function wayPiles(b) {
  for (let x = TOP + 0.5; x < END; x += 1.35) {
    for (const side of [-1, 1]) {
      b.cylinder('darkPlanks', [0.1, 0.12, DEPTH, 7], x, heightAt(x) - DEPTH / 2, SLIP + side * 0.72);
    }
  }
  for (const [from, to, z, width] of JETTIES) {
    const count = Math.round((to - from) / 1.25);
    for (let i = 0; i <= count; i++) {
      const x = from + ((to - from) * i) / count;
      for (const side of [-1, 1]) {
        // Un pilotis sur deux dépasse : on s'y amarre.
        const above = i % 2 ? 0.34 : 0;
        b.cylinder('darkPlanks', [0.1, 0.12, DEPTH + above, 7], x, GROUND + above - DEPTH / 2, z + side * (width / 2 - 0.02));
        if (above) b.cylinder('rope', [0.125, 0.125, 0.12, 7], x, GROUND + 0.16, z + side * (width / 2 - 0.02));
      }
    }
  }
}

/** Longerons, croisillons et rails. */
export function wayFrame(b) {
  for (const side of [-1, 1]) {
    b.beam('planks', [TOP - 0.5, heightAt(TOP - 0.5) + 0.12, SLIP + side * 0.5], [END, LOW + 0.12, SLIP + side * 0.5], 0.17);
    b.beam('iron', [TOP - 0.5, heightAt(TOP - 0.5) + 0.225, SLIP + side * 0.5], [END, LOW + 0.225, SLIP + side * 0.5], 0.06);
  }
  for (const [from, to, z, width] of JETTIES) {
    for (const side of [-1, 1]) b.box('darkPlanks', [to - from + 0.2, 0.14, 0.12], (from + to) / 2, GROUND - 0.14, z + side * (width / 2 - 0.1));
    const count = Math.round((to - from) / 1.25);
    for (let i = 0; i < count; i++) {
      const x = from + ((to - from) * i) / count;
      const next = from + ((to - from) * (i + 1)) / count;
      if (i % 2) b.beam('darkPlanks', [x, GROUND - 0.25, z], [next, GROUND - 1.25, z], 0.07);
    }
  }
}

/** Traverses, planches et tout ce qui attend au bord de l'eau. */
export function wayDecks(b, style) {
  const plank = style.faction === 'pirate' ? 'greyPlanks' : 'planks';
  for (let x = TOP; x < END; x += 0.42) b.box('darkPlanks', [0.2, 0.1, 1.9], x, heightAt(x) + 0.02, SLIP, 0, 0, Math.atan2(LOW - HIGH, END - TOP));
  for (const [from, to, z, width] of JETTIES) {
    const count = Math.round((to - from) / 0.27);
    for (let i = 0; i < count; i++) {
      const wobble = ((i * 37) % 11) / 11 - 0.5;
      b.box(i % 7 === 3 ? 'greyPlanks' : plank, [0.245, 0.07, width + 0.16 + wobble * 0.12],
        from + ((i + 0.5) / count) * (to - from), GROUND - 0.03 + wobble * 0.012, z, 0, wobble * 0.03);
    }
  }
  const [[, far, left], [, near, right]] = JETTIES;
  crate(b, far - 0.45, GROUND, left - 0.15, 0.42, 0.3);
  crate(b, far - 0.98, GROUND, left + 0.12, 0.34, 0.8);
  barrel(b, far - 1.6, GROUND, left - 0.2);
  coil(b, near - 0.5, GROUND + 0.03, right);
  lampPost(b, far - 0.1, GROUND - 0.03, left + 0.3, Math.PI);
  // Échelle au bout du grand appontement.
  for (const side of [-1, 1]) b.beam('darkPlanks', [far + 0.12, GROUND + 0.1, left + side * 0.17], [far + 0.26, SEA - 0.5, left + side * 0.17], 0.05);
  for (let i = 0; i < 5; i++) b.box('planks', [0.05, 0.05, 0.36], far + 0.14 + i * 0.02, GROUND - 0.1 - i * 0.27, left);
  rowboat(b, far - 1.6, SEA + 0.1, left - 1.25, 0.06, true);
  // Bois de mâture mis à tremper.
  for (const [x, z, long, turn] of [[8.6, 1.95, 2.9, 0.06], [8.5, 2.35, 3.2, 0.02], [8.75, 2.74, 2.7, -0.05]]) {
    b.cylinder('greyPlanks', [0.14, 0.17, long, 8], x, SEA + 0.04, z, 0, turn, Math.PI / 2);
  }
}

export function launchWays(b, style) {
  wayPiles(b);
  wayFrame(b);
  wayDecks(b, style);
}

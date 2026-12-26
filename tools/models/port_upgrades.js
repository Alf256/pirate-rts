import { Builder } from './builder.js';
import { GROUND, SCALE } from './ports.js';
import {
  barrel, cannon, cannonballs, crate, lampPost, lantern, rowboat, sacks,
} from './props.js';
import { gable } from './shared.js';
import { cone, mast, pennant } from './upgrade_parts.js';

/** Détails ajoutés à un port aux niveaux 2 à 5, à la hauteur de son quai. */
const Y = GROUND + 0.02;

/** Second appontement, avec son mât et ses marchandises. */
function portSecond() {
  const b = new Builder();
  b.at(3.3, GROUND, 5, 0, () => {
    b.box('planks', [3.4, 0.14, 1.7], 0, -0.1, 0);
    for (const x of [-1.4, 0, 1.4]) for (const z of [-0.75, 0.75]) b.cylinder('darkPlanks', [0.12, 0.14, 3.4, 7], x, -1.5, z);
    mast(b, 1.45, 0, 0.6, 4.2, 'yellowCloth');
    crate(b, 0.3, 0, 0.35, 0.6, 0.2);
    crate(b, -0.4, 0, 0.4, 0.55, 0.5);
    crate(b, 0, 0.6, 0.35, 0.45, 0.1);
    barrel(b, 0.8, 0, -0.45);
    barrel(b, 1.15, 0, -0.2);
  });
  lampPost(b, 4.8, GROUND, 4.4, 0.4);
  rowboat(b, 3.3, 0.12, 6.5, 0.1);
  return b;
}

/** Phare de pierre au bout du quai. */
function portThird() {
  const b = new Builder();
  b.at(3.5, 0, -5, 0, () => {
    b.cylinder('stone', [1.5, 1.8, 4.4, 10], 0, -0.4, 0);
    b.cylinder('paleStone', [1.55, 1.55, 0.18, 10], 0, 1.85, 0);
    b.cylinder('paleStone', [0.68, 1.05, 5, 12], 0, 4.4, 0);
    b.cylinder('terracotta', [0.81, 0.9, 1.1, 12], 0, 4.7, 0);
    b.cylinder('stone', [1, 0.78, 0.25, 12], 0, 7, 0);
    b.cylinder('glow', [0.42, 0.42, 0.8, 8], 0, 7.5, 0);
    for (let i = 0; i < 6; i++) b.cylinder('iron', [0.04, 0.04, 0.85, 5], Math.cos(i * 1.047) * 0.62, 7.5, Math.sin(i * 1.047) * 0.62);
    b.cylinder('terracotta', [0.06, 0.85, 0.7, 10], 0, 8.25, 0);
    lantern(b, 0, 2.6, 1.05);
  });
  b.box('greyPlanks', [2, 0.12, 0.8], 2.1, GROUND + 0.04, -4.8);
  return b;
}

/** Maison de la douane sur un nouveau quai, son horloge et ses ballots. */
function portFourth() {
  const b = new Builder();
  b.box('stone', [6.6, 2.6, 2.7], -2.4, GROUND - 1.32, 6.95);
  b.box('paving', [6.4, 0.06, 2.5], -2.4, GROUND, 6.95);
  b.at(-3.6, GROUND, 6.8, 0, () => {
    b.box('stone', [2.9, 0.3, 1.9], 0, 0.14, 0);
    b.box('whitePlaster', [2.7, 2.5, 1.7], 0, 1.4, 0);
    b.box('paleStone', [2.82, 0.12, 1.82], 0, 1.5, 0);
    for (const x of [-1.33, 1.33]) for (const z of [-0.83, 0.83]) b.box('paleStone', [0.18, 2.5, 0.18], x, 1.4, z);
    b.add('redRoof', gable(3.1, 0.95, 2.15), 0, 2.64, 0);
    for (const x of [-0.85, 0, 0.85]) {
      b.picture('window', 'spanish', 0.36, 0.55, x, 2.05, 0.87);
      if (x) b.picture('window', 'spanish', 0.36, 0.55, x, 0.9, 0.87);
    }
    b.box('darkPlanks', [0.55, 1, 0.06], 0, 0.75, 0.87);
    // Clocheton de l'horloge.
    b.box('whitePlaster', [0.8, 1.5, 0.8], 0.75, 3.6, 0);
    b.box('paleStone', [0.95, 0.12, 0.95], 0.75, 4.32, 0);
    for (const [x, z, turn] of [[0, 0.42, 0], [0.42, 0, Math.PI / 2]]) {
      b.cylinder('pale', [0.29, 0.29, 0.05, 14], 0.75 + x, 3.85, z, Math.PI / 2, 0, turn ? -Math.PI / 2 : 0);
      b.beam('coal', [0.75 + x * 1.1, 3.85, z * 1.1], [0.75 + x * 1.1, 4.06, z * 1.1], 0.04);
      b.beam('coal', [0.75 + x * 1.1, 3.85, z * 1.1], [0.75 + x * 1.1 + (turn ? 0 : 0.13), 3.88, z * 1.1 - (turn ? 0.13 : 0)], 0.04);
    }
    cone(b, 'redRoof', 0.75, 4.4, 0, 0.6, 0.95, 8);
    pennant(b, 0.75, 5.75, 0, 'yellowCloth', 1.1);
    b.cylinder('darkPlanks', [0.03, 0.04, 0.9, 5], 0.75, 5.65, 0);
  });
  for (const [x, up, z, size] of [[-1.35, 0, 6.3, 0.62], [-0.65, 0, 6.35, 0.62], [-1, 0.62, 6.3, 0.52], [-0.3, 0, 7.5, 0.56]]) crate(b, x, Y + up, z, size, x);
  for (const [x, z] of [[0.35, 6.3], [0.5, 6.8], [-1.4, 7.6]]) barrel(b, x, Y, z);
  sacks(b, -1, Y, 7.3, 0.4);
  lampPost(b, 0.65, GROUND, 7.9, 0.6);
  return b;
}

/** Fort de mer sur l'autre flanc : trois canons et le grand mât du port. */
function portFifth() {
  const b = new Builder();
  b.at(-2, 0, -6.6, 0, () => {
    b.cylinder('stone', [1.95, 2.35, 4.6, 16], 0, GROUND - 1.2, 0);
    b.cylinder('paleStone', [2.1, 2, 0.2, 16], 0, GROUND + 1.05, 0);
    b.cylinder('paving', [1.85, 1.85, 0.06, 16], 0, GROUND + 1.15, 0);
    for (let i = 0; i < 12; i++) {
      const turn = (i * Math.PI) / 6;
      b.box('paleStone', [0.55, 0.42, 0.26], Math.sin(turn) * 1.92, GROUND + 1.36, Math.cos(turn) * 1.92, 0, turn);
    }
    for (const turn of [-0.8, 0, 0.8]) cannon(b, Math.cos(turn) * 1.2, GROUND + 1.18, -Math.sin(turn) * 1.2, turn);
    b.at(-0.35, GROUND + 1.15, 0, 0, () => {
      b.cylinder('stone', [0.75, 0.82, 1.5, 12], 0, 0.75, 0);
      b.cylinder('paleStone', [0.9, 0.78, 0.18, 12], 0, 1.55, 0);
      cone(b, 'redRoof', 0, 1.68, 0, 0.92, 1.05);
      mast(b, 0, 2.6, 0, 3, 'redCloth');
      pennant(b, 0, 4.6, 0, 'yellowCloth', 1.3);
      b.box('darkPlanks', [0.06, 0.8, 0.42], 0.8, 0.42, 0);
      lantern(b, 0.9, 1.15, 0);
    });
  });
  for (const x of [-4.1, -4.55]) cannonballs(b, x, Y, -5.1);
  return b;
}

export const portUpgrades = Object.fromEntries(
  [portSecond, portThird, portFourth, portFifth].map((draw, i) => [
    `upgrade_port_${i + 2}`, () => draw().build(SCALE),
  ]),
);

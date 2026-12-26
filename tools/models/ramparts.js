import { Builder } from './builder.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import {
  anchor, barrel, cannon, cannonballs, coil, crate, flagpole, lantern, planksPile, sacks,
} from './props.js';
import { fortPiece } from './scans.js';
import { random } from './shared.js';

/**
 * De quoi prolonger un port jusqu'à ses extensions : le jeu met ces morceaux bout à bout.
 * Un mur s'allonge le long de Z, centré, son pied au sol. Un quai fait de même, son dessus au
 * niveau 0 et l'eau du côté de +X.
 */

/** Longueur d'un morceau de mur et de quai, en mètres. */
const LENGTH = 1.48;
/** Le rempart d'un port descend de cela sous son quai : ceux-ci ont donc la même hauteur. */
const SUNK = -0.34;

/** Pieux taillés en pointe, comme derrière le port des pirates. */
function palisade(b, count, from, to, [low, high], seed) {
  const { range } = random(seed);
  for (let i = 0; i < count; i++) {
    const height = range(low, high);
    const z = from + ((i + 0.5) / count) * (to - from);
    b.cylinder('greyPlanks', [0.17, 0.19, height, 6], range(-0.02, 0.02), height / 2 - 0.4, z);
    b.cylinder('greyPlanks', [0, 0.17, 0.36, 6], 0, height - 0.22, z);
  }
}

const walls = {
  stone: (b, style) => fortPiece(b, style, 'wall_thin_straight_03', 0, SUNK, 0, 0, 0.2),
  wood(b) {
    palisade(b, 4, -LENGTH / 2, LENGTH / 2, [1.75, 2.25], 41);
    for (const y of [0.5, 1.1]) for (const side of [-1, 1]) b.box('darkPlanks', [0.07, 0.12, LENGTH], side * 0.19, y, 0);
  },
};

/** Pilier au coin d'un mur et de chaque côté d'un passage, sa lanterne en haut. */
const posts = {
  stone(b, style) {
    b.box(style.ground, [0.62, 2.1, 0.62], 0, 0.65, 0);
    for (const y of [0.12, 1.6]) b.box('paleStone', [0.74, 0.14, 0.74], 0, y, 0);
    b.box('paleStone', [0.5, 0.12, 0.5], 0, 1.76, 0);
    lantern(b, 0, 2, 0);
  },
  wood(b) {
    for (const [x, z, height] of [[0, 0, 3.1], [0.27, 0.12, 2.5], [-0.12, 0.27, 2.6], [-0.2, -0.2, 2.35], [0.18, -0.24, 2.45]]) {
      b.cylinder('darkPlanks', [0.13, 0.17, height, 7], x, height / 2 - 0.4, z);
      b.cylinder('darkPlanks', [0, 0.13, 0.28, 7], x, height - 0.26, z);
    }
    for (const y of [0.7, 1.5]) b.cylinder('rope', [0.4, 0.4, 0.14, 9], 0, y, 0);
    lantern(b, 0.42, 1.9, 0);
  },
};

const towers = {
  stone: (b, style) => fortPiece(b, style, 'tower_round', 0, SUNK, 0, 0, [0.1, 0.165, 0.1]),
  /** Guérite de pieux, un toit de planches dessus. */
  wood(b) {
    for (let i = 0; i < 9; i++) {
      const angle = (i / 9) * Math.PI * 2;
      b.cylinder('greyPlanks', [0.16, 0.19, 2.9, 6], Math.cos(angle) * 0.56, 1.05, Math.sin(angle) * 0.56);
    }
    b.cylinder('darkPlanks', [0.98, 0.98, 0.1, 9], 0, 2.5, 0);
    for (let i = 0; i < 4; i++) {
      const angle = Math.PI / 4 + (i * Math.PI) / 2;
      b.cylinder('darkPlanks', [0.05, 0.06, 1.1, 6], Math.cos(angle) * 0.74, 3.05, Math.sin(angle) * 0.74);
    }
    b.cylinder('thatch', [0.05, 1.12, 0.75, 9], 0, 3.95, 0);
    for (const y of [0.8, 1.9]) b.cylinder('rope', [0.76, 0.76, 0.12, 9], 0, y, 0);
    lantern(b, 0.86, 2.95, 0);
  },
};

/** Mur de quai : parement, bordure, défenses et pilotis du côté de l'eau. */
function quayWall(b, style) {
  const isWooden = style.faction === 'pirate';
  b.box(isWooden ? 'darkPlanks' : style.ground, [0.5, 3.6, LENGTH], -0.25, -1.83, 0);
  b.box(isWooden ? 'greyPlanks' : 'paleStone', [0.56, 0.16, LENGTH], -0.25, -0.02, 0);
  b.box('darkPlanks', [0.12, 0.2, LENGTH], 0.05, -0.32, 0);
  b.box('darkPlanks', [0.1, 0.16, LENGTH], 0.04, -1.05, 0);
  b.cylinder('darkPlanks', [0.12, 0.14, 3.4, 7], 0.17, -1.35, 0);
  b.cylinder('rope', [0.145, 0.145, 0.16, 7], 0.17, 0.06, 0);
}

/** Drapeau d'une tour, au niveau 4. */
const flag = (b, style) => flagpole(b, style.faction, 0, 2.3, 0, 2.6);

/** Canon du quai, au niveau 5. */
function quayGun(b) {
  cannon(b, 0, 0, 0);
  cannonballs(b, -0.5, 0, 0.55);
}

/** Marchandises rangées contre un mur, qui est du côté de -Z. */
function cargo(b) {
  for (const [x, z, size, turn, up] of [[-1.1, -0.1, 0.62, 0.1, 0], [-0.4, -0.15, 0.6, -0.15, 0], [-0.75, -0.1, 0.5, 0.5, 0.62], [1.35, -0.05, 0.56, 0.3, 0]]) crate(b, x, up, z, size, turn);
  for (const [x, z] of [[0.25, -0.2], [0.68, -0.22], [0.45, 0.2]]) barrel(b, x, 0, z);
  sacks(b, -0.75, 0, 0.6, 0.2);
}

/** Bois de charpente, ancre et cordages du chantier naval, contre un mur du côté de -Z. */
function timber(b) {
  planksPile(b, -0.7, 0.02, -0.1, 0.03, 2.2);
  for (const [z, up] of [[0.55, 0.15], [0.86, 0.15], [0.7, 0.41]]) b.cylinder('greyPlanks', [0.14, 0.16, 2.6, 8], -0.6, up, z, 0, 0, Math.PI / 2);
  anchor(b, 1.35, 0.02, 0, 0.5);
  coil(b, 1.2, 0.03, 0.8);
  barrel(b, 0.85, 0, -0.1);
}

const styled = (draw) => (style) => {
  const b = new Builder();
  draw(b, style);
  return b.build(SCALE);
};
const pick = (parts) => (b, style) => parts[style.faction === 'pirate' ? 'wood' : 'stone'](b, style);

const PIECES = {
  wall: styled(pick(walls)),
  post: styled(pick(posts)),
  tower: styled(pick(towers)),
  quay: styled(quayWall),
  flag: styled(flag),
};

export const ramparts = {
  ...Object.fromEntries(
    Object.entries(PIECES).flatMap(([piece, draw]) => Object.entries(STYLES).map(
      ([faction, style]) => [`rampart_${piece}_${faction}`, () => draw(style)],
    )),
  ),
  rampart_gun: styled(quayGun),
  yard_cargo: styled(cargo),
  yard_timber: styled(timber),
};

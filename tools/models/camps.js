import * as THREE from 'three';
import { Builder } from './builder.js';
import { haystack } from './farms.js';
import { bale, pelt } from './landmarks.js';
import { barrel, crate, rocks, rowboat, sacks } from './props.js';
import { cover } from './roofs.js';
import { gable, lump, random } from './shared.js';

/**
 * Deux autres camps de trappeurs, pour que deux camps ne se ressemblent pas : des ajoupas de
 * palmes autour du boucan, et une cabane de rondins. Cotes en unités de carte, l'ouverture de la
 * clôture vers +Z. Les chasseurs se tiennent en (0,6, 3,2) : `DepositNode.WORK_SPOTS`.
 */

/** Le jeu applique `ModelScale.DEPOSIT`, et enfonce ces modèles de `DepositNode.SINK`. */
const DEPOSIT = 0.9;
const GROUND = 0.108;
/** Les accessoires sont aux cotes de la ville. */
const TOWN = 0.7;

function town(b, x, z, turn, draw) {
  b.at(x, 0, z, turn, () => {
    b.matrix.scale(new THREE.Vector3(TOWN, TOWN, TOWN));
    draw();
  });
}

/** Hutte ronde en palmes, comme en bâtissaient les boucaniers. */
function ajoupa(b, x, z, turn, size) {
  const { range } = random(Math.round(size * 90));
  b.at(x, 0, z, turn, () => {
    for (let i = 0; i < 11; i++) {
      const angle = ((i + 1.2) / 12.4) * Math.PI * 2;
      const [a, c] = [Math.sin(angle) * size, Math.cos(angle) * size];
      b.cylinder('darkPlanks', [0.035, 0.045, 1.1 * size, 5], a, 0.5 * size, c);
      b.box('strawBand', [0.55 * size, 0.85 * size, 0.05], a * 0.97, 0.45 * size, c * 0.97, 0, angle, 0);
    }
    for (let row = 0; row < 4; row++) {
      const low = 1.32 - row * 0.3;
      b.add('thatch', new THREE.ConeGeometry(low * size, 0.62 * size, 13, 1, true), 0, (0.98 + row * 0.3) * size, 0, 0, range(0, 1), 0);
    }
    for (let i = 0; i < 4; i++) {
      const angle = i * 1.57 + 0.4;
      b.beam('darkPlanks', [Math.cos(angle) * 0.12, 1.95 * size, Math.sin(angle) * 0.12], [-Math.cos(angle) * 0.1, 2.35 * size, -Math.sin(angle) * 0.1], 0.03);
    }
  });
}

/** Boucan : la claie où la viande fume au-dessus des braises. */
function boucan(b, x, z, turn) {
  const { range } = random(41);
  b.at(x, 0, z, turn, () => {
    for (const i of [-1, 1]) for (const k of [-1, 1]) b.cylinder('darkPlanks', [0.04, 0.05, 0.75, 5], i * 0.7, 0.35, k * 0.42);
    for (const side of [-1, 1]) b.beam('darkPlanks', [-0.8, 0.68, side * 0.42], [0.8, 0.68, side * 0.42], 0.05);
    for (let i = 0; i < 9; i++) b.beam('planks', [-0.68 + i * 0.17, 0.72, -0.5], [-0.68 + i * 0.17, 0.72, 0.5], 0.03);
    for (let i = 0; i < 7; i++) {
      b.add(i % 2 ? 'wine' : 'terracotta', lump(i + 3, 1, 0.2).scale(0.17, 0.05, 0.12), range(-0.55, 0.55), 0.77, range(-0.3, 0.3));
    }
    rocks(b, Array.from({ length: 9 }, (_, i) => [Math.cos(i * 0.7) * 0.5, 0.04, Math.sin(i * 0.7) * 0.34, 0.1]), 23);
    b.add('coal', lump(5, 1, 0.3).scale(0.4, 0.08, 0.26), 0, 0.05, 0);
    b.add('glow', lump(8, 1, 0.4).scale(0.22, 0.07, 0.14), 0, 0.08, 0);
  });
}

/** Mur de rondins le long de X, du sol à `height`. */
function logWall(b, x, z, length, height, turn = 0) {
  b.at(x, 0, z, turn, () => {
    const radius = 0.085;
    for (let y = radius; y < height; y += radius * 1.85) {
      b.cylinder('darkPlanks', [radius, radius, length, 8], 0, y, 0, 0, 0, Math.PI / 2);
      for (const side of [-1, 1]) b.cylinder('straw', [radius * 0.85, radius * 0.85, 0.02, 8], side * (length / 2 + 0.005), y, 0, 0, 0, Math.PI / 2);
    }
  });
}

/** Cabane de rondins, sa porte vers +Z. */
function logCabin(b, x, z, turn, { width, depth, height }) {
  b.at(x, 0, z, turn, () => {
    logWall(b, 0, -depth / 2, width + 0.3, height);
    for (const side of [-1, 1]) {
      logWall(b, (side * width) / 2, 0, depth + 0.3, height + 0.08, Math.PI / 2);
      logWall(b, side * (width / 2 - 0.45), depth / 2, 1.05, height);
      b.add('greyPlanks', gable(0.06, depth * 0.42, depth + 0.1), (side * width) / 2, height, 0);
    }
    b.box('planks', [width - 2, height - 0.15, 0.06], 0, height / 2, depth / 2 - 0.02);
    b.box('darkPlanks', [width - 1.85, 0.12, 0.2], 0, height - 0.06, depth / 2);
    const [reach, eave, ridge] = [width / 2 + 0.3, depth / 2 + 0.35, height + depth * 0.45];
    for (const side of [-1, 1]) {
      cover(b, 'shingles', [[-side * reach, height - 0.12, side * eave], [side * reach, height - 0.12, side * eave]], [[-side * reach, ridge, 0], [side * reach, ridge, 0]]);
      b.sheet('darkPlanks', [[side * reach, height - 0.16, side * eave], [-side * reach, height - 0.16, side * eave], [-side * reach, ridge - 0.04, 0], [side * reach, ridge - 0.04, 0]]);
    }
    b.beam('darkPlanks', [-reach, ridge + 0.02, 0], [reach, ridge + 0.02, 0], 0.1);
    b.box('stone', [0.42, height + 1.35, 0.42], -width / 2 + 0.5, (height + 1.35) / 2, -depth / 2 - 0.1);
    b.box('coal', [0.3, 0.04, 0.3], -width / 2 + 0.5, height + 1.36, -depth / 2 - 0.1);
  });
}

function camp(draw) {
  const b = new Builder();
  b.at(0, GROUND, 0, 0, () => draw(b));
  // La jupe de terre descend sous le sol de l'île.
  b.box('leather', [3, 0.4, 2], 0, -0.45, -1);
  return b.build(1 / DEPOSIT);
}

const huts = () => camp((b) => {
  ajoupa(b, -3.6, -2.3, 0.6, 1.3);
  ajoupa(b, 0.1, -3.3, 0, 1.05);
  ajoupa(b, 3.9, -2.7, -0.6, 1.2);
  boucan(b, 0.2, -0.2, 0.15);
  town(b, 0, 0, 0, () => {
    pelt(b, -6.6, 2.6, 0.5, 'tan');
    pelt(b, -5.2, 3.7, 0.35, 'brownCloth');
    pelt(b, 6.4, 1.7, -0.5, 'leather');
    pelt(b, 5.3, 3, -0.4, 'tan');
    bale(b, -2.6, 0, -1.4, 0.3);
    bale(b, -2.7, 0.38, -1.4, 0.1, 'leather');
    bale(b, -2.6, 0, -0.8, -0.2, 'leather');
    barrel(b, 2.6, 0, -1.5, 0.9);
    sacks(b, 3.2, 0, -0.4, 0.5);
  });
});

const cabin = () => camp((b) => {
  logCabin(b, -1.6, -2.6, 0.06, { width: 3.6, depth: 2.4, height: 1.15 });
  town(b, 0, 0, 0, () => {
    // Quatre peaux en ligne le long de la clôture, et le canot sur ses tréteaux.
    ['tan', 'leather', 'brownCloth', 'tan'].forEach((tile, i) => pelt(b, 6.6, -4.6 + i * 1.35, -Math.PI / 2 + 0.12 * (i % 2), tile));
    b.at(-6.2, 0.5, 2.9, 1.2, () => {
      rowboat(b, 0, 0, 0);
      for (const side of [-0.55, 0.55]) {
        for (const lean of [-1, 1]) b.beam('darkPlanks', [side, -0.5, lean * 0.36], [side, -0.02, lean * 0.12], 0.06);
      }
    });
    bale(b, 1.9, 0, -3, 0.2);
    bale(b, 2.5, 0, -2.9, -0.1, 'leather');
    bale(b, 2.2, 0.38, -2.95, 0.1);
    crate(b, 1.9, 0, -4.2, 0.6, 0.2);
    barrel(b, 2.8, 0, -4.4, 1);
    // Le billot et son bois fendu.
    b.cylinder('darkPlanks', [0.22, 0.25, 0.4, 9], 3.9, 0.2, 0.2);
    b.box('planks', [0.035, 0.55, 0.035], 4, 0.62, 0.2, 0, 0, -0.5);
    b.box('steel', [0.16, 0.1, 0.03], 3.87, 0.42, 0.2, 0, 0, -0.5);
  });
  haystack(b, 2.6, -3.7, 0.7);
  boucan(b, 2.1, 0.1, 0.5);
});

/** Échafaudage de perches contre la paroi d'une carrière, ses planchers et ses échelles. */
function scaffold(b, x, z, width, depth) {
  const floors = [1.25, 2.45];
  for (let i = 0; i < 4; i++) {
    for (const side of [0, 1]) b.cylinder('darkPlanks', [0.045, 0.06, 3.25, 6], x + (i / 3) * width, 1.55, z + side * depth, 0, 0, (i % 2 - 0.5) * 0.02);
  }
  for (const y of floors) {
    for (const side of [0, 1]) b.beam('darkPlanks', [x - 0.15, y - 0.06, z + side * depth], [x + width + 0.15, y - 0.06, z + side * depth], 0.07);
    for (let i = 0; i < 4; i++) b.box('planks', [width + 0.25, 0.045, depth / 4 - 0.02], x + width / 2 + (i % 2) * 0.08, y, z + (i + 0.5) * (depth / 4));
  }
  b.beam('darkPlanks', [x, 0.1, z + depth + 0.05], [x + width / 3, 1.2, z + depth + 0.05], 0.05);
  b.beam('darkPlanks', [x + width, 1.3, z + depth + 0.05], [x + (width * 2) / 3, 2.4, z + depth + 0.05], 0.05);
  const ladder = (foot, head, low, high) => {
    for (const side of [-0.13, 0.13]) b.beam('planks', [foot + side, low, z + depth + 0.42], [head + side, high, z + depth + 0.06], 0.04);
    for (let i = 1; i < 7; i++) {
      const at = i / 7;
      const middle = foot + (head - foot) * at;
      b.beam('planks', [middle - 0.13, low + (high - low) * at, z + depth + 0.42 - 0.36 * at], [middle + 0.13, low + (high - low) * at, z + depth + 0.42 - 0.36 * at], 0.03);
    }
  };
  ladder(x + width * 0.62, x + width * 0.62, 0, 1.5);
  // Des blocs montés à pied d'œuvre, et le treuil du haut.
  for (const [a, y, size] of [[0.35, 1.42, 0.3], [0.75, 1.4, 0.26], [1.9, 2.6, 0.28]]) b.box('paleStone', [size * 1.25, size, size], x + a, y, z + depth / 2, 0, a, 0);
  b.beam('darkPlanks', [x + 0.5, 3.1, z + depth / 2], [x + 0.5, 3.1, z + depth + 0.75], 0.07);
  b.line([x + 0.5, 3.08, z + depth + 0.65], [x + 0.5, 1.9, z + depth + 0.65], 0.025);
  b.box('paleStone', [0.32, 0.26, 0.26], x + 0.5, 1.8, z + depth + 0.65);
}

/** L'abri de toile des tailleurs de pierre, leur établi et leurs blocs finis. */
function cutters(b, x, z, turn) {
  b.at(x, 0, z, turn, () => {
    for (const i of [-1, 1]) {
      b.cylinder('darkPlanks', [0.04, 0.05, 1.45, 5], i * 0.85, 0.7, -0.5);
      b.cylinder('darkPlanks', [0.04, 0.05, 1.1, 5], i * 0.85, 0.52, 0.5);
    }
    cover(b, 'linen', [[-0.98, 1.05, 0.66], [0.98, 1.05, 0.66]], [[-0.98, 1.45, -0.62], [0.98, 1.45, -0.62]]);
    b.box('paleStone', [0.62, 0.34, 0.42], -0.3, 0.17, -0.05, 0, 0.1);
    b.box('paleStone', [0.36, 0.3, 0.36], 0.5, 0.15, -0.1, 0, 0.4);
    b.box('paleStone', [0.32, 0.26, 0.32], 0.48, 0.42, -0.12, 0, 0.1);
    b.beam('planks', [-0.4, 0.37, 0], [-0.1, 0.4, -0.08], 0.035);
    b.box('iron', [0.09, 0.09, 0.15], -0.1, 0.41, -0.08);
  });
}

/** Lavoir à minerai : une auge en pente sur ses tréteaux, l'eau qui y court et le bac au bout. */
function sluice(b, x, z, length) {
  const at = (share) => 1.15 - share * 0.72;
  const steps = 5;
  for (let i = 0; i < steps; i++) {
    const [from, to] = [i / steps, (i + 1) / steps];
    const [a, c] = [[x, at(from), z + from * length], [x, at(to) + 0.03, z + to * length]];
    b.beam('planks', a, c, 0.5, 0.05);
    b.beam('blueShutter', [a[0], a[1] + 0.07, a[2]], [c[0], c[1] + 0.07, c[2]], 0.36, 0.02);
    for (const side of [-0.24, 0.24]) b.beam('darkPlanks', [a[0] + side, a[1] + 0.09, a[2]], [c[0] + side, c[1] + 0.09, c[2]], 0.05, 0.18);
    b.box('darkPlanks', [0.42, 0.06, 0.05], x, at(from) + 0.07, z + from * length + 0.2);
    for (const side of [-1, 1]) b.beam('darkPlanks', [x + side * 0.38, 0, z + (from + 0.08) * length], [x + side * 0.2, at(from + 0.08), z + (from + 0.08) * length], 0.06);
  }
  // Le réservoir d'en haut, et le bac où l'or se dépose.
  b.cylinder('planks', [0.42, 0.4, 0.62, 12], x, 1.55, z - 0.42);
  for (const y of [1.36, 1.72]) b.cylinder('iron', [0.43, 0.425, 0.04, 12], x, y, z - 0.42);
  b.cylinder('blueShutter', [0.38, 0.38, 0.03, 12], x, 1.85, z - 0.42);
  for (const i of [-1, 1]) for (const k of [-1, 1]) b.beam('darkPlanks', [x + i * 0.4, 0, z - 0.42 + k * 0.38], [x + i * 0.28, 1.26, z - 0.42 + k * 0.26], 0.07);
  b.box('darkPlanks', [0.8, 0.3, 0.6], x, 0.15, z + length + 0.28);
  b.box('blueShutter', [0.68, 0.02, 0.48], x, 0.305, z + length + 0.28);
  b.add('gold', lump(4, 1, 0.3).scale(0.2, 0.06, 0.14), x + 0.1, 0.32, z + length + 0.3);
}

/** Appentis des mineurs : lanternes, pics et caisses à l'abri. */
function store(b, x, z, turn) {
  b.at(x, 0, z, turn, () => {
    for (const i of [-1, 1]) {
      b.cylinder('darkPlanks', [0.05, 0.06, 1.55, 6], i * 0.85, 0.75, -0.42);
      b.cylinder('darkPlanks', [0.05, 0.06, 1.15, 6], i * 0.85, 0.55, 0.42);
    }
    b.box('greyPlanks', [1.75, 1.25, 0.05], 0, 0.62, -0.42);
    cover(b, 'shingles', [[-1.05, 1.08, 0.64], [1.05, 1.08, 0.64]], [[-1.05, 1.6, -0.6], [1.05, 1.6, -0.6]]);
    b.sheet('darkPlanks', [[1.05, 1.04, 0.64], [-1.05, 1.04, 0.64], [-1.05, 1.56, -0.6], [1.05, 1.56, -0.6]]);
    for (const at of [-0.55, -0.3]) b.beam('planks', [at, 0, -0.15], [at, 0.85, -0.36], 0.035);
  });
  town(b, x, z, turn, () => {
    crate(b, 0.45, 0, -0.1, 0.5, 0.2);
    barrel(b, -0.1, 0, -0.15, 0.8);
  });
}

/** Ce que la seconde carrière et la seconde mine ajoutent à leur roche retournée (`mirror.py`). */
const stoneWorks = () => camp((b) => {
  scaffold(b, -4.3, 0.3, 2.7, 0.8);
  cutters(b, -4.3, 5.9, 0.35);
});

const goldWorks = () => camp((b) => {
  sluice(b, 1.95, 1.2, 3.6);
  store(b, -2.9, 5.1, 0.25);
});

export const camps = {
  furs_huts: huts, furs_cabin: cabin, stone_works: stoneWorks, gold_works: goldWorks,
};

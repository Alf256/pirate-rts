import * as THREE from 'three';
import { grid } from './builder.js';
import { lump, random } from './shared.js';

/** Abords des maisons et des quais : jardins, clôtures, linge et pêche. */

/** Ce qui dérange une clôture : une traverse tombée, une réparation, une jambe de force, une perche. */
const MISHAPS = ['fallen', 'mended', 'propped', 'extra'];

/**
 * Clôture de bois entre deux points [x, z], plantée assez bas pour suivre la pente. Ses poteaux
 * penchent et ses planches sont inégales, mais celles du bas la ferment d'un bout à l'autre et
 * ses deux bouts restent droits : l'ouverture d'un champ ne bouge pas. Ce qui dépasse va du côté
 * de +Z quand la clôture va vers +X : dehors, si on fait le tour dans ce sens.
 */
export function fence(b, from, to, seed = 3) {
  const { range, next } = random(seed * 37);
  const [start, end] = [from, to].map(([x, z]) => new THREE.Vector2(x, z));
  const length = start.distanceTo(end);
  const along = end.clone().sub(start).divideScalar(length);
  const side = new THREE.Vector2(-along.y, along.x);
  const count = Math.max(1, Math.round(length / 0.64));
  const posts = Array.from({ length: count + 1 }, (_, i) => {
    const isEnd = i === 0 || i === count;
    const slant = isEnd ? 0.04 : next() < 0.24 ? 0.42 : 0.17;
    return {
      at: (i / count) * length + (isEnd ? 0 : range(-0.13, 0.13)),
      height: isEnd ? range(0.6, 0.66) : range(0.44, 0.76),
      lean: [range(-slant, slant), range(-Math.min(slant, 0.12), slant)],
      tile: next() < 0.16 ? 'darkPlanks' : 'greyPlanks',
    };
  });
  /** Un point de la clôture, là où penche le poteau `i`, `past` plus loin. */
  const on = (i, y, past = 0, out = 0) => {
    const { at, lean } = posts[i];
    const spot = start.clone().addScaledVector(along, at + lean[0] * y + past).addScaledVector(side, lean[1] * y + out);
    return [spot.x, y, spot.y];
  };
  posts.forEach(({ height, tile }, i) => {
    b.beam(tile, on(i, -0.5), on(i, height), i === 0 || i === count ? 0.085 : range(0.062, 0.095));
  });
  // Un accroc toutes les quatre à six travées, jamais deux fois de suite le même.
  const mishaps = new Map();
  let last = Math.floor(range(0, MISHAPS.length));
  for (let i = 1 + Math.floor(range(0, 3)); i < count - 1; i += 4 + Math.floor(range(0, 3))) {
    last = (last + 1 + Math.floor(range(0, MISHAPS.length - 1))) % MISHAPS.length;
    mishaps.set(i, MISHAPS[last]);
  }
  const rail = (i, low, high, tile = next() < 0.12 ? 'darkPlanks' : 'greyPlanks') => b.beam(
    tile, on(i, low, -range(0.02, 0.15)), on(i + 1, high, range(0.02, 0.15)), 0.028, range(0.05, 0.085),
  );
  for (let i = 0; i < count; i++) {
    const mishap = mishaps.get(i);
    rail(i, 0.19 + range(-0.06, 0.06), 0.19 + range(-0.06, 0.06));
    const top = [0.42 + range(-0.08, 0.08), 0.42 + range(-0.08, 0.08)];
    if (mishap === 'fallen') {
      // Elle ne tient plus que d'un côté ; l'autre bout est dans l'herbe.
      b.beam('greyPlanks', on(i, top[0], -0.06, 0.03), on(i + 1, 0.03, -0.05, 0.24), 0.028, 0.07);
      continue;
    }
    rail(i, ...top);
    if (mishap === 'mended') {
      // Deux planches neuves clouées en travers, et une corde autour du poteau.
      b.beam('tan', on(i, 0.12, -0.14, 0.05), on(i + 1, 0.56, 0.18, 0.05), 0.03, 0.12);
      b.beam('tan', on(i, 0.44, -0.14, 0.055), on(i, 0.38, 0.46, 0.055), 0.03, 0.11);
      for (const y of [0.33, 0.37, 0.41]) b.beam('strawBand', on(i, y, -0.055), on(i, y, 0.055), 0.11, 0.025);
    } else if (mishap === 'propped') {
      b.beam('darkPlanks', on(i, 0.46), on(i, -0.05, range(-0.12, 0.12), 0.42), 0.05);
    } else if (mishap === 'extra') {
      b.beam('tan', on(i, 0.6, -0.3), on(i + 1, 0.56, 0.42), 0.055);
    }
  }
}

/** Planches de légumes : choux, salades et haricots grimpants. */
export function vegetables(b, x, z, width, depth, seed = 5) {
  const { range, next } = random(seed * 71);
  // Un peu surélevé, pour rester visible sur un terrain en pente.
  b.at(x, 0.09, z, 0, () => {
    b.box('brownCloth', [width, 0.6, depth], 0, -0.2, 0);
    for (const side of [-1, 1]) {
      b.box('greyPlanks', [width + 0.08, 0.5, 0.045], 0, -0.1, (side * depth) / 2);
      b.box('greyPlanks', [0.045, 0.5, depth + 0.08], (side * width) / 2, -0.1, 0);
    }
    const rows = Math.round(depth / 0.36);
    for (let row = 0; row < rows; row++) {
      const line = -depth / 2 + ((row + 0.5) * depth) / rows;
      b.box('leather', [width - 0.12, 0.08, 0.17], 0, 0.1, line);
      const count = Math.round(width / 0.23);
      for (let i = 0; i < count; i++) {
        const at = -width / 2 + ((i + 0.5) * width) / count;
        if (row % 3 === 2) {
          b.beam('planks', [at, 0.08, line - 0.05], [at, 0.62, line], 0.018);
          for (const height of [0.24, 0.38, 0.52]) {
            b.add('leaf', lump(i + row, 0, 0.4).scale(0.07, 0.06, 0.07), at + range(-0.03, 0.03), height, line + range(-0.03, 0.03));
          }
          if (next() < 0.5) b.add('terracotta', new THREE.IcosahedronGeometry(0.026, 0), at + 0.05, range(0.18, 0.4), line + 0.05);
        } else {
          const size = range(0.075, 0.1);
          b.add(row % 3 ? 'olive' : 'leafDark', lump(i * 3 + row, 1, 0.5).scale(size * 1.25, size * 0.8, size * 1.25), at, 0.18, line);
          b.add('leaf', lump(i + 40, 0, 0.3).scale(size * 0.6, size * 0.65, size * 0.6), at, 0.22, line);
        }
      }
    }
  });
}

/** Linge qui sèche entre deux piquets, le long de Z. */
export function laundry(b, x, z, length, faction, seed = 7) {
  const { range } = random(seed * 53);
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.03, 0.04, 1.8, 5], x, 0.4, z + (side * length) / 2);
    b.beam('darkPlanks', [x - 0.12, 1.24, z + (side * length) / 2], [x + 0.12, 1.24, z + (side * length) / 2], 0.03);
  }
  const sag = (t) => 1.24 - 0.1 * Math.sin(t * Math.PI);
  for (let i = 0; i < 5; i++) {
    b.line([x, sag(i / 5), z + (i / 5 - 0.5) * length], [x, sag((i + 1) / 5), z + ((i + 1) / 5 - 0.5) * length], 0.01);
  }
  const cloths = ['whiteCloth', { english: 'redCloth', french: 'blueCloth', spanish: 'yellowCloth', pirate: 'wine' }[faction], 'linen'];
  const width = (length - 0.3) / cloths.length;
  cloths.forEach((tile, i) => {
    const middle = -length / 2 + 0.15 + (i + 0.5) * width;
    const drop = range(0.45, 0.68);
    const top = sag(middle / length + 0.5);
    b.hang(top, () => b.add(tile, grid(4, 3, (u, v) => [
      [x + 0.012 + Math.sin(u * 7 + i) * 0.035 * v + 0.05 * v, top - v * drop, z + middle + (0.5 - u) * (width - 0.1)], [u, v],
    ])));
  });
}

/** Bûches empilées entre deux piquets. */
export function woodpile(b, x, z, turn = 0) {
  const { range } = random(41);
  b.at(x, 0, z, turn, () => {
    for (const side of [-1, 1]) b.box('darkPlanks', [0.05, 1.1, 0.05], side * 0.62, 0.15, 0);
    for (let row = 0; row < 5; row++) {
      for (let i = 0; i < 8 - (row % 2); i++) {
        b.cylinder(i % 3 ? 'darkPlanks' : 'greyPlanks', [0.07, 0.07, range(0.4, 0.5), 6],
          (i - (7 - (row % 2)) / 2) * 0.145, 0.07 + row * 0.122, range(-0.02, 0.02), Math.PI / 2);
      }
    }
    b.cylinder('darkPlanks', [0.16, 0.18, 0.36, 8], 0.98, 0.14, 0.22);
    b.box('planks', [0.025, 0.36, 0.025], 1.06, 0.46, 0.22, 0, 0, -0.5);
    b.box('steel', [0.1, 0.07, 0.02], 0.98, 0.34, 0.22, 0, 0, -0.5);
  });
}

/** Poisson pendu par la queue. */
export function fish(b, x, y, z, turn = 0) {
  b.tilted([x, y, z], [0, turn, 0], () => {
    b.add('steel', new THREE.OctahedronGeometry(0.1, 1).scale(0.36, 1.1, 0.16), 0, 0, 0);
    b.add('steel', new THREE.ConeGeometry(0.05, 0.07, 4).scale(1, 1, 0.3), 0, -0.13, 0);
  });
}

/** Claie où sèchent les poissons. */
export function fishRack(b, x, y, z, turn = 0) {
  const { range } = random(61);
  b.at(x, y, z, turn, () => {
    for (const side of [-1, 1]) {
      for (const lean of [-1, 1]) b.beam('greyPlanks', [side * 0.75, 0, lean * 0.3], [side * 0.72, 1.15, lean * -0.03], 0.05);
    }
    for (const [height, depth] of [[1.08, 0], [0.72, 0.13]]) {
      b.beam('greyPlanks', [-0.88, height, depth], [0.88, height, depth], 0.035);
      for (let i = 0; i < 8; i++) fish(b, -0.62 + i * 0.177, height - 0.13, depth, range(-0.5, 0.5));
    }
  });
}

/** Filet de pêche en tas, ses flotteurs et un panier de poissons. */
export function netHeap(b, x, y, z, turn = 0) {
  const { range } = random(67);
  b.at(x, y, z, turn, () => {
    b.add('rope', lump(9, 1, 0.35).scale(0.4, 0.13, 0.3), 0, 0.05, 0);
    b.add('leather', lump(12, 1, 0.4).scale(0.27, 0.15, 0.21), -0.05, 0.12, 0.03);
    for (let i = 0; i < 8; i++) {
      const angle = i * 0.8;
      b.add('terracotta', new THREE.IcosahedronGeometry(0.035, 0), Math.cos(angle) * 0.33, range(0.08, 0.14), Math.sin(angle) * 0.25);
    }
    b.cylinder('straw', [0.17, 0.13, 0.17, 9], 0.52, 0.08, 0.1);
    for (let i = 0; i < 4; i++) {
      b.add('steel', new THREE.OctahedronGeometry(0.08, 1).scale(1.2, 0.4, 0.45), 0.52 + range(-0.06, 0.06), 0.18, 0.1 + range(-0.06, 0.06), 0, range(0, 3), 0);
    }
  });
}

/** Enseigne pendue au-dessus d'une porte, vue de côté. */
export function sign(b, x, y, z) {
  b.beam('iron', [x, y, z], [x, y, z + 0.52], 0.03);
  b.line([x, y + 0.2, z], [x, y, z + 0.4], 0.01, 'iron');
  for (const reach of [0.18, 0.44]) b.line([x, y, z + reach], [x, y - 0.09, z + reach], 0.008, 'iron');
  b.box('planks', [0.035, 0.3, 0.38], x, y - 0.23, z + 0.31);
  for (const side of [-1, 1]) {
    // Une chope mousseuse.
    b.cylinder('gold', [0.06, 0.06, 0.03, 8], x + side * 0.02, y - 0.24, z + 0.3, 0, 0, Math.PI / 2);
    b.box('pale', [0.02, 0.05, 0.13], x + side * 0.025, y - 0.165, z + 0.3);
  }
}

/** Foudre couché sur son berceau, le fond vers la mer. */
export function cask(b, radius, length) {
  b.cylinder('planks', [radius * 0.92, radius * 0.92, length, 16], 0, radius + 0.15, 0, 0, 0, Math.PI / 2);
  b.cylinder('planks', [radius, radius, length * 0.5, 16], 0, radius + 0.15, 0, 0, 0, Math.PI / 2);
  for (const x of [-0.42, -0.22, 0.22, 0.42]) b.cylinder('iron', [radius * 1.02, radius * 1.02, 0.07, 16], x * length, radius + 0.15, 0, 0, 0, Math.PI / 2);
  for (const x of [-0.32, 0.32]) b.box('darkPlanks', [0.16, 0.42, radius * 1.8], x * length, 0.2, 0);
  b.cylinder('bronze', [0.04, 0.04, 0.2, 6], length / 2 + 0.05, radius * 0.5, 0, 0, 0, Math.PI / 2);
}

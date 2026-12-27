import * as THREE from 'three';
import { slatedLathe } from './chateau.js';
import { tiledDome } from './hacienda.js';
import { raggedLathe, sheaves } from './shanty.js';
import { GROUND } from './courts.js';
import { gable } from './shared.js';

/** Pièces communes aux détails des niveaux, dans le repère des modèles. */
export const Y = GROUND + 0.02;

/** Fanion au bout d'un mât. */
export function pennant(b, x, y, z, tile, length = 1.1) {
  const shape = new THREE.BufferGeometry();
  const [a, c, d] = [[0, 0.28, 0], [0, -0.28, 0], [length, 0, 0.12]];
  shape.setAttribute('position', new THREE.Float32BufferAttribute([...a, ...c, ...d, ...a, ...d, ...c], 3));
  shape.setAttribute('uv', new THREE.Float32BufferAttribute([0, 1, 0, 0, 1, 0.5, 0, 1, 1, 0.5, 0, 0], 2));
  shape.computeVertexNormals();
  b.add(tile, shape, x, y, z, 0, -Math.PI / 4);
}

/** Mât et son fanion. */
export function mast(b, x, y, z, height, tile) {
  b.cylinder('darkPlanks', [0.05, 0.09, height, 7], x, y + height / 2, z);
  pennant(b, x, y + height - 0.35, z, tile);
}

/** Appentis sur poteaux, son toit à deux pans. */
export function shed(b, x, y, z, width, depth, height) {
  for (const i of [-1, 1]) {
    for (const k of [-1, 1]) {
      b.cylinder('darkPlanks', [0.07, 0.08, height + 0.6, 6], x + (i * width) / 2, y + height / 2 - 0.3, z + (k * depth) / 2);
    }
  }
  b.add('greyPlanks', gable(width + 0.4, 0.6, depth + 0.4), x, y + height, z);
}

/** Toit conique et sa boule. */
export function cone(b, tile, x, y, z, radius, height, sides = 12) {
  b.cylinder('darkPlanks', [radius * 1.02, radius * 0.96, 0.08, sides], x, y, z);
  if (tile === 'blueRoof') b.at(x, y + 0.03, z, 0, () => slatedLathe(b, [[radius * 1.06, 0], [0.05, height]], sides));
  else if (tile === 'orangeRoof') b.at(x, y + 0.03, z, 0, () => tiledDome(b, [[radius * 1.06, 0], [0.05, height]], Math.min(sides, 10)));
  else if (tile === 'thatch') b.at(x, y + 0.03, z, 0, () => raggedLathe(b, sheaves, [[radius * 1.06, 0], [0.05, height]]));
  else b.cylinder(tile, [0.05, radius * 1.06, height, sides], x, y + height / 2 + 0.03, z);
  b.add('gold', new THREE.SphereGeometry(0.08, 7, 5), x, y + height + 0.09, z);
}

import * as THREE from 'three';
import { Builder } from './builder.js';
import { barrel, planksPile, sacks } from './props.js';
import { random } from './shared.js';

/** Ce qui se voit sur tous les chantiers : piquets, fondations, échafaudages, matériaux. */

/** Dessine les couches { 'premier_dernier' : dessin } d'un chantier. */
export function layered(layers, scale = 1) {
  const model = new THREE.Group();
  for (const [stages, draw] of Object.entries(layers)) {
    const b = new Builder();
    draw(b);
    const layer = b.build(scale);
    layer.name = `stage_${stages}`;
    model.add(layer);
  }
  return model;
}

export const places = (length, gap = 0.95) => {
  const count = Math.max(1, Math.round(length / gap));
  return Array.from({ length: count + 1 }, (_, i) => (i / count - 0.5) * length);
};

/** Piquets et cordeaux autour d'un corps de `w` × `d`. */
export function stakes(b, w, d) {
  const [x, z] = [w / 2 + 0.32, d / 2 + 0.32];
  const corners = [[-x, z], [x, z], [x, -z], [-x, -z]];
  corners.forEach(([a, c], i) => {
    const [e, f] = corners[(i + 1) % 4];
    b.box('planks', [0.08, 0.75, 0.08], a, 0.3, c, 0.04, 0.3, -0.05);
    b.line([a, 0.52, c], [e, 0.52, f], 0.022);
  });
}

/** Terre remuée et premier rang de pierres, une partie encore à poser. */
export function footings(b, w, d) {
  const { range } = random(83);
  b.box('sand', [w + 0.1, 0.12, d + 0.1], 0, 0.02, 0);
  const sides = [[w, 0, d / 2, 0], [w, 0, -d / 2, 0], [d, w / 2, 0, Math.PI / 2], [d, -w / 2, 0, Math.PI / 2]];
  sides.forEach(([length, x, z, turn], side) => b.at(x, 0, z, turn, () => {
    const count = Math.round(length / 0.34);
    for (let i = 0; i < count; i++) {
      const place = ((i + 0.5) / count - 0.5) * length;
      b.box('stone', [length / count - 0.02, 0.24, 0.26], place, 0.12, 0, 0, range(-0.05, 0.05));
      if (side % 2 || i > count * 0.55) b.box('paleStone', [length / count - 0.03, 0.2, 0.24], place, 0.33, 0, 0, range(-0.07, 0.07));
    }
  }));
  // Le tas de terre et la pelle.
  b.add('sand', new THREE.SphereGeometry(0.55, 9, 5, 0, Math.PI * 2, 0, Math.PI / 2).scale(1, 0.55, 0.8), w / 4, 0, 0);
  b.beam('planks', [w / 4, 0.2, 0.1], [w / 4 + 0.25, 1.15, 0.2], 0.05);
}

/** Échafaudage de perches devant une façade tournée vers +Z, et son échelle. */
export function scaffold(b, length, height, { hasLadder = true, reach = 0.55 } = {}) {
  const lifts = Math.max(1, Math.round(height / 1.05));
  const lift = height / lifts;
  for (const x of places(length, 1.35)) {
    b.cylinder('darkPlanks', [0.045, 0.055, height + 0.75, 5], x, (height + 0.75) / 2, reach, 0.01, 0, x * 0.008);
    for (let i = 1; i <= lifts; i++) b.beam('darkPlanks', [x, i * lift - 0.08, 0.05], [x, i * lift - 0.08, reach + 0.12], 0.05);
  }
  for (let i = 1; i <= lifts; i++) {
    for (const z of [0.16, 0.36]) b.box('planks', [length + 0.35 - (i % 2) * 0.2, 0.05, 0.19], (i % 2 ? 0.08 : -0.05), i * lift, reach - 0.42 + z);
    b.beam('darkPlanks', [-length / 2 - 0.1, i * lift + 0.45, reach], [length / 2 + 0.1, i * lift + 0.47, reach], 0.045);
  }
  b.beam('darkPlanks', [-length / 2, 0.05, reach + 0.02], [length / 2, height - 0.1, reach + 0.02], 0.045);
  if (!hasLadder) return;
  const foot = length / 2 - 0.25;
  for (const side of [-1, 1]) b.beam('planks', [foot + side * 0.13, 0, reach + 0.5], [foot - 0.1 + side * 0.13, lift + 0.35, reach + 0.08], 0.05);
  for (let i = 1; i < 6; i++) {
    const share = i / 6;
    b.box('planks', [0.28, 0.04, 0.04], foot - 0.1 * share, (lift + 0.35) * share, reach + 0.5 - 0.42 * share);
  }
}

/** Matériaux déposés près de l'ouvrage. */
export function supplies(b, x, y, z, turn = 0) {
  const { range } = random(41);
  b.at(x, y, z, turn, () => {
    planksPile(b, 0, 0, 0, 0.1, 1.7);
    for (let i = 0; i < 9; i++) {
      const row = i < 5 ? 0 : 1;
      b.box('paleStone', [0.27, 0.19, 0.2], (row ? i - 6.5 : i - 2) * 0.3, 0.1 + row * 0.19, 0.75 + range(-0.03, 0.03), 0, range(-0.15, 0.15));
    }
    barrel(b, 1.15, 0, 0.1);
    sacks(b, 1.1, 0, 0.75, 0.4);
  });
}

/** Dessus d'un mur coupé : son épaisseur, et l'ombre du dedans. */
export function wallTop(b, tile, w, d, y) {
  b.box(tile, [w, 0.05, d], 0, y - 0.02, 0);
  b.box('darkPlanks', [w - 0.4, 0.04, d - 0.4], 0, y, 0);
}

import * as THREE from 'three';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { Builder } from './builder.js';
import { CROP_SHAPES, grow } from './crops.js';
import { Plant } from './nature.js';
import { barrel, crate, sacks } from './props.js';
import { cover } from './roofs.js';
import { gable, lump, random } from './shared.js';
import { fence, vegetables, woodpile } from './yards.js';

/**
 * Champs et plantations d'épices, sauvages puis exploités. Tout est à la taille des
 * fermiers : un pied de maïs leur arrive à l'épaule. Cotes en unités de carte, l'avant vers +Z.
 */

/** `ModelScale.BUILDING` et `ModelScale.DEPOSIT` : le jeu applique la seconde. */
const [BUILDING, DEPOSIT] = [0.7, 0.9];
/** Un plant : ses modèles d'un mètre de haut, sa hauteur, et ce dont on l'élargit pour garnir le rang. `stub` : ce qui en reste une fois récolté. */
const CORN = { tile: 'corn', shapes: CROP_SHAPES.corn, width: 2.15, height: 0.77, stub: 0.14 };
const WHEAT = { tile: 'wheat', width: 0.72, height: 0.6, stub: 0.16 };
const SPICE = { tile: 'spiceBush', shapes: CROP_SHAPES.spices, width: 1.2, height: 0.57, stub: 0.45 };
/**
 * Les trois dispositions d'un champ. Chacune est la suite des passages que font les faucheurs, de
 * [x, z] à [x, z] : les mêmes que dans `CropHarvest`. Devant eux, une bande de terre battue mène
 * à l'ouverture de la clôture (`FarmGate`). La deuxième laisse une cour au milieu, la troisième
 * croise les rangs de deux parcelles.
 */
const PASS = 2.24;
const PASSES = [
  [[-5.2, -3.91, 5.2, -3.91], [5.2, -1.67, -5.2, -1.67], [-5.2, 0.57, 5.2, 0.57], [5.2, 2.81, -5.2, 2.81]],
  [
    [-5.2, -3.91, 5.2, -3.91], [5.2, -1.67, 2.5, -1.67], [2.5, 0.57, 5.2, 0.57],
    [5.2, 2.81, -5.2, 2.81], [-5.2, 0.57, -2.5, 0.57], [-2.5, -1.67, -5.2, -1.67],
  ],
  [
    [-0.85, 2.81, -5.2, 2.81], [-5.2, 0.57, -0.85, 0.57], [-0.85, -1.67, -5.2, -1.67], [-5.2, -3.91, -0.85, -3.91],
    [4.09, -5.03, 4.09, 3.93], [1.85, 3.93, 1.85, -5.03],
  ],
];
const FENCE = { x: 6.2, z: 5.2, gate: [0.4, 3.2] };
/** `FarmYard` : la cour de la maison, contre la clôture ou la roche. */
const YARD = { depth: 7, width: 8.4, mill: 6 };

/** Les passages d'une disposition, avec leur longueur et la part du tour où ils commencent. */
function passesOf(layout) {
  let walked = 0;
  const passes = PASSES[layout].map(([x, z, toX, toZ]) => {
    const length = Math.hypot(toX - x, toZ - z);
    const pass = { x, z, along: [(toX - x) / length, (toZ - z) / length], length, start: walked };
    walked += length;
    return pass;
  });
  return { passes, total: walked };
}

/** Un plant, tourné au hasard : un modèle entier, ou deux dessins en croix pour l'herbe. */
function sprout(p, kind, x, z, size = 1) {
  const turn = p.range(0, Math.PI * 2);
  if (kind.shapes) return grow(p, kind, x, z, turn, size);
  const { tile, width, height } = kind;
  for (const angle of [turn, turn + Math.PI / 2]) {
    const right = new THREE.Vector3(Math.cos(angle), 0, Math.sin(angle)).multiplyScalar((width * size) / 2);
    const corner = (side, up) => ({
      at: new THREE.Vector3(x, up * height * size - 0.02, z).addScaledVector(right, side),
      normal: new THREE.Vector3(right.x * side, 1.4, right.z * side).normalize(),
      uv: [(side + 1) / 2, 1 - up], sway: up * 0.7, light: 0.85 + 0.75 * up,
    });
    p.grid(tile, [[corner(-1, 1), corner(1, 1)], [corner(-1, 0), corner(1, 0)]]);
  }
}

/** Le champ entier, à `count` rangs par passage. Renvoie les rangs : leur milieu, leur sens et leur longueur. */
function rows(p, kind, count, step, layout) {
  const { passes, total } = passesOf(layout);
  const lines = [];
  for (const { x, z, along: [dx, dz], length, start } of passes) {
    for (let i = 0; i < count; i++) {
      const aside = ((i + 0.5) / count - 0.5) * PASS;
      lines.push({ x: x + (dx * length) / 2 - dz * aside, z: z + (dz * length) / 2 + dx * aside, along: [dx, dz], length });
      for (let at = 0; at <= length; at += step) {
        p.harvest = [(start + Math.min(at, length * 0.999)) / total, kind.stub];
        sprout(
          p, kind, x + dx * at - dz * aside + p.range(-0.06, 0.06), z + dz * at + dx * aside + p.range(-0.06, 0.06),
          p.range(0.86, 1),
        );
      }
    }
  }
  return lines;
}

/** Touffes éparses autour de quelques pieds. */
function patches(p, kind, count, reach, sizes) {
  const hearts = Array.from({ length: 7 }, (_, i) => {
    const angle = i * 2.4 + p.range(-0.3, 0.3);
    const away = reach * Math.sqrt((i + 0.4) / 7);
    return [Math.cos(angle) * away, Math.sin(angle) * away * 0.85];
  });
  for (let i = 0; i < count; i++) {
    const [x, z] = hearts[i % hearts.length];
    const [angle, away] = [p.range(0, Math.PI * 2), 1.75 * Math.sqrt(p.next())];
    sprout(p, kind, x + Math.cos(angle) * away, z + Math.sin(angle) * away, p.range(...sizes));
  }
}

/** Billons de terre sous les rangs. */
function ridges(b, lines) {
  const { range } = random(17);
  for (const { x, z, along: [dx, dz], length } of lines) {
    const count = Math.max(3, Math.round(length));
    const piece = (length + 0.5) / count;
    for (let i = 0; i < count; i++) {
      const at = (i - (count - 1) / 2) * piece;
      b.add('leather', new THREE.CylinderGeometry(0.17, 0.2, piece + 0.02, 5, 1, true).rotateZ(Math.PI / 2),
        x + dx * at, -0.09 + range(-0.015, 0.015), z + dz * at, 0, dz ? Math.PI / 2 : 0, 0);
    }
  }
}

/** Gerbe de blé d'Inde mise à sécher debout. */
export function sheaf(b, x, z, seed) {
  const { range } = random(seed * 53);
  for (let i = 0; i < 9; i++) {
    const angle = (i / 9) * Math.PI * 2;
    b.beam('straw', [x + Math.cos(angle) * 0.17, 0, z + Math.sin(angle) * 0.17],
      [x - Math.cos(angle) * range(0.05, 0.12), range(0.5, 0.62), z - Math.sin(angle) * range(0.05, 0.12)], 0.05);
  }
  b.add('strawBand', new THREE.TorusGeometry(0.1, 0.025, 4, 8), x, 0.33, z, Math.PI / 2);
}

export function haystack(b, x, z, size) {
  b.add('thatch', new THREE.LatheGeometry(
    [[0, 1.25], [0.12, 1.12], [0.5, 0.72], [0.64, 0.36], [0.58, 0]].map(([r, y]) => new THREE.Vector2(r * size, y * size)).reverse(), 11,
  ), x, 0, z);
  b.cylinder('darkPlanks', [0.025, 0.03, 0.4, 5], x, 1.35 * size, z);
  b.beam('strawBand', [x - 0.62 * size, 0.42 * size, z], [x + 0.1, 0.42 * size, z + 0.62 * size], 0.03);
}

/** Épouvantail habillé d'une vieille veste. */
function scarecrow(b, x, z) {
  b.cylinder('darkPlanks', [0.025, 0.03, 1.05, 5], x, 0.52, z);
  b.beam('darkPlanks', [x - 0.36, 0.76, z], [x + 0.36, 0.78, z], 0.035);
  b.box('redCloth', [0.26, 0.32, 0.12], x, 0.66, z);
  for (const side of [-1, 1]) b.box('redCloth', [0.2, 0.1, 0.1], x + side * 0.2, 0.77, z, 0, 0, side * -0.06);
  b.add('sack', new THREE.SphereGeometry(0.09, 7, 6), x, 0.95, z);
  b.cylinder('straw', [0.17, 0.19, 0.02, 9], x, 1.02, z);
  b.cylinder('straw', [0.06, 0.09, 0.11, 7], x, 1.08, z);
}

/** Panier rempli de la récolte. */
function basket(b, x, z, tile, seed) {
  const { range } = random(seed * 31);
  b.cylinder('strawBand', [0.17, 0.12, 0.17, 9], x, 0.085, z);
  for (let i = 0; i < 9; i++) {
    b.add(tile, lump(i + 2, 0, 0.2).scale(0.055, 0.045, 0.055), x + range(-0.1, 0.1), 0.18 + range(0, 0.035), z + range(-0.1, 0.1));
  }
}

function pumpkins(b, x, z, seed) {
  const { range } = random(seed * 19);
  for (let i = 0; i < 6; i++) {
    const [a, c, size] = [x + range(-0.55, 0.55), z + range(-0.45, 0.45), range(0.09, 0.14)];
    b.add('terracotta', lump(seed + i, 1, 0.08).scale(size, size * 0.75, size), a, size * 0.6, c);
    b.cylinder('leafDark', [0.012, 0.018, 0.07, 4], a, size * 1.35, c, 0.3);
    b.add('leaf', lump(seed * 3 + i, 0, 0.5).scale(0.15, 0.05, 0.13), a + range(-0.2, 0.2), 0.05, c + range(-0.2, 0.2));
  }
}

/** Claie où sèchent les épices, un tas de chaque couleur. */
function rack(b, x, z, turn, tiles) {
  b.at(x, 0, z, turn, () => {
    for (const [a, c] of [[-0.6, -0.3], [0.6, -0.3], [-0.6, 0.3], [0.6, 0.3]]) b.cylinder('darkPlanks', [0.025, 0.03, 0.42, 5], a, 0.2, c);
    b.box('strawBand', [1.36, 0.035, 0.76], 0, 0.41, 0);
    for (const side of [-1, 1]) b.box('darkPlanks', [1.4, 0.07, 0.04], 0, 0.43, side * 0.38);
    tiles.forEach((tile, i) => {
      const width = 1.24 / tiles.length;
      b.add(tile, lump(i * 7 + 3, 2, 0.12).scale(width * 0.46, 0.07, 0.3), -0.62 + (i + 0.5) * width, 0.44, 0);
    });
  });
}

/** Guirlandes de piments pendues à une perche. */
function garlands(b, x, z, turn) {
  const { range } = random(97);
  b.at(x, 0, z, turn, () => {
    for (const side of [-1, 1]) {
      b.beam('darkPlanks', [side * 0.8, 0, -0.16], [side * 0.8, 1, 0], 0.04);
      b.beam('darkPlanks', [side * 0.8, 0, 0.16], [side * 0.8, 1, 0], 0.04);
    }
    b.beam('darkPlanks', [-0.95, 0.96, 0], [0.95, 0.98, 0], 0.045);
    for (let i = 0; i < 7; i++) {
      const at = -0.66 + i * 0.22;
      b.line([at, 0.96, 0], [at, 0.4, 0], 0.008);
      for (let k = 0; k < 7; k++) {
        b.add(k % 3 ? 'redCloth' : 'terracotta', new THREE.ConeGeometry(0.035, 0.13, 4),
          at + range(-0.03, 0.03), 0.84 - k * 0.07, range(-0.04, 0.04), Math.PI + range(-0.5, 0.5), 0, range(-0.5, 0.5));
      }
    }
  });
}

/**
 * La clôture d'une exploitation, d'un seul tenant autour du champ et de la cour de sa
 * maison. `side` : le côté de la cour. Rien ne les sépare. `mill` : 0, ou le côté où la cour
 * s'agrandit pour un moulin (`FarmYard.mill_side` : 1 pour -1, 2 pour 1). De l'autre
 * côté, elle entoure alors le champ de blé, grand comme le premier, et la place d'une boulangerie.
 */
function enclosure(side, mill = 0) {
  const b = new Builder();
  const { x, z, gate: [left, right] } = FENCE;
  // À l'envers, pour que les jambes de force et les traverses tombées soient dehors.
  const line = (points, seed) => points.slice(1).forEach((from, i) => fence(b, from, points[i], seed + i * 2));
  const far = side === 'back' ? z + YARD.depth : x + YARD.depth;
  // Ce que la cour gagne du côté 1, puis du côté 2. Le blé va jusqu'au bout du champ.
  const wheat = side === 'back' ? x * 2 : z * 2;
  const [one, two] = [1, 2].map((end) => (mill === end ? YARD.mill : mill ? wheat : 0));
  const [isWheatOne, isWheatTwo] = [mill === 2, mill === 1];
  const step = (length, isWheat, wheatEnd, millEnd) => (isWheat ? wheatEnd : length ? millEnd : []);
  const corners = {
    back: [
      ...step(two, isWheatTwo, [[-x, z], [-x - two, z]], [[-x, z], [-x, -z], [-x - two, -z]]), ...(two ? [] : [[-x, z]]),
      [-x - two, -far], [x + one, -far],
      ...step(one, isWheatOne, [[x + one, z]], [[x + one, -z], [x, -z]]), [x, z],
    ],
    // L'ouverture est du côté 2 : le blé, qui la fermerait, n'y va jamais.
    left: [
      [-x, z], ...(two ? [[-x, z + two]] : []), [-far, z + two], [-far, -z - one],
      ...step(one, isWheatOne, [[x, -z - one]], [[-x, -z - one], [-x, -z], [x, -z]]), ...(one ? [] : [[x, -z]]), [x, z],
    ],
    // De même ici, du côté 1.
    right: [
      [-x, z], ...step(two, isWheatTwo, [[-x, -z - two]], [[-x, -z], [x, -z], [x, -z - two]]), ...(two ? [] : [[-x, -z]]),
      [far, -z - two], [far, z + one], ...(one ? [[x, z + one]] : []), [x, z],
    ],
  };
  line(corners[side], 3);
  // Du côté de l'ouverture, la cour prolonge la même clôture.
  fence(b, [-x, z], [left, z], 13);
  fence(b, [right, z], [x, z], 15);
  // Autour de la maison : le potager, le bois et les meules, dans les coins de la cour.
  if (side === 'back') {
    vegetables(b, -5.05, -10.35, 1.7, 2.6, 4);
    haystack(b, -5.2, -7.4, 0.8);
    haystack(b, 5.1, -11.1, 1.05);
    haystack(b, 4.5, -9.9, 0.75);
    if (!mill) townScale(b, () => woodpile(b, 7.8, -11.2, Math.PI / 2));
  } else {
    const out = side === 'left' ? -1 : 1;
    vegetables(b, 11.4 * out, -4.5, 2.6, 0.9, 4);
    haystack(b, 8.1 * out, -4.35, 0.75);
    haystack(b, 12.4 * out, 4.3, 0.85);
  }
  return b.build(1 / DEPOSIT);
}

/**
 * Celle d'une carrière ou d'une mine s'ouvre sur l'ouvrage. Le fond de la cour est vers -Z.
 * `mill` : de même, pour l'indigoterie d'une carrière.
 */
function rockYard(mill = 0) {
  const b = new Builder();
  const [x, z] = [YARD.width / 2, YARD.depth / 2];
  const [left, right] = [mill === 2 ? -x - YARD.mill : -x, mill === 1 ? x + YARD.mill : x];
  fence(b, [left, -z], [left, z], 3);
  fence(b, [right, -z], [left, -z], 5);
  fence(b, [right, z], [right, -z], 7);
  if (mill === 1) fence(b, [x, z], [right, z], 9);
  if (mill === 2) fence(b, [left, z], [-x, z], 9);
  return b.build(1);
}

/** Réunit le bâti et les plants, à l'échelle attendue par le jeu. */
function assemble(plants, draw) {
  const model = new THREE.Group();
  if (draw) {
    const b = new Builder();
    draw(b);
    model.add(...b.build(1 / DEPOSIT).children);
  }
  const crops = plants.build();
  crops.geometry = mergeVertices(crops.geometry, 1e-5);
  crops.geometry.scale(1 / DEPOSIT, 1 / DEPOSIT, 1 / DEPOSIT);
  model.add(crops);
  return model;
}

/** Dessine avec les cotes de la ville. */
const townScale = (b, draw) => {
  const saved = b.matrix.clone();
  b.matrix.multiply(new THREE.Matrix4().makeScale(BUILDING, BUILDING, BUILDING));
  draw();
  b.matrix.copy(saved);
};

/** Bâtiment ouvert au milieu d'un champ : ses poteaux, son plancher et son toit à deux pans. */
function hall(b, width, depth, height, tile, isWalled) {
  for (const x of [-0.5, 0, 0.5]) {
    for (const z of [-0.5, 0.5]) b.cylinder('darkPlanks', [0.05, 0.065, height + 0.2, 6], x * width, height / 2 - 0.1, z * depth);
  }
  b.box('planks', [width - 0.05, 0.07, depth - 0.05], 0, 0.02, 0);
  if (isWalled) {
    b.box('greyPlanks', [width, height, 0.05], 0, height / 2, -depth / 2);
    for (const side of [-1, 1]) b.box('greyPlanks', [0.05, height, depth], (side * width) / 2, height / 2, 0);
    for (const side of [-1, 1]) b.box('greyPlanks', [width * 0.27, height, 0.05], side * width * 0.365, height / 2, depth / 2);
  }
  const [reach, eave, ridge] = [width / 2 + 0.22, depth / 2 + 0.24, height + depth * 0.42];
  const drop = height - 0.1;
  for (const side of [-1, 1]) {
    cover(b, tile, [[-side * reach, drop, side * eave], [side * reach, drop, side * eave]], [[-side * reach, ridge, 0], [side * reach, ridge, 0]]);
    b.sheet('darkPlanks', [[side * reach, drop - 0.04, side * eave], [-side * reach, drop - 0.04, side * eave], [-side * reach, ridge - 0.04, 0], [side * reach, ridge - 0.04, 0]]);
    b.add('greyPlanks', gable(0.04, depth * 0.36, depth * 0.92), side * (width / 2 - 0.02), height, 0);
  }
  b.beam('darkPlanks', [-reach, ridge, 0], [reach, ridge, 0], 0.09);
}

/** Petit grenier de paille sur quatre pieds, son échelle vers l'avant. */
function granary(b, x, z, turn = 0) {
  b.at(x, 0, z, turn, () => {
    for (const i of [-1, 1]) {
      for (const k of [-1, 1]) {
        b.cylinder('darkPlanks', [0.05, 0.06, 0.8, 6], i * 0.32, 0.35, k * 0.32);
        b.cylinder('stone', [0.12, 0.12, 0.04, 8], i * 0.32, 0.68, k * 0.32);
      }
    }
    b.box('darkPlanks', [0.92, 0.06, 0.92], 0, 0.75, 0);
    b.cylinder('strawBand', [0.42, 0.38, 0.62, 12], 0, 1.08, 0);
    for (const y of [0.9, 1.2]) b.cylinder('darkPlanks', [0.425, 0.42, 0.035, 12], 0, y, 0);
    b.box('shadow', [0.22, 0.3, 0.05], 0, 1.06, 0.39);
    b.add('thatch', new THREE.ConeGeometry(0.66, 0.62, 12), 0, 1.66, 0);
    for (const side of [-1, 1]) b.beam('planks', [side * 0.13, 0, 0.72], [side * 0.13, 0.8, 0.47], 0.035);
    for (const step of [0.2, 0.4, 0.6, 0.8]) b.beam('planks', [-0.13, step * 0.9, 0.72 - step * 0.26], [0.13, step * 0.9, 0.72 - step * 0.26], 0.03);
  });
}

/** Ce qui entoure les rangs d'un champ, puis ce que chaque disposition y ajoute. */
const FIELD_YARDS = [
  (b) => {
    haystack(b, -5.3, 4.5, 0.72);
    [[-4.3, 4.5], [-3.8, 4.7], [-3.9, 4.25], [5.4, 4.6]].forEach(([x, z], i) => sheaf(b, x, z, i + 2));
    scarecrow(b, 5.75, -0.6);
  },
  (b) => {
    // La grange au milieu, sa porte vers l'ouverture de la clôture.
    b.at(0, 0, -0.75, 0, () => {
      hall(b, 2.5, 1.9, 1.05, 'thatch', true);
      b.add('straw', new THREE.SphereGeometry(0.6, 9, 6).scale(1, 0.8, 0.8), 0.2, 0.15, -0.2);
    });
    sheaf(b, 1.15, 0.75, 2);
    sheaf(b, 0.8, 1.05, 3);
    haystack(b, -1, 0.95, 0.5);
    [[-5.3, 4.5], [-4.9, 4.75], [-4.7, 4.35]].forEach(([x, z], i) => sheaf(b, x, z, i + 5));
  },
  (b) => {
    granary(b, 0, -3.2, Math.PI / 2);
    scarecrow(b, -5.75, -0.55);
    haystack(b, -5.3, 4.55, 0.6);
    haystack(b, -4.2, 4.6, 0.75);
    [[5.5, 4.65], [5.1, 4.45]].forEach(([x, z], i) => sheaf(b, x, z, i + 2));
  },
];

function field(layout) {
  const p = new Plant(101 + layout * 20);
  const lines = rows(p, CORN, 4, 0.36, layout);
  return assemble(p, (b) => {
    ridges(b, lines);
    FIELD_YARDS[layout](b);
    pumpkins(b, 4.35, 4.55, 4);
    basket(b, -0.5, 4.55, 'yellowCloth', 2);
    basket(b, -1, 4.7, 'yellowCloth', 3);
    townScale(b, () => {
      sacks(b, -3.3, 0, 6.5, 0.4);
      barrel(b, -2.4, 0, 6.6, 0.9);
    });
  });
}

/** Le blé d'un moulin : la première disposition, aux rangs serrés, et ses gerbes devant. */
function wheatField() {
  const p = new Plant(131);
  const lines = rows(p, WHEAT, 7, 0.3, 0);
  return assemble(p, (b) => {
    ridges(b, lines);
    haystack(b, -5.2, 4.55, 0.7);
    haystack(b, 5.2, 4.5, 0.85);
    [[-4.1, 4.5], [-3.6, 4.7], [-3.7, 4.3], [-0.4, 4.6], [0.1, 4.45], [3.9, 4.65], [3.5, 4.4]].forEach(([x, z], i) => sheaf(b, x, z, i + 11));
  });
}

const PLANTATION_YARDS = [
  (b) => {
    rack(b, -5, 4.5, 0.05, ['yellowCloth', 'redCloth', 'strawBand']);
    rack(b, -3.2, 4.55, -0.05, ['redCloth', 'terracotta', 'yellowCloth']);
    garlands(b, 4.9, 4.6, 0.1);
  },
  (b) => {
    // Le séchoir ouvert au milieu, ses claies à l'ombre et ses guirlandes devant.
    b.at(0, 0, -0.85, 0, () => {
      hall(b, 2.6, 1.8, 1.15, 'shingles', false);
      rack(b, -0.5, -0.3, 0, ['yellowCloth', 'redCloth', 'strawBand']);
      rack(b, 0.45, 0.35, 0, ['redCloth', 'terracotta', 'yellowCloth']);
    });
    garlands(b, 0, 0.8, 0);
    basket(b, 1.2, 0.8, 'redCloth', 9);
    basket(b, -1.2, 0.75, 'yellowCloth', 10);
  },
  (b) => {
    granary(b, 0, -3.2, Math.PI / 2);
    garlands(b, -4.7, 4.6, -0.05);
    rack(b, -2.8, 4.55, 0.05, ['terracotta', 'yellowCloth', 'redCloth']);
    rack(b, 5, 4.55, -0.05, ['redCloth', 'strawBand', 'yellowCloth']);
  },
];

function plantation(layout) {
  const p = new Plant(103 + layout * 20);
  const lines = rows(p, SPICE, 3, 0.56, layout);
  return assemble(p, (b) => {
    ridges(b, lines);
    PLANTATION_YARDS[layout](b);
    basket(b, -1.9, 4.6, 'redCloth', 5);
    basket(b, -1.4, 4.45, 'redCloth', 6);
    basket(b, 3.7, 4.4, 'yellowCloth', 7);
    townScale(b, () => {
      sacks(b, -0.9, 0, 6.6, 0.4);
      if (!layout) crate(b, 6.1, 0, 5.9, 0.45, 0.3);
    });
  });
}

function wildField() {
  const p = new Plant(107);
  patches(p, CORN, 230, 4.9, [0.72, 1]);
  patches(p, { tile: 'grass', width: 0.5, height: 0.34 }, 120, 5.6, [0.7, 1.1]);
  return assemble(p, (b) => {
    pumpkins(b, 1.2, 2.4, 6);
    pumpkins(b, -2.4, 1.3, 9);
  });
}

function wildSpices() {
  const p = new Plant(109);
  patches(p, SPICE, 110, 4.9, [0.75, 1.05]);
  patches(p, { tile: 'grass', width: 0.5, height: 0.3 }, 110, 5.6, [0.7, 1.1]);
  return assemble(p);
}

export const farms = {
  wheat_field: wheatField, field: () => field(0), field_barn: () => field(1), field_parcels: () => field(2),
  plantation: () => plantation(0), plantation_dryer: () => plantation(1), plantation_parcels: () => plantation(2),
  field_wild: wildField, plantation_wild: wildSpices, farm_fence_rock: () => rockYard(),
  ...Object.fromEntries([1, 2].map((mill) => [`farm_fence_rock_${mill}`, () => rockYard(mill)])),
  ...Object.fromEntries(['back', 'left', 'right'].map((side) => [`farm_fence_${side}`, () => enclosure(side)])),
  ...Object.fromEntries([['back', 1], ['back', 2], ['left', 2], ['right', 1]].map(([side, mill]) => (
    [`farm_fence_${side}_${mill}`, () => enclosure(side, mill)]
  ))),
};

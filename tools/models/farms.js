import * as THREE from 'three';
import { Builder } from './builder.js';
import { Plant } from './nature.js';
import { barrel, crate, sacks } from './props.js';
import { lump, random } from './shared.js';
import { fence, vegetables, woodpile } from './yards.js';

/**
 * Champs et plantations d'épices, sauvages puis exploités. Tout est à la taille des
 * fermiers : un épi leur arrive à l'épaule. Cotes en unités de carte, l'avant vers +Z.
 */

/** `ModelScale.BUILDING` et `ModelScale.DEPOSIT` : le jeu applique la seconde. */
const [BUILDING, DEPOSIT] = [0.7, 0.9];
/** Taille du dessin d'un plant. Ses feuilles s'arrêtent un peu avant le bord. `stub` : ce qui en reste une fois récolté. */
const CORN = { tile: 'corn', width: 0.7, height: 0.76, stub: 0.14 };
const SPICE = { tile: 'spiceBush', width: 0.66, height: 0.56, stub: 0.45 };
/**
 * Les rangs, récoltés en quatre passages dans un sens puis dans l'autre (`CropHarvest`).
 * Devant eux, une bande de terre battue mène à l'ouverture de la clôture (`FarmGate`).
 */
const FIELD = { half: 5.2, back: -5.03, pass: 2.24, passes: 4 };
const FENCE = { x: 6.2, z: 5.2, gate: [0.4, 3.2] };
/** `FarmYard` : la cour de la maison, contre la clôture ou la roche. */
const YARD = { depth: 7, width: 8.4 };

/** Moment du tour où l'on récolte le plant qui pousse là, de 0 à 1. */
function harvestedAt(x, z) {
  const pass = THREE.MathUtils.clamp(Math.floor((z - FIELD.back) / FIELD.pass), 0, FIELD.passes - 1);
  const along = THREE.MathUtils.clamp((x + FIELD.half) / (FIELD.half * 2), 0, 0.999);
  return (pass + (pass % 2 ? 0.999 - along : along)) / FIELD.passes;
}

/** Un plant : deux dessins en croix, tournés au hasard. */
function sprout(p, { tile, width, height }, x, z, size = 1) {
  const turn = p.range(0, Math.PI);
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

/** Le champ entier, à `count` rangs par passage. Renvoie la place des rangs. */
function rows(p, kind, count, step) {
  const gap = FIELD.pass / count;
  const lines = Array.from({ length: count * FIELD.passes }, (_, i) => FIELD.back + (i + 0.5) * gap);
  for (const z of lines) {
    for (let x = -FIELD.half; x <= FIELD.half; x += step) {
      p.harvest = [harvestedAt(x, z), kind.stub];
      sprout(p, kind, x + p.range(-0.07, 0.07), z + p.range(-0.05, 0.05), p.range(0.86, 1));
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

/** Billons de terre sous les rangs, et terre battue devant eux. */
function ridges(b, lines) {
  const { range } = random(17);
  const length = (FIELD.half * 2 + 0.6) / 10;
  for (const z of lines) {
    for (let i = 0; i < 10; i++) {
      b.add('leather', new THREE.CylinderGeometry(0.17, 0.2, length + 0.02, 5, 1, true).rotateZ(Math.PI / 2),
        (i - 4.5) * length, -0.09 + range(-0.015, 0.015), z + range(-0.02, 0.02));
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
 * maison. `side` : le côté de la cour. Rien ne les sépare.
 */
function enclosure(side) {
  const b = new Builder();
  const { x, z, gate: [left, right] } = FENCE;
  const line = (points, seed) => points.slice(1).forEach((to, i) => fence(b, points[i], to, seed + i * 2));
  const far = side === 'back' ? z + YARD.depth : x + YARD.depth;
  line({
    back: [[-x, z], [-x, -far], [x, -far], [x, z]],
    left: [[-x, z], [-far, z], [-far, -z], [x, -z], [x, z]],
    right: [[-x, z], [-x, -z], [far, -z], [far, z], [x, z]],
  }[side], 3);
  // Du côté de l'ouverture, la cour prolonge la même clôture.
  fence(b, [-x, z], [left, z], 13);
  fence(b, [right, z], [x, z], 15);
  // Autour de la maison : le potager, le bois et les meules, dans les coins de la cour.
  if (side === 'back') {
    vegetables(b, -5.05, -10.35, 1.7, 2.6, 4);
    haystack(b, -5.2, -7.4, 0.8);
    haystack(b, 5.1, -11.1, 1.05);
    haystack(b, 4.5, -9.9, 0.75);
    townScale(b, () => woodpile(b, 7.8, -11.2, Math.PI / 2));
  } else {
    const out = side === 'left' ? -1 : 1;
    vegetables(b, 11.4 * out, -4.5, 2.6, 0.9, 4);
    haystack(b, 8.1 * out, -4.35, 0.75);
    haystack(b, 12.4 * out, 4.3, 0.85);
  }
  return b.build(1 / DEPOSIT);
}

/** Celle d'une carrière ou d'une mine s'ouvre sur l'ouvrage. Le fond de la cour est vers -Z. */
function rockYard() {
  const b = new Builder();
  const [x, z] = [YARD.width / 2, YARD.depth / 2];
  fence(b, [-x, z], [-x, -z], 3);
  fence(b, [-x, -z], [x, -z], 5);
  fence(b, [x, -z], [x, z], 7);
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

function field() {
  const p = new Plant(101);
  const lines = rows(p, CORN, 4, 0.36);
  return assemble(p, (b) => {
    ridges(b, lines);
    haystack(b, -5.3, 4.5, 0.72);
    [[-4.3, 4.5], [-3.8, 4.7], [-3.9, 4.25], [5.4, 4.6]].forEach(([x, z], i) => sheaf(b, x, z, i + 2));
    pumpkins(b, 4.35, 4.55, 4);
    basket(b, -0.5, 4.55, 'yellowCloth', 2);
    basket(b, -1, 4.7, 'yellowCloth', 3);
    townScale(b, () => {
      sacks(b, -3.3, 0, 6.5, 0.4);
      barrel(b, -2.4, 0, 6.6, 0.9);
    });
    scarecrow(b, 5.75, -0.6);
  });
}

function plantation() {
  const p = new Plant(103);
  const lines = rows(p, SPICE, 3, 0.56);
  return assemble(p, (b) => {
    ridges(b, lines);
    rack(b, -5, 4.5, 0.05, ['yellowCloth', 'redCloth', 'strawBand']);
    rack(b, -3.2, 4.55, -0.05, ['redCloth', 'terracotta', 'yellowCloth']);
    garlands(b, 4.9, 4.6, 0.1);
    basket(b, -1.9, 4.6, 'redCloth', 5);
    basket(b, -1.4, 4.45, 'redCloth', 6);
    basket(b, 3.7, 4.4, 'yellowCloth', 7);
    townScale(b, () => {
      sacks(b, -0.9, 0, 6.6, 0.4);
      crate(b, 6.1, 0, 5.9, 0.45, 0.3);
    });
  });
}

function wildField() {
  const p = new Plant(107);
  patches(p, CORN, 380, 4.9, [0.72, 1]);
  patches(p, { tile: 'grass', width: 0.5, height: 0.34 }, 120, 5.6, [0.7, 1.1]);
  return assemble(p, (b) => {
    pumpkins(b, 1.2, 2.4, 6);
    pumpkins(b, -2.4, 1.3, 9);
  });
}

function wildSpices() {
  const p = new Plant(109);
  patches(p, SPICE, 190, 4.9, [0.75, 1.05]);
  patches(p, { tile: 'grass', width: 0.5, height: 0.3 }, 110, 5.6, [0.7, 1.1]);
  return assemble(p);
}

export const farms = {
  field, plantation, field_wild: wildField, plantation_wild: wildSpices, farm_fence_rock: rockYard,
  ...Object.fromEntries(['back', 'left', 'right'].map((side) => [`farm_fence_${side}`, () => enclosure(side)])),
};

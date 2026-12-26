import * as THREE from 'three';
import { Builder } from './builder.js';
import { house, STYLES } from './houses.js';
import { Plant } from './nature.js';
import { barrel, cart, crate, sack, sacks } from './props.js';
import { lump, random } from './shared.js';
import { fence, vegetables } from './yards.js';

/**
 * Champs et plantations d'épices, sauvages puis exploités. Tout est à la taille des
 * colons : un épi leur arrive à l'épaule. Cotes en unités de carte, l'avant vers +Z.
 */

/** `ModelScale.BUILDING` et `ModelScale.DEPOSIT` : le jeu applique la seconde. */
const [BUILDING, DEPOSIT] = [0.7, 0.9];
/** Taille du dessin d'un plant. Ses feuilles s'arrêtent un peu avant le bord. */
const CORN = { tile: 'corn', width: 0.7, height: 0.76 };
const SPICE = { tile: 'spiceBush', width: 0.66, height: 0.56 };
/** Carré déjà moissonné où travaillent les colons (voir DepositNode.WORK_SPOTS). */
const REAPED = { x: 2.3, z: 2.4, reach: 2.2 };

const isReaped = (x, z) => Math.abs(x - REAPED.x) < REAPED.reach && Math.abs(z - REAPED.z) < REAPED.reach;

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

/** Rangs serrés dans un rectangle, sauf là où `isFree`. */
function rows(p, kind, [x0, x1], [z0, z1], { gap, step, isFree = () => false }) {
  for (let z = z0; z <= z1; z += gap) {
    for (let x = x0; x <= x1; x += step) {
      const [a, c] = [x + p.range(-0.07, 0.07), z + p.range(-0.05, 0.05)];
      if (!isFree(a, c)) sprout(p, kind, a, c, p.range(0.86, 1));
    }
  }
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
function ridges(b, [x0, x1], [z0, z1], gap, isFree = () => false) {
  const { range } = random(17);
  for (let z = z0; z <= z1; z += gap) {
    for (let x = x0; x < x1; x += 1.1) {
      const length = Math.min(1.12, x1 - x);
      if (isFree(x + length / 2, z)) continue;
      b.add('leather', new THREE.CylinderGeometry(0.17, 0.2, length, 5, 1, true).rotateZ(Math.PI / 2),
        x + length / 2, -0.09 + range(-0.015, 0.015), z + range(-0.02, 0.02));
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

/** Tout autour, avec une entrée à l'avant. */
function enclosure(b, x, z) {
  fence(b, [-x, -z], [x, -z], 3);
  fence(b, [x, -z], [x, z], 5);
  fence(b, [-x, -z], [-x, z], 7);
  fence(b, [-x, z], [0.6, z], 9);
  fence(b, [3, z], [x, z], 11);
}

/** Bâti de planches d'une ferme, le même pour tous les camps. */
export const HUT = { ...STYLES.pirate, faction: 'english', wall: 'greyPlanks', ground: 'stone' };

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
  const isFree = (x, z) => (x < -2.2 && z < -1.1) || (x < -3 && z > 1.6) || isReaped(x, z);
  rows(p, CORN, [-5.6, 5.7], [-4.7, 4.7], { gap: 0.6, step: 0.36, isFree });
  for (let i = 0; i < 90; i++) {
    // Chaume du carré moissonné.
    const [x, z] = [REAPED.x + p.range(-2.1, 2.1), REAPED.z + p.range(-2.1, 2.1)];
    sprout(p, { tile: 'dryGrass', width: 0.22, height: 0.15 }, x, z);
  }
  return assemble(p, (b) => {
    ridges(b, [-5.8, 5.9], [-4.7, 4.7], 0.6, (x, z) => isFree(x, z) && !isReaped(x, z));
    enclosure(b, 6.2, 5.2);
    townScale(b, () => {
      b.at(-6.2, 0, -5, 0, () => house(b, HUT, { w: 2.7, d: 2.1, storeys: 1, roof: 'thatch', isBarn: true }));
      cart(b, -3.4, 0, -2.9, 0.5);
      sacks(b, -4.6, 0, -2.9, 0.4);
      barrel(b, -8, 0, -3, 0.9);
      vegetables(b, -6.7, 5, 2.4, 1.5, 5);
    });
    haystack(b, -3, -4.3, 0.85);
    haystack(b, -5.5, 0.2, 0.7);
    scarecrow(b, -0.2, 0.3);
    [[1, 4], [1.6, 3.5], [3.7, 0.8], [4.1, 1.4], [0.7, 1]].forEach(([x, z], i) => sheaf(b, x, z, i + 2));
    basket(b, 2.9, 3.9, 'yellowCloth', 2);
    basket(b, 3.3, 3.6, 'yellowCloth', 3);
    pumpkins(b, -3.7, 0.2, 4);
  });
}

function plantation() {
  const p = new Plant(103);
  const isFree = (x, z) => (x < -1.4 && z < -1.5) || isReaped(x, z);
  rows(p, SPICE, [-5.5, 5.6], [-4.6, 4.7], { gap: 0.86, step: 0.56, isFree });
  return assemble(p, (b) => {
    ridges(b, [-5.8, 5.9], [-4.6, 4.7], 0.86, isFree);
    enclosure(b, 6.2, 5.2);
    townScale(b, () => {
      b.at(-5.7, 0, -4.6, 0, () => house(b, HUT, { w: 3.4, d: 2.4, storeys: 1, roof: 'thatch', isOpen: true }));
      crate(b, -6.6, 0.16, -4.9, 0.55, 0.2);
      crate(b, -6.5, 0.6, -4.9, 0.42, 0.6);
      crate(b, -5.8, 0.16, -5.1, 0.5, -0.2);
      barrel(b, -4.8, 0.16, -4.8);
      sack(b, -5.2, 0.16, -3.9, 0.7);
      sacks(b, -2.9, 0, -5.6, 0.4);
      cart(b, -7.4, 0, -2.6, 1.7);
    });
    rack(b, -2, -2.3, 0.05, ['yellowCloth', 'redCloth', 'strawBand']);
    rack(b, 1.5, 0.8, 0.1, ['redCloth', 'terracotta', 'yellowCloth']);
    garlands(b, -3.9, -1.9, 0.1);
    garlands(b, 3.4, 0.75, -0.1);
    basket(b, 1, 3.6, 'redCloth', 5);
    basket(b, 1.4, 4, 'redCloth', 6);
    basket(b, 3.9, 1.6, 'yellowCloth', 7);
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

export const farms = { field, plantation, field_wild: wildField, plantation_wild: wildSpices };

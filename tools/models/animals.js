import * as THREE from 'three';
import { lump, painted } from './shared.js';

/** Animaux en unités de carte, un peu grands pour rester visibles. +X : devant. */
const part = (geometry, color, shade) => ({ geometry, color, shade });
const light = (base, slope) => (x, y) => base + slope * y;

function ball(rx, ry, rz, x, y, z, detail = 1) {
  return new THREE.IcosahedronGeometry(1, detail).scale(rx, ry, rz).translate(x, y, z);
}

function limb(from, to, start, end, sides = 5) {
  const a = new THREE.Vector3(...from);
  const step = new THREE.Vector3(...to).sub(a);
  const geometry = new THREE.CylinderGeometry(end, start, step.length(), sides);
  geometry.applyQuaternion(
    new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), step.clone().normalize()),
  );
  return geometry.translate(...a.addScaledVector(step, 0.5).toArray());
}

/** Surface à deux faces, donnée par ses coins. */
function blade(...corners) {
  const geometry = new THREE.BufferGeometry();
  const points = [];
  for (let i = 1; i < corners.length - 1; i++) points.push(...corners[0], ...corners[i], ...corners[i + 1]);
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(points, 3));
  geometry.computeVertexNormals();
  return geometry;
}

function legs(length, x, z, radius, color) {
  return [-1, 1].flatMap((side) => [-x, x].map((place) => part(
    limb([place, length + 0.1, side * z], [place, 0, side * z], radius, radius * 0.7, 4), color,
  )));
}

/** Corps fuselé des animaux marins, du museau à la naissance de la queue. */
function body(length, height, width, profile) {
  const rings = profile.length - 1;
  const geometry = new THREE.CylinderGeometry(1, 1, length, 8, rings).rotateZ(-Math.PI / 2);
  const position = geometry.attributes.position;
  for (let i = 0; i < position.count; i++) {
    const share = 0.5 + position.getX(i) / length;
    const scale = profile[Math.round(share * rings)];
    position.setY(i, position.getY(i) * scale * height);
    position.setZ(i, position.getZ(i) * scale * width);
  }
  geometry.deleteAttribute('normal');
  geometry.computeVertexNormals();
  return geometry;
}

function deer() {
  const coat = '#a8683a';
  const antler = '#e0c79a';
  const parts = [
    part(ball(1.05, 0.52, 0.45, 0, 1.45, 0), coat, light(0.55, 0.32)),
    part(limb([0.75, 1.6, 0], [1.2, 2.45, 0], 0.3, 0.2), coat, light(0.5, 0.28)),
    part(ball(0.42, 0.22, 0.2, 1.45, 2.55, 0, 0), coat),
    part(ball(0.18, 0.2, 0.18, -1.05, 1.6, 0, 0), '#f1e6d0'),
    ...legs(1.15, 0.68, 0.24, 0.12, '#7d4a28'),
  ];
  for (const side of [-1, 1]) {
    parts.push(
      part(limb([1.3, 2.7, side * 0.1], [1.05, 3.4, side * 0.5], 0.06, 0.04, 4), antler),
      part(limb([1.15, 3.1, side * 0.33], [1.5, 3.5, side * 0.45], 0.05, 0.03, 4), antler),
      part(blade([1.25, 2.68, side * 0.12], [1.05, 2.95, side * 0.35], [1.02, 2.65, side * 0.3]), coat),
    );
  }
  return painted(parts);
}

function sheep() {
  const face = '#4a3a31';
  return painted([
    part(lump(33, 1, 0.16).scale(0.98, 0.72, 0.72).translate(0, 1.15, 0), '#efe6d2', light(0.6, 0.35)),
    part(lump(34, 0, 0.1).scale(0.34, 0.3, 0.34).translate(0.9, 1.75, 0), '#efe6d2'),
    part(ball(0.4, 0.27, 0.23, 1.08, 1.48, 0, 0), face),
    ...legs(0.62, 0.5, 0.3, 0.12, face),
  ]);
}

/** Trapu et bas ; les bandes noires du museau aux oreilles se voient d'en haut. */
function badger() {
  const coat = '#7d7a76';
  const white = '#f6f1e6';
  const black = '#221d1b';
  const parts = [
    part(ball(1.1, 0.5, 0.62, -0.1, 0.85, 0), coat, light(0.55, 0.5)),
    part(ball(0.62, 0.36, 0.4, 1.1, 0.95, 0), white),
    part(ball(0.13, 0.12, 0.13, 1.7, 0.92, 0, 0), black),
    part(limb([-1.05, 0.9, 0], [-1.6, 0.75, 0], 0.17, 0.08), white),
    ...legs(0.5, 0.62, 0.36, 0.17, black),
  ];
  for (const side of [-1, 1]) {
    parts.push(
      part(ball(0.52, 0.17, 0.12, 1.08, 1.17, side * 0.22), black),
      part(ball(0.13, 0.15, 0.12, 0.74, 1.2, side * 0.33, 0), white),
    );
  }
  return painted(parts);
}

/** Les ailes s'étendent en Z : l'affichage les fait battre. */
function gull() {
  const wings = [-1, 1].flatMap((side) => [
    part(blade([0.35, 0.05, side * 0.12], [-0.35, 0.05, side * 0.12], [-0.3, 0.1, side * 1.1], [0.25, 0.1, side * 1.1]), '#f4f1e8'),
    part(blade([0.25, 0.1, side * 1.1], [-0.3, 0.1, side * 1.1], [-0.5, 0.02, side * 1.95]), '#6d7780'),
  ]);
  return painted([
    part(ball(0.72, 0.2, 0.2, 0, 0, 0), '#f4f1e8', light(0.95, 0.5)),
    part(ball(0.2, 0.17, 0.16, 0.66, 0.1, 0, 0), '#f4f1e8'),
    part(limb([0.8, 0.08, 0], [1.1, 0.02, 0], 0.06, 0.01, 4), '#e9a13a'),
    part(blade([-0.55, 0.02, 0.05], [-1, 0.02, 0.28], [-1, 0.02, -0.28], [-0.55, 0.02, -0.05]), '#d5d8d6'),
    ...wings,
  ]);
}

const MACAWS = {
  red: {
    body: '#d8261c', belly: '#d8261c', face: '#f4ead9', coverts: '#d8261c', band: '#f2b41f', tips: '#1f5fb8',
    tail: '#c81f1a', tailEdge: '#2a6cc4', crown: '#e0301f',
  },
  blue: {
    body: '#1a78c8', belly: '#f4b21c', face: '#f4ead9', coverts: '#1f86d6', band: '#2a9adf', tips: '#16499a',
    tail: '#1a64b8', tailEdge: '#f0b428', crown: '#4fae5a',
  },
  green: {
    body: '#4f9f34', belly: '#74b83e', face: '#f0dccb', coverts: '#58a838', band: '#3f8f4a', tips: '#2a7fc0',
    tail: '#b8402a', tailEdge: '#2f86c4', crown: '#d8362a',
  },
};

/** Ara : longue queue, grandes ailes à trois couleurs. Elles s'étendent en Z, comme celles
 *  de la mouette ; l'affichage les fait battre et les replie. */
function macaw(colors) {
  const parts = [
    part(ball(0.62, 0.25, 0.23, 0.05, 0, 0, 2), colors.body, light(0.95, 0.5)),
    part(ball(0.5, 0.2, 0.2, 0.1, -0.09, 0), colors.belly),
    part(ball(0.27, 0.25, 0.22, 0.68, 0.14, 0, 2), colors.crown, light(0.95, 0.4)),
    part(limb([0.86, 0.17, 0], [1.08, 0.05, 0], 0.13, 0.07, 6), '#2a2422'),
    part(limb([1.07, 0.07, 0], [1.02, -0.12, 0], 0.075, 0.015, 5), '#2a2422'),
    // Longues plumes de la queue, en éventail étroit.
    part(blade([-0.42, 0.06, 0.1], [-1.95, 0, 0.1], [-2.1, 0, 0], [-1.95, 0, -0.1], [-0.42, 0.06, -0.1]), colors.tail),
  ];
  for (const side of [-1, 1]) {
    parts.push(
      part(ball(0.13, 0.12, 0.05, 0.78, 0.13, side * 0.18), colors.face),
      part(ball(0.035, 0.035, 0.03, 0.8, 0.17, side * 0.225, 0), '#171412'),
      part(blade([-0.42, 0.05, side * 0.1], [-1.35, -0.01, side * 0.24], [-1.7, -0.01, side * 0.12], [-0.6, 0.05, side * 0.04]), colors.tailEdge),
      part(blade([0.4, 0.12, side * 0.15], [-0.18, 0.12, side * 0.15], [-0.2, 0.16, side * 0.8], [0.48, 0.17, side * 0.8]), colors.coverts),
      part(blade([-0.18, 0.12, side * 0.15], [-0.42, 0.09, side * 0.2], [-0.46, 0.12, side * 0.85], [-0.2, 0.16, side * 0.8]), colors.band),
      part(blade([0.48, 0.17, side * 0.8], [0.12, 0.15, side * 0.8], [0.0, 0.12, side * 1.35], [0.34, 0.14, side * 1.3]), colors.band),
      part(blade([0.12, 0.15, side * 0.8], [-0.46, 0.12, side * 0.85], [-0.42, 0.08, side * 1.3], [0.0, 0.12, side * 1.35]), colors.tips),
    );
    // Rémiges écartées au bout de l'aile, comme des doigts.
    for (let i = 0; i < 5; i++) {
      const root = 0.32 - i * 0.16;
      const reach = [1.86, 1.95, 1.9, 1.76, 1.58][i];
      parts.push(part(blade(
        [root, 0.13 - i * 0.01, side * 1.28], [root - 0.17, 0.12 - i * 0.01, side * 1.28],
        [root - 0.26 - i * 0.05, 0.05, side * reach], [root - 0.14 - i * 0.04, 0.06, side * (reach + 0.03)],
      ), colors.tips, () => 1.08 - i * 0.07));
    }
    // Petites couvertures sur le haut de l'aile.
    for (let i = 0; i < 4; i++) {
      const z = side * (0.24 + i * 0.16);
      parts.push(part(blade(
        [0.3, 0.165, z - side * 0.07], [0.3, 0.165, z + side * 0.07], [-0.12, 0.17, z + side * 0.05], [-0.12, 0.17, z - side * 0.05],
      ), colors.coverts, () => 0.82));
    }
  }
  return painted(parts);
}

function flukes(x, span, chord, color) {
  return [-1, 1].map((side) => part(
    blade([x + chord * 0.6, 0, 0], [x - chord * 0.35, 0, side * span], [x - chord, 0, side * span * 0.85], [x - chord * 0.35, 0, 0]),
    color,
  ));
}

function dolphin() {
  const back = '#5d7f96';
  const skin = (x, y) => (y < -0.12 ? 1.4 : 0.8 + 0.45 * y);
  return painted([
    part(body(3.7, 0.5, 0.42, [0.12, 0.4, 0.8, 1, 0.98, 0.72, 0.28, 0.12]), back, skin),
    part(blade([0.35, 0.42, 0], [-0.35, 1, 0], [-0.4, 0.4, 0]), back),
    ...[-1, 1].map((side) => part(
      blade([0.75, -0.15, side * 0.32], [0.2, -0.4, side * 0.95], [0.3, -0.2, side * 0.35]), back,
    )),
    ...flukes(-1.85, 0.75, 0.6, back),
  ]);
}

function whale() {
  const back = '#465a6d';
  const skin = (x, y) => (y < -0.7 ? 1.4 : 0.85 + 0.14 * y);
  return painted([
    part(body(11, 1.75, 1.7, [0.1, 0.24, 0.45, 0.72, 0.94, 1, 0.95, 0.72, 0.3]), back, skin),
    part(blade([-1.2, 1.35, 0], [-2.3, 2.1, 0], [-2.5, 1.1, 0]), back),
    ...[-1, 1].map((side) => part(
      blade([2.4, -0.5, side * 1.4], [0.7, -0.9, side * 3.6], [0.9, -0.6, side * 1.5]), back,
    )),
    ...flukes(-5.5, 2.5, 1.9, back),
  ]);
}

/** Dorade coryphène, bleu-vert et or : ses couleurs se voient quand elle saute. */
function fish() {
  const back = '#2f8f8a';
  const skin = (x, y) => (y < -0.04 ? 1.55 : 0.95 + 0.7 * y);
  return painted([
    part(body(2.3, 0.42, 0.2, [0.45, 0.92, 1, 0.86, 0.6, 0.3, 0.12]), back, skin),
    part(blade([0.85, 0.36, 0], [0.1, 0.72, 0], [-0.75, 0.42, 0], [-0.8, 0.12, 0]), '#3fb0b8'),
    part(blade([0.1, -0.34, 0], [-0.35, -0.58, 0], [-0.7, -0.14, 0]), '#e8c23f'),
    part(blade([-1, 0, 0], [-1.65, 0.62, 0], [-1.4, 0, 0]), '#e8c23f'),
    part(blade([-1, 0, 0], [-1.4, 0, 0], [-1.65, -0.62, 0]), '#e8c23f'),
    ...[-1, 1].map((side) => part(
      blade([0.55, -0.1, side * 0.17], [0.05, -0.28, side * 0.5], [0.15, -0.12, side * 0.19]), '#e8c23f',
    )),
  ]);
}

export const animals = {
  deer, sheep, badger, gull, dolphin, whale, fish,
  parrot_red: () => macaw(MACAWS.red),
  parrot_blue: () => macaw(MACAWS.blue),
  parrot_green: () => macaw(MACAWS.green),
};

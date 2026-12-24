import * as THREE from 'three';
import { Builder } from './builder.js';
import { lump } from './nature.js';
import { barrel, crate, gable } from './ports.js';
import { painted, random } from './shared.js';

/** Gisements, en unités de carte. +Z regarde la caméra. */
const NEEDLES = ['#2f5a37', '#3a6a3c', '#274c33'];
const CANES = ['#a9c23f', '#8fae35', '#c3cc57'];
const HIDES = ['#b0602c', '#7a4a2b', '#d9c19a', '#944b26'];

/** Réunit la charpente du constructeur et les formes naturelles peintes. */
function assemble(b, parts, scale = 1) {
  const model = b.build(scale);
  model.add(painted(parts));
  return model;
}

/** Le constructeur suit la taille des ports ; le reste est en unités de carte. */
const PROPS = 2.2;

function pine(x, z, height, color, seed) {
  const { range } = random(seed);
  const parts = [{
    geometry: new THREE.CylinderGeometry(0.16, 0.32, height * 0.5, 5).translate(x, height * 0.25, z),
    color: '#6b4a2f',
  }];
  for (let i = 0; i < 4; i++) {
    const base = height * (0.24 + i * 0.18);
    const tier = new THREE.ConeGeometry(height * (0.27 - i * 0.05), height * 0.34, 7, 1, true);
    const position = tier.attributes.position;
    for (let k = 0; k < position.count; k++) {
      if (position.getY(k) < 0) position.setY(k, position.getY(k) - (k % 2 ? 0.5 : 0));
    }
    tier.rotateY(range(0, 3)).translate(x, base + height * 0.17, z);
    tier.computeVertexNormals();
    parts.push({ geometry: tier, color, shade: (px, y) => 0.62 + 0.75 * ((y - base) / (height * 0.34)) });
  }
  return parts;
}

function log(length, x, y, z) {
  return [
    {
      geometry: new THREE.CylinderGeometry(0.42, 0.42, length, 8, 1, true)
        .rotateZ(Math.PI / 2).translate(x, y, z),
      color: '#8a5a34', shade: (px, py) => 0.85 + 0.45 * (py - y),
    },
    ...[-1, 1].map((side) => ({
      geometry: new THREE.CircleGeometry(0.42, 8).rotateY((side * Math.PI) / 2)
        .translate(x + (side * length) / 2, y, z),
      color: '#e2b777',
    })),
  ];
}

/** Grands pins et grumes empilées. */
function wood() {
  const { range } = random(41);
  const parts = [];
  const trees = [[-5.5, -3.5], [-2.2, -5.6], [1.6, -4.6], [5.2, -4.4], [-7.4, 0.4], [7.2, -0.6], [-3.6, -1.2]];
  trees.forEach(([x, z], index) => {
    parts.push(...pine(x, z, range(7.2, 9.8), NEEDLES[index % 3], 50 + index));
  });
  for (const [row, count] of [[0, 4], [1, 3], [2, 2]]) {
    for (let i = 0; i < count; i++) {
      const pile = log(5.2, 0, 0.42 + row * 0.72, (i + row / 2 - 1.5) * 0.86);
      // Tournées pour montrer leur coupe claire.
      for (const { geometry } of pile) geometry.rotateY(-0.9).translate(2.6, 0, 3.4);
      parts.push(...pile);
    }
  }
  for (const [x, z] of [[-3.2, 3.2], [-5, 4.6], [-1.8, 5.4], [-6.2, 2.4]]) {
    parts.push(
      { geometry: new THREE.CylinderGeometry(0.42, 0.55, 0.8, 7, 1, true).translate(x, 0.4, z), color: '#6b4a2f' },
      { geometry: new THREE.CircleGeometry(0.42, 7).rotateX(-Math.PI / 2).translate(x, 0.81, z), color: '#e2b777' },
    );
  }
  return painted(parts);
}

/** Entrée de mine dans un rocher veiné d'or, avec son chariot. */
function gold() {
  const { range } = random(43);
  const stone = (y) => 0.72 + 0.09 * y;
  const parts = [
    { geometry: lump(61, 2, 0.32).scale(6.6, 6.2, 4.6).translate(-0.6, 0.6, -3.4), color: '#8b7f70', shade: (x, y) => stone(y) },
    { geometry: lump(62, 1, 0.35).scale(3.4, 3.2, 3).translate(5, 0.3, -1.8), color: '#7b7063', shade: (x, y) => stone(y) },
    { geometry: lump(63, 1, 0.35).scale(2.8, 2.4, 2.6).translate(-6, 0.2, -0.6), color: '#7b7063', shade: (x, y) => stone(y) },
  ];
  const nugget = (x, y, z, size) => parts.push({
    geometry: lump(Math.round(range(70, 900)), 0, 0.3).scale(size, size * 0.8, size).translate(x, y, z),
    color: '#f2b92c', shade: (px, py) => 1 + 0.5 * (py - y),
  });
  for (const [x, y, z, size] of [[-4.6, 3.2, -0.2, 0.75], [-3.6, 4.9, -1.2, 0.6], [3, 2.9, -0.4, 0.8],
    [1.9, 4.6, -1.1, 0.65], [5.6, 2.2, 0.8, 0.7], [-6.4, 1.6, 1.5, 0.7], [-0.4, 6, -1.8, 0.7],
    [4.1, 1.3, 1, 0.55], [-4.4, 0.4, 3.4, 0.6], [-5.2, 0.35, 4.2, 0.45]]) nugget(x, y, z, size);
  // Chargement du chariot.
  for (const [x, z] of [[1.6, 4.5], [2.4, 4.2], [2, 5], [2.7, 4.9]]) nugget(x, 1.75, z, 0.55);
  const b = new Builder();
  b.box('shadow', [2.6, 3, 0.3], -0.8, 1.5, 1);
  for (const x of [-2.2, 0.6]) b.box('darkPlanks', [0.5, 3.4, 0.6], x, 1.7, 1.25);
  b.box('darkPlanks', [4, 0.55, 0.7], -0.8, 3.5, 1.25);
  for (const x of [-1.4, -0.2]) b.box('iron', [0.14, 0.12, 6], x, 0.2, 4);
  for (let i = 0; i < 6; i++) b.box('darkPlanks', [2.2, 0.12, 0.35], -0.8, 0.12, 1.6 + i);
  b.box('planks', [2.4, 1.1, 1.9], 2.15, 1.1, 4.6);
  for (const x of [1.3, 3]) {
    for (const z of [3.6, 5.6]) b.cylinder('iron', [0.45, 0.45, 0.2, 9], x, 0.45, z, Math.PI / 2);
  }
  return assemble(b, parts);
}

/** Peau tendue, au contour irrégulier. */
function hide(width, height, seed) {
  const { range } = random(seed);
  const outline = [];
  for (let i = 0; i < 10; i++) {
    const angle = (i / 10) * Math.PI * 2;
    const reach = i % 5 === 1 || i % 5 === 4 ? 1.12 : range(0.78, 0.95);
    outline.push(new THREE.Vector2(Math.cos(angle) * width * reach, Math.sin(angle) * height * reach));
  }
  return new THREE.ShapeGeometry(new THREE.Shape(outline));
}

/** Campement de trappeurs : peaux qui sèchent sur leurs cadres. */
function furs() {
  const parts = [];
  const b = new Builder();
  [[-5.2, -2.6, 0.35], [0, -4, 0], [5.2, -2.6, -0.35], [5.6, 2.2, -0.7]].forEach(([x, z, turn], index) => {
    parts.push({
      geometry: hide(1.45, 1.35, 80 + index).rotateX(-0.12).translate(0, 2.1, 0.16)
        .rotateY(turn).translate(x, 0, z),
      color: HIDES[index % 4], shade: (px, y) => 0.8 + 0.18 * y,
    });
    b.at(x, 0, z, turn, () => {
      for (const side of [-1, 1]) b.cylinder('planks', [0.13, 0.16, 4.2, 5], side * 1.85, 2.1, 0);
      for (const y of [0.55, 3.75]) b.cylinder('planks', [0.12, 0.12, 4.3, 5], 0, y, 0, 0, 0, Math.PI / 2);
    });
  });
  b.at(-4.6, 0, 2.6, -0.35, () => {
    b.add('whiteCloth', gable(4, 3.2, 4.2), 0, 0, 0);
    b.add('shadow', new THREE.ConeGeometry(1, 2.3, 3), 0, 1.1, 1.75);
    b.cylinder('darkPlanks', [0.1, 0.1, 5, 5], 0, 3.2, 0, Math.PI / 2);
  });
  // Fourrures empilées et feu de camp.
  for (let i = 0; i < 5; i++) {
    parts.push({
      geometry: lump(90 + i, 1, 0.2).scale(1.5 - i * 0.12, 0.3, 1.1).translate(1.4, 0.35 + i * 0.42, 3.6),
      color: HIDES[i % 4], shade: () => 1,
    });
  }
  for (let i = 0; i < 6; i++) {
    const angle = (i / 6) * Math.PI * 2;
    parts.push({ geometry: lump(97, 0, 0.3).scale(0.35, 0.3, 0.35).translate(-0.9 + Math.cos(angle) * 0.9, 0.2, 0.6 + Math.sin(angle) * 0.9), color: '#8d8270' });
  }
  parts.push({ geometry: new THREE.ConeGeometry(0.45, 1.3, 5).translate(-0.9, 0.7, 0.6), color: '#ef8b2c', shade: (x, y) => 0.8 + 0.4 * y });
  return assemble(b, parts);
}

/** Rangs de canne à sucre, moulin et tonneaux de rhum. */
function rum() {
  const { range } = random(47);
  const parts = [{
    geometry: new THREE.CylinderGeometry(7.6, 8, 0.5, 14).scale(1, 1, 0.72).translate(-0.6, 0.05, -2.2),
    color: '#8a5432', shade: () => 1,
  }];
  for (let row = 0; row < 4; row++) {
    for (let i = 0; i < 8; i++) {
      const x = -6.4 + i * 1.65 + range(-0.2, 0.2);
      const z = -5.8 + row * 1.95 + range(-0.15, 0.15);
      if ((x + 0.6) ** 2 / 50 + (z + 2.2) ** 2 / 26 > 1) continue;
      const height = range(3.4, 4.4);
      const color = CANES[(row + i) % 3];
      for (let k = 0; k < 5; k++) {
        const turn = (k / 5) * Math.PI * 2 + range(-0.3, 0.3);
        // Longue feuille qui monte puis retombe.
        const leaf = new THREE.PlaneGeometry(0.42, height, 1, 4).translate(0, height / 2, 0);
        const position = leaf.attributes.position;
        for (let j = 0; j < position.count; j++) {
          const along = position.getY(j) / height;
          position.setX(j, position.getX(j) * (1.1 - along * 0.9));
          position.setZ(j, 1.5 * along * along);
          position.setY(j, height * (along - 0.28 * along ** 3));
        }
        leaf.computeVertexNormals();
        leaf.rotateY(turn).translate(x, 0.2, z);
        parts.push({ geometry: leaf, color, shade: (px, y) => 0.62 + 0.17 * y });
      }
    }
  }
  const b = new Builder();
  const scaled = (draw) => {
    const saved = b.matrix.clone();
    b.matrix.scale(new THREE.Vector3(PROPS, PROPS, PROPS));
    draw();
    b.matrix.copy(saved);
  };
  scaled(() => {
    for (const [x, y, z] of [[0.2, 0, 1.5], [0.75, 0, 1.6], [0.45, 0, 2.05], [0.47, 0.52, 1.7], [1.35, 0, 1.75]]) {
      barrel(b, x, y, z);
    }
    crate(b, -0.6, 0, 1.75, 0.6, 0.3);
    // Moulin sous son toit de chaume.
    b.at(-2.3, 0, 1.5, 0.3, () => {
      for (const x of [-0.8, 0.8]) for (const z of [-0.7, 0.7]) b.cylinder('darkPlanks', [0.07, 0.08, 1.6, 5], x, 0.8, z);
      b.cylinder('stone', [0.5, 0.55, 0.6, 9], 0, 0.3, 0);
      b.cylinder('darkPlanks', [0.14, 0.14, 0.9, 6], 0, 1, 0);
      b.add('shingles', new THREE.ConeGeometry(1.55, 1.1, 4, 1, false, Math.PI / 4), 0, 2.1, 0);
    });
  });
  return assemble(b, parts);
}

export const deposits = {
  deposit_wood: wood, deposit_gold: gold, deposit_furs: furs, deposit_rum: rum,
};

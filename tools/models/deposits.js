import * as THREE from 'three';
import { Builder } from './builder.js';
import { Plant } from './nature.js';
import { barrel, cart, crate, lantern, sacks, tent } from './props.js';
import { tieredRoof } from './roofs.js';
import { lump, painted, random } from './shared.js';

/** Gisements, en unités de carte. +Z regarde la caméra. */
const CANES = ['#a9c23f', '#8fae35', '#c3cc57'];
const HIDES = ['terracotta', 'leather', 'sack', 'brownCloth'];

/** Réunit la charpente du constructeur et les formes naturelles peintes. */
function assemble(b, parts, scale = 1) {
  const model = b.build(scale);
  model.add(painted(parts));
  return model;
}

/** Le constructeur suit la taille des ports ; le reste est en unités de carte. */
const PROPS = 2.2;

/** Pin des Caraïbes : un tronc droit et des étages de branches de plus en plus courtes. */
function pine(plant, x, z, height) {
  plant.tube('bark', [[x, -0.3, z], [x + 0.1, height * 0.5, z], [x, height * 0.95, z]], 0.26, 0.08, { sides: 6, steps: 3 });
  for (let i = 0; i < 6; i++) {
    const reach = height * (0.24 - i * 0.034);
    plant.crown('needles', [x, height * (0.3 + i * 0.125), z], [reach, height * 0.07, reach], 9 - i, reach * 1.25,
      { floor: 0, flat: 1.1 });
  }
}

/** Grume couchée le long de X : l'écorce, et les cernes sur ses deux coupes. */
function log(b, length, x, y, z, radius = 0.42) {
  b.cylinder('darkPlanks', [radius, radius * 1.04, length, 10], x, y, z, 0, 0, Math.PI / 2);
  for (const side of [-1, 1]) {
    const face = (tile, share, out) => b.add(tile, new THREE.CircleGeometry(radius * share, 10),
      x + side * (length / 2 + out), y, z, 0, (side * Math.PI) / 2);
    face('straw', 0.9, 0.012);
    face('strawBand', 0.62, 0.02);
    face('straw', 0.54, 0.028);
    face('strawBand', 0.22, 0.036);
  }
}

/** Souche debout, son cœur clair. */
function stub(b, x, z, radius, height) {
  b.cylinder('darkPlanks', [radius, radius * 1.3, height, 10], x, height / 2, z);
  [['straw', 0.92], ['strawBand', 0.64], ['straw', 0.56], ['strawBand', 0.24]].forEach(([tile, share], i) => {
    b.cylinder(tile, [radius * share, radius * share, 0.02, 10], x, height + 0.004 + i * 0.012, z);
  });
  for (let i = 0; i < 5; i++) {
    const angle = i * 1.26 + 0.3;
    b.beam('darkPlanks', [x + Math.cos(angle) * radius, height * 0.3, z + Math.sin(angle) * radius],
      [x + Math.cos(angle) * radius * 1.9, -0.05, z + Math.sin(angle) * radius * 1.9], radius * 0.4);
  }
}

/** Grands pins et grumes empilées. */
function wood() {
  const { range } = random(41);
  const b = new Builder();
  const pines = new Plant(50);
  for (const [x, z] of [[-5.5, -3.5], [-2.2, -5.6], [1.6, -4.6], [5.2, -4.4], [-7.4, 0.4], [7.2, -0.6], [-3.6, -1.2]]) {
    pine(pines, x, z, range(7.2, 9.8));
  }
  // Tournées pour montrer leur coupe claire.
  b.at(2.6, 0, 3.4, -0.9, () => {
    for (const [row, count] of [[0, 4], [1, 3], [2, 2]]) {
      for (let i = 0; i < count; i++) {
        log(b, 5.2 + range(-0.3, 0.3), range(-0.1, 0.1), 0.42 + row * 0.72, (i + row / 2 - 1.5) * 0.86);
      }
    }
    for (const side of [-1, 1]) {
      for (const x of [-1.8, 1.8]) b.box('planks', [0.2, 1.5, 0.2], x, 0.75, side * 1.95);
    }
  });
  for (const [x, z] of [[-3.2, 3.2], [-5, 4.6], [-1.8, 5.4], [-6.2, 2.4]]) stub(b, x, z, 0.42, range(0.6, 0.95));
  const model = b.build();
  model.add(pines.build());
  return model;
}

/** Exécute `draw` à l'échelle des objets de port, dans un modèle en unités de carte. */
function scaled(b, draw) {
  const saved = b.matrix.clone();
  b.matrix.scale(new THREE.Vector3(PROPS, PROPS, PROPS));
  draw();
  b.matrix.copy(saved);
}

const nugget = (b, x, y, z, size, seed) => b.add('gold', lump(seed, 0, 0.35).scale(size, size * 0.8, size), x, y, z);

/** Mine dans une falaise veinée d'or, avec ses rails, son chariot et ses outils. */
function gold() {
  const { range } = random(43);
  const cliff = new Plant(61);
  const boulders = [
    [-3.2, 1.6, -3.6, 3, 4.2, 2.6], [0.2, 2.2, -4.6, 3.3, 5.4, 2.8], [3.5, 1.3, -3.7, 2.8, 4, 2.6],
    [5.9, 0.5, -1.9, 1.9, 2.4, 1.8], [-6, 0.6, -1.7, 2, 2.7, 1.9], [-3.9, 0.5, -0.5, 1.7, 2.6, 1.5],
    [2.5, 0.6, -0.4, 1.8, 2.5, 1.5], [-0.8, 3.7, -1.1, 2.5, 1.3, 1.5],
  ];
  for (const [x, y, z, ...radii] of boulders) cliff.boulder('rock', [x, y, z], radii, 13);
  for (const [x, y, z, size] of [[-7.2, 0.1, 0.9, 1.1], [7, 0.1, 0.6, 1.2], [4.4, 0, 2, 0.8], [-5.6, 0, 2.6, 0.7]]) {
    cliff.boulder('mossyRock', [x, y, z], [size, size * 0.8, size * 0.9], 9, 1);
  }
  const b = new Builder();
  // Filons à fleur de roche, sur les faces éclairées.
  boulders.forEach(([x, y, z, w, h, d], i) => {
    for (let vein = 0; vein < 2; vein++) {
      const [turn, rise] = [range(0.2, 1.9), range(0.05, 0.85)];
      for (let k = 0; k < 6; k++) {
        const [t, r] = [turn + range(-0.2, 0.2), rise + (k - 2.5) * 0.09];
        nugget(b, x + Math.cos(t) * Math.cos(r) * w * 0.74, y + Math.sin(r) * h * 0.74, z + Math.sin(t) * Math.cos(r) * d * 0.74,
          range(0.2, 0.42), 200 + i * 20 + vein * 9 + k);
      }
    }
  });
  // Entrée étayée.
  b.box('shadow', [2.7, 3.1, 0.3], -0.8, 1.5, 0.35);
  for (const [z, size] of [[1.3, 1], [0.6, 0.94]]) {
    for (const x of [-1.5, 1.5]) b.box('darkPlanks', [0.45, 3.4, 0.45], -0.8 + x * size, 1.65, z, 0, 0, x * -0.03);
    b.box('darkPlanks', [4.1 * size, 0.5, 0.55], -0.8, 3.45, z, 0, 0, 0.02);
  }
  for (let i = 0; i < 5; i++) b.box('greyPlanks', [0.8, 0.14, 1.5], -2.5 + i * 0.85, 3.8, 1, 0.12, range(-0.05, 0.05));
  for (const x of [-1.4, -0.2]) b.box('iron', [0.13, 0.12, 6.4], x, 0.24, 4);
  for (let i = 0; i < 8; i++) b.box('darkPlanks', [2.2, 0.13, 0.34], -0.8 + range(-0.08, 0.08), 0.1, 1.3 + i * 0.82, 0, range(-0.05, 0.05));
  // Chariot plein.
  b.at(-0.8, 0, 5, 0, () => {
    b.box('planks', [1.7, 0.95, 2.3], 0, 1.15, 0);
    for (const y of [0.78, 1.55]) b.box('iron', [1.8, 0.13, 2.4], 0, y, 0);
    for (const x of [-0.6, 0.6]) for (const z of [-0.7, 0.7]) b.cylinder('iron', [0.4, 0.4, 0.16, 10], x, 0.5, z, 0, 0, Math.PI / 2);
    for (let i = 0; i < 11; i++) nugget(b, range(-0.6, 0.6), 1.72 + range(0, 0.28), range(-0.9, 0.9), range(0.3, 0.46), 500 + i);
  });
  for (const [x, z] of [[2.2, 3.2], [2.7, 3.7], [1.9, 3.9], [2.4, 3.45]]) nugget(b, x, 0.2 + (x > 2.3 && x < 2.5 ? 0.35 : 0), z, 0.42, Math.round(x * 90));
  scaled(b, () => {
    lantern(b, 0.52, 1.18, 0.75);
    barrel(b, 1.75, 0, 1.1);
    barrel(b, 2.05, 0, 1.35, 0.9);
    crate(b, -2.1, 0, 1.75, 0.5, 0.4);
    cart(b, 2.35, 0, 2.4, 2.6);
    // Pioche posée contre l'étai.
    b.tilted([-1.4, 0.42, 0.95], [-0.3, 0, 0.2], () => {
      b.box('planks', [0.05, 0.85, 0.05]);
      for (const side of [-1, 1]) b.box('iron', [0.26, 0.05, 0.05], side * 0.12, 0.38, 0, 0, 0, side * -0.3);
    });
  });
  const model = b.build();
  model.add(cliff.build());
  return model;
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
  return { shape: new THREE.ShapeGeometry(new THREE.Shape(outline)), outline };
}

/** Campement de trappeurs : peaux qui sèchent sur leurs cadres, tente et ballots. */
function furs() {
  const b = new Builder();
  [[-5.2, -2.6, 0.35], [0, -4, 0], [5.2, -2.6, -0.35], [5.6, 2.2, -0.7]].forEach(([x, z, turn], index) => {
    b.at(x, 0, z, turn, () => {
      for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.12, 0.16, 4.3, 6], side * 1.85, 2.1, 0, 0, 0, side * 0.03);
      for (const y of [0.55, 3.75]) b.cylinder('planks', [0.11, 0.11, 4.3, 6], 0, y, 0, 0, 0, Math.PI / 2);
      for (const side of [-1, 1]) for (const y of [0.55, 3.75]) b.box('rope', [0.34, 0.3, 0.34], side * 1.85, y, 0);
      b.tilted([0, 2.13, 0.05], [-0.04, 0, 0], () => {
        const { shape, outline } = hide(1.45, 1.35, 80 + index);
        b.add(HIDES[index], shape);
        b.add(HIDES[(index + 1) % 4], shape.clone().scale(0.72, 0.72, 1), 0, 0, 0.03);
        // Lacets qui tendent la peau sur le cadre.
        for (const { x: px, y: py } of outline) {
          const stretch = Math.min(1.82 / Math.max(0.2, Math.abs(px)), 1.58 / Math.max(0.2, Math.abs(py)));
          b.line([px, py, 0], [px * stretch, py * stretch, 0], 0.025);
        }
      });
    });
  });
  scaled(b, () => {
    tent(b, 'english', -2, 0, 1, 0.9, 1.55);
    crate(b, -0.75, 0, 2.05, 0.46, 0.3);
    barrel(b, -1.2, 0, 2.2, 0.95);
  });
  // Ballots de fourrures ficelés.
  for (const [x, z, count, turn] of [[1.6, 3.7, 5, 0.2], [3.4, 4.6, 3, 0.7]]) {
    b.at(x, 0, z, turn, () => {
      for (let i = 0; i < count; i++) {
        b.add(HIDES[(i + count) % 4], lump(90 + i + count, 2, 0.16).scale(1.15 - i * 0.05, 0.27, 0.85), 0, 0.25 + i * 0.36, 0, 0, i * 0.4, 0);
      }
      for (const side of [-0.45, 0.45]) b.box('rope', [0.07, count * 0.36 + 0.12, 1.62], side, count * 0.18 + 0.05, 0);
    });
  }
  // Feu de camp et sa marmite.
  b.at(-0.9, 0, 0.8, 0, () => {
    for (let i = 0; i < 8; i++) {
      const angle = (i / 8) * Math.PI * 2;
      b.add('stone', lump(97 + i, 0, 0.3).scale(0.3, 0.24, 0.3), Math.cos(angle) * 0.95, 0.12, Math.sin(angle) * 0.95);
    }
    for (let i = 0; i < 4; i++) b.beam('darkPlanks', [Math.cos(i * 1.57) * 0.7, 0.1, Math.sin(i * 1.57) * 0.7], [0, 0.5, 0], 0.17);
    b.add('terracotta', new THREE.ConeGeometry(0.4, 1.1, 6), 0, 0.62, 0);
    b.add('glow', new THREE.ConeGeometry(0.24, 0.8, 5), 0.1, 0.6, 0.12);
    for (let i = 0; i < 3; i++) b.beam('darkPlanks', [Math.cos(i * 2.09) * 1.15, 0, Math.sin(i * 2.09) * 1.15], [0, 2.5, 0], 0.1);
    b.line([0, 2.4, 0], [0, 1.7, 0], 0.03, 'iron');
    b.add('iron', new THREE.SphereGeometry(0.38, 9, 5, 0, Math.PI * 2, Math.PI * 0.42, Math.PI * 0.58), 0, 1.65, 0);
    b.cylinder('iron', [0.4, 0.38, 0.09, 9], 0, 1.72, 0);
  });
  return b.build();
}

/** Rangs de canne à sucre, moulin et tonneaux de rhum. */
function rum() {
  const { range } = random(47);
  const parts = [{
    geometry: new THREE.CylinderGeometry(7.6, 8, 0.5, 14).scale(1, 1, 0.72).translate(-0.6, 0.05, -2.2),
    color: '#6b4a30', shade: () => 1,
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
  scaled(b, () => {
    for (const [x, y, z] of [[0.2, 0, 1.5], [0.75, 0, 1.6], [0.45, 0, 2.05], [0.47, 0.52, 1.7], [1.35, 0, 1.75], [1.05, 0, 2.15]]) {
      barrel(b, x, y, z);
    }
    crate(b, -0.55, 0, 2, 0.5, 0.3);
    sacks(b, 1.85, 0, 1.35, 0.5);
    // Alambic de cuivre sur son foyer de brique.
    b.at(2.75, 0, 1.75, 0.3, () => {
      b.cylinder('terracotta', [0.36, 0.42, 0.34, 9], 0, 0.17, 0);
      b.box('glow', [0.2, 0.14, 0.05], 0, 0.14, 0.4);
      b.add('bronze', new THREE.SphereGeometry(0.34, 10, 7), 0, 0.56, 0);
      b.cylinder('bronze', [0.07, 0.17, 0.4, 8], 0, 0.98, 0);
      b.beam('bronze', [0, 1.14, 0], [0.52, 0.98, 0], 0.07);
      b.beam('bronze', [0.52, 1, 0], [0.64, 0.5, 0], 0.06);
      barrel(b, 0.66, 0, 0, 0.9);
    });
    // Moulin à cannes sous son toit de chaume.
    b.at(-2.3, 0, 1.5, 0.3, () => {
      for (const x of [-0.9, 0.9]) for (const z of [-0.8, 0.8]) b.cylinder('darkPlanks', [0.07, 0.085, 1.65, 6], x, 0.82, z);
      for (const side of [-1, 1]) {
        b.box('darkPlanks', [2, 0.1, 0.1], 0, 1.62, side * 0.8);
        b.box('darkPlanks', [0.1, 0.1, 1.8], side * 0.9, 1.62, 0);
      }
      b.cylinder('stone', [0.52, 0.58, 0.5, 10], 0, 0.25, 0);
      for (const x of [-0.26, 0, 0.26]) b.cylinder('planks', [0.12, 0.12, 0.6, 8], x, 0.78, 0);
      b.box('darkPlanks', [0.9, 0.1, 0.34], 0, 1.12, 0);
      b.beam('planks', [0, 1.2, 0], [1.35, 0.95, 0.6], 0.09);
      tieredRoof(b, 'thatch', [[1.35, 1.25, 1.58], [0.8, 0.72, 2.1], [0.02, 0, 2.62]]);
      for (let i = 0; i < 6; i++) b.beam('leaf', [-0.7, 0.55 + i * 0.03, 0.1 + i * 0.05], [-1.3, 0.12 + i * 0.05, 0.3 + i * 0.07], 0.035);
    });
  });
  return assemble(b, parts);
}

/** Souche, hache plantée et bûches : le bouton « Défricher ». */
function stump() {
  const b = new Builder();
  b.at(0.15, 1.35, 0.1, 0.5, () => {
    b.box('planks', [2.5, 0.17, 0.2], -1.15, 0.72, 0, 0, 0, -0.52);
    b.box('iron', [0.24, 0.42, 0.2], 0.05, 0.1, 0, 0, 0, -0.52);
    b.box('iron', [0.18, 0.75, 0.15], 0.07, -0.04, 0, 0, 0, -0.52);
    b.box('steel', [0.1, 0.95, 0.08], 0.14, -0.16, 0, 0, 0, -0.52);
  });
  stub(b, 0, 0, 0.95, 1.25);
  for (const [x, y, z] of [[0.2, 0.42, 1.75], [0.2, 0.42, 2.62], [0.2, 1.14, 2.18]]) {
    b.at(x, 0, z, -0.5, () => log(b, 2.4, 0, y, 0));
  }
  return b.build(0.62);
}

export const deposits = {
  stump,
  deposit_wood: wood, deposit_gold: gold, deposit_furs: furs, deposit_rum: rum,
};

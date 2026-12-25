import * as THREE from 'three';
import { Builder } from './builder.js';
import { Plant } from './nature.js';
import { barrel, cart, crate, lantern, sacks, tent } from './props.js';
import { tieredRoof } from './roofs.js';
import { scan } from './scans.js';
import { lump, painted, random } from './shared.js';
import { fence } from './yards.js';

/** Gisements, en unités de carte. +Z regarde la caméra. */
export const CROPS = ['#a9c23f', '#8fae35', '#c3cc57'];
const STONES = ['ochrePlaster', 'plaster', 'linen', 'ochrePlaster', 'plaster'];
export const VINES = ['#4f8a34', '#6aa53c', '#3f7a3a'];
const HIDES = ['terracotta', 'leather', 'sack', 'brownCloth'];

/** Réunit la charpente du constructeur et les formes naturelles peintes. */
export function assemble(b, parts, scale = 1) {
  const model = b.build(scale);
  model.add(painted(parts));
  return model;
}

/** Le constructeur suit la taille des ports ; le reste est en unités de carte. */
const PROPS = 2.2;

/** Exécute `draw` à l'échelle des objets de port, dans un modèle en unités de carte. */
function scaled(b, draw) {
  const saved = b.matrix.clone();
  b.matrix.scale(new THREE.Vector3(PROPS, PROPS, PROPS));
  draw();
  b.matrix.copy(saved);
}

const nugget = (b, x, y, z, size, seed) => b.add('gold', lump(seed, 0, 0.35).scale(size, size * 0.8, size), x, y, z);

/** Rocher veiné d'or. Les filons vont dans `b`, la roche dans la forme renvoyée. */
export function goldRock(b, { range }) {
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
  return cliff;
}

/** Mine dans une falaise veinée d'or, avec ses rails, son chariot et ses outils. */
function gold() {
  const hazard = random(43);
  const { range } = hazard;
  const b = new Builder();
  const cliff = goldRock(b, hazard);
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

/** Terre labourée, en sillons le long de X. */
function furrows(width, depth, rows, color) {
  const parts = [{
    geometry: new THREE.BoxGeometry(width, 0.7, depth).translate(0, -0.2, 0), color, shade: () => 0.8,
  }];
  for (let row = 0; row < rows; row++) {
    const z = -depth / 2 + ((row + 0.5) * depth) / rows;
    parts.push({
      geometry: new THREE.CylinderGeometry(depth / rows / 2.3, depth / rows / 2.3, width - 0.2, 6, 6)
        .rotateZ(Math.PI / 2).scale(1, 0.75, 1).translate(0, 0.12, z),
      color, shade: (x, y) => 0.75 + y * 0.9,
    });
  }
  return parts;
}

/** Pied de maïs : longues feuilles retombantes, épi doré et plumet. */
export function corn(parts, x, z, { range }, color) {
  const height = range(2.9, 3.6);
  for (let k = 0; k < 6; k++) {
    const leaf = new THREE.PlaneGeometry(0.5, height * 0.75, 1, 4).translate(0, height * 0.375, 0);
    const position = leaf.attributes.position;
    for (let j = 0; j < position.count; j++) {
      const along = position.getY(j) / (height * 0.75);
      position.setX(j, position.getX(j) * (1.1 - along * 0.95));
      position.setZ(j, 1.35 * along * along);
      position.setY(j, height * (0.12 * (k % 3) + along * 0.72 - 0.3 * along ** 3));
    }
    leaf.computeVertexNormals();
    leaf.rotateY((k / 6) * Math.PI * 2 + range(-0.3, 0.3)).translate(x, 0.2, z);
    parts.push({ geometry: leaf, color, shade: (px, y) => 0.66 + 0.18 * y });
  }
  const turn = range(0, 6.28);
  parts.push({
    geometry: new THREE.CapsuleGeometry(0.17, 0.5, 2, 6).rotateZ(0.35).rotateY(turn)
      .translate(x + Math.cos(turn) * 0.28, height * 0.58, z - Math.sin(turn) * 0.28),
    color: '#f0b93a', shade: (px, y) => 0.7 + y * 0.2,
  });
  parts.push({
    geometry: new THREE.ConeGeometry(0.24, 0.8, 5, 1, true).rotateX(Math.PI).translate(x, height * 0.92 + 0.3, z),
    color: '#e3cd86', shade: () => 1.05,
  });
}

/** Champ : maïs, courges et manioc, grenier sur pilotis, épouvantail et récolte. */
function food() {
  const hazard = random(47);
  const { range } = hazard;
  const parts = [];
  const plot = (x, z, pieces) => {
    for (const piece of pieces) parts.push({ ...piece, geometry: piece.geometry.translate(x, 0, z) });
  };
  plot(-2.3, -3.6, furrows(10.4, 6, 4, '#6b4a30'));
  for (let row = 0; row < 4; row++) {
    for (let i = 0; i < 7; i++) {
      corn(parts, -6.6 + i * 1.45 + range(-0.15, 0.15), -5.85 + row * 1.5 + range(-0.12, 0.12), hazard, CROPS[(row + i) % 3]);
    }
  }
  // Courges sur leurs feuilles, plus basses, devant.
  plot(4.3, 2.6, furrows(6.6, 4.4, 3, '#7a5535'));
  for (let row = 0; row < 3; row++) {
    for (let i = 0; i < 5; i++) {
      const [x, z] = [1.7 + i * 1.3 + range(-0.2, 0.2), 1.15 + row * 1.46 + range(-0.15, 0.15)];
      for (let k = 0; k < 3; k++) {
        parts.push({
          geometry: lump(300 + row * 15 + i * 3 + k, 1, 0.4).scale(0.5, 0.26, 0.5)
            .translate(x + range(-0.4, 0.4), 0.42, z + range(-0.3, 0.3)),
          color: CROPS[(i + k) % 3], shade: (px, y) => 0.55 + y * 0.8,
        });
      }
      if ((i + row) % 2) continue;
      parts.push({
        geometry: new THREE.SphereGeometry(0.42, 9, 6).scale(1, 0.75, 1).translate(x + 0.15, 0.62, z + 0.3),
        color: row % 2 ? '#e8a13a' : '#dd7a2c', shade: (px, y) => 0.6 + y * 0.55,
      });
    }
  }
  const b = new Builder();
  scaled(b, () => {
    // Grenier de planches sur pilotis, sous son toit de chaume.
    b.at(2.55, 0, -1.35, -0.25, () => {
      for (const x of [-0.6, 0.6]) for (const z of [-0.5, 0.5]) b.cylinder('darkPlanks', [0.07, 0.09, 0.7, 6], x, 0.3, z);
      b.box('planks', [1.5, 0.1, 1.3], 0, 0.62, 0);
      b.box('planks', [1.3, 0.85, 1.1], 0, 1.08, 0);
      b.box('darkPlanks', [0.42, 0.62, 0.06], 0, 1, 0.56);
      for (const x of [-0.66, 0.66]) b.box('darkPlanks', [0.08, 0.9, 0.08], x, 1.08, 0.55);
      for (let i = 0; i < 4; i++) b.box('greyPlanks', [0.4, 0.05, 0.08], 0, 0.1 + i * 0.15, 1.05 - i * 0.13);
      tieredRoof(b, 'thatch', [[1.1, 0.95, 1.45], [0.62, 0.5, 1.95], [0.02, 0, 2.4]]);
    });
    fence(b, [-3.5, -3.15], [1.2, -3.15], 3);
    fence(b, [-3.55, -3.1], [-3.55, -0.1], 5);
    // Épouvantail.
    b.at(1, 0, -0.35, -0.2, () => {
      b.cylinder('planks', [0.035, 0.045, 1.7, 5], 0, 0.85, 0);
      b.beam('planks', [-0.5, 1.22, 0], [0.5, 1.22, 0], 0.05);
      b.add('terracotta', new THREE.ConeGeometry(0.3, 0.72, 7), 0, 1.02, 0);
      b.add('sack', new THREE.SphereGeometry(0.15, 8, 6), 0, 1.5, 0);
      b.cylinder('thatch', [0.09, 0.26, 0.13, 9], 0, 1.64, 0);
    });
    // Récolte prête à partir.
    cart(b, -1.55, 0, 1.75, 0.35);
    sacks(b, -2.95, 0, 0.9, 0.3);
    scan(b, 'basket', -0.35, 0, 1.75, 0.4, 0.95);
    scan(b, 'basket', -0.1, 0, 2.2, 1.4, 0.85);
  });
  for (const [x, z, seed] of [[-0.75, 3.85, 1], [-0.2, 4.85, 2]]) {
    for (let i = 0; i < 7; i++) {
      const turn = i * 0.9 + seed;
      b.add(['gold', 'terracotta', 'gold', 'olive'][(i + seed) % 4], lump(i + seed * 9, 1, 0.15).scale(0.19, 0.17, 0.19),
        x + Math.cos(turn) * 0.24, 0.72 + (i % 3) * 0.09, z + Math.sin(turn) * 0.24);
    }
  }
  return assemble(b, parts);
}

/** Bloc de pierre taillée, aux arêtes un peu abîmées. */
function ashlar(b, tile, [w, h, d], x, y, z, turn = 0) {
  b.at(x, y + h / 2, z, turn, () => {
    b.box(tile, [w, h, d]);
    b.box(tile, [w * 0.94, h * 1.05, d * 0.94]);
  });
}

/** Carrière : front de taille en gradins, chèvre de levage, blocs et chariot. */
function stone() {
  const { range } = random(53);
  const b = new Builder();
  // Gradins, du plus haut au fond jusqu'au sol, un bloc après l'autre.
  const steps = [
    { z: -5.4, height: 5.2, from: -5.6, to: 4.4, depth: 2.4 },
    { z: -3.4, height: 3.5, from: -6.6, to: 3.3, depth: 2.1 },
    { z: -1.6, height: 1.8, from: -7, to: 0.6, depth: 1.8 },
  ];
  steps.forEach(({ z, height, from, to, depth }, level) => {
    for (let x = from; x < to;) {
      const width = range(1.5, 2.3);
      const top = height + range(-0.35, 0.2);
      const rows = Math.max(1, Math.round(top / 1.25));
      for (let row = 0; row < rows; row++) {
        b.box(STONES[(row * 2 + level + Math.round(x * 3) + 30) % 5],
          [width - 0.05, top / rows - 0.05, depth + range(-0.25, 0.1)],
          x + width / 2, (row + 0.5) * (top / rows), z + range(-0.08, 0.12), 0, range(-0.03, 0.03));
      }
      x += width;
    }
  });
  const cliff = new Plant(67);
  for (const [x, y, z, w, h, d] of [
    [-7.6, 0.8, -4.6, 2.4, 3.6, 2.6], [5.6, 1.2, -5, 2.4, 4.4, 2.6], [-3, 3.6, -7, 4.2, 3, 1.7],
    [3, 3.4, -7, 3.4, 3.2, 1.7], [6.4, 0.3, -2.4, 1.5, 1.7, 1.4], [-8, 0.2, -1.4, 1.2, 1.4, 1.2],
  ]) cliff.boulder('rock', [x, y, z], [w, h, d], 11);
  for (const [x, z, size] of [[-6.6, 1, 0.7], [-7.3, 2.2, 0.9], [6.6, 0.6, 0.8], [5.6, 4.6, 0.6], [-5.4, 4.6, 0.55], [1.2, 0.2, 0.55]]) {
    cliff.boulder('rock', [x, 0.1, z], [size, size * 0.7, size * 0.9], 8, 1);
  }
  // Chèvre : deux jambes, une poulie, et un bloc qui monte.
  const [apex, load] = [[2.4, 6.6, 0.6], [2.4, 2.7, 0.6]];
  for (const foot of [[0.9, 0, 2.3], [4.2, 0, 2.3], [2.6, 0, -2.2]]) b.beam('darkPlanks', foot, apex, 0.26);
  b.beam('planks', [1.35, 1.9, 1.8], [3.7, 1.9, 1.8], 0.18);
  b.cylinder('iron', [0.32, 0.32, 0.2, 10], 2.4, 6.1, 0.6, Math.PI / 2);
  b.line([2.4, 6, 0.6], [2.4, 3.9, 0.6], 0.05);
  for (const x of [-0.6, 0.6]) b.line([2.4, 3.9, 0.6], [2.4 + x, 3.35, 0.6], 0.045);
  ashlar(b, 'plaster', [1.5, 0.95, 1.05], load[0], load[1] - 0.45, load[2], 0.25);
  b.box('rope', [0.09, 1.06, 1.16], 1.95, 2.72, 0.68, 0, 0.25);
  b.box('rope', [0.09, 1.06, 1.16], 2.85, 2.72, 0.5, 0, 0.25);
  b.line([2.4, 6.1, 0.8], [3, 1.9, 1.8], 0.045);
  // Blocs prêts à partir.
  for (const [x, y, z, turn, tile] of [
    [-5.4, 0, 2.2, 0.1, 'plaster'], [-3.7, 0, 2.4, 0.05, 'whitePlaster'], [-4.6, 0.95, 2.3, 0.2, 'plaster'],
    [-5.1, 0, 3.7, -0.12, 'whitePlaster'], [4.9, 0, 2.8, 0.5, 'plaster'],
  ]) ashlar(b, tile, [1.55, 0.92, 1.15], x, y, z, turn);
  // Rouleaux sous un bloc, planche et chariot plein.
  for (let i = 0; i < 4; i++) b.cylinder('planks', [0.17, 0.17, 2, 7], -1.9 + i * 0.75, 0.17, 1.6, Math.PI / 2);
  ashlar(b, 'plaster', [2.1, 1.1, 1.3], -0.9, 0.34, 1.6);
  b.at(0.6, 0, 5, 0.35, () => {
    b.box('planks', [2.9, 0.2, 1.8], 0, 0.95, 0);
    for (const x of [-0.95, 0.95]) {
      for (const z of [-0.95, 0.95]) {
        b.cylinder('darkPlanks', [0.62, 0.62, 0.2, 12], x, 0.62, z, Math.PI / 2);
        b.cylinder('iron', [0.18, 0.18, 0.28, 8], x, 0.62, z, Math.PI / 2);
      }
    }
    for (const z of [-0.4, 0.4]) b.beam('darkPlanks', [1.4, 0.95, z], [3.3, 0.4, z * 0.7], 0.14);
    ashlar(b, 'plaster', [1.15, 0.8, 1.2], -0.75, 1.05, 0, 0.05);
    ashlar(b, 'whitePlaster', [1.1, 0.7, 1.1], 0.55, 1.05, 0, -0.08);
  });
  for (let i = 0; i < 16; i++) {
    b.add(STONES[i % 5], lump(400 + i, 0, 0.35).scale(range(0.16, 0.32), range(0.12, 0.22), range(0.16, 0.3)),
      range(-6.5, 5.5), 0.08, range(0.2, 5.6));
  }
  scaled(b, () => {
    barrel(b, 2.75, 0, 1.6, 0.95);
    // Masse et coins posés contre un bloc.
    b.tilted([-1.35, 0.4, 1.55], [-0.35, 0, 0.12], () => {
      b.box('planks', [0.05, 0.85, 0.05]);
      b.box('iron', [0.3, 0.13, 0.13], 0, 0.4, 0);
    });
  });
  const model = b.build();
  model.add(cliff.build());
  return model;
}

/** Tas d'épice moulue sur sa claie. */
function spiceTray(b, x, z, turn, tiles) {
  b.at(x, 0, z, turn, () => {
    for (const [a, c] of [[-1.5, -0.75], [1.5, -0.75], [-1.5, 0.75], [1.5, 0.75]]) b.cylinder('darkPlanks', [0.1, 0.12, 1.1, 5], a, 0.5, c);
    b.box('thatch', [3.4, 0.12, 1.9], 0, 1.05, 0);
    for (const side of [-1, 1]) b.box('planks', [3.5, 0.24, 0.12], 0, 1.12, side * 0.95);
    for (const side of [-1, 1]) b.box('planks', [0.12, 0.24, 1.9], side * 1.72, 1.12, 0);
    tiles.forEach((tile, i) => {
      b.add(tile, new THREE.ConeGeometry(0.5, 0.5, 9), -1.1 + i * 1.1, 1.34, 0);
      b.add(tile, new THREE.CylinderGeometry(0.52, 0.62, 0.1, 9), -1.1 + i * 1.1, 1.13, 0);
    });
  });
}

/** Buisson de piments rouges. */
export function pepperBush(parts, x, z, { range }, seed, size, color) {
  for (let k = 0; k < 3; k++) {
    parts.push({
      geometry: lump(seed + k, 1, 0.45).scale(0.56 * size, 0.5 * size, 0.56 * size)
        .translate(x + range(-0.25, 0.25) * size, (0.72 + k * 0.18) * size, z + range(-0.25, 0.25) * size),
      color, shade: (px, y) => 0.55 + (y / size) * 0.4,
    });
  }
  for (let k = 0; k < 9; k++) {
    const turn = range(0, 6.28);
    parts.push({
      geometry: new THREE.ConeGeometry(0.1 * size, 0.42 * size, 5).rotateX(Math.PI)
        .translate(x + Math.cos(turn) * 0.62 * size, range(0.6, 1.2) * size, z + Math.sin(turn) * 0.62 * size),
      color: '#d8331d', shade: () => 1.1,
    });
  }
}

/** Plantation : poivriers grimpants, piments rouges, claies où sèchent les épices. */
function spices() {
  const { range, next } = random(59);
  const parts = [];
  for (const [x, z, width, depth, rows] of [[-2.2, -4, 11.4, 5.4, 3], [4.6, 1.7, 5.4, 3.6, 2]]) {
    for (const piece of furrows(width, depth, rows, '#74452c')) parts.push({ ...piece, geometry: piece.geometry.translate(x, 0, z) });
  }
  // Poivriers : une colonne de feuilles autour d'un tuteur, grappes vertes et rouges.
  for (let row = 0; row < 3; row++) {
    for (let i = 0; i < 6; i++) {
      const [x, z] = [-7 + i * 1.92 + range(-0.15, 0.15), -5.8 + row * 1.8 + range(-0.1, 0.1)];
      const height = range(3.3, 4.1);
      parts.push({ geometry: new THREE.CylinderGeometry(0.09, 0.12, height + 0.5, 5).translate(x, height / 2 + 0.1, z), color: '#8a6a45', shade: () => 0.9 });
      for (let k = 0; k < 6; k++) {
        const y = 0.7 + (k / 5) * (height - 0.9);
        const size = 0.78 - k * 0.075;
        parts.push({
          geometry: lump(row * 90 + i * 9 + k, 1, 0.5).scale(size, 0.5, size).translate(x + range(-0.12, 0.12), y, z + range(-0.12, 0.12)),
          color: VINES[(i + k) % 3], shade: (px, py) => 0.55 + 0.13 * py + (py - y) * 0.45,
        });
      }
      for (let k = 0; k < 5; k++) {
        const turn = range(0, 6.28);
        const y = range(0.9, height - 0.6);
        parts.push({
          geometry: new THREE.CapsuleGeometry(0.1, 0.34, 1, 5).translate(x + Math.cos(turn) * 0.72, y, z + Math.sin(turn) * 0.72),
          color: next() < 0.6 ? '#c8321f' : '#e2a72e', shade: () => 1.05,
        });
      }
    }
  }
  for (let row = 0; row < 2; row++) {
    for (let i = 0; i < 4; i++) {
      pepperBush(parts, 2.6 + i * 1.32, 0.8 + row * 1.8, { range }, 700 + row * 20 + i * 4, 1, VINES[i % 3]);
    }
  }
  const b = new Builder();
  spiceTray(b, -5.2, 1.6, 0.12, ['terracotta', 'gold', 'redCloth']);
  spiceTray(b, -5, 4.4, -0.08, ['gold', 'brownCloth', 'terracotta']);
  // Sacs ouverts, pleins à ras bord.
  [[-1.6, 3.2, 'terracotta'], [-0.4, 3.7, 'gold'], [-1.5, 4.6, 'olive'], [-0.2, 5, 'redCloth']].forEach(([x, z, tile], i) => {
    b.cylinder('sack', [0.55, 0.62, 0.95, 9], x, 0.46, z);
    b.add('sack', new THREE.TorusGeometry(0.53, 0.11, 5, 10), x, 0.95, z, Math.PI / 2);
    b.add(tile, new THREE.SphereGeometry(0.52, 10, 5, 0, Math.PI * 2, 0, Math.PI / 2).scale(1, 0.6, 1), x, 0.93, z, 0, i);
  });
  scaled(b, () => {
    // Abri de palmes où l'on moud la récolte.
    b.at(1.35, 0, 2.15, -0.35, () => {
      for (const x of [-0.75, 0.75]) for (const z of [-0.6, 0.6]) b.cylinder('darkPlanks', [0.055, 0.07, 1.45, 6], x, 0.72, z);
      for (const side of [-1, 1]) b.box('darkPlanks', [1.7, 0.09, 0.09], 0, 1.42, side * 0.6);
      tieredRoof(b, 'thatch', [[1.15, 0.98, 1.36], [0.62, 0.5, 1.82], [0.02, 0, 2.2]]);
      b.cylinder('stone', [0.4, 0.46, 0.34, 10], 0, 0.17, 0);
      b.cylinder('stone', [0.3, 0.3, 0.14, 10], 0, 0.41, 0);
      b.beam('planks', [0.2, 0.52, 0], [0.55, 0.62, 0.2], 0.05);
    });
    crate(b, 2.45, 0, 2.15, 0.5, 0.25);
    crate(b, 2.5, 0, 1.6, 0.42, 0.7);
    scan(b, 'basket', 0.3, 0, 1.5, 0.4, 0.95);
  });
  return assemble(b, parts);
}

export const deposits = {
  deposit_gold: gold, deposit_furs: furs, deposit_food: food, deposit_stone: stone, deposit_spices: spices,
};

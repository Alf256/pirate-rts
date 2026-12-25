import * as THREE from 'three';
import { Builder } from './builder.js';
import { CROPS, VINES, assemble, corn, goldRock, pepperBush } from './deposits.js';
import { Plant } from './nature.js';
import { lump, random } from './shared.js';

/** Gisements avant les colons : la ressource pousse ou affleure, sans rien de bâti. */
const EARTH = '#7a5a3a';

/** Points au hasard dans un ovale, jamais trop près les uns des autres. */
function scatter({ range }, count, [width, depth], gap) {
  const points = [];
  for (let tries = 0; tries < 400 && points.length < count; tries++) {
    const [turn, out] = [range(0, Math.PI * 2), Math.sqrt(range(0, 1))];
    const point = [Math.cos(turn) * out * width, Math.sin(turn) * out * depth];
    if (points.every(([x, z]) => Math.hypot(point[0] - x, point[1] - z) > gap)) points.push(point);
  }
  return points;
}

/** Touffe d'herbes hautes, larges à la base et pointues. */
function tuft(parts, x, z, { range }, color) {
  for (let k = 0; k < 7; k++) {
    const height = range(0.9, 1.7);
    parts.push({
      geometry: new THREE.ConeGeometry(0.13, height, 3).translate(0, height / 2, 0)
        .rotateZ(range(0.1, 0.5)).rotateY((k / 7) * Math.PI * 2).translate(x, 0, z),
      color, shade: (px, y) => 0.55 + y * 0.4,
    });
  }
}

/** Terre fertile : maïs sauvage en bouquets, courges rampantes et herbes hautes. */
function food() {
  const hazard = random(83);
  const { range } = hazard;
  const parts = [];
  scatter(hazard, 26, [6.6, 5.4], 1.15).forEach(([x, z], i) => corn(parts, x, z, hazard, CROPS[i % 3]));
  scatter(hazard, 16, [7.4, 6.2], 1.5).forEach(([x, z], i) => {
    for (let k = 0; k < 3; k++) {
      parts.push({
        geometry: lump(820 + i * 3 + k, 1, 0.4).scale(0.6, 0.28, 0.6).translate(x + range(-0.5, 0.5), 0.2, z + range(-0.5, 0.5)),
        color: CROPS[(i + k) % 3], shade: (px, y) => 0.6 + y * 0.8,
      });
    }
    if (i % 3 === 0) {
      parts.push({
        geometry: new THREE.SphereGeometry(0.42, 9, 6).scale(1, 0.75, 1).translate(x, 0.34, z + 0.4),
        color: '#e8a13a', shade: (px, y) => 0.7 + y * 0.6,
      });
    }
  });
  scatter(hazard, 14, [7.8, 6.4], 1.4).forEach(([x, z]) => tuft(parts, x, z, hazard, '#a8b545'));
  return assemble(new Builder(), parts);
}

/** Buissons de piments et lianes de poivre, sans rang ni tuteur. */
function spices() {
  const hazard = random(89);
  const { range } = hazard;
  const parts = [];
  scatter(hazard, 17, [6.8, 5.6], 1.9).forEach(([x, z], i) => {
    const size = range(1.1, 1.7);
    pepperBush(parts, x, z, hazard, 900 + i * 5, size, VINES[i % 3]);
  });
  scatter(hazard, 14, [7.6, 6.2], 1.4).forEach(([x, z]) => tuft(parts, x, z, hazard, '#5d9138'));
  return assemble(new Builder(), parts);
}

/** Calcaire clair qui affleure, en bancs fendus, avec ses éboulis. */
function stone() {
  const hazard = random(97);
  const { range } = hazard;
  const rock = new Plant(101);
  for (const [x, y, z, ...radii] of [
    [-3.6, 1.1, -3.4, 3.4, 3.4, 2.4], [1.2, 1.7, -4.2, 3.6, 4.6, 2.6], [5, 0.8, -2.8, 2.5, 2.9, 2.2],
    [-0.6, 0.5, -0.6, 2.3, 1.9, 1.7], [-6.4, 0.4, -0.8, 1.8, 1.9, 1.6], [3.6, 0.3, 0.8, 1.7, 1.5, 1.4],
  ]) rock.boulder('rock', [x, y, z], radii, 12);
  const b = new Builder();
  scatter(hazard, 26, [7, 5.4], 1).forEach(([x, z], i) => {
    const size = range(0.35, 0.95);
    b.add(['plaster', 'ochrePlaster', 'whitePlaster'][i % 3], lump(980 + i, 0, 0.4).scale(size, size * 0.75, size * 0.9), x, size * 0.3, z + 1.2);
  });
  const model = b.build();
  model.add(rock.build());
  return model;
}

/** Rocher sombre où l'or brille à fleur de paroi. */
function gold() {
  const b = new Builder();
  const cliff = goldRock(b, random(43));
  const model = b.build();
  model.add(cliff.build());
  return model;
}

/** Terriers et bois mort au milieu des herbes : le troupeau vit autour. */
function furs() {
  const hazard = random(103);
  const parts = [];
  for (const [x, z, size, turn] of [[-2.6, -1.8, 1.7, 0.3], [2.2, -2.6, 1.4, -0.4], [0.6, 1.8, 1.2, 0.1]]) {
    parts.push({
      geometry: lump(Math.round(size * 700), 2, 0.2).scale(size, size * 0.55, size).translate(x, 0.05, z),
      color: EARTH, shade: (px, y) => 0.6 + y * 0.5,
    });
    parts.push({
      geometry: new THREE.SphereGeometry(size * 0.36, 9, 7).scale(1, 0.85, 0.5)
        .translate(x + Math.sin(turn) * size * 0.8, size * 0.24, z + Math.cos(turn) * size * 0.86),
      color: '#1f1610', shade: () => 1,
    });
  }
  scatter(hazard, 24, [6.4, 5.2], 1.2).forEach(([x, z], i) => tuft(parts, x, z, hazard, i % 2 ? '#b9a653' : '#93a348'));
  const b = new Builder();
  b.cylinder('darkPlanks', [0.34, 0.42, 4.2, 9], 3.6, 0.36, 2.6, Math.PI / 2, 0, 0.5);
  b.cylinder('darkPlanks', [0.2, 0.26, 2.6, 7], -4.4, 0.24, 2.2, Math.PI / 2, 0, -0.7);
  return assemble(b, parts);
}

export const wildDeposits = {
  wild_gold: gold, wild_furs: furs, wild_food: food, wild_stone: stone, wild_spices: spices,
};

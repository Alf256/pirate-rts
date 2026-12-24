import * as THREE from 'three';
import { Builder, clothRegion, fitUv, hullRegion } from './builder.js';

const LENGTH = 6.4;
const BEAM = 0.95;
const KEEL = -0.7;
const SCALE = 1.35;

const STYLES = {
  english: { stern: 0.5, crew: ['redCloth', 'blueCloth', 'whiteCloth'] },
  french: { stern: 0.55, crew: ['blueCloth', 'whiteCloth', 'redCloth'] },
  spanish: { stern: 0.85, crew: ['redCloth', 'yellowCloth', 'whiteCloth'] },
  pirate: { stern: 0.5, crew: ['darkCloth', 'redCloth', 'yellowCloth'] },
};

/** `along` va de 0 (poupe) à 1 (proue), `up` de 0 (quille) à 1 (lisse). */
function shape(stern) {
  const width = (along) => BEAM * (along < 0.45
    ? 0.74 + 0.26 * Math.sin((along / 0.45) * (Math.PI / 2))
    : Math.max(0, 1 - ((along - 0.45) / 0.55) ** 2.6) ** 0.75);
  const top = (along) => 0.95 + 0.55 * (Math.abs(along - 0.42) / 0.5) ** 2.2
    + (along < 0.27 ? stern : 0) + (along > 0.8 ? 0.16 : 0);
  const x = (along, up) => -LENGTH / 2 + along * LENGTH
    + (along > 0.5 ? (up - 0.5) * (along - 0.5) * 1.5 : -up * (0.5 - along) * 0.45);
  const y = (along, up) => KEEL + up * (top(along) - KEEL);
  const z = (along, up) => width(along) * up ** 0.42 * (1 - 0.13 * Math.max(0, up - 0.6) / 0.4);
  return { width, top, x, y, z };
}

/** Surface définie par une grille de points et de coordonnées de texture. */
function grid(columns, rows, place) {
  const position = [];
  const uv = [];
  const index = [];
  for (let i = 0; i <= columns; i++) {
    for (let j = 0; j <= rows; j++) {
      const [point, texture] = place(i / columns, j / rows);
      position.push(...point);
      uv.push(...texture);
      if (i < columns && j < rows) {
        const a = i * (rows + 1) + j;
        const b = a + rows + 1;
        index.push(a, b, a + 1, b, b + 1, a + 1);
      }
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geometry.setIndex(index);
  geometry.computeVertexNormals();
  return geometry;
}

function addHull(b, faction, hull) {
  const paint = hullRegion(faction);
  for (const side of [1, -1]) {
    const flank = grid(30, 7, (u, v) => {
      const along = side > 0 ? u : 1 - u;
      return [[hull.x(along, v), hull.y(along, v), side * hull.z(along, v)], [along, 1 - v]];
    });
    b.raw('hulls', fitUv(flank, paint));
  }
  const transom = grid(4, 6, (u, v) => [
    [hull.x(0, v), hull.y(0, v), (u * 2 - 1) * hull.z(0, v)], [0.02 + u * 0.1, 1 - v],
  ]);
  b.raw('hulls', fitUv(transom, paint));
  for (const z of [-0.42, 0, 0.42]) {
    b.box('gold', [0.08, 0.34, 0.3], hull.x(0, 0.78) - 0.02, hull.y(0, 0.78), z);
    b.box('glass', [0.1, 0.24, 0.2], hull.x(0, 0.78) - 0.03, hull.y(0, 0.78), z);
  }
  b.box('gold', [0.12, 0.09, 1.5], hull.x(0, 0.95), hull.y(0, 0.95), 0);
  b.add('gold', new THREE.SphereGeometry(0.13, 6, 5), hull.x(0, 1) - 0.1, hull.top(0) + 0.45, 0);

  const deck = (from, to, drop) => b.add('planks', grid(10, 1, (u, v) => {
    const along = from + (to - from) * u;
    const height = hull.top(Math.min(along, to - 0.001)) - drop;
    return [[hull.x(along, 0.93), height, (1 - v * 2) * hull.width(along) * 0.86], [u, v]];
  }));
  deck(0.27, 0.985, 0.22);
  deck(0, 0.27, 0.16);
  b.box('darkPlanks', [0.08, 0.95, 1.5], hull.x(0.27, 0.9), hull.top(0.28) + 0.1, 0);
  for (const side of [-1, 1]) {
    for (let i = 0; i < 9; i++) {
      const along = 0.17 + i * 0.077;
      b.cylinder(
        'iron', [0.045, 0.06, 0.34, 5],
        hull.x(along, 0.6), hull.y(along, 0.6), side * (hull.z(along, 0.6) + 0.1), Math.PI / 2,
      );
    }
  }
}

function addSail(b, faction, [x, y], topWidth, bottomWidth, height, belly, marked) {
  const geometry = grid(6, 5, (u, v) => {
    const across = u - 0.5;
    const width = bottomWidth + (topWidth - bottomWidth) * v;
    const arch = Math.sin(Math.PI * u);
    const depth = arch ** 0.6 * Math.sin(Math.PI * Math.min(1, v * 0.92 + 0.04)) ** 0.7 * belly;
    return [
      [x + depth + 0.07, y + (v - 1) * height + arch * 0.13 * (1 - v), across * width], [u, 1 - v],
    ];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, marked ? 0 : 1)));
  b.cylinder('darkPlanks', [0.04, 0.04, topWidth + 0.3, 5], x, y + 0.02, 0, Math.PI / 2);
}

function addRigging(b, faction) {
  for (const [x, height, size] of [[-1.75, 4.3, 0.78], [0.15, 5.7, 1], [2, 4.9, 0.88]]) {
    b.cylinder('darkPlanks', [0.05, 0.1, height, 6], x, 0.7 + height / 2, 0);
    const top = 0.9 + height;
    addSail(b, faction, [x, top - 0.35], 1.35 * size, 1.85 * size, 1.25 * size, 0.42 * size, false);
    addSail(
      b, faction, [x, top - 0.35 - 1.38 * size],
      1.95 * size, 2.55 * size, 1.75 * size, 0.6 * size, true,
    );
    b.cylinder('darkPlanks', [0.27, 0.2, 0.16, 8], x, top - 0.35 - 1.3 * size, 0);
    for (const side of [-1, 1]) {
      for (const offset of [-0.5, 0.2]) {
        b.line([x + offset, 1.1, side * 0.86], [x, top - 1.55 * size, 0]);
      }
    }
  }
  b.line([0.15, 6.4, 0], [2, 5.6, 0]);
  b.line([-1.75, 5, 0], [0.15, 6.2, 0]);
  b.cylinder('darkPlanks', [0.035, 0.08, 2, 6], 3.95, 1.95, 0, 0, 0, -1.15);
  b.line([2, 5.5, 0], [4.8, 2.35, 0]);
  const jib = new THREE.BufferGeometry();
  jib.setAttribute('position', new THREE.Float32BufferAttribute(
    [2.25, 4.7, 0, 4.65, 2.4, 0, 2.75, 2.1, 0.32], 3,
  ));
  jib.setAttribute('uv', new THREE.Float32BufferAttribute([0.1, 0.05, 0.9, 0.8, 0.1, 0.8], 2));
  b.raw('cloth', fitUv(jib, clothRegion(faction, 1)));
}

function ship(faction) {
  const style = STYLES[faction];
  const b = new Builder();
  const hull = shape(style.stern);
  addHull(b, faction, hull);
  addRigging(b, faction);
  b.flag(faction, 0.15, 6.85, 0, 1.5, 0.95, Math.PI - 0.5);
  b.cylinder('darkPlanks', [0.03, 0.03, 1.5, 5], -3.35, hull.top(0) + 0.6, 0);
  b.flag(faction, -3.35, hull.top(0) + 1, 0, 1.15, 0.75, Math.PI - 0.35);
  const places = [[-2.6, 0.12], [-0.8, 0.4], [0.8, 0.45], [1.3, 0.5], [2.6, 0.9]];
  places.forEach(([x, along], i) => {
    const y = hull.top(along) - 0.2;
    const z = ((i % 2) - 0.5) * 0.7;
    b.cylinder(style.crew[i % 3], [0.07, 0.09, 0.36, 5], x, y + 0.18, z);
    b.add('skin', new THREE.SphereGeometry(0.08, 5, 4), x, y + 0.44, z);
  });
  return b.build(SCALE);
}

export const ships = Object.fromEntries(
  Object.keys(STYLES).map((faction) => [`ship_${faction}`, () => ship(faction)]),
);

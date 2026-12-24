import * as THREE from 'three';
import { Builder, clothRegion, fitUv } from './builder.js';
import { random } from './shared.js';

/** +X regarde la mer. Les cotes sont en mètres de maquette, multipliées par SCALE. */
export const SCALE = 1.2;
export const GROUND = 1.65;
const PIER = 1;

export const STYLES = {
  english: {
    ground: 'stone', wall: 'plaster', roof: 'redRoof', shutter: 'tealShutter', frame: true,
    tower: 'stone', banner: 'redCloth',
  },
  french: {
    ground: 'paleStone', wall: 'whitePlaster', roof: 'blueRoof', shutter: 'blueShutter',
    tower: 'paleStone', banner: 'blueCloth',
  },
  spanish: {
    ground: 'paleStone', wall: 'ochrePlaster', roof: 'orangeRoof', shutter: 'terracotta',
    tower: 'paleStone', banner: 'yellowCloth',
  },
  pirate: {
    ground: 'darkPlanks', wall: 'greyPlanks', roof: 'shingles', shutter: 'shadow', frame: true,
    tower: 'greyPlanks', banner: 'redCloth',
  },
};

export function gable(width, rise, depth) {
  const outline = new THREE.Shape([
    new THREE.Vector2(-depth / 2, 0), new THREE.Vector2(depth / 2, 0), new THREE.Vector2(0, rise),
  ]);
  return new THREE.ExtrudeGeometry(outline, { depth: width, bevelEnabled: false })
    .translate(0, 0, -width / 2).rotateY(Math.PI / 2);
}

/** Toit à quatre pans, avec un faîte de longueur `ridge`. */
function hip(width, depth, rise, ridge) {
  const [x, z, r] = [width / 2, depth / 2, ridge / 2];
  const [a, b, c, d] = [[-x, 0, z], [x, 0, z], [x, 0, -z], [-x, 0, -z]];
  const [e, f] = [[-r, rise, 0], [r, rise, 0]];
  const faces = [a, b, f, a, f, e, c, d, e, c, e, f, b, c, f, d, a, e];
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(faces.flat(), 3));
  geometry.computeVertexNormals();
  return geometry;
}

function walls(b, style, { w, h, d, doors = true }) {
  b.box('stone', [w + 0.14, 0.36, d + 0.14], 0, 0.1, 0);
  b.box(style.wall, [w, h, d], 0, h / 2 + 0.2, 0);
  if (style.frame) {
    for (const x of [-1, 1]) {
      for (const z of [-1, 1]) {
        b.box('darkPlanks', [0.14, h, 0.14], (x * w) / 2, h / 2 + 0.2, (z * d) / 2);
      }
    }
    for (const z of [-1, 1]) {
      b.box('darkPlanks', [w, 0.1, 0.08], 0, h * 0.56 + 0.2, z * (d / 2 + 0.01));
    }
  }
  const floors = h > 1.5 ? [0.28, 0.77] : [0.55];
  const front = (length, place) => {
    const count = Math.max(1, Math.round(length / 0.95));
    for (let i = 0; i < count; i++) {
      const along = -length / 2 + ((i + 0.5) * length) / count;
      for (const floor of floors) {
        if (doors && floor < 0.6 && i === count >> 1) place('darkPlanks', 0.42, 0.8, along, 0.6, 0.03);
        else {
          place('glass', 0.28, 0.38, along, h * floor + 0.22, 0.02);
          for (const side of [-1, 1]) {
            place(style.shutter, 0.12, 0.42, along + side * 0.21, h * floor + 0.22, 0.04);
          }
        }
      }
    }
  };
  for (const side of [-1, 1]) {
    front(w, (tile, a, height, along, y, out) =>
      b.box(tile, [a, height, 0.06], along, y, side * (d / 2 + out)));
    front(d, (tile, a, height, along, y, out) =>
      b.box(tile, [0.06, height, a], side * (w / 2 + out), y, along));
  }
}

export function house(b, style, place, size, { chimney = true, hipped = false } = {}) {
  b.at(place[0], GROUND, place[1], place[2] ?? 0, () => {
    const { w, h, d } = size;
    walls(b, style, size);
    const rise = d * (hipped ? 0.38 : 0.52);
    if (hipped) {
      b.add(style.roof, hip(w + 0.5, d + 0.5, rise, Math.max(w - d, 0)), 0, h + 0.18, 0);
    } else {
      b.add(style.wall, gable(w - 0.02, rise, d), 0, h + 0.2, 0);
      const slope = Math.atan2(rise, d / 2);
      const length = Math.hypot(rise, d / 2) + 0.32;
      for (const side of [-1, 1]) {
        b.box(
          style.roof, [w + 0.5, 0.12, length],
          0, h + 0.17 + rise / 2, side * (d / 4 + 0.07), side * slope,
        );
      }
      b.cylinder(style.roof, [0.09, 0.09, w + 0.52, 5], 0, h + 0.24 + rise, 0, 0, 0, Math.PI / 2);
    }
    if (chimney) b.box('stone', [0.34, 0.9, 0.34], w * 0.28, h + rise, -d * 0.12);
  });
}

function battlements(b, tile, radius, y, square) {
  if (square) {
    for (const side of [-1, 1]) {
      for (const step of [-1, 0, 1]) {
        b.box(tile, [0.42, 0.42, 0.3], step * radius * 0.86, y, side * radius);
        b.box(tile, [0.3, 0.42, 0.42], side * radius, y, step * radius * 0.86);
      }
    }
    return;
  }
  for (let i = 0; i < 9; i++) {
    const angle = (i / 9) * Math.PI * 2;
    b.box(tile, [0.38, 0.42, 0.28], Math.cos(angle) * radius, y, Math.sin(angle) * radius, 0,
      Math.PI / 2 - angle);
  }
}

function mast(b, faction, y) {
  b.cylinder('darkPlanks', [0.06, 0.08, 3, 6], 0, y + 1.5, 0);
  b.flag(faction, 0, y + 2.4, 0, 2.3, 1.45, -Math.PI / 4);
}

/** Tour de guet, son pavillon et ses canons. */
export function tower(b, faction, style, [x, z], square) {
  b.at(x, GROUND - 0.1, z, 0, () => {
    const radius = 1.25;
    const height = 3.4;
    if (square) {
      b.box(style.tower, [radius * 2.1, height, radius * 2.1], 0, height / 2, 0);
      b.box(style.tower, [radius * 2.3, 0.3, radius * 2.3], 0, height, 0);
    } else {
      b.cylinder(style.tower, [radius, radius * 1.18, height, 14], 0, height / 2, 0);
      b.cylinder(style.tower, [radius * 1.18, radius, 0.32, 14], 0, height, 0);
    }
    battlements(b, style.tower, radius * 1.05, height + 0.32, square);
    for (const side of [-1, 1]) {
      b.box(style.banner, [0.06, 1.5, 0.6], radius * 1.1, height * 0.62, side * 0.6);
      b.box(style.banner, [0.6, 1.5, 0.06], side * 0.6, height * 0.62, radius * 1.1);
      b.cylinder('iron', [0.1, 0.14, 1, 6], radius, height + 0.3, side * 0.55, 0, 0, Math.PI / 2);
    }
    mast(b, faction, height);
  });
}

export function crate(b, x, y, z, size, turn) {
  b.box('planks', [size, size, size], x, y + size / 2, z, 0, turn);
}

export function barrel(b, x, y, z) {
  b.cylinder('planks', [0.2, 0.2, 0.52, 8], x, y + 0.26, z);
  for (const height of [0.12, 0.4]) b.cylinder('iron', [0.215, 0.215, 0.06, 8], x, y + height, z);
}

function pier(b) {
  const { range } = random(17);
  for (let i = 0; i < 13; i++) {
    b.box('planks', [0.38, 0.12, 1.9], 1.9 + i * 0.4, PIER + range(-0.02, 0.02), 0, 0, range(-0.02, 0.02));
  }
  for (let i = 0; i < 6; i++) {
    b.box('planks', [1.5, 0.12, 0.38], 6.2, PIER + range(-0.02, 0.02), 1.1 + i * 0.4);
  }
  for (const [x, z] of [[2.4, 0.95], [2.4, -0.95], [4.4, 0.95], [4.4, -0.95], [6.9, -0.95],
    [5.5, 1.6], [5.5, 3.4], [6.9, 3.4]]) {
    b.cylinder('darkPlanks', [0.11, 0.13, 3.2, 6], x, -0.2, z);
  }
  for (let i = 0; i < 3; i++) b.box('planks', [0.34, 0.14, 1.6], 1.5 + i * 0.2, GROUND - 0.1 - i * 0.2, 0);
  barrel(b, 6.6, PIER, 2.9);
  barrel(b, 3.2, PIER, -0.65);
  crate(b, 5.9, PIER, 3, 0.42, 0.4);
}

function crane(b) {
  b.cylinder('darkPlanks', [0.1, 0.13, 2.4, 6], 1.1, GROUND + 1.2, -1.9);
  b.cylinder('darkPlanks', [0.07, 0.09, 2.4, 6], 1.9, GROUND + 2.2, -1.9, 0, 0, -1.1);
  b.line([2.95, GROUND + 2.7, -1.9], [2.95, GROUND + 1, -1.9], 0.02);
  crate(b, 2.95, GROUND + 0.5, -1.9, 0.5, 0.3);
}

function awning(b, faction, x, z) {
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.04, 0.04, 1.1, 4], x + 0.45, GROUND + 0.55, z + side * 0.7);
  }
  const cover = new THREE.PlaneGeometry(1.5, 1.2).rotateX(-Math.PI / 2).rotateY(Math.PI / 2);
  b.raw('cloth', fitUv(cover, clothRegion(faction, 1)).applyMatrix4(
    new THREE.Matrix4().makeRotationZ(-0.25).setPosition(x, GROUND + 1.25, z),
  ));
  crate(b, x, GROUND, z - 0.35, 0.4, 0.2);
  crate(b, x, GROUND, z + 0.3, 0.34, 0.7);
}

const quarters = {
  english(b, style) {
    house(b, style, [-4.3, 0.2, Math.PI / 2], { w: 3.8, h: 2.1, d: 2.3 });
    house(b, style, [-3, -1.3], { w: 2.4, h: 2.1, d: 1.7 }, { chimney: false });
    house(b, style, [-4.4, 4, 0.05], { w: 2.4, h: 1.3, d: 1.8 });
    house(b, style, [-0.6, 4, Math.PI / 2], { w: 2.6, h: 1.1, d: 2 }, { chimney: false });
    tower(b, 'english', style, [-3.6, -4], true);
  },
  french(b, style) {
    const hipped = { hipped: true };
    house(b, style, [-4.4, 0.4, Math.PI / 2], { w: 5.6, h: 1.9, d: 1.9 }, hipped);
    house(b, style, [-3.9, 0.4], { w: 2, h: 2.7, d: 2 }, { hipped: true, chimney: false });
    b.at(-3.9, GROUND + 3.6, 0.4, 0, () => {
      b.cylinder('whitePlaster', [0.42, 0.42, 0.6, 8], 0, 0, 0);
      b.add('blueRoof', new THREE.SphereGeometry(0.52, 10, 5, 0, Math.PI * 2, 0, Math.PI / 2), 0, 0.28, 0);
      b.cylinder('gold', [0.02, 0.05, 0.6, 5], 0, 1, 0);
    });
    house(b, style, [-0.7, 4, Math.PI / 2], { w: 2.6, h: 1.1, d: 1.9 }, { chimney: false });
    tower(b, 'french', style, [-3.6, -4.1], false);
  },
  spanish(b, style) {
    const plain = { hipped: true, chimney: false };
    house(b, style, [-4.5, 2.4, Math.PI / 2], { w: 4.4, h: 1.9, d: 2 }, plain);
    // Arcades face à la mer.
    b.at(-1.4, GROUND, 3.6, Math.PI / 2, () => {
      const w = 3.6;
      b.box('ochrePlaster', [w, 1.3, 1.9], 0, 0.75, 0);
      b.add('orangeRoof', hip(w + 0.5, 2.4, 0.8, w - 1.9), 0, 1.38, 0);
      for (const side of [-1, 1]) {
        for (let i = 0; i < 4; i++) {
          const x = -w / 2 + (i + 0.5) * (w / 4);
          b.box('shadow', [0.52, 0.6, 0.05], x, 0.42, side * 0.94);
          b.cylinder('shadow', [0.26, 0.26, 0.05, 10], x, 0.72, side * 0.94, Math.PI / 2);
        }
      }
    });
    // Clocher.
    b.at(-4.4, GROUND, -1, 0, () => {
      b.box('ochrePlaster', [1.3, 3.4, 1.3], 0, 1.7, 0);
      for (const y of [2.75]) {
        b.box('shadow', [0.4, 0.7, 1.34], 0, y, 0);
        b.box('shadow', [1.34, 0.7, 0.4], 0, y, 0);
      }
      b.box('paleStone', [1.5, 0.16, 1.5], 0, 3.4, 0);
      b.add('orangeRoof', new THREE.SphereGeometry(0.66, 10, 5, 0, Math.PI * 2, 0, Math.PI / 2), 0, 3.46, 0);
      b.cylinder('gold', [0.02, 0.05, 0.6, 5], 0, 4.3, 0);
    });
    tower(b, 'spanish', style, [-2.6, -4.1], true);
  },
  pirate(b, style) {
    house(b, style, [-4.2, 0.6, Math.PI / 2 + 0.06], { w: 3.4, h: 1.9, d: 2.2 }, { chimney: false });
    house(b, style, [-4.1, 4, -0.1], { w: 2.3, h: 1.2, d: 1.8 }, { chimney: false });
    house(b, style, [-0.7, 3.8, Math.PI / 2 - 0.08], { w: 2.8, h: 1.1, d: 2.1 }, { chimney: false });
    // Tour de guet sur pilotis.
    b.at(-3.4, GROUND, -3.9, 0.1, () => {
      for (const x of [-1, 1]) {
        for (const z of [-1, 1]) {
          b.cylinder('darkPlanks', [0.1, 0.13, 3.6, 5], x * 0.95, 1.8, z * 0.95, z * 0.07, 0, -x * 0.07);
        }
      }
      for (const side of [-1, 1]) {
        b.box('darkPlanks', [0.1, 2.9, 0.1], side * 0.95, 1.5, 0, 0.65);
        b.box('darkPlanks', [0.1, 2.9, 0.1], 0, 1.5, side * 0.95, 0, 0, 0.65);
      }
      b.box('greyPlanks', [2.4, 0.15, 2.4], 0, 3.3, 0);
      for (const side of [-1, 1]) {
        b.box('greyPlanks', [2.4, 0.55, 0.08], 0, 3.6, side * 1.16);
        b.box('greyPlanks', [0.08, 0.55, 2.4], side * 1.16, 3.6, 0);
        for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.06, 0.06, 1.3, 4], side * 1.05, 4, z * 1.05);
      }
      b.add('shingles', hip(2.9, 2.9, 0.9, 0), 0, 4.6, 0);
      mast(b, 'pirate', 5.2);
    });
    // Palissade du côté des terres.
    const { range } = random(23);
    for (let i = 0; i < 26; i++) {
      const height = range(1.5, 2);
      const z = -5.4 + i * 0.43;
      b.cylinder('greyPlanks', [0.17, 0.19, height, 5], -6, GROUND + height / 2 - 0.2, z);
      b.cylinder('greyPlanks', [0, 0.17, 0.35, 5], -6, GROUND + height - 0.03, z);
    }
  },
};

function port(faction) {
  const style = STYLES[faction];
  const b = new Builder();
  b.box(style.ground, [8, 4.6, 11.4], -2.3, GROUND - 2.3, 0);
  b.box('sand', [7.7, 0.04, 11.1], -2.3, GROUND + 0.01, 0);
  for (let i = -5; i < 6; i++) {
    b.cylinder('darkPlanks', [0.12, 0.12, 2, 6], 1.75, GROUND - 0.8, i * 1.05);
  }
  quarters[faction](b, style);
  pier(b);
  crane(b);
  awning(b, faction, 0.2, -3.6);
  for (const [x, z] of [[-1.4, -1.7], [-1.9, -1.4], [0.9, 1.2]]) barrel(b, x, GROUND, z);
  return b.build(SCALE);
}

/** Campement d'un emplacement encore libre. */
function portSite() {
  const b = new Builder();
  const { range } = random(31);
  for (let i = 0; i < 9; i++) {
    const width = 2 * Math.sqrt(9 - ((i - 4) * 0.7) ** 2);
    b.box('planks', [0.68, 0.2, width], (i - 4) * 0.7, 0.95 + range(-0.03, 0.03), 0);
  }
  for (let i = 0; i < 8; i++) {
    const angle = (i / 8) * Math.PI * 2;
    b.cylinder('darkPlanks', [0.12, 0.14, 2.6, 6], Math.cos(angle) * 2.8, 0.1, Math.sin(angle) * 2.8);
  }
  b.add('whiteCloth', gable(1.9, 1.1, 1.6), -1.2, 1.05, -1);
  crate(b, 0.9, 1.05, 1.4, 0.55, 0.3);
  crate(b, 1.5, 1.05, 0.9, 0.42, 0.8);
  barrel(b, -0.2, 1.05, 1.9);
  b.cylinder('darkPlanks', [0.08, 0.12, 6, 6], 0, 4, 0);
  b.box('whiteCloth', [2.4, 1.4, 0.08], 0.85, 6.1, -0.85, 0, Math.PI / 4);
  return b.build(SCALE);
}

export const ports = {
  ...Object.fromEntries(
    Object.keys(STYLES).map((faction) => [`port_${faction}`, () => port(faction)]),
  ),
  port_site: portSite,
};

import * as THREE from 'three';
import { FOLIAGE, FOLIAGE_HEIGHT, FOLIAGE_WIDTH } from './foliage.js';
import { random } from './shared.js';
import { CLIFF_PANELS, WILD_SHAPES } from './wilds.js';

const UP = new THREE.Vector3(0, 1, 0);
/** Marge en pixels, pour ne pas déborder sur le dessin voisin. */
const INSET = 5;

/** Plantes et rochers en unités de carte. Tout partage l'image `foliage.webp`. */
export class Plant {
  /** `isFar` : silhouette simplifiée, pour la vue de loin. */
  constructor(seed, isFar = false) {
    Object.assign(this, random(seed));
    this.isFar = isFar;
    this.position = [];
    this.normal = [];
    this.uv = [];
    // Pour chaque point : part du balancement au vent, puis lumière reçue.
    this.traits = [];
    /** Champs : quand chaque point est récolté, puis ce qu'il reste de sa hauteur une fois coupé. */
    this.harvest = null;
    this.reaped = [];
  }

  vertex(point, normal, [u, v], tile, sway, light) {
    const [x, y, w, h] = FOLIAGE[tile];
    this.position.push(point.x, point.y, point.z);
    this.normal.push(normal.x, normal.y, normal.z);
    this.uv.push(
      (x + INSET + u * (w - 2 * INSET)) / FOLIAGE_WIDTH,
      (y + INSET + v * (h - 2 * INSET)) / FOLIAGE_HEIGHT,
    );
    this.traits.push(sway, light);
    if (this.harvest) this.reaped.push(...this.harvest, 0);
  }

  /** Surface à partir d'une grille de points { at, normal, uv, sway, light }. */
  grid(tile, rows) {
    for (let i = 0; i + 1 < rows.length; i++) {
      for (let k = 0; k + 1 < rows[i].length; k++) {
        const [a, b, c, d] = [rows[i][k], rows[i][k + 1], rows[i + 1][k], rows[i + 1][k + 1]];
        for (const p of [a, c, b, b, c, d]) this.vertex(p.at, p.normal, p.uv, tile, p.sway, p.light);
      }
    }
  }

  /** Tronc ou branche le long d'une courbe, de `from` à `to` de rayon. */
  tube(tile, points, from, to, { sides = 6, steps = 5, sway = 0.2, repeat = 1 } = {}) {
    if (this.isFar) [sides, steps] = [3, 2];
    const curve = new THREE.CatmullRomCurve3(points.map((p) => new THREE.Vector3(...p)));
    const rows = [];
    for (let i = 0; i <= steps; i++) {
      const along = i / steps;
      const center = curve.getPoint(along);
      const axis = curve.getTangent(along);
      const side = new THREE.Vector3(0, 0, 1).cross(axis).normalize();
      const front = axis.clone().cross(side);
      const radius = from + (to - from) * along;
      rows.push(Array.from({ length: sides + 1 }, (_, k) => {
        const angle = (k / sides) * Math.PI * 2;
        const normal = side.clone().multiplyScalar(Math.cos(angle)).addScaledVector(front, Math.sin(angle));
        return {
          at: center.clone().addScaledVector(normal, radius), normal,
          uv: [k / sides, 1 - ((along * repeat) % 1.0001)], sway: sway * along, light: 0.65 + 0.35 * along,
        };
      }));
    }
    this.grid(tile, rows);
  }

  /** Bouquets posés sur un feuillage en forme d'œuf, éclairés comme une boule. */
  crown(tile, center, radii, count, size, { floor = -0.35, sway = 1, flat = 0.7 } = {}) {
    const middle = new THREE.Vector3(...center);
    const radius = new THREE.Vector3(...radii);
    if (this.isFar) [count, size] = [Math.ceil(count * 0.3), size * 1.55];
    for (let i = 0; i < count; i++) {
      const height = 1 - ((i + 0.5) / count) * (1 - floor);
      const angle = i * 2.39996 + this.range(-0.3, 0.3);
      const ring = Math.sqrt(1 - height * height);
      const outward = new THREE.Vector3(Math.cos(angle) * ring, height, Math.sin(angle) * ring);
      const at = middle.clone().add(outward.clone().multiply(radius).multiplyScalar(this.range(0.68, 0.95)));
      this.bunch(tile, at, outward, { middle, radius, size, sway, flat });
    }
  }

  /** Bouquet plat tourné vers `outward`, éclairé comme un morceau de la boule de centre `middle`. */
  bunch(tile, at, outward, { middle, radius, size, sway = 1, flat = 0.7 }) {
    const facing = outward.clone().addScaledVector(UP, flat).normalize();
    const right = new THREE.Vector3().crossVectors(UP, facing).normalize();
    if (!right.lengthSq()) right.set(1, 0, 0);
    const up = facing.clone().cross(right);
    const turn = this.range(0, Math.PI * 2);
    const half = (size * this.range(0.8, 1.2)) / 2;
    const corner = (x, y) => {
      const spread = right.clone().multiplyScalar(Math.cos(turn) * x - Math.sin(turn) * y)
        .addScaledVector(up, Math.sin(turn) * x + Math.cos(turn) * y);
      const point = at.clone().addScaledVector(spread, half);
      const normal = point.clone().sub(middle).divide(radius).normalize()
        .addScaledVector(UP, 0.35).normalize();
      const light = THREE.MathUtils.clamp(0.62 + 0.38 * (point.y - middle.y) / radius.y, 0.35, 1);
      return { at: point, normal, uv: [(x + 1) / 2, (1 - y) / 2], sway, light };
    };
    this.grid(tile, [[corner(-1, 1), corner(1, 1)], [corner(-1, -1), corner(1, -1)]]);
  }

  /** Longue feuille pliée le long de sa nervure, qui monte puis retombe. */
  frond(tile, base, angle, { length, width, rise, drop, fold = 0.35, steps = 5, light = 1 }) {
    if (this.isFar) steps = 2;
    const ahead = new THREE.Vector3(Math.cos(angle), 0, Math.sin(angle));
    const across = new THREE.Vector3(-ahead.z, 0, ahead.x);
    const rows = [];
    for (let i = 0; i <= steps; i++) {
      const along = i / steps;
      const spine = new THREE.Vector3(...base).addScaledVector(ahead, length * along * (1 - 0.18 * drop * along))
        .addScaledVector(UP, length * (rise * along - drop * along * along));
      const slope = rise - 2 * drop * along;
      const top = UP.clone().addScaledVector(ahead, -slope).normalize();
      rows.push([-1, 0, 1].map((side) => ({
        at: spine.clone().addScaledVector(across, side * width / 2)
          .addScaledVector(UP, -Math.abs(side) * width * fold),
        normal: top.clone().addScaledVector(across, side * 0.5).normalize(),
        uv: [along, (side + 1) / 2], sway: 0.3 + along, light: light * (0.55 + 0.45 * Math.min(1, along * 2.5)),
      })));
    }
    this.grid(tile, rows);
  }

  /** Touffes plantées droites, en croix. */
  tufts(tile, count, size, height, spread = 0.25, sun = 1) {
    for (let i = 0; i < count; i++) {
      const angle = (i / count) * Math.PI + this.range(-0.2, 0.2);
      const right = new THREE.Vector3(Math.cos(angle), 0, Math.sin(angle)).multiplyScalar(size / 2);
      const foot = new THREE.Vector3(this.range(-spread, spread) * size, 0, this.range(-spread, spread) * size);
      const corner = (x, y) => ({
        at: foot.clone().addScaledVector(right, x).addScaledVector(UP, y * height),
        normal: UP, uv: [(x + 1) / 2, 1 - y], sway: y, light: 0.5 + (sun - 0.5) * y,
      });
      this.grid(tile, [[corner(-1, 1), corner(1, 1)], [corner(-1, 0), corner(1, 0)]]);
    }
  }

  /** Liane qui pend sous une branche. */
  liana([x, y, z], length, angle) {
    if (this.isFar) return;
    const across = new THREE.Vector3(Math.cos(angle), 0, Math.sin(angle)).multiplyScalar(length * 0.13);
    const normal = new THREE.Vector3(-across.z, 0.6, across.x).normalize();
    const rows = [0, 0.5, 1].map((along) => [-1, 1].map((side) => ({
      at: new THREE.Vector3(x, y - length * along, z).addScaledVector(across, side),
      normal, uv: [along, (side + 1) / 2], sway: 0.6 + along, light: 0.75,
    })));
    this.grid('liana', rows);
  }

  /** Rocher : une boule dont des plans ont tranché les bords. */
  boulder(tile, center, radii, cuts, detail = 2) {
    if (this.isFar) detail = 0;
    const source = new THREE.IcosahedronGeometry(1, detail).attributes.position;
    const planes = Array.from({ length: cuts }, () => ({
      normal: new THREE.Vector3(this.range(-1, 1), this.range(-0.5, 1), this.range(-1, 1)).normalize(),
      limit: this.range(0.55, 0.85),
    }));
    const points = [];
    for (let i = 0; i < source.count; i++) {
      const point = new THREE.Vector3().fromBufferAttribute(source, i);
      for (const { normal, limit } of planes) {
        const over = point.dot(normal) - limit;
        if (over > 0) point.addScaledVector(normal, -over);
      }
      points.push(point.multiply(new THREE.Vector3(...radii)));
    }
    const triangle = new THREE.Triangle();
    const size = Math.max(...radii) * 2;
    for (let i = 0; i < points.length; i += 3) {
      const corners = points.slice(i, i + 3);
      const face = triangle.set(...corners).getNormal(new THREE.Vector3());
      const [ax, ay, az] = face.toArray().map(Math.abs);
      for (const point of corners) {
        const [u, v] = ay > ax && ay > az ? [point.x, point.z] : ax > az ? [point.z, -point.y] : [point.x, -point.y];
        const soft = face.clone().multiplyScalar(2).add(point.clone().normalize()).normalize();
        this.vertex(
          point.clone().add(new THREE.Vector3(...center)), soft, [0.5 + u / size, 0.5 + v / size], tile, 0,
          0.72 + 0.28 * THREE.MathUtils.clamp(point.y / radii[1], -1, 1),
        );
      }
    }
  }

  /**
   * Modèle libre en deux versions, de près et de loin. `sway` : balancement au
   * sommet. Le pied d'une plante reste dans l'ombre.
   */
  scan(tile, versions, { size = 1, at = [0, 0, 0], turn = 0, sway = 0, low = 1 } = {}) {
    const geometry = versions[Number(this.isFar)].clone().rotateY(turn);
    geometry.scale(...(Array.isArray(size) ? size : [size, size, size])).computeBoundingBox();
    const { max } = geometry.boundingBox;
    const { position, normal, uv } = geometry.attributes;
    const [x, y, w, h] = FOLIAGE[tile];
    for (let i = 0; i < position.count; i++) {
      const height = THREE.MathUtils.clamp(position.getY(i) / max.y, 0, 1);
      this.position.push(position.getX(i) + at[0], position.getY(i) + at[1], position.getZ(i) + at[2]);
      this.normal.push(normal.getX(i), normal.getY(i), normal.getZ(i));
      this.uv.push((x + uv.getX(i) * w) / FOLIAGE_WIDTH, (y + uv.getY(i) * h) / FOLIAGE_HEIGHT);
      this.traits.push(sway * height, low + (0.9 - low) * height);
    }
  }

  build() {
    const geometry = new THREE.BufferGeometry();
    const attribute = (values, size) => new THREE.Float32BufferAttribute(values, size);
    geometry.setAttribute('position', attribute(this.position, 3));
    geometry.setAttribute('normal', attribute(this.normal, 3));
    geometry.setAttribute('uv', attribute(this.uv, 2));
    geometry.setAttribute('uv1', attribute(this.traits, 2));
    if (this.harvest) geometry.setAttribute('color', attribute(this.reaped, 3));
    return new THREE.Mesh(geometry, new THREE.MeshStandardMaterial({ name: this.harvest ? 'crops' : 'foliage' }));
  }
}

const plant = (seed, draw) => (isFar) => {
  const p = new Plant(seed, isFar);
  draw(p);
  return p.build();
};

function palm(seed, height, lean) {
  return plant(seed, (p) => {
    const top = [lean, height, lean * 0.2];
    p.tube('palmBark', [[0, -0.1, 0], [lean * 0.25, height * 0.45, 0], top], 0.085, 0.05,
      { steps: 6, sway: 0.35 });
    const count = p.isFar ? 8 : 13;
    for (let i = 0; i < count; i++) {
      const isYoung = i % 3 === 0;
      p.frond('palmFrond', top, (i / count) * Math.PI * 2 + p.range(-0.15, 0.15), {
        length: p.range(0.85, 1.05), width: p.isFar ? 0.42 : 0.3, rise: isYoung ? p.range(0.75, 0.95) : p.range(0.25, 0.5),
        drop: isYoung ? 0.75 : p.range(0.8, 1.05), light: isYoung ? 1.05 : 0.9,
      });
    }
    for (let i = 0; i < (p.isFar ? 0 : 3); i++) {
      const angle = i * 2.1;
      p.boulder('palmBark', [top[0] + Math.cos(angle) * 0.075, height - 0.07, top[2] + Math.sin(angle) * 0.075],
        [0.045, 0.05, 0.045], 0, 0);
    }
  });
}

/** Palmier royal : fût droit et clair, haut manchon vert, panache rond. */
const palmRoyal = plant(14, (p) => {
  const height = 2.15;
  p.tube('palmBark', [[0, -0.1, 0], [0.02, height * 0.5, 0.01], [0, height, 0]], 0.1, 0.062, { steps: 6, sway: 0.25, repeat: 2 });
  p.tube('bananaLeaf', [[0, height - 0.02, 0], [0, height + 0.17, 0], [0, height + 0.36, 0]], 0.066, 0.03, { steps: 2, sway: 0.3 });
  const count = p.isFar ? 9 : 17;
  for (let i = 0; i < count; i++) {
    const level = i / count;
    p.frond('royalFrond', [0, height + 0.3, 0], i * 2.4 + p.range(-0.15, 0.15), {
      length: p.range(0.72, 0.88), width: p.isFar ? 0.42 : 0.32, rise: 1.25 - level * 1.15, drop: 0.95 + level * 0.25,
      fold: 0.25, light: 1.1 - level * 0.3,
    });
  }
});

/** Trois cocotiers nés de la même souche, chacun penché de son côté. */
const palmCluster = plant(15, (p) => {
  for (const [angle, height, lean] of [[0.4, 1.6, 0.55], [2.6, 1.2, 0.6], [4.5, 0.85, 0.42]]) {
    const [x, z] = [Math.cos(angle) * lean, Math.sin(angle) * lean];
    const top = [x, height, z];
    p.tube('palmBark', [[x * 0.12, -0.1, z * 0.12], [x * 0.35, height * 0.5, z * 0.35], top], 0.062, 0.04,
      { sides: 5, steps: 4, sway: 0.35 });
    const count = p.isFar ? 6 : 10;
    for (let i = 0; i < count; i++) {
      const isYoung = i % 3 === 0;
      p.frond('palmFrond', top, (i / count) * Math.PI * 2 + angle + p.range(-0.2, 0.2), {
        length: p.range(0.62, 0.8), width: p.isFar ? 0.36 : 0.26, rise: isYoung ? 0.85 : p.range(0.25, 0.5),
        drop: isYoung ? 0.75 : p.range(0.8, 1.05), light: isYoung ? 1.05 : 0.9, steps: 4,
      });
    }
  }
});

/** Latanier : tronc court et feuilles rondes en éventail. */
const fanPalm = plant(16, (p) => {
  const height = 0.95;
  p.tube('palmBark', [[0, -0.1, 0], [0.05, height * 0.5, 0.02], [0.02, height, 0]], 0.085, 0.07, { sides: 6, steps: 3, sway: 0.2 });
  const count = p.isFar ? 8 : 16;
  for (let i = 0; i < count; i++) {
    const level = i / count;
    p.frond('fanLeaf', [0.02, height, 0], i * 2.4, {
      length: p.range(0.78, 0.92), width: p.range(0.62, 0.72), rise: 1.35 - level * 1.35, drop: 0.55 + level * 0.3,
      fold: 0.12, steps: 4, light: 1.12 - level * 0.35,
    });
  }
});

/** Géant de la forêt vierge : racines en contreforts, couronne étalée, lianes. */
const kapok = plant(41, (p) => {
  p.tube('bark', [[0, -0.2, 0], [0.04, 1.2, 0.02], [0, 2.5, 0.05]], 0.17, 0.1, { sides: 7, sway: 0.15, repeat: 2 });
  for (let i = 0; i < (p.isFar ? 0 : 5); i++) {
    const angle = i * 1.257 + 0.3;
    const [x, z] = [Math.cos(angle), Math.sin(angle)];
    p.tube('bark', [[x * 0.5, -0.12, z * 0.5], [x * 0.2, 0.2, z * 0.2], [x * 0.05, 0.75, z * 0.05]], 0.03, 0.08,
      { sides: 4, steps: 3, sway: 0 });
  }
  for (let i = 0; i < 5; i++) {
    const angle = i * 1.257;
    const [x, z] = [Math.cos(angle) * 0.85, Math.sin(angle) * 0.85];
    p.tube('bark', [[0, 2, 0], [x * 0.5, 2.35, z * 0.5], [x, 2.6, z]], 0.07, 0.03, { sides: 4, steps: 2 });
    p.crown('broadLeaves', [x, 2.72, z], [0.62, 0.36, 0.62], 9, 0.78, { floor: -0.1 });
    p.liana([x * 0.9, 2.5, z * 0.9], p.range(0.8, 1.4), angle + 1);
  }
  p.crown('broadLeaves', [0, 3, 0], [0.85, 0.42, 0.85], 16, 0.85, { floor: 0 });
});

const jungleTree = plant(17, (p) => {
  p.tube('bark', [[0, -0.15, 0], [0.06, 0.7, 0], [0, 1.4, 0]], 0.09, 0.05, { sides: 5, steps: 3 });
  p.crown('broadLeaves', [0, 1.7, 0], [0.62, 0.6, 0.62], 24, 0.66, { floor: -0.5 });
  p.crown('broadLeaves', [0.45, 1.35, 0.2], [0.36, 0.3, 0.36], 8, 0.5);
  p.liana([-0.35, 1.45, 0.3], 0.95, 0.4);
});

const fig = plant(23, (p) => {
  p.tube('bark', [[0, -0.15, 0], [-0.08, 0.5, 0.04], [0.05, 1.05, 0]], 0.12, 0.06, { sides: 5, steps: 3 });
  p.crown('largeLeaves', [0, 1.3, 0], [0.78, 0.55, 0.78], 26, 0.72, { floor: -0.4 });
  p.liana([0.5, 1.15, -0.3], 0.8, 2);
  p.liana([-0.2, 1.1, 0.6], 0.85, 0.8);
});

const mangrove = plant(29, (p) => {
  for (let i = 0; i < (p.isFar ? 3 : 8); i++) {
    const angle = i * (p.isFar ? 2.1 : 0.785) + p.range(-0.2, 0.2);
    const reach = p.range(0.35, 0.6);
    const [x, z] = [Math.cos(angle) * reach, Math.sin(angle) * reach];
    p.tube('bark', [[x, -0.45, z], [x * 0.75, 0.2, z * 0.75], [0, 0.5, 0]], 0.022, 0.032,
      { sides: 3, steps: 3, sway: 0 });
  }
  p.tube('bark', [[0, 0.42, 0], [0.05, 0.75, 0], [0, 1.05, 0]], 0.065, 0.04, { sides: 5, steps: 2 });
  p.crown('smallLeaves', [0, 1.12, 0], [0.72, 0.42, 0.72], 24, 0.62, { floor: -0.35 });
});

/** Arbre des savanes, couché par le vent en parasol. */
const acacia = plant(37, (p) => {
  p.tube('bark', [[0, -0.1, 0], [0.12, 0.45, 0], [0.05, 0.8, 0.05]], 0.07, 0.05, { sides: 5, steps: 3 });
  for (const [x, y, z, size] of [[0.45, 1.2, 0.1, 0.62], [-0.35, 1.3, 0.25, 0.55], [0.05, 1.38, -0.35, 0.6]]) {
    p.tube('bark', [[0.05, 0.75, 0.05], [x * 0.6, y * 0.82, z * 0.6], [x, y, z]], 0.04, 0.02, { sides: 4, steps: 2 });
    p.crown('smallLeaves', [x, y + 0.05, z], [size, 0.15, size], 11, 0.6, { floor: 0.05, flat: 1.6 });
  }
});

const banana = plant(43, (p) => {
  for (const [x, z, height] of [[0, 0, 0.5], [0.22, 0.12, 0.34]]) {
    p.tube('palmBark', [[x, -0.05, z], [x, height * 0.5, z], [x, height, z]], 0.05, 0.035, { sides: 5, steps: 1 });
    for (let i = 0; i < 7; i++) {
      p.frond('bananaLeaf', [x, height, z], i * 0.9 + z * 9, {
        length: p.range(0.55, 0.75) * (0.6 + height), width: 0.2, rise: p.range(0.7, 1.2), drop: 0.95, fold: 0.2,
        steps: 4,
      });
    }
  }
});

const fern = plant(47, (p) => p.scan('fernLeaf', WILD_SHAPES.fern, { size: 0.95, sway: 0.8, low: 0.45 }));
const anthurium = plant(49, (p) => p.scan('anthurium', WILD_SHAPES.anthurium, { size: 0.95, sway: 0.6, low: 0.45 }));
const calathea = plant(51, (p) => p.scan('calathea', WILD_SHAPES.calathea, { size: 1.05, sway: 0.6, low: 0.45 }));
/** Jeune pachira, haut comme un colon. */
const pachira = plant(53, (p) => {
  const [leaves, bark] = WILD_SHAPES.pachira;
  p.scan('pachira', leaves, { size: 0.85, sway: 0.9, low: 0.5 });
  p.scan('pachiraBark', bark, { size: 0.85, sway: 0.9, low: 0.5 });
});

/** Arbre des îles : son vrai tronc, et ses rameaux photographiés. */
const islandTree = plant(57, (p) => {
  const size = 0.6;
  const middle = new THREE.Vector3(0.1, 2.1, 0.9).multiplyScalar(size);
  p.scan('islandBark', WILD_SHAPES.treeBark, { size, sway: 0.25, low: 0.6 });
  for (const point of WILD_SHAPES.treeCrown.slice(0, p.isFar ? 16 : 60)) {
    const at = point.clone().multiplyScalar(size);
    p.bunch('islandClump', at, at.clone().sub(middle).normalize(), {
      middle, radius: new THREE.Vector3(1.4, 0.9, 1.4), size: p.isFar ? 0.95 : 0.6,
    });
  }
});

const shrub = (seed, tile, radii, count, size) => plant(seed, (p) => {
  p.crown(tile, [0, radii[1] * 0.55, 0], radii, count, size, { floor: -0.2, sway: 0.5 });
});

const agave = plant(59, (p) => p.tufts('succulent', 4, 0.42, 0.34, 0.03));
const grass = plant(61, (p) => p.tufts('grass', 4, 0.3, 0.22, 0.4));
const dryGrass = plant(67, (p) => p.tufts('dryGrass', 4, 0.36, 0.32, 0.4));

/** Détails du sol, semés par ground_cover.gd autour de la caméra. */
const herbs = plant(62, (p) => p.tufts('grass', 6, 0.34, 0.21, 0.95, 1.6));
const pebbles = plant(63, (p) => {
  for (let i = 0; i < 5; i++) {
    const size = p.range(0.035, 0.1);
    p.boulder('rock', [p.range(-0.35, 0.35), size * 0.25, p.range(-0.35, 0.35)],
      [size * p.range(0.9, 1.4), size * 0.6, size], 2, 0);
  }
});
const wildflowers = plant(64, (p) => {
  p.tufts('grass', 3, 0.3, 0.2, 0.7, 1.5);
  for (let i = 0; i < 4; i++) {
    const at = new THREE.Vector3(p.range(-0.22, 0.22), p.range(0.18, 0.27), p.range(-0.22, 0.22));
    p.bunch('flowers', at, UP.clone(), {
      middle: at.clone().addScaledVector(UP, -0.1), radius: new THREE.Vector3(0.2, 0.2, 0.2), size: 0.24, sway: 0.4,
    });
  }
});
/** Bois mort et feuilles tombées. */
const twigs = plant(65, (p) => {
  for (let i = 0; i < 3; i++) {
    const angle = i * 2.2 + p.range(-0.4, 0.4);
    const reach = p.range(0.2, 0.38);
    const [x, z] = [Math.cos(angle) * reach, Math.sin(angle) * reach];
    p.tube('bark', [[-x * 0.7, 0.02, -z * 0.5], [x * 0.2, 0.05, z * 0.1], [x, 0.03, z]], 0.022, 0.01,
      { sides: 3, steps: 2, sway: 0 });
  }
  for (let i = 0; i < 3; i++) {
    const at = new THREE.Vector3(p.range(-0.3, 0.3), 0.02, p.range(-0.3, 0.3));
    p.bunch('dryLeaves', at, UP.clone(), {
      middle: at.clone().addScaledVector(UP, -0.1), radius: new THREE.Vector3(0.2, 0.2, 0.2), size: 0.24, sway: 0,
    });
  }
});

const stone = (index, options) => (p) => p.scan('mossStones', WILD_SHAPES.stones[index], { low: 0.6, ...options });
const rock = plant(71, (p) => {
  stone(2, { size: 0.42 })(p);
  if (!p.isFar) stone(5, { size: 0.16, at: [0.5, -0.02, 0.22], turn: 1 })(p);
});
const mossyRock = plant(73, (p) => {
  stone(0, { size: [0.36, 0.42, 0.3], turn: 0.5 })(p);
  if (!p.isFar) stone(3, { size: 0.17, at: [-0.5, 0, 0.3], turn: 2 })(p);
});
/** Éperon rocheux des hauteurs. */
const crag = plant(79, (p) => {
  stone(3, { size: [0.5, 1.05, 0.5], at: [0, 0.2, 0] })(p);
  stone(4, { size: [0.34, 0.6, 0.34], at: [0.5, 0.1, 0.15], turn: 1.2 })(p);
  if (!p.isFar) stone(1, { size: 0.24, at: [-0.4, 0, 0.45], turn: 2.4 })(p);
});
/** Bloc posé sur la grève. */
const coastRock = plant(81, (p) => p.scan('coastRock', WILD_SHAPES.coast, { size: 0.34, at: [0, -0.03, 0], low: 0.7 }));
const driftwood = plant(85, (p) => p.scan('driftwood', WILD_SHAPES.trunk, { size: 0.3, at: [0, 0.05, 0], low: 0.6 }));
/** Pan de falaise d'une unité de haut, la paroi vers +X. */
const cliff = (index) => plant(87 + index, (p) => {
  p.scan('cliff', WILD_SHAPES.cliffs[index], { low: 0.55 });
});

const CLIFFS = Array.from({ length: CLIFF_PANELS }, (_, index) => `cliff_${index + 1}`);

const species = {
  palm: palm(11, 1.55, 0.35),
  palm_leaning: palm(13, 1.2, 0.85),
  palm_royal: palmRoyal,
  palm_cluster: palmCluster,
  fan_palm: fanPalm,
  kapok,
  jungle_tree: jungleTree,
  fig,
  mangrove,
  acacia,
  banana,
  fern,
  anthurium,
  calathea,
  pachira,
  island_tree: islandTree,
  bush: shrub(5, 'largeLeaves', [0.3, 0.24, 0.3], 10, 0.4),
  flower_bush: shrub(7, 'flowers', [0.32, 0.28, 0.32], 11, 0.42),
  dry_bush: shrub(9, 'dryLeaves', [0.32, 0.24, 0.32], 10, 0.4),
  agave,
  grass,
  dry_grass: dryGrass,
  herbs,
  pebbles,
  wildflowers,
  twigs,
  rock,
  mossy_rock: mossyRock,
  crag,
  coast_rock: coastRock,
  driftwood,
  ...Object.fromEntries(CLIFFS.map((name, index) => [name, cliff(index)])),
};

/** Les espèces hautes existent aussi en version lointaine ; les autres ne se voient pas de loin. */
const TALL = [
  'palm', 'palm_leaning', 'palm_royal', 'palm_cluster', 'fan_palm', 'kapok', 'jungle_tree', 'fig', 'island_tree', 'mangrove', 'acacia', 'rock', 'mossy_rock', 'crag',
  'coast_rock', 'driftwood', ...CLIFFS,
];

export const nature = Object.fromEntries([
  ...Object.entries(species).map(([name, draw]) => [name, () => draw(false)]),
  ...TALL.map((name) => [`${name}_far`, () => species[name](true)]),
]);

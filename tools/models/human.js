import * as THREE from 'three';
import { MeshoptSimplifier } from 'meshoptimizer';

/**
 * Corps humain de MakeHuman (CC0), mis en pose et mesuré pour qu'on l'habille. Repère
 * des personnages : un mètre de haut, l'avant vers +X, la gauche vers -Z.
 */
const FOLDER = '/node_modules/ara3d-data/assets';
const ARRAYS = { Uint8Array, Uint16Array, Uint32Array, Float32Array };

async function unpack(name) {
  const file = await fetch(`${FOLDER}/${name}.pack`);
  const bytes = await new Response(file.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  const start = 8 + new DataView(bytes).getUint32(4, true);
  const { meta, arrays } = JSON.parse(new TextDecoder().decode(new Uint8Array(bytes, 8, start - 8)));
  const read = ({ name: key, type, offset, length }) => {
    const Kind = ARRAYS[type];
    const from = start + offset;
    return [key, new Kind(bytes.slice(from, from + length * Kind.BYTES_PER_ELEMENT))];
  };
  return { meta, ...Object.fromEntries(arrays.map(read)) };
}

let source = null;
/** Corps de base et ses déformations, lus une seule fois. */
const load = () => (source ??= Promise.all([unpack('base'), unpack('targets'), MeshoptSimplifier.ready]));

/** Du sommet du crâne à la plante des pieds, chapeau non compris. */
const TALL = 0.95;
/** Un peu plus large et la tête un peu plus grosse qu'en vrai : il se lit de loin. */
const BREADTH = 1.12;
const HEAD_SIZE = 1.13;
const HAND_SIZE = 1.16;
/** Épaisseur des semelles. */
const SOLE = 0.012;

const vector = (values) => new THREE.Vector3(...values);
const lerp = (a, b, share) => a + (b - a) * share;
export const smooth = (from, to, value) => {
  const share = Math.min(Math.max((value - from) / (to - from), 0), 1);
  return share * share * (3 - 2 * share);
};

/** À quelle partie du corps appartient un os. */
const PARTS = [
  [/^(finger|metacarpal|wrist)/, 'hand'], [/^upperarm/, 'arm'], [/^lowerarm/, 'forearm'], [/^upperleg/, 'thigh'],
  [/^lowerleg/, 'shin'], [/^(foot|toe)/, 'foot'], [/^neck/, 'neck'],
  [/^(spine|clavicle|shoulder|breast|pelvis|root)/, 'torso'], [/./, 'head'],
];
const partOf = (bone) => PARTS.find(([pattern]) => pattern.test(bone))[1];
const sideOf = (bone) => ({ L: -1, R: 1 })[bone.split('.')[1]] ?? 0;

const ANGLES = 48;
/** Jour entre deux étoffes, pour qu'aucune ne traverse l'autre. */
const GAP = 0.0045;
/** Rayon d'une étoffe tendue autour de ces points, dans chaque direction du plan (u, v). */
function girth(points, center, u, v) {
  const reach = new Float32Array(ANGLES).fill(-Infinity);
  const gap = new THREE.Vector3();
  for (const point of points) {
    gap.copy(point).sub(center);
    const [a, b] = [gap.dot(u), gap.dot(v)];
    for (let i = 0; i < ANGLES; i++) {
      const angle = (i / ANGLES) * Math.PI * 2;
      reach[i] = Math.max(reach[i], a * Math.cos(angle) + b * Math.sin(angle));
    }
  }
  return Array.from({ length: ANGLES }, (_, i) => {
    let radius = Infinity;
    for (let k = -ANGLES / 5; k <= ANGLES / 5; k++) {
      const turn = Math.round(k);
      radius = Math.min(radius, reach[(i + turn + ANGLES) % ANGLES] / Math.cos((turn / ANGLES) * Math.PI * 2));
    }
    return radius;
  });
}

/** Lit un tour mesuré entre deux de ses directions. */
function around(ring, angle) {
  const place = (((angle / (Math.PI * 2)) % 1) + 1) % 1 * ANGLES;
  const low = Math.floor(place) % ANGLES;
  return lerp(ring[low], ring[(low + 1) % ANGLES], place - Math.floor(place));
}

/** Membre articulé : une ligne brisée, sa grosseur et un repère en tout point. `along` : 0 en haut, 0,5 au pli, 1 au bout. */
class Limb {
  constructor(joints, points, front) {
    this.joints = joints;
    this.front = front;
    this.points = points;
    this.places = points.map((point) => this.place(point));
    this.rings = Array.from({ length: 41 }, (_, i) => this.#measure(i / 40));
    this.undress();
  }

  undress() {
    this.worn = this.rings.map((ring) => ring.slice());
  }

  /** Retient l'épaisseur d'une étoffe : la suivante passera par-dessus. */
  wear(from, to, extra) {
    this.worn.forEach((ring, i) => {
      const along = i / (this.rings.length - 1);
      if (along < from - 0.02 || along > to + 0.02) return;
      const thick = extra((along - from) / (to - from));
      ring.forEach((worn, k) => { ring[k] = Math.max(worn, this.rings[i][k] + thick); });
    });
  }

  /** Avancée d'un point du corps le long du membre. */
  place(point) {
    const [a, b, c] = this.joints;
    const [first, second] = [[a, b], [b, c]].map(([from, to]) => {
      const step = to.clone().sub(from);
      const share = Math.min(Math.max(point.clone().sub(from).dot(step) / step.lengthSq(), 0), 1);
      return [point.distanceTo(from.clone().addScaledVector(step, share)), share];
    });
    return first[0] < second[0] ? first[1] / 2 : 0.5 + second[1] / 2;
  }

  /** Centre et axes du membre. Avant 0, il se prolonge dans le tronc. */
  frame(along) {
    const [a, b, c] = this.joints;
    const center = along < 0.5 ? a.clone().lerp(b, along * 2) : b.clone().lerp(c, along * 2 - 1);
    const down = b.clone().sub(a).normalize().lerp(c.clone().sub(b).normalize(), smooth(0.36, 0.64, along)).normalize();
    const u = this.front.clone().addScaledVector(down, -this.front.dot(down)).normalize();
    return { center, down, u, v: down.clone().cross(u) };
  }

  #measure(along) {
    const { center, u, v } = this.frame(along);
    for (let reach = 0.03; ; reach += 0.02) {
      const near = this.points.filter((_, i) => Math.abs(this.places[i] - along) < reach);
      if (near.length > 12 || reach > 0.4) return girth(near, center, u, v);
    }
  }

  /** Rayon à `extra` de la peau, ou juste au-dessus de ce qui est déjà porté ; `out` s'y ajoute. */
  radius(along, angle, extra, out) {
    const place = Math.min(Math.max(along, 0), 1) * (this.rings.length - 1);
    const low = Math.min(Math.floor(place), this.rings.length - 2);
    const read = (rings) => lerp(around(rings[low], angle), around(rings[low + 1], angle), place - low);
    // L'emmanchure se referme en dôme dans le tronc.
    const dome = along < 0.1 ? Math.sqrt(Math.max(0.03, 1 - ((0.1 - along) / 0.215) ** 2)) : 1;
    return (Math.max(read(this.rings) + extra, read(this.worn) + GAP) + out) * dome;
  }

  point(along, angle, extra = 0, out = 0) {
    const { center, u, v } = this.frame(along);
    const radius = this.radius(along, angle, extra, out);
    return center.addScaledVector(u, Math.cos(angle) * radius).addScaledVector(v, Math.sin(angle) * radius);
  }
}

/** Tronc ou tête : des tours horizontaux. Angle 0 devant, un quart de tour à droite. */
class Trunk {
  static STEP = 0.01;

  constructor(points, low, high) {
    this.low = low;
    this.rings = [];
    for (let y = low; y <= high + 1e-6; y += Trunk.STEP) {
      let near = [];
      for (let reach = 0.012; near.length < 10 && reach < 0.1; reach += 0.008) {
        near = points.filter((point) => Math.abs(point.y - y) < reach);
      }
      const across = near.map((point) => point.x);
      const middle = (Math.min(...across) + Math.max(...across)) / 2;
      const center = new THREE.Vector3(middle, y, 0);
      this.rings.push([middle, girth(near.map((point) => point.clone().setY(y)), center, vector([1, 0, 0]), vector([0, 0, 1]))]);
    }
    this.undress();
  }

  undress() {
    this.worn = this.rings.map(([, ring]) => ring.slice());
  }

  /** Comme `Limb.wear`, entre deux hauteurs ; `extra(part, angle)` rend `null` là où l'étoffe s'ouvre. */
  wear(from, to, extra) {
    const [low, high] = [Math.min(from, to), Math.max(from, to)];
    this.worn.forEach((ring, i) => {
      const y = this.low + i * Trunk.STEP;
      if (y < low - 0.006 || y > high + 0.006) return;
      ring.forEach((worn, k) => {
        const thick = extra((y - from) / (to - from), (k / ANGLES) * Math.PI * 2);
        if (thick !== null) ring[k] = Math.max(worn, this.rings[i][1][k] + thick);
      });
    });
  }

  #at(y, read) {
    const place = Math.min(Math.max((y - this.low) / Trunk.STEP, 0), this.rings.length - 1.001);
    const low = Math.floor(place);
    return lerp(read(low), read(low + 1), place - low);
  }

  /** Comme `wear`, d'après la place de l'étoffe : `place(y, angle)` rend un point, ou `null`. */
  cover(from, to, place) {
    const [low, high] = [Math.min(from, to), Math.max(from, to)];
    this.worn = this.worn.map((ring, i) => {
      const y = this.low + i * Trunk.STEP;
      if (y < low - 0.006 || y > high + 0.006) return ring;
      return ring.map((worn, k) => {
        const point = place(Math.min(Math.max(y, low), high), (k / ANGLES) * Math.PI * 2);
        return point ? Math.max(worn, Math.hypot(point.x - this.rings[i][0], point.z)) : worn;
      });
    });
  }

  /** Hauteur et angle d'un point autour du tronc. */
  locate(point) {
    const middle = this.#at(point.y, (i) => this.rings[i][0]);
    return [point.y, Math.atan2(point.z, point.x - middle)];
  }

  /** Point à `extra` de la peau, ou juste au-dessus de ce qui est déjà porté ; `out` s'y ajoute. */
  point(y, angle, extra = 0, out = 0) {
    const skin = this.#at(y, (i) => around(this.rings[i][1], angle));
    const worn = this.#at(y, (i) => around(this.worn[i], angle));
    const radius = Math.max(skin + extra, worn + GAP) + out;
    return new THREE.Vector3(this.#at(y, (i) => this.rings[i][0]) + Math.cos(angle) * radius, y, Math.sin(angle) * radius);
  }
}

/** Corps posé : ses points, ses articulations et les mesures de ses membres. */
export class Human {
  static async create(options) {
    const [base, targets] = await load();
    return new Human(base, targets, options);
  }

  /** `shape` : déformations de MakeHuman et leur force. `pose` : direction des bras, voir soldiers.js. */
  constructor(base, targets, { shape, pose }) {
    this.base = base;
    const rest = this.#shaped(targets, shape);
    this.#stand(rest);
    this.rest = rest;
    this.#move(pose);
    this.#measure();
  }

  #shaped(targets, shape) {
    const position = this.base.positions.slice();
    const read = (low, high, i) => ((low[i] | (high[i] << 8)) << 16) >> 16;
    for (const [name, force] of Object.entries(shape)) {
      if (!targets.meta.targets[name]) throw new Error(`Déformation inconnue : ${name}`);
      const [start, count, step] = targets.meta.targets[name];
      for (let i = start; i < start + count; i++) {
        const vertex = targets.idx[i] * 3;
        position[vertex] += read(targets.xlo, targets.xhi, i) * step * force;
        position[vertex + 1] += read(targets.ylo, targets.yhi, i) * step * force;
        position[vertex + 2] += read(targets.zlo, targets.zhi, i) * step * force;
      }
    }
    return Array.from({ length: position.length / 3 }, (_, i) => vector(position.subarray(i * 3, i * 3 + 3)));
  }

  /** De son repère d'origine à celui des personnages. */
  #stand(points) {
    const skin = this.base.regions;
    let [low, high] = [Infinity, -Infinity];
    points.forEach((point, i) => {
      if (skin[i] === 255) return;
      low = Math.min(low, point.y);
      high = Math.max(high, point.y);
    });
    const scale = TALL / (high - low);
    for (const point of points) {
      point.set(point.z * scale * BREADTH, SOLE + (point.y - low) * scale, -point.x * scale * BREADTH);
    }
  }

  #joint(points, name) {
    const corners = this.base.meta.joints[name];
    return corners.reduce((sum, i) => sum.add(points[i]), new THREE.Vector3()).divideScalar(corners.length);
  }

  /** Articulation d'un os une fois le corps posé. */
  joint(bone, end = 'head') {
    return this.#joint(this.points, `${bone}____${end}`);
  }

  #move(pose) {
    const { bones } = this.base.meta;
    const heads = bones.map(({ head }) => this.#joint(this.rest, head));
    const ranks = new Map(bones.map(({ name }, i) => [name, i]));
    const states = new Array(bones.length);
    const between = (from, to) => heads[ranks.get(to)].clone().sub(heads[ranks.get(from)]).normalize();
    const towards = (turned, from, to) => new THREE.Quaternion()
      .setFromUnitVectors(from.clone().applyQuaternion(turned), vector(to).normalize()).multiply(turned);
    const local = (name, turned) => {
      const side = sideOf(name) < 0 ? 'left' : 'right';
      const arm = pose[side];
      const tag = side === 'left' ? 'L' : 'R';
      if (name === `upperleg01.${tag}`) return towards(turned, between(name, `lowerleg01.${tag}`), arm.leg);
      if (name === `lowerleg01.${tag}`) return towards(turned, between(name, `foot.${tag}`), arm.shin);
      if (name === `foot.${tag}`) return new THREE.Quaternion().setFromAxisAngle(vector([0, 1, 0]), arm.toes);
      if (name === `upperarm01.${tag}`) return towards(turned, between(name, `lowerarm01.${tag}`), arm.upper);
      if (name === `lowerarm01.${tag}`) return towards(turned, between(name, `wrist.${tag}`), arm.fore);
      if (name === `wrist.${tag}`) {
        const axis = vector(arm.fore).normalize();
        return new THREE.Quaternion().setFromAxisAngle(axis, arm.roll ?? 0).multiply(turned);
      }
      const finger = /^finger(\d)-(\d)/.exec(name);
      if (finger) {
        const [thumb, tip] = [finger[1] === '1', Number(finger[2])];
        const out = between(`wrist.${tag}`, `finger3-1.${tag}`);
        const across = between(`finger5-1.${tag}`, `finger2-1.${tag}`);
        const axis = thumb ? out : across;
        const curl = (thumb ? 0.35 : tip === 1 ? 0.9 : 1.0) * (arm.grip ?? 0.4);
        return turned.clone().multiply(new THREE.Quaternion().setFromAxisAngle(axis, curl * (thumb ? sideOf(name) : 1) * (thumb ? 1 : -sideOf(name))));
      }
      return turned;
    };
    const resolve = (i) => {
      if (states[i]) return states[i];
      const { name, parent } = bones[i];
      const up = parent ? resolve(ranks.get(parent)) : { turn: new THREE.Quaternion(), size: 1, place: heads[i].clone(), from: heads[i] };
      const place = heads[i].clone().sub(up.from).multiplyScalar(up.size).applyQuaternion(up.turn).add(up.place);
      const growth = name === 'head' ? HEAD_SIZE : /^wrist/.test(name) ? HAND_SIZE : 1;
      states[i] = { turn: local(name, up.turn), size: up.size * growth, place, from: heads[i] };
      return states[i];
    };
    bones.forEach((_, i) => resolve(i));
    const { wOff, wBone, wVal } = this.base;
    const moved = new THREE.Vector3();
    this.points = this.rest.map((point, i) => {
      const sum = new THREE.Vector3();
      let whole = 0;
      for (let k = wOff[i]; k < wOff[i + 1]; k++) {
        const { turn, size, place, from } = states[wBone[k]];
        sum.addScaledVector(moved.copy(point).sub(from).multiplyScalar(size).applyQuaternion(turn).add(place), wVal[k]);
        whole += wVal[k];
      }
      return whole ? sum.divideScalar(whole) : point.clone();
    });
    // Partie du corps et bord de chaque point, d'après l'os qui le tient le plus.
    this.owners = this.points.map((_, i) => {
      let best = wOff[i];
      for (let k = wOff[i]; k < wOff[i + 1]; k++) if (wVal[k] > wVal[best]) best = k;
      const bone = bones[wBone[best]]?.name ?? 'root';
      return [partOf(bone), sideOf(bone)];
    });
  }

  /** Articulation du corps debout, bras ouverts : le repère de `paint`. */
  resting(bone) {
    return this.#joint(this.rest, `${bone}____head`);
  }

  /** Oublie les vêtements portés : le même corps habille plusieurs soldats. */
  undress() {
    for (const part of [this.trunk, this.skull, ...Object.values(this.arms), ...Object.values(this.legs)]) part.undress();
  }

  #pick(parts, side = null) {
    const { regions } = this.base;
    return this.points.filter((_, i) => regions[i] !== 255 && parts.includes(this.owners[i][0])
      && (side === null || this.owners[i][1] === side));
  }

  #measure() {
    const [arm, leg] = [(side) => {
      const tag = side < 0 ? 'L' : 'R';
      const joints = [`upperarm01.${tag}`, `lowerarm01.${tag}`, `wrist.${tag}`].map((bone) => this.joint(bone));
      return new Limb(joints, this.#pick(['arm', 'forearm'], side), vector([0, 0, side]));
    }, (side) => {
      const tag = side < 0 ? 'L' : 'R';
      const joints = [`upperleg01.${tag}`, `lowerleg01.${tag}`, `foot.${tag}`].map((bone) => this.joint(bone));
      return new Limb(joints, this.#pick(['thigh', 'shin'], side), vector([1, 0, 0]));
    }];
    this.arms = { [-1]: arm(-1), 1: arm(1) };
    this.legs = { [-1]: leg(-1), 1: leg(1) };
    this.trunk = new Trunk(this.#pick(['torso', 'neck', 'thigh']), 0.4, 0.86);
    this.skull = new Trunk(this.#pick(['head']), 0.76, 0.985);
    this.top = Math.max(...this.#pick(['head']).map((point) => point.y));
    this.feet = { [-1]: this.#pick(['foot'], -1), 1: this.#pick(['foot'], 1) };
  }

  /**
   * Morceau de peau, allégé jusqu'à `count` triangles. `paint` : teinte d'un point
   * d'après sa place, quand il était debout les bras ouverts.
   */
  skin(parts, side, count, paint = () => [1, 1, 1]) {
    const { faceVerts, regions } = this.base;
    const isIn = (i) => regions[i] !== 255 && parts.includes(this.owners[i][0]) && (side === null || this.owners[i][1] === side);
    const ranks = new Map();
    const index = [];
    const rank = (i) => ranks.get(i) ?? ranks.set(i, ranks.size).get(i);
    for (let i = 0; i < faceVerts.length; i += 4) {
      const face = [...faceVerts.subarray(i, i + 4)];
      if (!face.every(isIn)) continue;
      const [a, b, c, d] = face.map(rank);
      index.push(a, b, c, a, c, d);
    }
    const kept = [...ranks.keys()];
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(kept.flatMap((i) => this.points[i].toArray()), 3));
    geometry.setAttribute('color', new THREE.Float32BufferAttribute(kept.flatMap((i) => paint(this.rest[i])), 3));
    geometry.setIndex(index);
    geometry.computeVertexNormals();
    const { position, normal, color } = geometry.attributes;
    const looks = new Float32Array(kept.length * 6);
    for (let i = 0; i < kept.length; i++) {
      for (let k = 0; k < 3; k++) {
        looks[i * 6 + k] = normal.getComponent(i, k);
        looks[i * 6 + 3 + k] = color.getComponent(i, k);
      }
    }
    const [light] = MeshoptSimplifier.simplifyWithAttributes(
      new Uint32Array(index), position.array, 3, looks, 6, [0.25, 0.25, 0.25, 0.6, 0.6, 0.6], null, count * 3, 1,
    );
    geometry.setIndex([...light]);
    return geometry;
  }
}

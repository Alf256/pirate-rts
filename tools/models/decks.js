import * as THREE from 'three';

/**
 * Pont d'un navire : les points où un marin tient debout et les passages entre eux.
 * Le jeu les lit pour faire marcher l'équipage (`game/ships/ship_deck.gd`).
 * Cotes du navire d'origine : +X vers l'avant, +Z vers tribord.
 */

/** Écart entre deux points, par rapport à la taille d'un marin, et côté d'une case de triangles. */
const STEP = 0.17;
const CELL = 1;
/** D'où l'on cherche le pont : au-dessus de la dunette, sous les vergues. */
const ABOVE = 9.5;
/** Hauteur franchie d'un pas, puis en montant une échelle. */
const STAIR = 0.62;
const LADDER = 2.6;
/** Un morceau de pont plus petit ne sert pas. */
const SMALLEST = 9;

/** Triangles rangés par case, pour savoir vite ce que touche un rayon court. */
export class Solid {
  #cells = new Map();

  #ray = new THREE.Ray();

  constructor(geometries) {
    for (const { attributes: { position }, index } of geometries) {
      for (let i = 0; i < index.count; i += 3) {
        const corners = [0, 1, 2].map((k) => new THREE.Vector3().fromBufferAttribute(position, index.getX(i + k)));
        const [low, high] = [new THREE.Vector3(), new THREE.Vector3()];
        const box = new THREE.Box3().setFromPoints(corners);
        low.copy(box.min).divideScalar(CELL).floor();
        high.copy(box.max).divideScalar(CELL).floor();
        for (let x = low.x; x <= high.x; x++) {
          for (let z = low.z; z <= high.z; z++) {
            const key = `${x},${z}`;
            if (!this.#cells.has(key)) this.#cells.set(key, []);
            this.#cells.get(key).push(corners);
          }
        }
      }
    }
  }

  /** Distance du premier triangle touché, ou l'infini au-delà de `reach`. */
  hit([x, y, z], [dx, dy, dz], reach = Infinity) {
    this.#ray.origin.set(x, y, z);
    this.#ray.direction.set(dx, dy, dz).normalize();
    const point = new THREE.Vector3();
    let nearest = Infinity;
    const far = Math.hypot(dx, dz) ? reach : 0;
    const columns = [x, x + this.#ray.direction.x * far].map((value) => Math.floor(value / CELL)).sort((a, b) => a - b);
    const rows = [z, z + this.#ray.direction.z * far].map((value) => Math.floor(value / CELL)).sort((a, b) => a - b);
    for (let column = columns[0]; column <= columns[1]; column++) {
      for (let row = rows[0]; row <= rows[1]; row++) {
        for (const [a, b, c] of this.#cells.get(`${column},${row}`) ?? []) {
          if (this.#ray.intersectTriangle(a, b, c, false, point)) {
            nearest = Math.min(nearest, point.distanceTo(this.#ray.origin));
          }
        }
      }
    }
    return nearest <= reach ? nearest : Infinity;
  }

  /** Hauteur du pont en ce point, ou moins l'infini. */
  floor(x, z) {
    return ABOVE - this.hit([x, ABOVE, z], [0, -1, 0]);
  }
}

const AROUND = Array.from({ length: 8 }, (_, i) => [Math.cos((i * Math.PI) / 4), Math.sin((i * Math.PI) / 4)]);

export class Deck {
  points = [];

  links = [];

  /**
   * `hull` porte les marins ; `solid` y ajoute les mâts. `size` : taille d'un marin. `taken` : [x, z, rayon] des objets posés sur le pont.
   * `seeds` : points [x, z] dont on est sûr qu'ils sont sur le pont.
   */
  constructor(hull, solid, { size: [stern, bow] }, size, taken, seeds) {
    this.hull = hull;
    this.solid = solid;
    this.size = size;
    this.taken = taken;
    this.room = 0.18 * size;
    const step = STEP * size;
    const grid = new Map();
    for (let column = Math.ceil(stern / step); column * step < bow; column++) {
      for (let row = -16; row <= 16; row++) {
        const point = this.#stand(column * step, row * step, taken);
        if (point) grid.set(`${column},${row}`, this.points.push(point) - 1);
      }
    }
    for (const [key, from] of grid) {
      const [column, row] = key.split(',').map(Number);
      for (const [a, c] of [[1, 0], [0, 1], [1, 1], [1, -1]]) {
        const to = grid.get(`${column + a},${row + c}`);
        if (to !== undefined && this.#isOpen(this.points[from], this.points[to], STAIR)) this.links.push([from, to]);
      }
    }
    this.#keepDecks(seeds);
    this.#climb();
  }

  /** Un marin tient-il debout ici, sans toucher un mât, un canon ni le bord ? */
  #stand(x, z, taken) {
    if (taken.some(([a, c, reach]) => Math.hypot(x - a, z - c) < reach + this.room)) return null;
    const y = this.hull.floor(x, z);
    if (!Number.isFinite(y)) return null;
    const isLevel = AROUND.every(([a, c], i) => i % 2 || Math.abs(this.hull.floor(x + a * this.room, z + c * this.room) - y) < 0.4);
    if (!isLevel) return null;
    const isFree = [0.3, 0.6, 0.9].every((share) => AROUND.every(
      ([a, c]) => this.solid.hit([x, y + share * this.size, z], [a, 0, c], this.room) === Infinity,
    ));
    return isFree ? [x, y, z] : null;
  }

  #isOpen([x, y, z], [a, b, c], step) {
    if (Math.abs(b - y) > step) return false;
    const reach = Math.hypot(a - x, c - z);
    return [0.4, 0.8].every((share) => {
      const height = Math.max(y, b) + share * this.size;
      return this.solid.hit([x, height, z], [a - x, 0, c - z], reach) === Infinity;
    });
  }

  /** Groupes de points reliés entre eux. */
  #groups() {
    const group = this.points.map((_, i) => i);
    const root = (i) => {
      while (group[i] !== i) i = group[i] = group[group[i]];
      return i;
    };
    for (const [from, to] of this.links) group[root(from)] = root(to);
    return this.points.map((_, i) => root(i));
  }

  /** Les préceintes et les porte-haubans, hors du bord, ne sont pas le pont. */
  #keepDecks(seeds) {
    const groups = this.#groups();
    const sizes = new Map();
    for (const group of groups) sizes.set(group, (sizes.get(group) ?? 0) + 1);
    const wanted = new Set(seeds.map((seed) => groups[this.nearest(seed)]).filter((group) => sizes.get(group) >= SMALLEST));
    const ranks = new Map();
    const kept = this.points.filter((_, i) => wanted.has(groups[i]) && ranks.set(i, ranks.size));
    this.links = this.links.filter(([from]) => ranks.has(from)).map((pair) => pair.map((i) => ranks.get(i)));
    this.points = kept;
  }

  /** Relie deux ponts voisins au plus court, un passage de chaque bord : les échelles. */
  #climb() {
    for (const side of [-1, 1]) {
      const groups = this.#groups();
      const ways = [];
      this.points.forEach((from, i) => this.points.forEach((to, k) => {
        if (groups[i] >= groups[k] || from[2] * side < 0 || to[2] * side < 0) return;
        const along = Math.hypot(from[0] - to[0], from[2] - to[2]);
        const isLadder = along <= 1.1 * this.size && Math.abs(from[1] - to[1]) <= LADDER;
        // Les échelles sont près du bord.
        if (isLadder) ways.push({ cost: along - Math.abs(from[2]) * 0.4, groups: `${groups[i]},${groups[k]}`, i, k });
      }));
      const done = new Set();
      for (const way of ways.sort((one, other) => one.cost - other.cost)) {
        if (done.has(way.groups) || !this.#isClear(this.points[way.i], this.points[way.k])) continue;
        done.add(way.groups);
        this.links.push([way.i, way.k]);
      }
    }
  }

  /** Rien ne barre l'échelle : ni mât, ni canon posé sur le pont. */
  #isClear([x, y, z], [a, b, c]) {
    const reach = Math.hypot(a - x, c - z);
    const height = Math.max(y, b) + 0.6 * this.size;
    if (this.solid.hit([x, height, z], [a - x, 0, c - z], reach) < Infinity) return false;
    return [0.25, 0.5, 0.75].every((share) => this.taken.every(
      ([u, v, wide]) => Math.hypot(x + (a - x) * share - u, z + (c - z) * share - v) > wide,
    ));
  }

  /** Ajoute un poste entre deux points, comme la place du timonier derrière sa roue. Rend son rang. */
  add([x, z]) {
    const place = [x, this.hull.floor(x, z), z];
    const gaps = this.points.map(([a, y, c], i) => [Math.hypot(a - x, c - z) + Math.abs(y - place[1]), i]);
    const near = gaps.sort((one, other) => one[0] - other[0]).slice(0, 3);
    const rank = this.points.push(place) - 1;
    for (const [, i] of near) this.links.push([i, rank]);
    return rank;
  }

  /** Rang du point le plus proche ; `side` : seulement ceux de ce bord. */
  nearest([x, z], side = 0) {
    let [found, best] = [0, Infinity];
    this.points.forEach(([a, , c], i) => {
      const here = Math.hypot(a - x, c - z);
      if (here < best && (!side || c * side > 0)) [found, best] = [i, here];
    });
    return found;
  }

  /** Distance du bordage vers ce côté, à hauteur de main, ou l'infini. */
  rail([x, y, z], side) {
    return Math.min(...[0.25, 0.4].map((share) => this.solid.hit([x, y + share * this.size, z], [0, 0, side], 1.4)));
  }

  /** Points contre le bord, espacés d'au moins `gap`, de l'arrière vers l'avant. */
  railPoints(side, gap, [from, to] = [-Infinity, Infinity]) {
    const chosen = [];
    for (const point of this.points.filter(([x, , z]) => z * side > 0 && x >= from && x <= to)) {
      const isOutermost = !this.points.some(([x, , z]) => x === point[0] && z * side > point[2] * side);
      if (!isOutermost || this.rail(point, side) === Infinity) continue;
      if (chosen.every(([x]) => Math.abs(x - point[0]) >= gap)) chosen.push(point);
    }
    return chosen;
  }

  /** Points et passages, en segments. `place` : du navire d'origine au modèle exporté. */
  mesh(place) {
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(this.points.flat(), 3));
    geometry.setIndex(this.links.flat());
    geometry.applyMatrix4(place);
    const lines = new THREE.LineSegments(geometry, new THREE.LineBasicMaterial({ name: 'deck' }));
    lines.name = 'deck';
    return lines;
  }
}

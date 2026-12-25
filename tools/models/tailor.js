import * as THREE from 'three';
import { random } from './shared.js';
import { smooth } from './human.js';

/**
 * Taille des vêtements sur mesure : chaque étoffe est une surface tendue à quelques
 * millimètres du corps que `human.js` a mesuré, avec ses plis.
 */
const TURN = Math.PI * 2;

/**
 * Surface tendue entre des rangs de points. `place(u, v)` rend [point, teinte] ; u fait le
 * tour, v va d'un bord à l'autre. `isClosed` : le tour se referme sans couture. L'endroit
 * regarde loin du milieu de chaque rang, ou de l'axe du corps si `isOnBody`.
 */
export function surface(columns, rows, place, { isClosed = false, isOnBody = false } = {}) {
  const [position, color, index] = [[], [], []];
  const width = isClosed ? columns : columns + 1;
  for (let j = 0; j <= rows; j++) {
    for (let i = 0; i < width; i++) {
      const [point, shade = 1] = place(i / columns, j / rows);
      position.push(point.x, point.y, point.z);
      color.push(...(Array.isArray(shade) ? shade : [shade, shade, shade]));
      if (j === rows || i === columns) continue;
      const next = isClosed ? (i + 1) % columns : i + 1;
      const [a, b, c, d] = [j * width + i, j * width + next, (j + 1) * width + i, (j + 1) * width + next];
      index.push(a, b, c, b, d, c);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(color, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((position.length / 3) * 2), 2));
  geometry.setIndex(index);
  geometry.computeVertexNormals();
  return isOutward(geometry, width, isOnBody) ? geometry : flipped(geometry);
}

function isOutward(geometry, width, isOnBody) {
  const { position, normal } = geometry.attributes;
  const [point, out, middle] = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  let sum = 0;
  for (let start = 0; start < position.count; start += width) {
    middle.set(0, 0, 0);
    for (let i = start; i < start + width; i++) middle.add(point.fromBufferAttribute(position, i));
    middle.divideScalar(width);
    for (let i = start; i < start + width; i++) {
      point.fromBufferAttribute(position, i);
      if (isOnBody) middle.set(0, point.y, 0);
      sum += out.fromBufferAttribute(normal, i).dot(point.sub(middle));
    }
  }
  return sum >= 0;
}

/** Retourne une surface. */
function flipped(geometry) {
  const { index } = geometry;
  for (let i = 0; i < index.count; i += 3) {
    const [a, b] = [index.getX(i), index.getX(i + 1)];
    index.setX(i, b);
    index.setX(i + 1, a);
  }
  geometry.computeVertexNormals();
  return geometry;
}

/** Tige ronde ou plate qui suit des points [x, y, z, largeur, épaisseur]. */
export function tube(points, sides = 6, shade = () => 1) {
  const stops = points.map(([x, y, z, wide, thick = wide]) => ({ at: new THREE.Vector3(x, y, z), wide, thick }));
  const last = stops.length - 1;
  return surface(sides, last, (u, v) => {
    const i = Math.round(v * last);
    const { at, wide, thick } = stops[i];
    const along = stops[Math.min(i + 1, last)].at.clone().sub(stops[Math.max(i - 1, 0)].at).normalize();
    const side = Math.abs(along.y) > 0.95 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(0, 1, 0).cross(along).normalize();
    const up = along.clone().cross(side);
    const angle = u * TURN;
    return [at.clone().addScaledVector(side, Math.cos(angle) * wide).addScaledVector(up, Math.sin(angle) * thick), shade(u, v)];
  }, { isClosed: true });
}

/** Tour de potier : profil [rayon, hauteur] autour de Y. */
export function lathe(profile, sides, flat = 1) {
  const last = profile.length - 1;
  return surface(sides, last, (u, v) => {
    const [radius, y] = profile[Math.round(v * last)];
    return [new THREE.Vector3(Math.cos(u * TURN) * radius, y, Math.sin(u * TURN) * radius * flat)];
  }, { isClosed: true, isOnBody: true });
}

/** Écart d'un angle avec le devant du corps. */
const beside = (angle) => Math.abs(Math.atan2(Math.sin(angle), Math.cos(angle)));

/** Habille un corps, pièce par pièce, dans un `Builder`. */
export class Tailor {
  constructor(b, human, seed) {
    Object.assign(this, { b, human, random: random(seed * 977 + 13) });
    for (let i = 0; i < 5; i++) this.random.next();
    human.undress();
    this.layers = [];
  }

  /**
   * Pose une étoffe sur le tronc ou sur un membre. `isUnder(point)` : ce qu'elle cache de
   * ce qui est déjà porté ; `parts`, les morceaux du corps où elle le cache.
   */
  #lay(tile, geometry, part, isUnder = null, parts = [part]) {
    this.layers.push({ tile, geometry, part, isUnder, parts, limb: this.b.limb });
  }

  /** Coud le tout : ce qu'une étoffe cache est retiré, et ne peut donc pas la traverser. */
  finish() {
    const { limb } = this.b;
    const point = new THREE.Vector3();
    this.layers.forEach(({ tile, geometry, part, limb: owner }, rank) => {
      const covers = this.layers.slice(rank + 1).filter(({ isUnder, parts }) => isUnder && parts.includes(part));
      const { position } = geometry.attributes;
      const isHidden = Array.from({ length: position.count }, (_, i) => {
        point.fromBufferAttribute(position, i);
        return covers.some(({ isUnder }) => isUnder(point));
      });
      const kept = [];
      const { array } = geometry.index;
      for (let i = 0; i < array.length; i += 3) {
        const face = [array[i], array[i + 1], array[i + 2]];
        if (!face.every((corner) => isHidden[corner])) kept.push(...face);
      }
      if (!kept.length) return;
      geometry.setIndex(kept);
      this.b.limb = owner;
      this.b.add(tile, geometry);
    });
    this.b.limb = limb;
  }

  /** Plis au hasard : quelques vagues le long de l'étoffe. */
  #creases(count, around, along) {
    const waves = Array.from({ length: count }, () => [
      this.random.range(...around), this.random.range(...along), this.random.next() * TURN, this.random.range(0.5, 1),
    ]);
    const whole = waves.reduce((sum, wave) => sum + wave[3], 0);
    return (angle, place) => waves.reduce((sum, [a, b, start, force]) => (
      sum + Math.sin(Math.round(a) * angle + b * place + start) * force), 0) / whole;
  }

  /**
   * Étoffe autour du tronc, de `from` à `to`. `loose` : écart avec la peau. `open` :
   * demi-ouverture devant, selon l'avancée. `fold` : profondeur des plis.
   */
  wrap(tile, {
    from, to, loose = 0.006, open = null, fold = 0.003, rows = 8, columns = 18, creases = [[2, 6], [8, 26]], shade = 0.16,
  }) {
    const { trunk } = this.human;
    const wave = this.#creases(3, ...creases);
    const extra = typeof loose === 'function' ? loose : () => loose;
    const at = (v, angle) => {
      const depth = wave(angle, v * (to - from) * 10);
      return [trunk.point(from + (to - from) * v, angle, extra(v, angle), (depth + 0.4) * fold), 1 + depth * shade];
    };
    const cloth = surface(columns, rows, (u, v) => {
      const gap = open ? open(v) : 0;
      return at(v, gap + u * (TURN - gap * 2));
    }, { isClosed: !open, isOnBody: true });
    const isIn = (y, angle, margin = 0) => {
      const v = (y - from) / (to - from);
      return v >= 0 && v <= 1 && (!open || beside(angle) > open(v) + margin);
    };
    this.#lay(tile, cloth, trunk, (point) => {
      const [y, angle] = trunk.locate(point);
      return y < Math.max(from, to) - 0.006 && isIn(y, angle, 0.05);
    });
    trunk.cover(from, to, (y, angle) => (isIn(y, angle) ? at((y - from) / (to - from), angle)[0] : null));
  }

  /**
   * Basques d'un manteau, de la taille à `hem`, à godets. `open` : demi-ouverture devant
   * à la taille puis en bas ; `vent` : fente derrière.
   */
  skirt(tile, {
    waist, hem, loose = 0.02, flare = 0.09, open = [0.35, 0.8], pleats = 7, deep = 0.016, trim = null, columns = 30, rows = 5, vent = 0.1, long = 0.03,
  }) {
    const { trunk } = this.human;
    const start = this.random.next() * TURN;
    const gapAt = (v) => open[0] + (open[1] - open[0]) * v;
    const at = (v, turn) => {
      let angle = turn;
      // Fente du dos : les deux pans s'écartent.
      const back = angle - Math.PI;
      angle += Math.sign(back || 1) * vent * v * Math.exp(-(back * back) / 0.18);
      const pleat = Math.sin(angle * pleats + start) + 0.35 * Math.sin(angle * (pleats * 2 + 1) + start * 2);
      const depth = pleat * deep * smooth(0, 0.6, v);
      const side = Math.abs(Math.sin(angle));
      const y = waist + (hem - waist) * v - Math.max(0, -Math.cos(angle)) * long * v;
      const point = trunk.point(waist, angle, loose, flare * v * (0.72 + 0.28 * side) + depth);
      // L'étoffe passe par-dessus les hanches avant de tomber.
      const hips = trunk.point(Math.max(y, 0.43), angle, loose, depth);
      if (Math.hypot(hips.x, hips.z) > Math.hypot(point.x, point.z)) point.copy(hips);
      return [point.setY(y), 1 + (pleat * 0.13 - 0.06) * smooth(0, 0.5, v)];
    };
    const place = (u, v) => at(v, gapAt(v) + u * (TURN - gapAt(v) * 2));
    this.#lay(tile, surface(columns, rows, place, { isOnBody: true }), trunk, (point) => {
      const [y, angle] = trunk.locate(point);
      const v = (y - waist) / (hem - waist);
      return v >= -0.03 && v < 0.75 && beside(angle) > gapAt(v) + 0.2;
    }, [trunk, ...Object.values(this.human.legs)]);
    // Galon du bas et des deux bords.
    const edge = (u, v, far = 0.0025) => {
      const [point] = place(u, v);
      return [point.add(new THREE.Vector3(point.x, 0, point.z).normalize().multiplyScalar(far))];
    };
    if (trim) {
      this.b.add(trim, surface(columns, 1, (u, v) => edge(u, 1 - 0.075 * (1 - v)), { isOnBody: true }));
      for (const [side, near] of [[0, 0.032], [1, 0.968]]) {
        this.b.add(trim, surface(1, rows, (u, v) => edge(side + (near - side) * u, v), { isOnBody: true }));
      }
    }
    trunk.cover(waist, 0.5, (y, angle) => {
      const v = (waist - y) / (waist - hem);
      return beside(angle) > gapAt(v) ? at(v, angle)[0] : null;
    });
  }

  /** Manche ou jambe : étoffe autour d'un membre, entre deux avancées. `isGaping` : elle bâille. */
  tube(tile, limb, {
    from, to, loose = 0.006, fold = 0.004, rows = 9, columns = 10, creases = [[0, 3], [30, 60]], shade = 0.2, isGaping = false,
  }) {
    const wave = this.#creases(3, ...creases);
    const extra = typeof loose === 'function' ? loose : () => loose;
    this.#lay(tile, surface(columns, rows, (u, v) => {
      const along = from + (to - from) * v;
      // L'étoffe se fronce au pli du membre.
      const bunch = 0.55 + Math.exp(-((along - 0.5) ** 2) / 0.02);
      const depth = wave(u * TURN, along);
      return [limb.point(along, u * TURN, extra(v, u * TURN), (depth + 0.4) * fold * bunch), 1 + depth * shade];
    }, { isClosed: true }), limb, isGaping ? null : (point) => {
      const along = limb.place(point);
      return along > Math.max(0, from) + 0.02 && along < to - 0.01;
    });
    limb.wear(from, to, (v) => extra(Math.min(Math.max(v, 0), 1), 0) + fold * 0.7);
  }

  /**
   * Bande posée sur le tronc : ceinture, écharpe ou baudrier. `rise` l'incline : elle monte
   * d'autant du côté `side`. `profile(y, angle)` : écart avec la peau.
   */
  band(tile, {
    middle, rise = 0, side = 1, width = 0.03, loose = 0.02, thick = 0.004, columns = 22, folds = 0, from = 0, to = TURN, rows = null,
  }) {
    const { trunk } = this.human;
    const extra = typeof loose === 'function' ? loose : () => loose;
    const isClosed = to - from > TURN - 0.001;
    const lines = rows ?? (folds ? 6 : 2);
    const isBelt = isClosed && !rise;
    this.#lay(tile, surface(columns, lines, (u, v) => {
      const angle = from + u * (to - from);
      const y = middle + rise * Math.sin(angle) * side + (0.5 - v) * width;
      const crest = folds ? Math.sin(v * Math.PI * folds * 2 + angle * 1.5) : 0;
      const edge = Math.sin(v * Math.PI);
      return [trunk.point(y, angle, extra(y, angle), thick * (0.35 + 0.65 * edge) + crest * 0.003), 1 + crest * 0.16];
    }, { isClosed, isOnBody: true }), trunk, isBelt ? ({ y }) => Math.abs(y - middle) < width / 2 - 0.004 : null);
    if (isBelt) trunk.cover(middle + width / 2, middle - width / 2, (y, angle) => trunk.point(y, angle, extra(y, angle), thick));
  }

  /** Point du vêtement où coudre un bouton, une boucle ou un nœud, et son orientation. */
  on(y, angle, out = 0) {
    const point = this.human.trunk.point(y, angle, out);
    return [point.x, point.y, point.z];
  }

  buttons(tile, { from, to, count, angle, out, size = 0.0085 }) {
    for (let i = 0; i < count; i++) {
      const place = this.on(from + ((to - from) * i) / Math.max(1, count - 1), angle, out);
      this.b.add(tile, new THREE.OctahedronGeometry(size, 0), ...place);
    }
  }

  /** Pied chaussé, sa semelle et son talon. */
  shoe(tile, side, { loose = 0.007, buckle = null, sole = 'coal', heel = 0.012 } = {}) {
    const points = this.human.feet[side];
    const [ankle] = [this.human.legs[side].joints[2]];
    const toe = points.reduce((a, c) => (c.x > a.x ? c : a));
    const back = points.reduce((a, c) => (c.x < a.x ? c : a));
    const stops = 8;
    // Deux rangs de plus à chaque bout ferment le cuir.
    const ends = 2;
    const middle = (x) => ankle.z + (toe.z - ankle.z) * smooth(back.x, toe.x, x);
    const measure = (x) => {
      const near = points.filter((point) => Math.abs(point.x - x) < 0.014);
      const top = Math.min(Math.max(...near.map((point) => point.y)), ankle.y + 0.012);
      const wide = Math.max(...near.map((point) => Math.abs(point.z - middle(x))));
      return [top, wide];
    };
    const sizes = Array.from({ length: stops + 1 }, (_, i) => {
      const x = back.x + (toe.x - back.x) * (0.04 + 0.92 * (i / stops));
      return [x, ...measure(x)];
    });
    this.b.add(tile, surface(10, stops + ends * 2, (u, v) => {
      const place = v * (stops + ends * 2) - ends;
      const [x, top, wide] = sizes[Math.min(Math.max(Math.round(place), 0), stops)];
      const past = Math.max(-place, place - stops, 0);
      const angle = u * TURN;
      const half = (top + loose) / 2;
      const size = [1, 0.6, 0.02][Math.round(past)];
      const reach = Math.sign(place) * [0, loose + 0.002, loose + 0.007][Math.round(past)];
      return [new THREE.Vector3(
        x + reach, half * (1 - past * 0.12) + Math.sin(angle) * half * size, middle(x) + Math.cos(angle) * (Math.min(wide, 0.045) + loose) * size,
      )];
    }, { isClosed: true }));
    const [from, to] = [back.x - loose, toe.x + loose];
    this.b.add(sole, surface(12, 1, (u, v) => {
      const angle = u * TURN;
      const x = (from + to) / 2 + (Math.cos(angle) * (to - from)) / 2;
      return [new THREE.Vector3(x, 0.013 * (1 - v), middle(x) + Math.sin(angle) * 0.041 * (1 - 0.25 * (Math.cos(angle) < 0)))];
    }, { isClosed: true }));
    this.b.box(sole, [0.036, heel, 0.05], back.x + 0.026, heel / 2, middle(back.x + 0.026));
    if (buckle) this.b.box(buckle, [0.008, 0.02, 0.028], ankle.x + 0.055, ankle.y - 0.012, middle(ankle.x + 0.055), 0, 0, 0.75);
  }
}

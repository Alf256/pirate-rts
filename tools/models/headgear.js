import * as THREE from 'three';
import { random } from './shared.js';
import { smooth } from './human.js';
import { lathe, surface, tube } from './tailor.js';

/** Coiffes, cheveux et barbes, taillés sur la tête mesurée par `human.js`. */
const TURN = Math.PI * 2;

/** Tour de tête au-dessus des sourcils : centre et demi-axes, avec un peu d'aise. */
export function fitOf(human) {
  const eye = human.joint('eye.R');
  const y = eye.y + 0.026;
  const [front, back, side] = [0, Math.PI, Math.PI / 2].map((angle) => human.skull.point(y, angle, 0.004));
  return { x: (front.x + back.x) / 2, y, long: (front.x - back.x) / 2, wide: side.z, eye };
}

/** Dessine dans le repère de la tête, penché en arrière de `tilt`. */
const onHead = (b, fit, tilt, draw) => b.tilted([fit.x, fit.y, 0], [0, 0, tilt], draw);

/** Bord de chapeau : `rim(angle)` rend [largeur, relevé de 0 à 1]. */
function brim(b, tile, fit, rim, { columns = 30, rows = 3, trim = null } = {}) {
  const at = (angle, share) => {
    const [width, up] = rim(angle);
    const slope = up * 1.42;
    // Il part à plat, puis se relève.
    const [out, high] = [share * width * Math.cos(slope * Math.min(1, share * 1.6)), share * width * Math.sin(slope)];
    return new THREE.Vector3(Math.cos(angle) * (fit.long + out), high - 0.004, Math.sin(angle) * (fit.wide + out));
  };
  b.add(tile, surface(columns, rows, (u, v) => [at(u * TURN, v), 1 - 0.12 * v], { isClosed: true }));
  if (!trim) return at;
  const stops = Array.from({ length: columns + 1 }, (_, i) => at((i / columns) * TURN, 1));
  b.add(trim, tube(stops.map(({ x, y, z }) => [x, y, z, 0.0045]), 4));
  return at;
}

/** Plume : une lame souple et bombée, qui retombe vers l'arrière. */
export function plume(b, tile, points, wide) {
  const curve = new THREE.CatmullRomCurve3(points.map((point) => new THREE.Vector3(...point)));
  const { next } = random(points.length * 31 + 7);
  const start = next() * TURN;
  b.add(tile, surface(6, 9, (u, v) => {
    const at = curve.getPoint(v);
    const along = curve.getTangent(v);
    const side = new THREE.Vector3(0, 0, 1).addScaledVector(along, -along.z).normalize();
    const up = along.clone().cross(side);
    const width = wide * Math.sin(Math.min(1, 0.16 + v * 1.1) * Math.PI * 0.94) ** 0.6 * (1 + 0.14 * Math.sin(v * 34 + start));
    const across = u * 2 - 1;
    return [
      at.addScaledVector(side, across * width).addScaledVector(up, (0.42 - across * across * 0.8) * width),
      1 - 0.2 * Math.abs(across) + 0.09 * Math.sin(v * 34 + start + across * 3),
    ];
  }));
}

/** Tricorne : trois pans relevés contre la calotte, une pointe devant. */
export function tricorne(b, fit, { tile = 'coal', trim = null, plumeTile = null, knot = null } = {}) {
  onHead(b, fit, 0.12, () => {
    b.add(tile, lathe([[fit.long + 0.001, -0.006], [fit.long * 0.99, 0.03], [fit.long * 0.86, 0.058], [fit.long * 0.5, 0.071], [0.001, 0.073]], 14, fit.wide / fit.long));
    const at = brim(b, tile, fit, (angle) => {
      const up = smooth(0.12, 0.75, (1 - Math.cos(angle * 3)) / 2);
      return [0.092 - 0.012 * up, 0.12 + up * 0.88];
    }, { columns: 36, trim });
    const pin = at(-Math.PI / 3, 0.62);
    if (knot) {
      b.cylinder(knot, [0.019, 0.019, 0.006, 9], pin.x + 0.002, pin.y, pin.z - 0.006, Math.PI / 2, Math.PI / 6);
      b.add('gold', new THREE.OctahedronGeometry(0.008, 0), pin.x + 0.004, pin.y, pin.z - 0.011);
    }
    if (plumeTile) plume(b, plumeTile, [[pin.x, pin.y, pin.z], [pin.x - 0.05, pin.y + 0.05, pin.z + 0.012], [pin.x - 0.13, pin.y + 0.052, pin.z + 0.02], [pin.x - 0.2, pin.y - 0.005, pin.z + 0.02]], 0.027);
  });
}

/** Chapeau à large bord, relevé d'un côté si `isPinned`. */
export function wideHat(b, fit, { tile = 'coal', band = 'gold', plumes = [], isPinned = true, width = 0.1, high = 0.07, trim = null } = {}) {
  onHead(b, fit, 0.17, () => {
    b.add(tile, lathe([[fit.long + 0.001, -0.004], [fit.long * 0.96, 0.03], [fit.long * 0.84, high * 0.9], [fit.long * 0.6, high + 0.004], [0.001, high]], 14, fit.wide / fit.long));
    b.add(band, lathe([[fit.long + 0.004, 0.0], [fit.long + 0.003, 0.018]], 14, fit.wide / fit.long));
    brim(b, tile, fit, (angle) => {
      const pinned = isPinned ? smooth(0.35, 0.95, -Math.sin(angle + 0.2)) : 0;
      return [width * (1 + 0.06 * Math.sin(angle * 2 + 1)), 0.05 + 0.09 * Math.sin(angle * 3 + 0.6) + pinned * 0.8];
    }, { columns: 32, trim });
    plumes.forEach(([plumeTile, lift], i) => plume(b, plumeTile, [
      [0.02 - i * 0.02, 0.03, -fit.wide - 0.012], [-0.05 - i * 0.02, 0.085 + lift, -fit.wide - 0.004],
      [-0.14 - i * 0.02, 0.09 + lift, -fit.wide + 0.02], [-0.215 - i * 0.012, 0.015 + lift, -fit.wide + 0.03 + i * 0.02],
    ], 0.033));
  });
}

/** Morion : calotte à haute crête, bord en pointe devant et derrière. */
export function morion(b, fit, { plumeTile = null, trim = 'gold', hasCrest = true } = {}) {
  onHead(b, fit, 0.04, () => {
    const flat = fit.wide / fit.long;
    const high = hasCrest ? 0.083 : 0.105;
    const dome = Array.from({ length: 7 }, (_, i) => {
      const share = i / 6;
      return [Math.max(0.001, fit.long * 1.05 * Math.cos(share * Math.PI * 0.5) ** (hasCrest ? 0.75 : 0.9)), high * Math.sin(share * Math.PI * 0.5)];
    });
    b.add('steel', lathe([[fit.long * 1.05, -0.012], ...dome], 16, flat));
    b.add(trim, lathe([[fit.long * 1.05 + 0.004, -0.006], [fit.long * 1.05 + 0.004, 0.006]], 16, flat));
    if (hasCrest) {
      // Crête : une lame en demi-lune.
      b.add('steel', surface(12, 4, (u, v) => {
        const angle = u * Math.PI;
        const reach = v < 0.5 ? v * 2 : 2 - v * 2;
        const out = 1 + reach * 0.42 * Math.sin(angle) ** 0.5;
        return [new THREE.Vector3(Math.cos(angle) * fit.long * 0.98 * (0.9 + 0.1 * out), Math.sin(angle) * high * out, (0.5 - v) * 0.02 * (1.2 - reach))];
      }));
    }
    for (let i = 0; i < 10; i++) {
      const angle = (i / 10) * TURN + 0.3;
      b.add('pale', new THREE.OctahedronGeometry(0.0048, 0), Math.cos(angle) * (fit.long * 1.05 + 0.005), 0.0, Math.sin(angle) * (fit.wide * 1.05 + 0.005));
    }
    brim(b, 'steel', { long: fit.long * 1.04, wide: fit.wide * 1.04 }, (angle) => {
      const tip = Math.cos(angle) ** 2;
      return [0.03 + 0.06 * tip ** 2, hasCrest ? -0.32 + 0.82 * tip : -0.2];
    }, { columns: 28, rows: 3 });
    if (plumeTile) plume(b, plumeTile, [[-fit.long * 0.95, 0.03, 0.01], [-0.12, 0.1, 0.01], [-0.19, 0.09, 0.01], [-0.23, 0.0, 0.01]], 0.03);
  });
  // Jugulaire.
  const { skull } = b.human;
  for (const side of [-1, 1]) {
    b.add('leather', tube([[fit.y - 0.005, 1.5], [fit.eye.y - 0.035, 1.35], [fit.eye.y - 0.066, 0.95]].map(([y, angle]) => (
      [...skull.point(y, side * angle, 0.003).toArray(), 0.005, 0.003])), 4));
  }
}

/** Foulard noué derrière la tête. */
export function bandana(b, fit, { tile = 'redCloth' } = {}) {
  const { skull, top } = b.human;
  const low = (angle) => fit.y - 0.012 - 0.02 * smooth(0.2, -1, Math.cos(angle));
  const wave = (angle, v) => Math.sin(angle * 5 + v * 9) * 0.5 + Math.sin(angle * 9 - v * 5) * 0.5;
  b.add(tile, surface(18, 8, (u, v) => {
    const angle = u * TURN;
    const y = low(angle) + (top + 0.002 - low(angle)) * Math.min(1, v * 1.14) ** 0.8;
    const point = skull.point(Math.min(y, top - 0.004), angle, 0.0105 + wave(angle, v) * 0.0022);
    // Le dernier rang ferme le dessus.
    const size = v === 1 ? 0.01 : 1;
    return [new THREE.Vector3(fit.x + (point.x - fit.x) * size, y + 0.008 * v + (v === 1 ? 0.004 : 0), point.z * size), 1 + wave(angle, v) * 0.13];
  }, { isClosed: true, isOnBody: true }));
  b.add(tile, tube(Array.from({ length: 19 }, (_, i) => {
    const angle = (i / 18) * TURN;
    return [...skull.point(low(angle) + 0.004, angle, 0.009).toArray(), 0.0065, 0.009];
  }), 5));
  const knot = skull.point(low(Math.PI) + 0.006, Math.PI, 0.016);
  b.add(tile, new THREE.IcosahedronGeometry(0.016, 1), knot.x, knot.y, knot.z);
  for (const [side, long] of [[-1, 0.1], [0.55, 0.075]]) {
    b.add(tile, tube([
      [knot.x, knot.y, knot.z, 0.006], [knot.x - 0.03, knot.y - 0.015, knot.z + side * 0.016, 0.004, 0.017],
      [knot.x - 0.038, knot.y - long * 0.6, knot.z + side * 0.026, 0.003, 0.02], [knot.x - 0.03, knot.y - long, knot.z + side * 0.032, 0.002, 0.013],
    ], 5));
  }
}

/**
 * Cheveux derrière et sur les côtés, jusqu'à `low` au-dessous des yeux. `spread` : demi-angle
 * laissé au visage. Ceux du dessus sont cachés par la coiffe, sauf si `hasTop`.
 */
export function hair(b, fit, { tile = 'hair', tint = 1, low = 0.09, spread = 1.25, thick = 0.014, wave = 0.006, tail = null, hasTop = false, high = 0.025 } = {}) {
  const { skull, top } = b.human;
  const from = hasTop ? top : fit.y + high;
  const lock = (angle, v) => Math.sin(angle * 11 + v * 5) * 0.6 + Math.sin(angle * 5 - v * 8) * 0.4;
  b.add(tile, surface(20, 8, (u, v) => {
    const open = spread - 0.28 * smooth(0.55, 1, v);
    const angle = open + u * (TURN - open * 2);
    const y = from + (fit.eye.y - low - from) * v;
    const depth = lock(angle, v);
    // Sous la nuque, les mèches tombent droit au lieu de suivre le cou.
    const point = skull.point(Math.max(y, fit.eye.y - 0.05), angle, thick * (0.5 + 0.5 * smooth(0, 0.3, v)) + depth * wave);
    const shrink = hasTop ? smooth(0, 0.22, v) * 0.98 + 0.02 : 1;
    const pinch = 1 - 0.12 * smooth(0.75, 1, v);
    return [new THREE.Vector3(fit.x + (point.x - fit.x) * shrink * pinch, y + depth * 0.004 * v, point.z * shrink * pinch), tint * (1 + depth * 0.24)];
  }, { isOnBody: true }));
  if (!tail) return;
  // Queue nouée d'un ruban.
  const root = skull.point(fit.eye.y - low + 0.015, Math.PI, 0.012);
  b.add(tail, new THREE.TorusGeometry(0.012, 0.006, 5, 8), root.x - 0.004, root.y - 0.012, 0, Math.PI / 2);
  b.add(tile, tube([[root.x, root.y, 0, 0.014], [root.x - 0.008, root.y - 0.035, 0, 0.016, 0.014], [root.x - 0.004, root.y - 0.085, 0, 0.012], [root.x + 0.002, root.y - 0.125, 0, 0.002]], 6, () => tint));
}

/** Moustache, barbiche ou barbe pleine. */
export function beard(b, fit, { tile = 'hair', tint = 1, kind = 'full', long = 0.03 } = {}) {
  const { skull } = b.human;
  const mouth = b.human.joint('oris05').y;
  const lip = mouth + 0.012;
  for (const side of [-1, 1]) {
    b.add(tile, tube([[0.04, 0.002, 0.0055], [0.3, 0.0, 0.0065], [0.55, -0.006, 0.0045], [0.72, kind === 'goatee' ? 0.004 : -0.02, 0.0015]].map(([angle, y, wide]) => (
      [...skull.point(lip + y, side * angle, 0.004).toArray(), wide])), 5, () => tint));
  }
  if (kind === 'moustache') return;
  if (kind === 'goatee') {
    const chin = skull.point(mouth - 0.026, 0, 0.002);
    b.add(tile, tube([[chin.x - 0.002, mouth - 0.014, 0, 0.006], [chin.x + 0.001, mouth - 0.03, 0, 0.0125, 0.011], [chin.x + 0.004, mouth - 0.05, 0, 0.008], [chin.x + 0.008, mouth - 0.066, 0, 0.001]], 6, () => tint));
    return;
  }
  const curl = (angle, v) => Math.sin(angle * 9 + v * 6) * 0.6 + Math.sin(angle * 15 - v * 11) * 0.4;
  b.add(tile, surface(16, 6, (u, v) => {
    const angle = (u - 0.5) * 2.9;
    // Le bord du haut descend des oreilles sous la lèvre.
    const high = mouth - 0.012 + 0.05 * Math.min(1, Math.abs(angle) / 1.35) ** 1.6;
    const low = mouth - 0.05 - long * Math.cos(angle * 0.9) ** 2;
    const y = high + (low - high) * v;
    const depth = curl(angle, v);
    const point = skull.point(Math.max(y, mouth - 0.045), angle, (0.003 + 0.012 * Math.sin(Math.min(1, v * 1.25) * Math.PI * 0.62)) + depth * 0.002);
    const pinch = 1 - 0.3 * smooth(0.55, 1, v);
    return [new THREE.Vector3(fit.x + (point.x - fit.x) * (1 - (1 - pinch) * 0.4), y, point.z * pinch), tint * (1 + depth * 0.22)];
  }));
}

/** Yeux, sourcils et dents ne se voient qu'en gros plan : le blanc, la pupille et un trait. */
export function eyes(b, { tint = 1, brow = 'hair', isAngry = false } = {}) {
  const { skull } = b.human;
  for (const side of [-1, 1]) {
    const eye = b.human.joint(side < 0 ? 'eye.L' : 'eye.R');
    const angle = Math.atan2(eye.z, 0.075);
    b.add('bone', new THREE.SphereGeometry(0.0125, 7, 5), eye.x, eye.y, eye.z);
    b.add('shadow', new THREE.SphereGeometry(0.0062, 6, 4), eye.x + 0.0078, eye.y + 0.0005, eye.z);
    const at = (turn, y) => skull.point(eye.y + y, side * (Math.abs(angle) + turn), 0.0015).toArray();
    b.add(brow, tube([[...at(-0.2, isAngry ? 0.0125 : 0.015), 0.0035, 0.004], [...at(0.05, 0.02), 0.0035, 0.0045], [...at(0.32, 0.0165), 0.002]], 4, () => tint));
  }
}

import * as THREE from 'three';
import { clothRegion, fitUv, grid, pennantRegion } from './builder.js';

/**
 * Voiles, mâts, cordages et pavillons des navires.
 * Cotes du navire d'origine : +X vers l'avant, +Z vers tribord.
 */

const vector = (point) => new THREE.Vector3(...point);
const between = (from, to, share) => from.map((value, k) => value + (to[k] - value) * share);

/** Voile carrée entre deux lignes, gonflée vers l'avant. */
function squareSail(b, faction, [left, right], [lowLeft, lowRight], isMarked, full = 1) {
  const [a, c, d, e] = [left, right, lowLeft, lowRight].map(vector);
  const along = c.clone().sub(a).normalize();
  const forward = new THREE.Vector3(along.z, 0, -along.x);
  const height = a.y - d.y;
  const belly = Math.min(height * 0.32, 1.9) * full;
  const geometry = grid(10, 8, (u, v) => {
    const point = d.clone().lerp(e, u).lerp(a.clone().lerp(c, u), v);
    const arch = Math.sin(Math.PI * u);
    point.addScaledVector(forward, 0.25 + belly * arch ** 0.55 * Math.sin(Math.PI * Math.min(1, v * 0.86 + 0.1)) ** 0.7);
    // Les points d'écoute tirent les coins vers le bas.
    point.y += arch * height * 0.11 * (1 - v);
    return [point.toArray(), [u, 1 - v]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, isMarked ? 0 : 1)), { yard: a.clone().lerp(c, 0.5).toArray() });
}

/** Voiles carrées d'un plan. `marked` : celles qui portent la marque du camp. `full` : leur gonflement. */
export function addSquareSails(b, faction, { yards = {}, sails = [], marked, full }) {
  const inward = ([a, c], share, drop) => [a, c].map((point, i) => {
    const other = i ? a : c;
    return point.map((value, k) => (value + other[k]) / 2 + ((value - other[k]) / 2) * share - (k === 1 ? drop : 0));
  });
  for (const [name, low] of sails) {
    const head = inward(yards[name], 0.92, 0.12);
    const isCourse = typeof low === 'number';
    const foot = isCourse
      ? inward(yards[name], 0.97, yards[name][0][1] - low)
      : inward(yards[low], 0.92, -0.35);
    squareSail(b, faction, head, foot, marked?.includes(name) ?? (!isCourse && name.endsWith('Top')), full);
    // Écoutes des basses voiles, vers la muraille.
    if (isCourse) for (const [x, y, z] of foot) b.line([x + 0.25, y, z], [x - 4.2, y - 2.6, z * 0.96], 0.04);
  }
}

/** Voile à trois coins, gonflée de `belly` vers tribord. */
function threeCorners(b, faction, corners, belly, row = 1) {
  const [peak, tack, clew] = corners.map(vector);
  const geometry = grid(8, 8, (u, v) => {
    const point = peak.clone().lerp(tack, u).lerp(clew.clone().lerp(tack, u), v);
    point.z += Math.sin(Math.PI * u) * Math.sin(Math.PI * v) * belly;
    return [point.toArray(), [0.05 + u * 0.9, 0.04 + v * 0.9]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, row)));
}

/** Voile latine des modèles d'origine, sur leur antenne. */
export function addLateen(b, faction, { lateen }) {
  if (!lateen) return;
  threeCorners(b, faction, lateen, 1.1);
  const [x, y] = lateen[2];
  b.line(lateen[2], [x + 0.6, y - 1.6, 0.4], 0.04);
}

/** Espar rond d'un point à un autre, plus fin au bout. */
export function spar(b, from, to, thick, thin = thick * 0.6, tile = 'darkPlanks') {
  const step = vector(to).sub(vector(from));
  const saved = b.matrix.clone();
  b.matrix.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion()
    .setFromUnitVectors(new THREE.Vector3(0, 1, 0), step.clone().normalize())).setPosition(vector(from)));
  b.cylinder(tile, [thin, thick, step.length(), 8], 0, step.length() / 2, 0);
  b.matrix.copy(saved);
}

/** Bas mât et mât de hune, avec leurs barres et leur pomme. */
export function mast(b, foot, head, thick) {
  const cap = between(foot, head, 0.62);
  spar(b, foot, between(foot, head, 0.68), thick, thick * 0.8);
  spar(b, cap, head, thick * 0.62, thick * 0.32);
  b.box('darkPlanks', [thick * 3.4, 0.12, thick * 6], ...cap);
  b.box('planks', [thick * 2.4, 0.22, thick * 2.4], ...between(foot, head, 0.68));
  b.add('gold', new THREE.SphereGeometry(thick * 0.5, 7, 5), ...head);
}

/** Haubans des deux bords et leurs enfléchures. `rail` donne le haut du bord : [z, y]. */
export function shrouds(b, rail, foot, head, share, spread) {
  const top = between(foot, head, share);
  for (const side of [-1, 1]) {
    const ends = spread.map((gap) => {
      const [z, y] = rail(foot[0] + gap, side);
      return [foot[0] + gap, y - 0.35, z + side * 0.12];
    });
    for (const end of ends) b.line(end, top, 0.045);
    b.beam('darkPlanks', ends[0], ends.at(-1), 0.16, 0.12);
    for (let step = 0.1; step < 0.86; step += 0.07) {
      b.line(between(ends[0], top, step), between(ends.at(-1), top, step), 0.03);
    }
  }
}

/** Écarte de l'axe un point de bôme ou de corne, d'autant plus qu'il est loin du mât. */
const swung = ([x, y], hinge, turn) => [hinge + (x - hinge) * Math.cos(turn), y, Math.abs(x - hinge) * Math.sin(turn)];

/**
 * Voile à corne : [x, y] du mât en haut, du bout de la corne, du mât en bas et du bout
 * de la bôme. `turn` : ce que la bôme s'écarte vers tribord.
 */
export function gaffSail(b, faction, [throat, peak, tack, clew], turn = 0.3, isMarked = true) {
  const hinge = tack[0];
  const [a, c] = [swung(throat, hinge, 0), swung(peak, hinge, turn * 1.5)];
  const [d, e] = [swung(tack, hinge, 0), swung(clew, hinge, turn)];
  spar(b, a, between(a, c, 1.06), 0.13, 0.08);
  spar(b, between(e, d, 1.02), between(d, e, 1.05), 0.15, 0.1);
  const [high, end, low, corner] = [a, c, d, e].map(vector);
  const belly = 0.09 * (low.distanceTo(corner) + low.distanceTo(high));
  const geometry = grid(10, 8, (u, v) => {
    const point = low.clone().lerp(corner, u).lerp(high.clone().lerp(end, u), v);
    point.z += belly * Math.sin(Math.PI * Math.min(1, u * 0.85 + 0.08)) * Math.sin(Math.PI * Math.min(1, v * 0.9 + 0.06));
    point.y += Math.sin(Math.PI * u) * 0.25 * (1 - v);
    return [point.toArray(), [1 - u, 1 - v]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, isMarked ? 0 : 1)));
}

/** Voile latine et son antenne : [x, y] du bout bas, du bout haut, puis du point d'écoute. */
export function lateenSail(b, faction, [low, high, clew], turn = 0.28, isMarked = false) {
  const [a, c, e] = [low, high, clew].map((point) => swung(point, low[0], turn));
  // L'antenne croise le mât au tiers de sa longueur, et passe à côté.
  const shift = 0.25 - 0.35 * Math.abs(high[0] - low[0]) * Math.sin(turn);
  for (const point of [a, c, e]) point[2] += shift;
  const middle = between(a, c, 0.5);
  middle[1] -= 0.25;
  spar(b, between(a, c, -0.03), middle, 0.12, 0.17);
  spar(b, middle, between(a, c, 1.04), 0.17, 0.07);
  threeCorners(b, faction, [c, a, e], 1.5, isMarked ? 0 : 1);
  b.line(e, [e[0] - 1.2, e[1] - 1.4, e[2] * 0.7], 0.04);
}

/** Flèche : la petite voile entre une corne et le haut du mât. [x, y] du haut, du mât, puis de la corne. */
export function gaffTopsail(b, faction, [head, tack, clew], turn = 0.45) {
  threeCorners(b, faction, [head, tack, clew].map((point) => swung(point, tack[0], turn)), 0.6);
}

/** Foc, tenu par son étai : [x, y] du haut, de la pointe avant, puis du point d'écoute. */
export function jib(b, faction, [head, tack, clew]) {
  b.line([...head, 0], [...tack, 0], 0.045);
  threeCorners(b, faction, [[...head, 0], [...tack, 0], [...clew, 0.7]], 0.9);
  b.line([...clew, 0.7], [clew[0] - 2.2, clew[1] - 1.3, 1.4], 0.04);
}

/** Femme dorée sous le beaupré, penchée vers l'avant, au bout de l'étrave [x, y]. */
export function figurehead(b, [x, y], size) {
  b.tilted([x, y, 0], [0, 0, -0.55], () => {
    const ball = (radius, ...place) => b.add('gold', new THREE.SphereGeometry(radius * size, 10, 7), ...place.map((value) => value * size));
    b.cylinder('gold', [0.2 * size, 0.42 * size, 1.3 * size, 10], 0, 0.3 * size, 0);
    ball(0.3, 0, 1.12, 0);
    ball(0.21, 0.08, 1.62, 0);
    ball(0.17, -0.12, 1.7, 0);
    for (const side of [-1, 1]) {
      spar(b, [0, 1.25 * size, side * 0.25 * size], [-0.5 * size, 0.55 * size, side * 0.55 * size], 0.1 * size, 0.07 * size, 'gold');
      // Volutes de l'étrave.
      spar(b, [-0.1 * size, -0.1 * size, side * 0.2 * size], [-2 * size, -0.35 * size, side * 0.62 * size], 0.12 * size, 0.05 * size, 'gold');
    }
  });
}

/** Vergues que le modèle d'origine n'a pas. */
export function addYards(b, yards) {
  for (const [a, c] of Object.values(yards)) {
    const middle = between(a, c, 0.5);
    for (const end of [a, c]) spar(b, middle, between(middle, end, 1.06), 0.15, 0.07);
  }
}

function pennant(b, faction, x, y, length) {
  const geometry = grid(12, 1, (u, v) => [
    [u * length, (0.5 - v) * 0.9 * (1 - u * 0.75) - 0.6 * u * u, 0], [u, v],
  ]);
  b.raw('cloth', fitUv(geometry, pennantRegion(faction)).applyMatrix4(
    new THREE.Matrix4().makeRotationY(Math.PI - 0.45).setPosition(x, y, 0),
  ), { mast: [x, y, 0] });
}

export function addFlags(b, faction, { size, heads, staff, isStaffDrawn }) {
  const scale = (size[1] - size[0]) / 34;
  const [x, y] = heads.main;
  b.cylinder('darkPlanks', [0.06, 0.08, 4 * scale, 6], x, y + 1.2 * scale, 0);
  b.flag(faction, x, y + 1.5 * scale, 0, 5.2 * scale, 3.3 * scale, Math.PI - 0.5);
  for (const head of [heads.fore, heads.mizzen].filter(Boolean)) pennant(b, faction, head[0], head[1] - 0.3, 6 * scale);
  if (isStaffDrawn) spar(b, [staff[0] + 0.5, staff[1] - 5 * scale, 0], [...staff, 0], 0.08, 0.05);
  b.flag(faction, staff[0] + 0.15, staff[1] - 1.5 * scale, 0, 4.4 * scale, 2.9 * scale, Math.PI - 0.35);
}

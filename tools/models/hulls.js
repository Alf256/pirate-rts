import * as THREE from 'three';
import { lighten, loadShip, readySimplifier, toGeometry } from './historic.js';

/** Coques des navires : leurs pièces réunies, puis refaçonnées pour chaque plan. */

/** Longueur commune des modèles exportés, beaupré compris. */
const LENGTH = 12.6;
export const WHOLE = [0, 0, 1, 1];

/** Pièces de la pinasse réunies dans une seule image : [x, y, taille] en pixels. */
export const PINNACE_SHEET = [4096, 2048];
export const PINNACE_CELLS = {
  hull: [0, 0, 2048], aft: [2048, 0, 1024], details: [3072, 0, 1024], deck: [2048, 1024, 1024], interior: [3072, 1024, 1024],
};
const pinnaceRegion = (part) => {
  const [x, y, size] = PINNACE_CELLS[part];
  return [x / PINNACE_SHEET[0], y / PINNACE_SHEET[1], size / PINNACE_SHEET[0], size / PINNACE_SHEET[1]];
};

/** Valeur d'une courbe donnée par ses points [x, valeur], rangés de l'arrière vers l'avant. */
function along(curve, x) {
  const next = curve.findIndex(([at]) => at > x);
  if (next === 0) return curve[0][1];
  if (next < 0) return curve.at(-1)[1];
  const [[a, low], [c, high]] = [curve[next - 1], curve[next]];
  return low + ((high - low) * (x - a)) / (c - a);
}

/**
 * Où va un point de la coque d'origine :
 * - `sheer` : { from, cap, shares } abaisse les gaillards. Entre `from` et `cap`, la hauteur
 *   est multipliée par la part donnée le long du navire ; plus haut, tout descend d'autant.
 * - `raise` : { from, over, by, sheer } étire la muraille de `by` à partir de `from`, sur `over`
 *   de haut, pour des ponts de plus. `sheer` suit le relèvement de la proue et de la poupe ;
 *   `poop` : [début, fin, hauteur] relève encore la poupe.
 * - `beak` : [début, part] raccourcit ce qui dépasse à l'avant.
 * - `steeve` : [début, pente] relève le beaupré et ses cordages.
 */
export function mover({ sheer, raise, beak, steeve }) {
  return ([x, y, z]) => {
    let height = y;
    if (sheer && y > sheer.from) {
      const share = along(sheer.shares, x);
      height = sheer.from + (Math.min(y, sheer.cap) - sheer.from) * share + Math.max(0, y - sheer.cap);
    }
    if (raise) {
      const share = (height - raise.from - raise.sheer * x * x) / raise.over;
      const step = Math.min(1, Math.max(0, share));
      height += raise.by * step;
      if (raise.poop) {
        const [from, to, by] = raise.poop;
        height += by * step * Math.min(1, Math.max(0, (x - from) / (to - from)));
      }
    }
    if (steeve) height += Math.max(0, x - steeve[0]) * steeve[1];
    return [beak && x > beak[0] ? beak[0] + (x - beak[0]) * beak[1] : x, height, z];
  };
}

/** Refaçonne une pièce du navire d'origine, normales comprises. */
export function reshape(part, plan) {
  if (!plan.sheer && !plan.raise && !plan.beak && !plan.steeve) return part;
  const move = mover(plan);
  const [position, normal] = [part.position.slice(), part.normal.slice()];
  const STEP = 0.01;
  for (let i = 0; i < position.length; i += 3) {
    const point = [...part.position.subarray(i, i + 3)];
    const moved = move(point);
    const columns = [0, 1, 2].map((axis) => {
      const beside = move(point.map((value, k) => value + (k === axis ? STEP : 0)));
      return new THREE.Vector3(...beside.map((value, k) => (value - moved[k]) / STEP));
    });
    const [a, b, c] = columns;
    // Une normale suit la surface : on la multiplie par les cofacteurs du déplacement.
    const turned = new THREE.Vector3()
      .addScaledVector(b.clone().cross(c), part.normal[i])
      .addScaledVector(c.clone().cross(a), part.normal[i + 1])
      .addScaledVector(a.clone().cross(b), part.normal[i + 2])
      .normalize();
    position.set(moved, i);
    normal.set(turned.toArray(), i);
  }
  return { ...part, position, normal };
}

/** Pièces d'un type de navire, et sa coque allégée. */
export async function loadHull(plan) {
  const parts = await loadShip(plan.source);
  await readySimplifier();
  const isPinnace = plan.image === 'pinnace';
  const names = isPinnace ? Object.keys(PINNACE_CELLS) : ['hull'];
  const hull = toGeometry(names.map((name) => ({
    part: reshape(lighten(parts[name], plan.share), plan), region: isPinnace ? pinnaceRegion(name) : WHOLE,
  })));
  return { parts, hull };
}

/** Des cotes du navire d'origine à celles du modèle exporté. */
export function placeOf({ size: [stern, bow], stretch: [tall, wide] = [1, 1], middle, water }) {
  const scale = LENGTH / (bow - stern);
  return new THREE.Matrix4().makeScale(scale, scale * tall, scale * wide)
    .multiply(new THREE.Matrix4().makeTranslation(-middle, -water, 0));
}

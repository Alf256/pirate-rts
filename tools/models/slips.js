import * as THREE from 'three';
import { barrel, planksPile } from './props.js';
import { random } from './shared.js';
import { hullOf } from './ships.js';
import { layered } from './worksite_parts.js';

/**
 * Navires en construction sur leur cale : quille, puis membrures. Elles suivent la
 * vraie coque, que le jeu montre ensuite par-dessus. Mêmes cotes que les navires.
 */

/** Tablier de la cale, sous la quille. */
const DECK = -1.45;
const RIBS = 17;

/** Mesure la coque : ce que touche un rayon parti de `from`. */
function gauge(hull) {
  const solid = new THREE.Mesh(hull, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }));
  return (from, direction) => new THREE.Raycaster(new THREE.Vector3(...from), new THREE.Vector3(...direction))
    .intersectObject(solid)[0]?.point;
}

/** Points d'une membrure, de la quille au plat-bord, du côté des z positifs. */
function rib(touch, x) {
  const foot = touch([x, -20, 0.02], [0, 1, 0]);
  if (!foot) return [];
  const points = [[x, foot.y + 0.05, 0]];
  for (let y = foot.y + 0.18; y < 4; y += 0.24) {
    const side = touch([x, y, 20], [0, 0, -1]);
    if (!side || side.z < 0.08) break;
    points.push([x, y, side.z - 0.07]);
  }
  return points;
}

const mirrored = ([x, y, z]) => [x, y, -z];

async function slip(name) {
  const hull = await hullOf(name);
  hull.computeBoundingBox();
  const { min, max } = hull.boundingBox;
  const touch = gauge(hull);
  const [stern, bow] = [min.x + 0.35, max.x - 0.9];
  const ribs = Array.from({ length: RIBS }, (_, i) => rib(touch, stern + ((bow - stern) * i) / (RIBS - 1)))
    .filter((points) => points.length > 3);
  // Sans la voûte de l'arrière, bien au-dessus de la quille.
  const keel = ribs.map(([[x, y]]) => [x, y - 0.06, 0]).filter(([, y]) => y < min.y + 0.5);
  const front = [];
  for (let y = keel.at(-1)[1] + 0.2; y < 2.2; y += 0.3) {
    const point = touch([20, y, 0.01], [-1, 0, 0]);
    // Plus haut que l'étrave, le rayon finit sur le pont.
    if (!point || point.x < bow - 0.7) break;
    front.push([point.x - 0.05, y, 0]);
  }
  const both = (b, from, to, ...size) => {
    b.beam('planks', from, to, ...size);
    b.beam('planks', mirrored(from), mirrored(to), ...size);
  };
  const middle = (min.x + max.x) / 2;
  const width = Math.max(...ribs.flat().map(([, , z]) => z));
  const half = width + 1.25;
  return layered({
    '1_4': (b) => {
      const { range } = random(17);
      const length = max.x - min.x + 1.2;
      // Tablier de planches sur ses pieux.
      const count = Math.round(length / 0.36);
      for (let i = 0; i < count; i++) {
        b.box(i % 5 ? 'greyPlanks' : 'planks', [length / count - 0.03, 0.1, half * 2 + range(-0.12, 0.12)],
          middle + ((i + 0.5) / count - 0.5) * length, DECK + range(-0.012, 0.012), range(-0.05, 0.05));
      }
      for (const z of [-1, 0, 1]) b.box('darkPlanks', [length - 0.2, 0.18, 0.18], middle, DECK - 0.14, z * (half - 0.35));
      for (let i = 0; i <= 5; i++) {
        for (const z of [-1, 1]) {
          b.cylinder('darkPlanks', [0.13, 0.15, 3.6, 7], middle + (i / 5 - 0.5) * (length - 0.5), DECK - 1.85, z * (half - 0.35), range(-0.03, 0.03));
        }
      }
      // Tins sous la quille.
      for (const [x, y] of keel.filter((_, i) => i % 2 === 0)) {
        b.box('darkPlanks', [0.3, y - DECK, 0.62], x, (y + DECK) / 2, 0);
      }
      planksPile(b, middle - 1.6, DECK + 0.05, half - 0.45, 0.05, 2);
      barrel(b, middle + 1.2, DECK + 0.05, half - 0.4);
      barrel(b, middle + 1.65, DECK + 0.05, half - 0.5);
    },
    '1_2': (b) => {
      for (let i = 0; i + 1 < keel.length; i++) b.beam('planks', keel[i], keel[i + 1], 0.2, 0.22);
      const stem = [keel.at(-1), ...front];
      for (let i = 0; i + 1 < stem.length; i++) b.beam('planks', stem[i], stem[i + 1], 0.18, 0.2);
      const [[x, y]] = keel;
      b.beam('planks', [x, y, 0], [min.x + 0.1, 1.5, 0], 0.18, 0.2);
      b.beam('planks', [min.x + 0.13, 1.35, -0.55], [min.x + 0.13, 1.35, 0.55], 0.14);
    },
    '2_2': (b) => {
      for (const points of ribs) {
        for (let k = 0; k + 1 < points.length; k++) both(b, points[k], points[k + 1], 0.1, 0.12);
        const [x, y, z] = points[Math.min(points.length - 1, 5)];
        b.beam('planks', [x, y, -z], [x, y, z], 0.08);
      }
      // Lisses qui tiennent les membrures.
      for (const k of [2, 4, 6]) {
        for (let i = 0; i + 1 < ribs.length; i++) {
          if (ribs[i][k] && ribs[i + 1][k]) both(b, ribs[i][k], ribs[i + 1][k], 0.05, 0.13);
        }
      }
    },
    // Étais et échafaudage.
    '2_4': (b) => {
      ribs.filter((_, i) => i % 4 === 2).forEach((points) => {
        const [x, y, z] = points[Math.min(points.length - 1, 4)];
        for (const side of [-1, 1]) b.beam('darkPlanks', [x, DECK, side * (half - 0.15)], [x, y, side * (z + 0.08)], 0.09);
      });
    },
    '2_3': (b) => {
      for (const side of [-1, 1]) {
        const z = side * (width + 0.55);
        for (let i = 0; i < 5; i++) {
          const x = middle + (i / 4 - 0.5) * 7;
          b.cylinder('darkPlanks', [0.045, 0.055, 2.9, 5], x, DECK + 1.45, z);
          b.beam('darkPlanks', [x, 0.2, side * (width + 0.12)], [x, 0.2, z + side * 0.1], 0.05);
        }
        for (const out of [0.2, 0.42]) b.box('planks', [7.5, 0.05, 0.2], middle + out, 0.26, side * (width + out));
        b.beam('darkPlanks', [middle - 3.6, 0.8, z], [middle + 3.6, 0.82, z], 0.045);
      }
    },
  });
}

export const slips = Object.fromEntries(
  ['schooner', 'xebec', 'patache', 'aviso'].map((name) => [`slip_${name}`, () => slip(`ship_${name}`)]),
);

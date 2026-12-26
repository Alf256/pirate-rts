import * as THREE from 'three';
import { arcade, doorAt, windowAt } from './houses.js';
import { GROUND } from './courts.js';
import { banner, barrel, cannonballs, crate, flagpole, lantern, pot, sacks } from './props.js';
import { hipRoof } from './roofs.js';
import { sentryBox } from './towers.js';

/** Presidio espagnol : une enceinte blanche à créneaux, ses échauguettes et sa cour. */

const Y = GROUND + 0.02;
const TOWARDS_SEA = Math.PI / 2;
/** Demi-longueurs de l'enceinte, épaisseur et hauteur du chemin de ronde. */
export const WALLS = { x: 2.35, z: 1.95, thick: 0.42, height: 1.42 };
const SHIFT = -0.28;
const KEEP = { x: -1.5, z: -1.12, side: 1.35, height: 3.2 };

/** Les quatre murs : [milieu x, milieu z, longueur x, longueur z]. */
const sides = () => {
  const { x, z, thick } = WALLS;
  return [
    [x - thick / 2, 0, thick, z * 2], [-x + thick / 2, 0, thick, z * 2],
    [0, z - thick / 2, x * 2, thick], [0, -z + thick / 2, x * 2, thick],
  ];
};

function merlons(b, style) {
  const { x, z, height } = WALLS;
  const tooth = (i, k) => {
    b.box(style.wall, [0.24, 0.3, 0.24], i, height + 0.15, k);
    b.add('orangeRoof', new THREE.ConeGeometry(0.19, 0.12, 4), i, height + 0.36, k, 0, Math.PI / 4);
  };
  const row = (length) => {
    const count = Math.round((length * 2) / 0.46);
    return Array.from({ length: count - 1 }, (_, i) => ((i + 1) / count) * 2 * length - length);
  };
  for (const k of row(z)) {
    if (Math.abs(k) > 0.62) tooth(x - 0.12, k);
    tooth(-x + 0.12, k);
  }
  for (const i of row(x)) for (const side of [-1, 1]) tooth(i, side * (z - 0.12));
}

/** Porte fortifiée : arc d'ocre, armes d'Espagne et petit fronton. */
function gate(b, style) {
  b.at(WALLS.x - 0.06, 0, 0, TOWARDS_SEA, () => {
    b.box(style.wall, [1.4, 2.05, 0.5], 0, 1.02, -0.12);
    b.box('ochrePlaster', [1.5, 0.4, 0.58], 0, 0.18, -0.12);
    b.box('ochrePlaster', [1.52, 0.1, 0.6], 0, 2.05, -0.12);
    b.add(style.wall, new THREE.CylinderGeometry(0.46, 0.46, 0.4, 14, 1, false, -Math.PI / 2, Math.PI), 0, 2.08, -0.12, Math.PI / 2);
    b.add('ochrePlaster', new THREE.TorusGeometry(0.46, 0.055, 5, 12, Math.PI), 0, 2.09, 0.06);
    for (const side of [-1, 1]) {
      b.box('ochrePlaster', [0.16, 2, 0.12], side * 0.62, 1, 0.14);
      b.add('ochrePlaster', new THREE.SphereGeometry(0.1, 8, 6), side * 0.62, 2.2, 0.02);
      lantern(b, side * 0.62, 1.15, 0.26);
    }
    b.at(0, 0, 0.13, 0, () => doorAt(b, style, 0, { w: 0.8, h: 0.98, isArched: true, hasLantern: false }));
    // Armes d'or et de gueules.
    b.box('gold', [0.44, 0.5, 0.04], 0, 1.76, 0.16);
    for (const [i, k, tile] of [[-0.1, 0.11, 'redCloth'], [0.1, 0.11, 'pale'], [-0.1, -0.11, 'pale'], [0.1, -0.11, 'redCloth']]) {
      b.box(tile, [0.18, 0.2, 0.03], i, 1.76 + k, 0.19);
    }
    b.add('gold', new THREE.CylinderGeometry(0.2, 0.15, 0.12, 8), 0, 2.09, 0.2);
  });
}

/** Donjon carré dans l'angle du fond : belvédère à arcades et tuiles. */
function keep(b, style) {
  const { x, z, side, height } = KEEP;
  b.at(x, 0, z, 0, () => {
    b.box(style.wall, [side, height, side], 0, height / 2, 0);
    b.box('ochrePlaster', [side + 0.14, 0.4, side + 0.14], 0, 0.18, 0);
    for (const y of [1.7, height - 0.04]) b.box('ochrePlaster', [side + 0.12, 0.1, side + 0.12], 0, y, 0);
    for (const turn of [0, 1, 2, 3]) {
      b.at(0, 0, 0, (turn * Math.PI) / 2, () => {
        b.at(0, 0, side / 2, 0, () => windowAt(b, style, 0, 2.3, { w: 0.28, h: 0.46, hasShutters: false }));
        // Chaque pan du belvédère est percé d'une arche.
        b.at(0, height, side / 2 - 0.02, 0, () => arcade(b, style, side, 0.9, 2));
      });
    }
    b.box('shadow', [side - 0.3, 0.04, side - 0.3], 0, height + 0.04, 0);
    b.cylinder('bronze', [0.09, 0.24, 0.34, 10], 0, height + 0.5, 0);
    const { ridge } = hipRoof(b, style, side, side, height + 0.9, { pitch: 0.42, over: 0.2 });
    flagpole(b, style.faction, 0, ridge - 0.1, 0, 1.8);
  });
}

/** Murs, porte, donjon et échauguettes : ce qui monte pendant le chantier. */
export function presidioShell(b, style) {
  b.at(SHIFT, GROUND, 0, 0, () => {
    const { x, z, height } = WALLS;
    for (const [i, k, w, d] of sides()) {
      b.box(style.wall, [w, height, d], i, height / 2, k);
      b.box('ochrePlaster', [w + 0.1, 0.34, d + 0.1], i, 0.15, k);
      b.box('ochrePlaster', [w + 0.07, 0.07, d + 0.07], i, height - 0.12, k);
    }
    merlons(b, style);
    gate(b, style);
    keep(b, style);
    for (const [i, k] of [[x - 0.04, z - 0.04], [x - 0.04, -z + 0.04], [-x + 0.04, z - 0.04]]) sentryBox(b, style, i, height + 0.12, k, 1.12);
  });
}

/** Dessus des murs coupés à cette hauteur. */
export function presidioTop(b, y) {
  for (const [i, k, w, d] of sides()) {
    b.box('ochrePlaster', [w - 0.02, 0.05, d - 0.02], i, y - 0.03, k);
    b.box('sand', [w - 0.16, 0.05, d - 0.16], i, y, k);
  }
  b.box('sand', [KEEP.side - 0.1, 0.05, KEEP.side - 0.1], KEEP.x, y, KEEP.z);
}

export const presidioAt = (b, draw) => b.at(SHIFT, GROUND, 0, 0, draw);

/** Pique le long de +Y : hampe, fer en feuille et flamme rouge. */
export function pike(b, length = 2.5, hasPennant = false) {
  b.cylinder('planks', [0.026, 0.032, length, 6], 0, length / 2, 0);
  b.cylinder('steel', [0.045, 0.034, 0.14, 6], 0, length, 0);
  b.add('steel', new THREE.ConeGeometry(0.065, 0.36, 4).scale(1, 1, 0.45), 0, length + 0.24, 0);
  if (hasPennant) b.hang(length - 0.1, () => b.sheet('redCloth', [[0, length - 0.12, 0], [0, length - 0.5, 0], [0.5, length - 0.32, 0.02]]));
  if (hasPennant) b.hang(length - 0.1, () => b.sheet('redCloth', [[0, length - 0.5, -0.01], [0, length - 0.12, -0.01], [0.5, length - 0.32, 0.01]]));
}

/** Râtelier de piques, dressées contre une barre. */
export function pikeRack(b, x, y, z, turn = 0, count = 6) {
  b.at(x, y, z, turn, () => {
    const half = (count * 0.2) / 2 + 0.08;
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [0.1, 1.15, 0.1], side * half, 0.57, 0);
      b.box('darkPlanks', [0.12, 0.08, 0.6], side * half, 0.04, 0);
    }
    for (const [up, k] of [[1.08, 0], [0.16, 0.1]]) b.box('darkPlanks', [half * 2 + 0.16, 0.09, 0.1], 0, up, k);
    for (let i = 0; i < count; i++) {
      b.tilted([(i - (count - 1) / 2) * 0.2, 0.05, 0.16], [-0.1, 0, (i % 3 - 1) * 0.02], () => pike(b, 2.35 + (i % 2) * 0.12));
    }
  });
}

/** Logis de la troupe, adossé au mur : appentis de tuiles sur une galerie. */
function quarters(b, style) {
  const [w, back] = [2.5, -WALLS.z + WALLS.thick];
  b.at(0.62, 0, back, 0, () => {
    b.box(style.wall, [w, 1.3, 0.75], 0, 0.65, 0.37);
    b.at(0, 0, 0.75, 0, () => {
      doorAt(b, style, 0, { w: 0.42, h: 0.82 });
      for (const i of [-0.75, 0.75]) windowAt(b, style, i, 0.72, { w: 0.28, h: 0.4, flowers: 3 });
    });
    const [low, high, out] = [1.32, 1.72, 1.02];
    b.sheet(style.roof, [[-w / 2 - 0.08, low, out], [w / 2 + 0.08, low, out], [w / 2 + 0.08, high, 0], [-w / 2 - 0.08, high, 0]]);
    b.sheet('darkPlanks', [[w / 2 + 0.08, low - 0.05, out], [-w / 2 - 0.08, low - 0.05, out], [-w / 2 - 0.08, high - 0.05, 0], [w / 2 + 0.08, high - 0.05, 0]]);
    for (const side of [-1, 0, 1]) b.box('darkPlanks', [0.07, 1.3, 0.07], side * (w / 2 - 0.05), 0.65, 0.96);
  });
}

function well(b, x, z) {
  b.at(x, 0, z, 0.3, () => {
    b.cylinder('paleStone', [0.36, 0.4, 0.5, 12], 0, 0.25, 0);
    b.cylinder('glass', [0.28, 0.28, 0.02, 12], 0, 0.5, 0);
    for (const side of [-1, 1]) b.box('darkPlanks', [0.06, 1.1, 0.06], side * 0.34, 0.68, 0);
    b.cylinder('planks', [0.055, 0.055, 0.7, 6], 0, 1.18, 0, 0, 0, Math.PI / 2);
    b.line([0, 1.15, 0], [0, 0.62, 0], 0.015);
  });
}

export function presidio(b, style) {
  presidioShell(b, style);
  b.at(SHIFT, GROUND, 0, 0, () => {
    const { x, z, height } = WALLS;
    b.box('paving', [x * 2 - 0.8, 0.04, z * 2 - 0.8], 0, 0.02, 0);
    quarters(b, style);
    well(b, 0.35, 0.62);
    pikeRack(b, -0.75, 0.04, 1.2, Math.PI);
    pot(b, 1.55, 0.04, 1.3, 4);
    sacks(b, -1.6, 0.04, 0.55, 0.4);
    for (const side of [-1, 1]) {
      b.at(x, 0, side * 1.22, TOWARDS_SEA, () => banner(b, style.faction, 0, height - 0.06, 0, 0.5, 1.05));
      // Deux piques à flamme gardent la porte.
      b.tilted([x + 0.32, 0, side * 0.86], [0, 0, -0.03], () => pike(b, 2.5, true));
    }
  });
  barrel(b, 2.55, Y, 1.75);
  barrel(b, 2.6, Y, 1.35);
  crate(b, 2.58, Y, -2, 0.42, 0.3);
  cannonballs(b, 2.5, Y, -1.58);
  b.mark('stand_guard', SHIFT + WALLS.x - 0.26, GROUND + WALLS.height + 0.02, 1.22, 0);
  // Devant la porte, la garde se tient sur la bordure du quai, plus haute que la cour.
  const kerb = GROUND + 0.11;
  b.route('guard', [[2.72, kerb, -0.15], [2.72, kerb, 1]]);
  for (const z of [-0.6, -1.1]) b.mark('stand_pikeman', 2.72, kerb, z, 0);
}

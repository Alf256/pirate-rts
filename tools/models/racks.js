import * as THREE from 'three';

/** Armes rangées dans la cour d'un fort. */

/** Mousquet le long de +X, la crosse à l'origine. */
export function musket(b, length = 1.5) {
  b.box('planks', [length * 0.26, 0.13, 0.05], length * 0.1, -0.04, 0, 0, 0, 0.12);
  b.beam('planks', [length * 0.18, 0, 0], [length * 0.82, 0.01, 0], 0.05, 0.06);
  b.beam('iron', [length * 0.22, 0.045, 0], [length, 0.045, 0], 0.036);
  b.box('gold', [0.12, 0.06, 0.07], length * 0.26, 0.02, 0);
}

/** Trois mousquets en faisceau. */
export function stackedArms(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    for (let i = 0; i < 3; i++) {
      b.at(0, 0, 0, (i / 3) * Math.PI * 2, () => b.tilted([0.42, 0.06, 0], [0, 0, Math.PI - 1.27], () => musket(b, 1.55)));
    }
    b.cylinder('rope', [0.07, 0.07, 0.06, 7], 0, 1.24, 0);
  });
}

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

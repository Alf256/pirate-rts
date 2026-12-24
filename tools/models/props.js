import * as THREE from 'three';
import { clothRegion, fitUv, grid } from './builder.js';
import { lump, random } from './shared.js';

/** Petits objets posés dans les ports, en mètres de maquette. */

export function crate(b, x, y, z, size, turn = 0) {
  b.at(x, y, z, turn, () => {
    const half = size / 2;
    b.box('planks', [size, size, size], 0, half, 0);
    // Cadre cloué sur les deux faces qu'on voit et sur le dessus.
    const edge = size * 0.13;
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [size + 0.04, edge, size + 0.04], 0, half + side * (half - edge / 2), 0);
      for (const other of [-1, 1]) {
        b.box('darkPlanks', [edge, size, edge], side * (half - edge / 2 + 0.02), half, other * (half - edge / 2 + 0.02));
      }
    }
    b.beam('darkPlanks', [-half * 0.7, edge, half + 0.01], [half * 0.7, size - edge, half + 0.01], edge * 0.9, 0.03);
    b.beam('darkPlanks', [half + 0.01, edge, half * 0.7], [half + 0.01, size - edge, -half * 0.7], 0.03, edge * 0.9);
  });
}

/** Tonneau ventru, cerclé de fer. */
export function barrel(b, x, y, z, size = 1) {
  const profile = [[0.165, 0], [0.205, 0.13], [0.215, 0.27], [0.205, 0.41], [0.165, 0.54]];
  for (let i = 0; i + 1 < profile.length; i++) {
    const [[low, from], [high, to]] = [profile[i], profile[i + 1]];
    b.cylinder('planks', [high * size, low * size, (to - from) * size, 9], x, y + ((from + to) / 2) * size, z);
  }
  for (const [radius, height] of [[0.19, 0.08], [0.218, 0.2], [0.218, 0.34], [0.19, 0.46]]) {
    b.cylinder('iron', [radius * size, radius * size, 0.035 * size, 9], x, y + height * size, z);
  }
}

export function sack(b, x, y, z, turn = 0, size = 1) {
  b.tilted([x, y + 0.13 * size, z], [0, turn, 0.12], () => {
    b.add('sack', lump(5 + Math.round(turn * 40), 1, 0.16).scale(0.24 * size, 0.17 * size, 0.17 * size));
    b.add('sack', new THREE.ConeGeometry(0.07 * size, 0.12 * size, 5), 0.24 * size, 0.03, 0, 0, 0, -1.4);
  });
}

export function sacks(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    for (const [a, h, c, t] of [[0, 0, 0, 0.2], [0.02, 0, 0.36, 0.5], [0.4, 0, 0.16, 1.2], [0.1, 0.24, 0.2, 0.9]]) {
      sack(b, a, h, c, t);
    }
  });
}

/** Cordage lové sur le quai. */
export function coil(b, x, y, z, size = 1) {
  [0.2, 0.19, 0.15].forEach((radius, i) => {
    b.add('rope', new THREE.TorusGeometry(radius * size, 0.035 * size, 4, 9), x, y + (0.03 + i * 0.06) * size, z, Math.PI / 2);
  });
}

export function lantern(b, x, y, z) {
  b.box('iron', [0.13, 0.025, 0.13], x, y - 0.09, z);
  b.box('glow', [0.1, 0.16, 0.1], x, y, z);
  for (const [i, k] of [[-1, -1], [1, 1], [-1, 1], [1, -1]]) b.box('iron', [0.02, 0.17, 0.02], x + i * 0.055, y, z + k * 0.055);
  b.add('iron', new THREE.ConeGeometry(0.12, 0.09, 4, 1, false, Math.PI / 4), x, y + 0.125, z);
}

/** Réverbère de quai. */
export function lampPost(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    b.cylinder('darkPlanks', [0.045, 0.07, 1.7, 6], 0, 0.85, 0);
    b.box('darkPlanks', [0.5, 0.06, 0.06], 0.17, 1.62, 0);
    b.beam('darkPlanks', [0, 1.35, 0], [0.26, 1.6, 0], 0.045);
    b.line([0.36, 1.6, 0], [0.36, 1.5, 0], 0.01, 'iron');
    lantern(b, 0.36, 1.38, 0);
  });
}

/** Canon sur son affût, la gueule vers +X. */
export function cannon(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [0.62, 0.14, 0.07], -0.08, 0.2, side * 0.15);
      b.box('darkPlanks', [0.36, 0.12, 0.07], -0.18, 0.31, side * 0.15);
      for (const wheel of [-0.3, 0.16]) {
        b.cylinder('planks', [0.1, 0.1, 0.06, 8], wheel, 0.1, side * 0.22, Math.PI / 2);
      }
    }
    b.tilted([0, 0.4, 0], [0, 0, 0.06], () => {
      b.cylinder('iron', [0.085, 0.125, 0.95, 9], 0.14, 0, 0, 0, 0, -Math.PI / 2);
      for (const [place, radius] of [[-0.3, 0.14], [0.02, 0.122], [0.6, 0.115]]) {
        b.cylinder('iron', [radius, radius, 0.06, 9], place, 0, 0, 0, 0, -Math.PI / 2);
      }
      b.add('iron', new THREE.SphereGeometry(0.055, 6, 4), -0.4, 0, 0);
    });
  });
}

export function cannonballs(b, x, y, z) {
  const ball = new THREE.IcosahedronGeometry(0.075, 1);
  for (const [a, h, c] of [[0, 0, 0], [0.15, 0, 0], [0.075, 0, 0.13], [0.075, 0.12, 0.045]]) {
    b.add('iron', ball.clone(), x + a, y + 0.075 + h, z + c);
  }
}

function wheel(b, x, y, z, radius) {
  b.add('darkPlanks', new THREE.TorusGeometry(radius, 0.04, 4, 12), x, y, z);
  for (let i = 0; i < 3; i++) b.box('darkPlanks', [radius * 2, 0.04, 0.04], x, y, z, 0, 0, (i / 3) * Math.PI);
  b.cylinder('iron', [0.06, 0.06, 0.12, 6], x, y, z, Math.PI / 2);
}

/** Charrette à bras chargée. */
export function cart(b, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    b.box('planks', [1.05, 0.06, 0.62], 0, 0.36, 0);
    for (const side of [-1, 1]) {
      b.box('planks', [1.05, 0.2, 0.05], 0, 0.48, side * 0.3);
      wheel(b, -0.05, 0.28, side * 0.38, 0.26);
      b.box('darkPlanks', [0.75, 0.05, 0.05], 0.85, 0.36, side * 0.24, 0, 0, -0.12);
    }
    b.box('planks', [0.05, 0.2, 0.62], -0.52, 0.48, 0);
    sack(b, -0.25, 0.38, -0.08, 0.7);
    sack(b, 0.12, 0.38, 0.08, 0.2);
    barrel(b, 0.35, 0.38, -0.05, 0.7);
  });
}

export function planksPile(b, x, y, z, turn = 0, length = 1.8) {
  const { range } = random(29);
  b.at(x, y, z, turn, () => {
    for (const end of [-0.6, 0.6]) b.box('darkPlanks', [0.1, 0.1, 0.7], (end * length) / 1.8, 0.05, 0);
    for (let row = 0; row < 3; row++) {
      for (let i = 0; i < 4 - row; i++) {
        b.box('planks', [length * range(0.88, 1.05), 0.07, 0.17], range(-0.05, 0.05), 0.14 + row * 0.08, (i - (3 - row) / 2) * 0.185);
      }
    }
  });
}

/** Ancre debout ; `lean` la couche en arrière quand elle est posée. */
export function anchor(b, x, y, z, turn = 0, lean = 0.35) {
  b.tilted([x, y, z], [-lean, turn, 0], () => {
    b.cylinder('iron', [0.04, 0.05, 1.05, 6], 0, 0.58, 0);
    b.add('iron', new THREE.TorusGeometry(0.42, 0.05, 4, 10, Math.PI), 0, 0.46, 0, Math.PI);
    b.box('darkPlanks', [0.75, 0.08, 0.08], 0, 0.95, 0);
    b.add('iron', new THREE.TorusGeometry(0.09, 0.025, 4, 8), 0, 1.18, 0);
    for (const side of [-1, 1]) b.add('iron', new THREE.ConeGeometry(0.1, 0.18, 4), side * 0.42, 0.5, 0, 0, 0, side * 0.35);
  });
}

/** Arbuste en caisse ou en pleine terre. */
export function shrub(b, x, y, z, size, seed = 3, flowers = false) {
  const { range } = random(seed * 91 + 7);
  for (let i = 0; i < 3; i++) {
    const [a, c] = [range(-0.3, 0.3) * size, range(-0.3, 0.3) * size];
    b.add(i % 2 ? 'leaf' : 'leafDark', lump(seed * 13 + i, 1, 0.45)
      .scale(size * 0.45, size * range(0.4, 0.6), size * 0.45), x + a, y + size * 0.32, z + c);
  }
  if (!flowers) return;
  for (let i = 0; i < 7; i++) {
    const angle = range(0, 6.28);
    b.add('flower', new THREE.OctahedronGeometry(size * 0.09), x + Math.cos(angle) * size * 0.4,
      y + size * range(0.45, 0.8), z + Math.sin(angle) * size * 0.4);
  }
}

export function pot(b, x, y, z, seed = 2) {
  b.cylinder('terracotta', [0.14, 0.09, 0.2, 7], x, y + 0.1, z);
  shrub(b, x, y + 0.16, z, 0.34, seed, true);
}

/** Étal sous sa toile rayée ; le comptoir regarde +Z. */
export function stall(b, faction, x, y, z, turn = 0) {
  b.at(x, y, z, turn, () => {
    for (const side of [-1, 1]) {
      b.cylinder('darkPlanks', [0.035, 0.04, 1.45, 5], side * 0.72, 0.72, -0.4);
      b.cylinder('darkPlanks', [0.035, 0.04, 1.15, 5], side * 0.72, 0.57, 0.5);
      b.beam('darkPlanks', [side * 0.72, 1.45, -0.42], [side * 0.72, 1.14, 0.52], 0.05);
    }
    awning(b, faction, 0, 1.48, -0.46, 1.62, 1.06, 0.34);
    b.box('planks', [1.35, 0.07, 0.5], 0, 0.5, 0.18);
    b.box('darkPlanks', [1.25, 0.46, 0.4], 0, 0.24, 0.18);
    // Fruits et étoffes en vente.
    const { range } = random(37);
    [['terracotta', -0.5], ['flower', -0.18], ['yellowCloth', 0.14], ['leaf', 0.46]].forEach(([tile, at]) => {
      b.box('planks', [0.28, 0.09, 0.36], at, 0.57, 0.18);
      for (let i = 0; i < 5; i++) {
        b.add(tile, new THREE.IcosahedronGeometry(0.06, 0), at + range(-0.08, 0.08), 0.64, 0.18 + range(-0.13, 0.13));
      }
    });
  });
}

/** Toile rayée tendue depuis un mur : `drop` de pente, avec son lambrequin. */
export function awning(b, faction, x, y, z, width, depth, drop) {
  const slope = Math.atan2(drop, depth);
  b.tilted([x, y - drop / 2, z + depth / 2], [-Math.PI / 2 + slope, 0, 0], () => {
    b.picture('awning', faction, width, Math.hypot(drop, depth));
  });
  b.at(x, y - drop - 0.07, z + depth, 0, () => b.picture('awning', faction, width, 0.15));
}

/** Barque à rames, l'avant vers +X ; `y` est la ligne d'eau. */
export function rowboat(b, x, y, z, turn = 0, isLoaded = false) {
  b.at(x, y, z, turn, () => {
    const half = 1.05;
    const width = (u) => 0.4 * Math.sqrt(Math.max(0, 1 - Math.abs(u) ** 2.4)) + 0.01;
    const rim = (u) => 0.26 + 0.16 * Math.abs(u) ** 2.5;
    for (const side of [-1, 1]) {
      const flank = grid(8, 3, (s, t) => {
        const u = (s * 2 - 1) * side;
        const low = 0.12 - 0.3 * (1 - Math.abs(u) ** 3);
        return [[u * half * (0.88 + 0.12 * t), low + (rim(u) - low) * t, side * width(u) * t ** 0.5], [s, 1 - t]];
      });
      b.add('darkPlanks', flank);
      for (let i = 0; i < 8; i++) {
        const [u, v] = [i / 4 - 1, (i + 1) / 4 - 1];
        b.beam('planks', [u * half, rim(u) + 0.02, side * width(u)], [v * half, rim(v) + 0.02, side * width(v)], 0.05, 0.04);
      }
    }
    b.box('planks', [1.7, 0.03, 0.42], 0, 0.02, 0);
    for (const seat of [-0.5, 0.05, 0.55]) b.box('planks', [0.16, 0.035, width(seat) * 1.9], seat, 0.2, 0);
    for (const side of [-1, 1]) b.beam('planks', [-0.75, 0.3, side * 0.12], [0.7, 0.32, side * 0.2], 0.04);
    if (isLoaded) {
      crate(b, -0.2, 0.05, 0, 0.26, 0.3);
      coil(b, 0.72, 0.1, 0, 0.7);
    }
  });
}

/** Perche et pavillon. */
export function flagpole(b, faction, x, y, z, height = 3) {
  b.cylinder('darkPlanks', [0.045, 0.08, height, 7], x, y + height / 2, z);
  b.add('gold', new THREE.SphereGeometry(0.09, 7, 5), x, y + height + 0.05, z);
  b.flag(faction, x, y + height - 0.62, z, 1.9, 1.2, -Math.PI / 4);
}

/** Bannière pendue contre un mur, tournée vers +Z. */
export function banner(b, faction, x, y, z, width = 0.52, height = 1.3) {
  b.cylinder('gold', [0.025, 0.025, width + 0.2, 5], x, y, z + 0.08, 0, 0, Math.PI / 2);
  b.picture('banner', faction, width, height, x, y - height / 2, z + 0.08);
}

/** Toile tendue en tente, ouverte vers +Z. */
export function tent(b, faction, x, y, z, turn = 0, size = 1) {
  b.at(x, y, z, turn, () => {
    const [w, h, d] = [0.85 * size, 1.15 * size, 1.7 * size];
    for (const side of [-1, 1]) {
      const cover = grid(4, 4, (s, t) => [
        [side * w * t * (1 + 0.12 * Math.sin(Math.PI * t)), h * (1 - t), (s - 0.5) * d * side], [0.06 + s * 0.88, 0.1 + t * 0.8],
      ]);
      b.raw('cloth', fitUv(cover, clothRegion(faction, 1)));
      b.line([0, h, side * d / 2], [side * 0.25, 0, side * (d / 2 + 0.6)]);
      b.cylinder('darkPlanks', [0.035, 0.045, h + 0.12, 5], 0, h / 2, side * d / 2);
    }
    b.cylinder('darkPlanks', [0.035, 0.035, d + 0.3, 5], 0, h, 0, Math.PI / 2);
  });
}

/** Rochers au pied d'un ouvrage. */
export function rocks(b, places, seed = 71) {
  places.forEach(([x, y, z, size], i) => {
    const { range } = random(seed + i * 17);
    b.add('stone', lump(seed + i, 1, 0.42).scale(size, size * 0.75, size * range(0.7, 1)), x, y, z, 0, range(0, 6), 0);
  });
}

import * as THREE from 'three';
import { Builder, clothRegion, fitUv, grid, hullRegion, pennantRegion } from './builder.js';
import { person } from './people.js';
import { anchor, barrel, coil, crate, lantern, rowboat } from './props.js';

const LENGTH = 6.4;
const BEAM = 0.95;
const KEEL = -0.7;
const SCALE = 1.35;
/** Ponts surélevés : début, fin et hauteur au-dessus du pont principal. */
const POOP = 0.17;
const QUARTER = 0.34;
const FORE = 0.8;

const STYLES = {
  english: { poop: 0.52, trim: 'gold', rail: 'planks', lanterns: 1, figure: 'gold' },
  french: { poop: 0.5, trim: 'gold', rail: 'gold', lanterns: 1, figure: 'gold' },
  spanish: { poop: 0.86, trim: 'gold', rail: 'gold', lanterns: 3, figure: 'gold' },
  pirate: { poop: 0.56, trim: 'darkPlanks', rail: 'darkPlanks', lanterns: 1, figure: 'bone' },
};
const QUARTER_RISE = 0.26;
const FORE_RISE = 0.24;

/** `along` va de 0 (poupe) à 1 (proue), `up` de 0 (quille) à 1 (pavois du pont principal). */
function shape(style) {
  const width = (along) => BEAM * (along < 0.45
    ? 0.74 + 0.26 * Math.sin((along / 0.45) * (Math.PI / 2))
    : Math.max(0, 1 - ((along - 0.45) / 0.55) ** 2.6) ** 0.75);
  const sheer = (along) => 0.92 + 0.5 * (Math.abs(along - 0.42) / 0.5) ** 2.2;
  const rise = (along) => (along < POOP ? style.poop : along < QUARTER ? QUARTER_RISE : along > FORE ? FORE_RISE : 0);
  const x = (along, up) => -LENGTH / 2 + along * LENGTH
    + (along > 0.5 ? (up - 0.5) * (along - 0.5) * 1.5 : -up * (0.5 - along) * 0.45);
  const y = (along, up) => KEEL + up * (sheer(along) - KEEL);
  const z = (along, up) => width(along) * Math.min(up, 1) ** 0.42 * (1 - 0.13 * Math.max(0, up - 0.6) / 0.4);
  /** Point du bordé, décollé de `out`. */
  const at = (along, up, side, out = 0) => [x(along, up), y(along, up), side * (z(along, up) + out)];
  /** Cap du bordé : angle autour de Y pour qu'un objet regarde dehors. */
  const turn = (along, up, side) => {
    const [a, c] = [at(along - 0.01, up, side), at(along + 0.01, up, side)];
    return side * Math.atan2(Math.abs(c[2]) - Math.abs(a[2]), c[0] - a[0]) * -1 + (side < 0 ? Math.PI : 0);
  };
  const deckHeight = (along) => sheer(along) + rise(along) - (rise(along) ? 0.12 : 0.24);
  return { width, sheer, rise, x, y, z, at, turn, deckHeight };
}

/** Bordé d'un côté : `rows` donne la hauteur du bas et du haut, et leur place dans l'image. */
function flank(b, hull, paint, side, from, to, columns, rows, point) {
  const geometry = grid(columns, rows, (u, v) => {
    const along = side > 0 ? from + (to - from) * u : to - (to - from) * u;
    return point(along, v);
  });
  b.raw('hulls', fitUv(geometry, paint));
}

/** Moulure qui suit la coque entre deux points. */
function wale(b, hull, tile, from, to, up, size, side, out = 0.015, steps = 12) {
  for (let i = 0; i < steps; i++) {
    const [a, c] = [i, i + 1].map((k) => hull.at(from + ((to - from) * k) / steps, up, side, out));
    b.beam(tile, a, c, size, size);
  }
}

/** Lisse au sommet d'un pavois, à la hauteur `rise` au-dessus du pont principal. */
function capRail(b, hull, tile, from, to, side, rise, size = 0.07, steps = 8) {
  for (let i = 0; i < steps; i++) {
    const [a, c] = [i, i + 1].map((k) => {
      const point = hull.at(from + ((to - from) * k) / steps, 1, side, 0.01);
      point[1] += rise;
      return point;
    });
    b.beam(tile, a, c, size, size * 0.7);
  }
}

function addHull(b, faction, style, hull) {
  const paint = hullRegion(faction);
  for (const side of [1, -1]) {
    flank(b, hull, paint, side, 0, 1, 30, 7, (along, v) => [hull.at(along, v, side), [along, 1 - v]]);
    for (const [from, to, rise] of [[0, POOP, style.poop], [POOP, QUARTER, QUARTER_RISE], [FORE, 0.99, FORE_RISE]]) {
      flank(b, hull, paint, side, from, to, 5, 2, (along, v) => {
        const point = hull.at(along, 1, side);
        point[1] += v * rise;
        point[2] *= 1 - v * rise * 0.07;
        return [point, [along, 0.3 * (1 - v)]];
      });
      capRail(b, hull, style.rail, from, to, side, rise, 0.075, 5);
    }
    capRail(b, hull, style.rail, QUARTER, FORE, side, 0, 0.075, 7);
    wale(b, hull, 'darkPlanks', 0.01, 0.985, 0.46, 0.075, side);
    wale(b, hull, 'darkPlanks', 0.01, 0.985, 0.72, 0.06, side);
    wale(b, hull, style.trim, 0.005, 0.985, 0.88, 0.045, side, 0.02);
    // Montants verticaux de la muraille.
    for (const along of [0.17, 0.34, 0.8]) {
      const [low, high] = [hull.at(along, 0.5, side, 0.03), hull.at(along, 1, side, 0.03)];
      high[1] += along === 0.8 ? FORE_RISE : along === POOP ? style.poop : QUARTER_RISE;
      b.beam(style.trim, low, high, 0.065, 0.05);
    }
  }
  const transom = grid(4, 6, (u, v) => {
    const top = v > 0.75 ? ((v - 0.75) / 0.25) * style.poop : 0;
    const up = Math.min(1, v / 0.75);
    return [[hull.x(0, up) - top * 0.16, hull.y(0, up) + top, (u * 2 - 1) * hull.z(0, up)], [0.02 + u * 0.1, 0.74 * (1 - v)]];
  });
  b.raw('hulls', fitUv(transom, paint));
  // Étrave et quille.
  for (let i = 0; i < 6; i++) {
    const [low, high] = [i / 6, (i + 1) / 6].map((up) => hull.at(0.995, up * 1.02, 1).map((v, k) => (k === 2 ? 0 : v + (k ? 0 : 0.03))));
    b.beam('darkPlanks', low, high, 0.1, 0.12);
  }
}

/** Sabords ouverts, leurs mantelets relevés et leurs canons. */
function addGuns(b, style, hull) {
  for (const side of [-1, 1]) {
    for (let i = 0; i < 9; i++) {
      const along = 0.16 + i * 0.079;
      const [x, y, z] = hull.at(along, 0.59, side);
      b.at(x, y, z, hull.turn(along, 0.59, side), () => {
        b.box(style.trim, [0.25, 0.24, 0.04], 0, 0, 0.005);
        b.box('shadow', [0.185, 0.175, 0.05], 0, 0, 0.008);
        b.box('redShutter', [0.2, 0.17, 0.025], 0, 0.17, 0.075, -0.95);
        b.cylinder('iron', [0.045, 0.06, 0.3, 6], 0, -0.01, 0.12, Math.PI / 2);
        b.cylinder('iron', [0.055, 0.055, 0.04, 6], 0, -0.01, 0.26, Math.PI / 2);
      });
    }
  }
}

/** Fenêtres du château arrière, bouteilles, frise dorée et fanaux. */
function addStern(b, faction, style, hull) {
  const top = hull.sheer(0) + style.poop;
  const back = (y) => hull.x(0, 1) - Math.max(0, y - hull.sheer(0)) * 0.16 + Math.max(0, hull.sheer(0) - y) * 0.18;
  const row = (y, count, height, gap) => {
    b.at(back(y) - 0.02, y, 0, -Math.PI / 2, () => {
      for (let i = 0; i < count; i++) {
        const x = (i - (count - 1) / 2) * gap;
        b.picture('window', faction, gap * 0.66, height, x, 0, 0.03);
        for (const side of [-1, 1]) b.box(style.trim, [0.035, height + 0.05, 0.05], x + side * gap * 0.38, 0, 0.02);
      }
      for (const side of [-1, 1]) b.box(style.trim, [count * gap + 0.12, 0.05, 0.09], 0, side * (height / 2 + 0.03), 0.03);
    });
  };
  row(hull.sheer(0) - 0.18, 5, 0.24, 0.23);
  row(hull.sheer(0) + style.poop * 0.42, 4, style.poop > 0.7 ? 0.34 : 0.2, 0.25);
  // Couronnement.
  for (let i = 0; i < 6; i++) {
    const [a, c] = [i, i + 1].map((k) => {
      const across = k / 3 - 1;
      return [back(top) - 0.03, top + 0.16 * (1 - across ** 2), across * hull.z(0, 1) * 0.96];
    });
    b.beam(style.trim, a, c, 0.09, 0.08);
  }
  for (const side of [-1, 1]) {
    const y = hull.sheer(0.06) - 0.1;
    b.at(hull.x(0.055, 0.95), y, side * (hull.z(0.055, 0.95) + 0.06), side > 0 ? 0 : Math.PI, () => {
      b.box('darkPlanks', [0.62, 0.44, 0.16], 0, 0.04, 0);
      for (const x of [-0.19, 0, 0.19]) b.picture('window', faction, 0.14, 0.24, x, 0.06, 0.085);
      for (const [level, reach] of [[-0.2, 0.06], [0.24, 0.08]]) b.box(style.trim, [0.66, 0.06, 0.16 + reach], 0, level + 0.02, 0.01);
      b.add(style.trim, new THREE.ConeGeometry(0.2, 0.26, 6).scale(1.4, 1, 0.6), 0, -0.34, 0, Math.PI);
    });
  }
  for (let i = 0; i < style.lanterns; i++) {
    const z = (i - (style.lanterns - 1) / 2) * 0.5;
    b.cylinder(style.trim, [0.025, 0.035, 0.24, 5], back(top) - 0.05, top + 0.24, z);
    lantern(b, back(top) - 0.06, top + 0.46, z);
  }
}

/** Poulaine, figure de proue, bossoirs et ancres. */
function addBow(b, faction, style, hull) {
  const tip = [hull.x(1, 1) + 0.3, hull.sheer(1) + 0.02, 0];
  for (const side of [-1, 1]) {
    for (const [up, reach] of [[0.98, 0], [0.82, -0.12]]) {
      const start = hull.at(0.9, up, side, 0.03);
      const middle = [hull.x(0.975, up), hull.y(0.97, up) - 0.05, side * 0.16];
      b.beam(style.trim, start, middle, 0.05, 0.055);
      b.beam(style.trim, middle, [tip[0] - 0.05, tip[1] + reach, side * 0.03], 0.045, 0.05);
    }
    b.beam('darkPlanks', [hull.x(0.86, 1), hull.sheer(0.86) + 0.22, side * 0.3], [hull.x(0.88, 1), hull.sheer(0.86) + 0.28, side * 0.82], 0.08);
    b.line([hull.x(0.88, 1), hull.sheer(0.86) + 0.26, side * 0.8], [hull.x(0.88, 1), hull.sheer(0.86) - 0.1, side * 0.8], 0.018);
    anchor(b, hull.x(0.88, 1), hull.sheer(0.86) - 1.05, side * (hull.z(0.88, 0.8) + 0.1), 0, 0);
  }
  // Figure de proue penchée vers l'avant.
  b.tilted([tip[0] - 0.02, tip[1] - 0.06, 0], [0, 0, -0.75], () => {
    b.add(style.figure, new THREE.ConeGeometry(0.11, 0.5, 6), 0, -0.02, 0, Math.PI);
    b.add(style.figure, new THREE.SphereGeometry(0.1, 7, 5), 0, 0.26, 0);
    b.add(style.figure, new THREE.SphereGeometry(0.065, 6, 5), 0.02, 0.4, 0);
    for (const side of [-1, 1]) b.beam(style.figure, [0, 0.27, side * 0.07], [-0.14, 0.08, side * 0.13], 0.045);
  });
}

function railing(b, tile, from, to, height, count) {
  const point = (share) => from.map((value, k) => value + (to[k] - value) * share);
  for (let i = 0; i <= count; i++) {
    const [x, y, z] = point(i / count);
    b.box(tile, [0.035, height, 0.035], x, y + height / 2, z);
  }
  b.beam(tile, point(0).map((v, k) => (k === 1 ? v + height : v)), point(1).map((v, k) => (k === 1 ? v + height : v)), 0.055, 0.04);
}

/** Ponts, cloisons des châteaux et tout ce qui traîne dessus. */
function addDecks(b, faction, style, hull) {
  const wood = faction === 'pirate' ? 'greyPlanks' : 'planks';
  for (const [from, to] of [[0, POOP], [POOP, QUARTER], [QUARTER, FORE], [FORE, 0.985]]) {
    const inside = (from + to) / 2;
    const lift = hull.deckHeight(inside) - hull.sheer(inside);
    b.add(wood, grid(5, 1, (u, v) => {
      const along = from + (to - from) * u;
      return [[hull.x(along, 1), hull.sheer(along) + lift, (1 - v * 2) * hull.z(along, 1) * 0.97], [u, v]];
    }));
  }
  const bulkhead = (along, low, high, faces) => {
    const x = hull.x(along, 1);
    const half = hull.z(along, 1) * 0.97;
    const height = high - low;
    b.box('darkPlanks', [0.06, height + 0.05, half * 2], x, low + height / 2, 0);
    b.at(x + faces * 0.03, low, 0, (faces * Math.PI) / 2, () => {
      b.picture('door', faction, 0.26, Math.min(0.42, height * 0.92), 0, Math.min(0.42, height * 0.92) / 2, 0.012);
      for (const side of [-1, 1]) {
        if (height > 0.3) b.picture('window', faction, 0.17, 0.17, side * 0.4, height * 0.58, 0.012);
        b.box(style.trim, [0.04, height, 0.03], side * 0.2, height / 2, 0.01);
      }
      b.box(style.trim, [half * 2, 0.05, 0.06], 0, height, 0.01);
    });
    railing(b, style.rail, [x, high, -half * 0.95], [x, high, half * 0.95], 0.17, 9);
  };
  const main = hull.deckHeight(0.4);
  const quarter = hull.deckHeight(0.25);
  const poop = hull.deckHeight(0.1);
  const fore = hull.deckHeight(0.88);
  bulkhead(QUARTER, hull.deckHeight(QUARTER + 0.01), hull.deckHeight(QUARTER - 0.01), 1);
  bulkhead(POOP, hull.deckHeight(POOP + 0.01), hull.deckHeight(POOP - 0.01), 1);
  bulkhead(FORE, hull.deckHeight(FORE - 0.01), hull.deckHeight(FORE + 0.01), -1);
  // Panneaux de cale à caillebotis, chaloupe, cabestan et roue.
  for (const x of [1, -0.45]) {
    b.box('darkPlanks', [0.5, 0.09, 0.56], x, main + 0.05, 0);
    for (let i = 0; i < 4; i++) b.box('planks', [0.045, 0.03, 0.46], x + (i - 1.5) * 0.11, main + 0.105, 0);
  }
  const saved = b.matrix.clone();
  b.matrix.multiply(new THREE.Matrix4().makeScale(0.5, 0.5, 0.5).setPosition(0.52, main + 0.13, 0.4));
  rowboat(b, 0, 0.1, 0);
  b.matrix.copy(saved);
  b.cylinder('darkPlanks', [0.12, 0.09, 0.2, 8], -1.55, quarter + 0.1, 0);
  for (let i = 0; i < 3; i++) b.box('planks', [0.42, 0.025, 0.025], -1.55, quarter + 0.17, 0, 0, (i / 3) * Math.PI);
  b.add('planks', new THREE.TorusGeometry(0.13, 0.018, 4, 10).rotateY(Math.PI / 2), hull.x(POOP, 1) + 0.25, quarter + 0.24, 0);
  for (let i = 0; i < 4; i++) b.box('planks', [0.02, 0.36, 0.02], hull.x(POOP, 1) + 0.25, quarter + 0.24, 0, (i / 4) * Math.PI);
  b.box('darkPlanks', [0.08, 0.24, 0.08], hull.x(POOP, 1) + 0.18, quarter + 0.12, 0);
  for (const [x, z] of [[-0.75, -0.55], [-0.62, 0.62], [1.45, 0.5]]) barrel(b, x, main, z, 0.42);
  crate(b, 1.5, main, -0.45, 0.2, 0.3);
  crate(b, 0.55, main, -0.58, 0.22, 0.1);
  coil(b, 2.7, fore, 0.22, 0.45);
  coil(b, -2.7, poop, 0.3, 0.45);
  // Équipage.
  const crew = [[-2.75, poop, -0.2, 0.3], [-2.25, poop, 0.35, 1.8], [-1.95, quarter, 0.02, 0], [-1.4, quarter, -0.42, -1.4],
    [-0.1, main, 0.5, 1.5], [-0.25, main, -0.5, 2.6], [0.95, main, -0.55, -1.6], [1.3, main, 0.1, 3], [2.55, fore, -0.2, 0.2]];
  crew.forEach(([x, y, z, turn], i) => {
    const before = b.matrix.clone();
    b.at(x, y, z, turn, () => {
      b.matrix.scale(new THREE.Vector3(0.44, 0.44, 0.44));
      person(b, faction, i, { isSimple: true });
    });
    b.matrix.copy(before);
  });
}

/** Voile carrée gonflée par l'arrière, enverguée en haut. */
function squareSail(b, faction, y, topWidth, lowWidth, height, isMarked) {
  const belly = height * 0.34;
  const geometry = grid(8, 6, (u, v) => {
    const across = u - 0.5;
    const width = lowWidth + (topWidth - lowWidth) * v;
    const arch = Math.sin(Math.PI * u);
    const depth = arch ** 0.55 * Math.sin(Math.PI * Math.min(1, v * 0.86 + 0.1)) ** 0.7 * belly;
    // Les points d'écoute tirent les coins vers le bas.
    return [
      [0.08 + depth + (1 - v) * 0.1, y - 0.05 + (v - 1) * height + arch * height * 0.13 * (1 - v), across * width], [u, 1 - v],
    ];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, isMarked ? 0 : 1)));
  b.cylinder('darkPlanks', [0.045, 0.045, topWidth * 0.5, 6], 0, y, 0, Math.PI / 2);
  for (const side of [-1, 1]) {
    b.cylinder('darkPlanks', [0.02, 0.045, topWidth * 0.34, 6], 0, y, side * topWidth * 0.42, side * Math.PI / 2);
    b.line([0.02, y + 0.02, side * topWidth * 0.5], [0, y + height * 0.32, 0], 0.012);
    b.line([0.1, y - 0.02 - height, side * lowWidth * 0.48], [-0.3, y - height - 0.25, side * lowWidth * 0.42], 0.012);
  }
  // Rabans qui serrent la voile sur la vergue.
  for (let i = 0; i < 7; i++) b.box('rope', [0.1, 0.1, 0.02], 0.01, y, ((i + 0.5) / 7 - 0.5) * topWidth);
}

/** Voile triangulaire ou aurique, tendue entre quatre points et bombée sur le côté. */
function foreAndAft(b, faction, [a, c, d, e], belly) {
  const corners = [a, c, d, e].map((point) => new THREE.Vector3(...point));
  const geometry = grid(6, 6, (u, v) => {
    const top = corners[0].clone().lerp(corners[1], u);
    const low = corners[3].clone().lerp(corners[2], u);
    const point = top.lerp(low, v);
    point.z += Math.sin(Math.PI * u) * Math.sin(Math.PI * v) * belly;
    return [point.toArray(), [0.05 + u * 0.9, 0.04 + v * 0.9]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, 1)));
}

/** Haubans et leurs enfléchures, de la lisse à la hune. */
function shrouds(b, hull, x, top, reach) {
  for (const side of [-1, 1]) {
    const feet = [-0.42, -0.2, 0.02, 0.24].map((offset) => {
      const along = (x + offset + LENGTH / 2) / LENGTH;
      return [x + offset - 0.05, hull.sheer(along) + hull.rise(along) + 0.02, side * (hull.z(along, 1) + 0.09)];
    });
    const heads = feet.map((_, i) => [x + (i - 1.5) * 0.035, top, side * reach]);
    b.beam('darkPlanks', [feet[0][0] - 0.06, feet[0][1], feet[0][2]], [feet[3][0] + 0.06, feet[3][1], feet[3][2]], 0.09, 0.035);
    feet.forEach((foot, i) => b.line(foot, heads[i], 0.014));
    const point = (i, share) => feet[i].map((value, k) => value + (heads[i][k] - value) * share);
    for (let i = 1; i < 11; i++) b.line(point(0, i / 11.5), point(3, i / 11.5), 0.009);
  }
}

const MASTS = [
  { x: -1.8, size: 0.74, levels: [null, 0, 1] },
  { x: 0.12, size: 1, levels: [0, 1, 2] },
  { x: 2, size: 0.88, levels: [0, 1, 2] },
];
/** Hauteur de vergue, largeur en haut et en bas, hauteur de voile, pour le grand mât. */
const SAILS = [[2.5, 2.35, 2.75, 1.5], [4.2, 1.75, 2.35, 1.55], [5.5, 1.2, 1.75, 1.15]];

function addRigging(b, faction, style, hull) {
  const heads = MASTS.map(({ x, size }, index) => {
    const base = hull.deckHeight((x + LENGTH / 2) / LENGTH);
    const height = (level) => base + 0.45 + SAILS[level][0] * size;
    const [low, high] = [height(0) + 0.22, height(2) + 0.55];
    b.cylinder('planks', [0.075 * size, 0.11 * size, low + 0.3 - base, 8], x, (low + 0.3 + base) / 2, 0);
    b.cylinder('darkPlanks', [0.045 * size, 0.065 * size, high - low, 7], x + 0.02, (high + low) / 2, 0);
    for (const band of [0.5, 1, 1.5]) b.cylinder('rope', [0.115 * size, 0.115 * size, 0.06, 8], x, base + band * size, 0);
    // Hune et barres de hune.
    b.cylinder('darkPlanks', [0.3 * size, 0.24 * size, 0.07, 10], x, low, 0);
    for (let i = 0; i < 8; i++) {
      const angle = (i / 8) * Math.PI * 2;
      b.box('darkPlanks', [0.025, 0.16, 0.025], x + Math.cos(angle) * 0.27 * size, low + 0.1, Math.sin(angle) * 0.27 * size);
    }
    b.add('darkPlanks', new THREE.TorusGeometry(0.27 * size, 0.018, 4, 10), x, low + 0.18, 0, Math.PI / 2);
    b.box('darkPlanks', [0.07, 0.04, 0.42 * size], x, height(1) + 0.12, 0);
    shrouds(b, hull, x, low - 0.03, 0.16 * size);
    for (const side of [-1, 1]) {
      b.line([x, low + 0.02, side * 0.27 * size], [x, height(1) + 0.13, side * 0.05], 0.012);
      b.line([x, height(1) + 0.13, side * 0.2 * size], [x, high - 0.15, 0], 0.01);
      b.line([x - 0.75, hull.sheer(0.3) + 0.1, side * 0.86], [x, high - 0.2, 0], 0.01);
    }
    // Vergues un peu brassées, pour que les voiles prennent la lumière.
    b.at(x + 0.05, 0, 0, -0.16, () => {
      SAILS.forEach(([, topWidth, lowWidth, sail], level) => {
        if (index === 0 && level === 0) return;
        squareSail(b, faction, height(level), topWidth * size, lowWidth * size, sail * size, level === 1);
      });
    });
    return { x, low, high, middle: height(1) };
  });
  const [mizzen, main, fore] = heads;
  // Beaupré et focs.
  const root = [hull.x(0.93, 1), hull.sheer(0.93) + 0.12, 0];
  const tip = [root[0] + 1.75, root[1] + 0.78, 0];
  b.beam('planks', root, [root[0] + 1.05, root[1] + 0.47, 0], 0.13);
  b.beam('darkPlanks', [root[0] + 0.85, root[1] + 0.44, 0], tip, 0.075);
  b.line(tip, [hull.x(1, 0.7), hull.y(1, 0.7), 0], 0.014);
  const on = (share) => root.map((value, k) => value + (tip[k] - value) * share);
  for (const [share, height, from] of [[0.98, fore.high - 0.45, 0.78], [0.68, fore.middle - 0.1, 0.62]]) {
    const [foot, head] = [on(share), [fore.x + 0.08, height, 0]];
    b.line(foot, head, 0.013);
    const point = (t) => foot.map((value, k) => value + (head[k] - value) * t);
    foreAndAft(b, faction, [point(0.9), point(0.88), point(0.06), [fore.x + 0.62 + (1 - from) * 0.7, foot[1] + 0.28, 0.42]], 0.3);
  }
  // Étais entre les mâts.
  b.line([fore.x, fore.low, 0], on(0.4), 0.015);
  b.line([main.x, main.low, 0], [fore.x, hull.deckHeight(0.85) + 0.3, 0], 0.015);
  b.line([main.x, main.high - 0.2, 0], [fore.x, fore.middle + 0.15, 0], 0.012);
  b.line([mizzen.x, mizzen.high - 0.2, 0], [main.x, main.low + 0.1, 0], 0.012);
  // Brigantine sur le mât d'artimon.
  const deck = hull.deckHeight(0.1);
  const [boom, gaff] = [deck + 0.62, mizzen.low - 0.05];
  b.beam('darkPlanks', [mizzen.x - 0.05, boom, 0], [mizzen.x - 1.55, boom + 0.12, 0.18], 0.06);
  b.beam('darkPlanks', [mizzen.x - 0.05, gaff, 0], [mizzen.x - 1.15, gaff + 0.62, 0.14], 0.055);
  foreAndAft(b, faction, [[mizzen.x - 0.1, gaff - 0.03, 0], [mizzen.x - 1.1, gaff + 0.56, 0.13],
    [mizzen.x - 1.48, boom + 0.14, 0.17], [mizzen.x - 0.1, boom + 0.05, 0]], 0.26);
  b.line([mizzen.x - 1.15, gaff + 0.62, 0.14], [mizzen.x, mizzen.high - 0.3, 0], 0.012);
  // Pavillon et flammes.
  for (const { x, high } of heads) b.add(style.trim, new THREE.SphereGeometry(0.055, 6, 5), x + 0.02, high + 0.03, 0);
  b.flag(faction, main.x, main.high + 0.02, 0, 1.25, 0.8, Math.PI - 0.5);
  for (const { x, high } of [mizzen, fore]) pennant(b, faction, x, high - 0.12, 1.5);
  const stern = [hull.x(0, 1) - 0.12, hull.sheer(0) + style.poop];
  b.beam('darkPlanks', [stern[0], stern[1], 0], [stern[0] - 0.35, stern[1] + 1.25, 0], 0.045);
  b.flag(faction, stern[0] - 0.3, stern[1] + 0.86, 0, 1, 0.64, Math.PI - 0.35);
}

function pennant(b, faction, x, y, length) {
  const geometry = grid(12, 1, (u, v) => [
    [u * length, (0.5 - v) * 0.24 * (1 - u * 0.75) - 0.18 * u * u, 0], [u, v],
  ]);
  b.raw('cloth', fitUv(geometry, pennantRegion(faction)).applyMatrix4(
    new THREE.Matrix4().makeRotationY(Math.PI - 0.45).setPosition(x, y, 0),
  ));
}

function ship(faction) {
  const style = STYLES[faction];
  const b = new Builder();
  const hull = shape(style);
  addHull(b, faction, style, hull);
  addGuns(b, style, hull);
  addDecks(b, faction, style, hull);
  addStern(b, faction, style, hull);
  addBow(b, faction, style, hull);
  addRigging(b, faction, style, hull);
  return b.build(SCALE);
}

export const ships = Object.fromEntries(
  Object.keys(STYLES).map((faction) => [`ship_${faction}`, () => ship(faction)]),
);

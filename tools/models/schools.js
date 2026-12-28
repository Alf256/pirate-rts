import * as THREE from 'three';
import { Builder, grid } from './builder.js';
import { court, GROUND } from './courts.js';
import { house, STYLES } from './houses.js';
import { anchor, banner, barrel, cannon, coil, lampPost, lantern, rowboat } from './props.js';
import { gableRoof, hipRoof } from './roofs.js';
import { SCALE } from './ports.js';

/**
 * L'école des mousses, l'extension française de la cabane de pêcheur, un modèle par niveau : une
 * petite école de pierre et d'ardoise grise avec son clocheton et son mât d'exercice, puis une
 * maison à étage, un hangar aux chaloupes accolé, une aile-dortoir, une tour de guet et enfin un
 * portail et deux canons d'exercice. La façade regarde +Z ; le milieu du modèle est celui de sa cour.
 */

const F = STYLES.french;
/** Les toits de l'école sont d'ardoise grise : le bleu vif des anciens toits français est refusé. */
const SLATED = { ...F, trim: 'pale' };

/** Vergue le long de X et sa voile serrée, ou tombante. */
function yard(b, y, half, { drop = 0, z = 0.12 } = {}) {
  b.cylinder('darkPlanks', [0.035, 0.055, half, 8], half / 2, y, z, 0, 0, -Math.PI / 2);
  b.cylinder('darkPlanks', [0.035, 0.055, half, 8], -half / 2, y, z, 0, 0, Math.PI / 2);
  const n = 9;
  if (!drop) {
    for (let i = 0; i < n; i++) {
      const s = (i / (n - 1) - 0.5) * 1.72;
      b.add('linen', new THREE.SphereGeometry(0.1, 8, 6).scale(half * 0.115 / 0.1 * 1.0, 1 - Math.abs(s) * 0.45, 1 - Math.abs(s) * 0.4), s * half, y - 0.075, z + 0.02);
      b.add('rope', new THREE.TorusGeometry(0.095 - Math.abs(s) * 0.03, 0.012, 4, 8), (s + 0.1) * half, y - 0.05, z + 0.02, 0, Math.PI / 2, 0);
    }
  } else {
    const at = (u, v) => [(u - 0.5) * 2 * half * (0.88 + 0.06 * v), y - 0.05 - v * drop, z + 0.03 + 0.3 * Math.sin(v * Math.PI * 0.8) * (0.4 + 0.6 * Math.sin(u * Math.PI))];
    for (let i = 0; i < 4; i++) {
      const strip = (flip) => grid(3, 7, (s, t) => { const u = (i + (flip ? 1 - s : s)) / 4; return [at(u, t), [s, t]]; });
      const tile = i % 2 ? 'linen' : 'bone';
      b.add(tile, strip(true)); b.add(tile, strip(false));
    }
    for (const u of [0, 1]) b.line(at(u, 1), [(u - 0.5) * half * 1.7, GROUND + 0.3, z - 0.55], 0.014);
  }
  // Marchepied des gabiers.
  for (const side of [-1, 1]) { let last = [0, y - 0.12, z - 0.06]; for (let i = 1; i <= 5; i++) { const s = i / 5; const next = [side * s * half * 0.95, y - 0.05 - 0.24 * Math.sin(Math.min(1, s) * Math.PI * 0.95), z - 0.09]; b.line(last, next, 0.011); last = next; } }
}

/** Haubans et enfléchures, d'un côté du mât. */
function shrouds(b, side, foot, top, y, spread = 0.95, count = 5) {
  const low = (i) => [side * foot, GROUND + 0.12, (i / (count - 1) - 0.5) * spread - 0.08];
  const high = (i) => [side * top, y, (i / (count - 1) - 0.5) * 0.22 - 0.04];
  const at = (i, s) => low(i).map((v, k) => v + (high(i)[k] - v) * s);
  for (let i = 0; i < count; i++) { b.line(low(i), high(i), 0.02); b.cylinder('darkPlanks', [0.05, 0.05, 0.05, 8], ...at(i, 0.06), 0, 0, Math.PI / 2); }
  const rows = Math.round(y / 0.24);
  for (let r = 1; r < rows; r++) b.line(at(0, r / rows), at(count - 1, r / rows), 0.013);
  b.beam('darkPlanks', [side * foot, GROUND + 0.08, -spread / 2 - 0.2], [side * foot, GROUND + 0.08, spread / 2 + 0.06], 0.09);
}

/** Mât d'exercice : bas-mât, hune, mât de hune, pavillon. */
function drillMast(b, x, z, height, { turn = 0.0, yards = [], foot = 1.2, base = GROUND, flag = true } = {}) {
  b.at(x, 0, z, turn, () => {
    const deck = base + height * 0.56;
    b.cylinder('planks', [0.1, 0.15, deck - base + 0.3, 12], 0, (deck + base) / 2, 0);
    for (let i = 0; i < 5; i++) b.cylinder('rope', [0.15 - i * 0.008, 0.155 - i * 0.008, 0.07, 12], 0, base + 0.35 + i * (deck - base) * 0.17, 0);
    b.box('darkPlanks', [0.9, 0.05, 0.6], 0, deck, 0);
    for (let i = 0; i < 6; i++) b.box('greyPlanks', [0.13, 0.03, 0.66], -0.38 + i * 0.152, deck + 0.035, 0);
    for (const s of [-1, 1]) { b.beam('darkPlanks', [0, deck - 0.36, 0], [s * 0.4, deck - 0.02, 0], 0.05); }
    b.cylinder('planks', [0.045, 0.085, height - deck + base + 0.35, 10], 0, (deck + base + height) / 2 - 0.12, 0.04);
    b.add('gold', new THREE.SphereGeometry(0.075, 8, 6), 0, base + height + 0.1, 0.04);
    for (const s of [-1, 1]) { shrouds(b, s, foot, 0.36, deck); for (const k of [-0.14, 0.1]) b.line([s * 0.42, deck + 0.05, k], [s * 0.04, base + height * 0.93, 0.02], 0.014); }
    b.line([0, base + height * 0.94, 0], [0, GROUND + 0.1, -foot * 1.35], 0.018);
    for (const y of yards) yard(b, base + y.at * height, y.half, y);
    if (flag) b.flag('french', 0, base + height - 0.42, 0.04, 1.15, 0.72, -0.35);
  });
}

/** Cloche de bord sous son petit portique. */
function bell(b, x, y, z, size = 1, posts = true) {
  b.at(x, y, z, 0, () => {
    if (posts) { for (const s of [-1, 1]) b.box('darkPlanks', [0.08, 1.25 * size, 0.08], s * 0.24 * size, 0.62 * size, 0); b.box('darkPlanks', [0.7 * size, 0.09, 0.12], 0, 1.24 * size, 0); }
    const top = posts ? 1.18 * size : 0;
    const p = [[0.03, 0], [0.09, -0.03], [0.11, -0.14], [0.13, -0.22], [0.18, -0.29]].reverse().map(([r, h]) => new THREE.Vector2(r * size, h * size));
    b.add('gold', new THREE.LatheGeometry(p, 12), 0, top, 0); b.add('iron', new THREE.SphereGeometry(0.035 * size, 6, 5), 0, top - 0.3 * size, 0);
  });
}

/** Petit toit d'ardoise à deux pans sur poteaux, faîte selon X. */
function slateShed(b, w, d, h, { pitch = 0.55 } = {}) {
  for (const i of [-1, 0, 1]) for (const k of [-1, 1]) { b.box('darkPlanks', [0.13, h + 0.5, 0.13], (i * w) / 2, h / 2 - 0.25, (k * d) / 2); for (const s of [-1, 1]) if (Math.abs(i + s) < 2) b.beam('darkPlanks', [(i * w) / 2, h - 0.38, (k * d) / 2], [(i * w) / 2 + s * 0.36, h, (k * d) / 2], 0.07); b.box('paleStone', [0.24, 0.16, 0.24], (i * w) / 2, 0.06, (k * d) / 2); }
  for (const k of [-1, 1]) b.box('darkPlanks', [w + 0.2, 0.13, 0.13], 0, h, (k * d) / 2);
  for (const i of [-1, 0, 1]) b.box('darkPlanks', [0.1, 0.12, d], (i * w) / 2, h, 0);
  return gableRoof(b, { ...SLATED, wall: 'planks', isBoarded: true }, w, d, h + 0.05, { pitch, over: 0.22, wall: 'planks' });
}

/** Râtelier de rames. */
function oars(b, x, z, turn = 0) { b.at(x, 0, z, turn, () => { for (const s of [-1, 1]) b.box('darkPlanks', [0.07, 1.0, 0.07], s * 0.42, 0.5, 0); for (const y of [0.4, 0.95]) b.box('darkPlanks', [0.98, 0.06, 0.07], 0, y, 0); for (let i = 0; i < 5; i++) { const X = -0.32 + i * 0.16; b.beam('planks', [X, 0.03, 0.22], [X, 1.65, -0.06], 0.035); b.box(i % 2 ? 'blueCloth' : 'pale', [0.09, 0.36, 0.022], X, 1.5, -0.035, -0.17); } }); }
/** Planche à nœuds : la leçon de matelotage. */
function knotBoard(b, x, z, turn = 0) { b.at(x, 0, z, turn, () => { for (const s of [-1, 1]) b.beam('darkPlanks', [s * 0.5, 0, 0.12], [s * 0.44, 1.2, -0.05], 0.06); b.tilted([0, 0.78, 0.02], [-0.14, 0, 0], () => { b.box('planks', [1.05, 0.68, 0.04], 0, 0, 0); for (let i = 0; i < 4; i++) for (let k = 0; k < 2; k++) { const [X, Y] = [-0.38 + i * 0.25, 0.15 - k * 0.3]; b.add('bone', new THREE.TorusGeometry(0.06, 0.016, 5, 10), X, Y, 0.035); b.box('bone', [0.028, 0.15, 0.024], X + (k ? 0.03 : -0.03), Y - 0.09, 0.035, 0, 0, k ? 0.3 : -0.3); } }); }); }
function bench(b, x, z, turn = 0, length = 1.1) { b.at(x, 0, z, turn, () => { b.box('planks', [length, 0.05, 0.24], 0, 0.27, 0); for (const s of [-1, 1]) b.box('darkPlanks', [0.06, 0.28, 0.2], s * (length / 2 - 0.12), 0.13, 0); }); }
/** Un élève, les deux mains à ses nœuds ou à la voile : le geste du tanneur. */
const cadet = (b, x, y, z, turn = 0) => b.mark('stand_tanner', x, y, z, turn);

function firstLevel(b) {
  court(b, 'stone', 0, 0.25, 5.3, 4.2);
  b.at(-0.7, 0, -0.75, 0, () => {
    house(b, F, { w: 3.3, d: 1.75, storeys: 1, tall: 1.2, isPlain: true, roof: 'steep', chimney: true, dress: 1 });
    // Clocheton à cheval sur le faîte.
    const top = 0.16 + 1.2 + 1.75 * 0.95 - 0.12;
    b.at(0.35, top, 0, 0, () => {
      b.box('paleStone', [0.72, 0.42, 0.72], 0, 0.1, 0); b.box('pale', [0.84, 0.07, 0.84], 0, 0.33, 0);
      for (const i of [-1, 1]) for (const k of [-1, 1]) b.box('pale', [0.1, 0.62, 0.1], i * 0.29, 0.66, k * 0.29);
      b.box('pale', [0.82, 0.08, 0.82], 0, 0.99, 0); bell(b, 0, 0.94, 0, 1.15, false);
      hipRoof(b, SLATED, 0.72, 0.72, 1.03, { pitch: 1.05, over: 0.12 }); b.cylinder('gold', [0.012, 0.03, 0.42, 5], 0, 1.98, 0);
    });
  });
  banner(b, 'french', -1.72, 1.32, 0.16, 0.36, 0.8);
  drillMast(b, 1.75, 0.55, 4.5, { turn: 0.35, foot: 0.85, yards: [{ at: 0.52, half: 1.1 }] });
  // Un muret bas ferme la cour, ouverte devant.
  const low = (x, z, w, d) => { b.box('stone', [w, 0.7, d], x, 0.05, z); b.box('paleStone', [w + 0.08, 0.07, d + 0.08], x, 0.42, z); };
  low(-2.62, 0.95, 0.2, 1.9); low(-1.75, 1.95, 1.9, 0.2);
  knotBoard(b, -1.95, 1.15, 0.35); bench(b, -1.05, 1.42, 0.35); anchor(b, 0.55, GROUND, 1.95, 0.5, 0.5); lampPost(b, -0.68, 0, 1.95, 0);
  coil(b, 1.05, GROUND, 1.7, 1.05);
  cadet(b, -1.2, 0.0, 1.4, 1.9); cadet(b, -0.75, 0, 1.55, 2.2); cadet(b, -1.55, GROUND, 0.95, -0.9); b.at(1.75, 0, 0.55, 0.35, () => { cadet(b, -0.62, 2.22, 0.05, 0); cadet(b, 0.2, 2.6, 0.12, -1.2); cadet(b, 0.68, 0.95, 0.1, Math.PI); });
}

/** Niveau 2 : la maison des mousses (3) agrandie, avec le hangar aux chaloupes (4) accolé et le mât d'exercice. */
function school(b, n) {
  if (n === 1) return firstLevel(b);
  court(b, "stone", n >= 3 ? -1.0 : 0.3, n >= 3 ? -0.2 : 0.25, n >= 3 ? 10.4 : 7.6, n >= 3 ? 5.8 : 4.8);
  // Maison de pierre à étage, clocheton sur le faîte.
  b.at(-2.0, 0, -0.9, 0, () => {
    house(b, F, { w: 3.0, d: 1.8, storeys: 2, tall: 1.1, isPlain: true, roof: 'steep', chimney: true, dress: 1 });
    const top = 0.16 + 2.2 + 1.8 * 0.95 - 0.12;
    b.at(-0.6, top, 0, 0, () => {
      b.box('paleStone', [0.72, 0.42, 0.72], 0, 0.1, 0); b.box('pale', [0.84, 0.07, 0.84], 0, 0.33, 0);
      for (const i of [-1, 1]) for (const k of [-1, 1]) b.box('pale', [0.1, 0.62, 0.1], i * 0.29, 0.66, k * 0.29);
      b.box('pale', [0.82, 0.08, 0.82], 0, 0.99, 0); bell(b, 0, 0.94, 0, 1.15, false);
      hipRoof(b, SLATED, 0.72, 0.72, 1.03, { pitch: 1.05, over: 0.12 }); b.cylinder('gold', [0.012, 0.03, 0.42, 5], 0, 1.98, 0);
    });
  });
  banner(b, 'french', -3.7, 1.4, 0.0, 0.36, 0.8);
  // Hangar aux chaloupes accolé à la maison : halle ouverte devant, fond clos.
  b.at(1.05, 0, -0.9, 0, () => {
    const roof = slateShed(b, 2.7, 1.9, 1.45);
    b.box('planks', [2.7, 1.25, 0.08], 0, 0.68, -0.95);
    b.box('stone', [0.1, 1.25, 1.9], -1.35, 0.68, 0);
    for (const x of [-0.62, 0.62]) for (const z of [-0.4, 0.5]) b.box('darkPlanks', [0.9, 0.22, 0.12], x, 0.11, z);
    for (const x of [-0.62, 0.62]) { b.at(x, 0.5, 0.05, -Math.PI / 2, () => rowboat(b, 0, 0, 0)); for (const s of [-1, 1]) b.box('blueCloth', [0.02, 0.05, 1.2], x + s * 0.4, 0.72, 0.05); }
    b.at(0, roof.ridge - 0.12, 0, 0, () => bell(b, 0, 0.02, 0, 0.7));
    lantern(b, 0, 1.28, 0.98);
  });
  // Mât d'exercice devant, plus haut qu'au niveau 1.
  drillMast(b, 3.45, 1.55, 4.9, { turn: 0.35, foot: 0.7, yards: [{ at: 0.52, half: 1.15 }, { at: 0.8, half: 0.8 }] });
  const low = (x, z, w, d) => { b.box('stone', [w, 0.7, d], x, 0.05, z); b.box('paleStone', [w + 0.08, 0.07, d + 0.08], x, 0.42, z); };
  low(-3.55, 0.6, 0.2, 2.8); low(-2.2, 1.85, 2.9, 0.2);
  knotBoard(b, -2.5, 1.25, 0.25); bench(b, -1.2, 1.4, 0.2, 1.3); oars(b, 0.3, 1.5, 0.3);
  anchor(b, 1.6, GROUND, 1.7, 0.5, 0.5); lampPost(b, -0.5, 0, 1.9, 0); coil(b, 2.2, GROUND, 1.8, 1.05); barrel(b, 2.1, GROUND, -1.5); barrel(b, 2.45, GROUND, -1.35, 0.9);
  cadet(b, -1.5, 0, 1.6, 1.9); cadet(b, -1.0, 0, 1.75, 2.3); cadet(b, 0.8, 0, 1.45, 1.4); cadet(b, -2.9, 0, 1.1, -0.9);
  b.at(3.45, 0, 1.55, 0.35, () => { cadet(b, -0.62, 2.35, 0.05, 0); cadet(b, 0.25, 2.75, 0.12, -1.2); cadet(b, 0.68, 0.95, 0.1, Math.PI); });
  const SL = SLATED;
  if (n >= 3) {
    // Aile-dortoir derrière la maison, et une chaloupe en cale sèche devant le hangar.
    b.at(-5.0, 0, -0.9, 0, () => house(b, F, { w: 2.4, d: 1.6, storeys: 1, tall: 1.15, isPlain: true, roof: 'steep', chimney: true, dress: 1 }));
    b.at(1.0, GROUND + 0.38, 1.95, 0.18, () => rowboat(b, 0, 0, 0)); for (const x of [0.5, 1.5]) b.box('darkPlanks', [0.13, 0.22, 0.75], x, 0.11, 1.95, 0, 0.18);
    cadet(b, 1.9, 0, 1.9, -0.6); cadet(b, 0.3, 0, 2.0, 1.2);
  }
  if (n >= 4) {
    // Tour de guet de pierre au fond de la cour, avec sa lanterne et son pavillon.
    b.at(1.3, 0, -3.3, 0, () => {
      b.box('stone', [1.15, 3.0, 1.15], 0, 1.5, 0); b.box('paleStone', [1.3, 0.1, 1.3], 0, 2.98, 0); b.box('paleStone', [1.3, 0.1, 1.3], 0, 0.1, 0);
      for (const y of [1.2, 2.2]) for (const s of [-1, 1]) { b.box('pale', [0.22, 0.4, 0.05], s * 0.25, y, 0.6); b.box('glass', [0.16, 0.32, 0.02], s * 0.25, y, 0.62); }
      for (const i of [-1, 1]) for (const k of [-1, 1]) b.box('pale', [0.1, 0.6, 0.1], i * 0.5, 3.35, k * 0.5);
      b.box('pale', [1.2, 0.08, 1.2], 0, 3.68, 0); hipRoof(b, SL, 1.2, 1.2, 3.7, { pitch: 1.0, over: 0.14 });
      b.cylinder('planks', [0.03, 0.05, 1.5, 8], 0, 5.3, 0); b.add('gold', new THREE.SphereGeometry(0.06, 7, 5), 0, 6.08, 0); b.flag('french', 0, 5.7, 0, 1.2, 0.75, 0.4);
      lantern(b, 0, 3.4, 0.45);
    });
    knotBoard(b, 0.0, 2.1, 0.2);
    cadet(b, 2.2, 0, -2.6, 0.4);
  }
  if (n >= 5) {
    // Portail de pierre ouvert sur la cour, murets de part et d'autre et deux canons d'exercice.
    b.at(-0.9, 0, 2.55, 0, () => {
      for (const s of [-1, 1]) { b.box('stone', [0.38, 1.9, 0.38], s * 0.8, 0.95, 0); b.box('paleStone', [0.5, 0.1, 0.5], s * 0.8, 1.92, 0); b.add('gold', new THREE.SphereGeometry(0.11, 8, 6), s * 0.8, 2.08, 0); }
      b.box('paleStone', [2.0, 0.28, 0.4], 0, 1.8, 0);
      banner(b, 'french', 0, 1.75, 0.23, 0.36, 0.6);
    });
    low(-3.3, 2.55, 1.9, 0.2); low(1.75, 2.55, 3.8, 0.2);
    for (const [x, z] of [[2.0, 2.0], [2.7, 2.2]]) { b.box('darkPlanks', [0.7, 0.18, 0.5], x, 0.09, z); cannon(b, x, GROUND + 0.18, z, 0.5); }
    cadet(b, 2.35, 0, 1.5, -2.4); cadet(b, -0.6, 0, 2.2, 1.6); cadet(b, 0.2, 0, 2.2, 1.5);
  }
}

export { school };

function built(level) {
  const b = new Builder();
  school(b, level);
  return b.build(SCALE);
}

export const schools = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`school_${level}`, () => built(level)]));

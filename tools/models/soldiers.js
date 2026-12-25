import * as THREE from 'three';
import { Builder } from './builder.js';
import {
  bandana, beard, eyes, fitOf, hair, morion, tricorne, wideHat,
} from './headgear.js';
import { Human, smooth } from './human.js';
import { HEIGHT, LIMB } from './people.js';
import { surface, Tailor, tube } from './tailor.js';
import {
  cutlass, grenade, gun, pistol, sword,
} from './weapons.js';

/**
 * Groupes de six soldats, d'après `docs/style/planche-personnages.jpg`. Le corps vient de
 * MakeHuman (CC0) ; vêtements, coiffes et armes sont faits pour le jeu. Chacun porte toutes
 * les armes de son camp : `soldiers.gdshader` ne montre que celle du moment.
 */
export const PIECE = { ...LIMB, gun: 6, blade: 7, grenade: 8, head: 9, coat: 10, pike: 11 };
/** Teinte la plus claire d'un sommet : `soldiers.tres` la rend par `tint_range`. */
const BRIGHTEST = 1.3;
/** Crosse de l'arme portée à l'épaule, et inclinaison du canon : les mêmes que dans le shader. */
const BUTT = [0.172, 0.522, 0.128];
const SLOPE = 2.0;
const SEXED = 'macrodetails/universal-male';
/** Trois carrures, plus ou moins fortes et âgées. */
const BUILDS = [
  { [`${SEXED}-young-averagemuscle-averageweight`]: 0.5, [`${SEXED}-young-maxmuscle-averageweight`]: 0.5, 'macrodetails/caucasian-male-young': 1 },
  { [`${SEXED}-young-maxmuscle-averageweight`]: 0.55, [`${SEXED}-old-averagemuscle-averageweight`]: 0.45, 'macrodetails/caucasian-male-young': 0.5, 'macrodetails/caucasian-male-old': 0.5 },
  { [`${SEXED}-young-averagemuscle-averageweight`]: 0.8, [`${SEXED}-young-maxmuscle-averageweight`]: 0.2, 'macrodetails/caucasian-male-young': 1 },
];
/** Main droite sous la crosse, main gauche le long du corps. */
const POSE = {
  right: { upper: [-0.1, -0.95, 0.24], fore: [0.86, -0.36, -0.2], grip: 0.95, roll: 0.3, leg: [0.03, -1, 0.045], shin: [-0.06, -1, 0.03], toes: 0.02 },
  left: { upper: [0.02, -0.97, -0.22], fore: [0.3, -0.94, -0.02], grip: 0.45, roll: 0, leg: [0.03, -1, -0.045], shin: [-0.06, -1, -0.03], toes: -0.02 },
};

export const on = (b, limb, draw) => {
  b.limb = limb;
  draw();
  b.limb = LIMB.body;
};
export const both = (draw) => [-1, 1].forEach(draw);

/** Tout ce qui suit un membre articulé : son numéro, puis l'avancée du point le long du membre. */
const along = (number, limb) => (point) => number + Math.min(limb.place(point), 0.98);
export const armOf = (human, side) => Object.assign(along(side < 0 ? PIECE.leftArm : PIECE.rightArm, human.arms[side]), { isArm: true });
/** Bras et armes bougent trop pour laisser leur ombre sur le corps. */
const isShading = (limb) => !(limb.isArm || limb === PIECE.pike || (limb >= PIECE.gun && limb <= PIECE.grenade));
const legOf = (human, side) => along(side < 0 ? PIECE.leftLeg : PIECE.rightLeg, human.legs[side]);

/** Peau : lèvres, joues et ombre de barbe. */
function complexion(human, tone, isShaven) {
  const mouth = human.resting('oris05').y;
  const eye = human.resting('eye.R').y;
  const face = human.resting('oris05').x;
  return (point) => {
    const [y, z] = [point.y - mouth, Math.abs(point.z)];
    const isFace = point.x > face - 0.055 && y < 0.2;
    if (!isFace) return tone;
    const lips = Math.exp(-(((y - 0.0) / 0.006) ** 2) - (z / 0.02) ** 4) * smooth(face - 0.02, face - 0.005, point.x);
    const cheek = Math.exp(-(((point.y - eye + 0.028) / 0.014) ** 2) - ((z - 0.03) / 0.014) ** 2) + Math.exp(-(((point.y - eye + 0.024) / 0.01) ** 2) - (z / 0.012) ** 2);
    const socket = Math.exp(-(((point.y - eye - 0.004) / 0.01) ** 2) - ((z - 0.021) / 0.013) ** 2);
    const jaw = isShaven ? smooth(mouth + 0.02, mouth - 0.01, point.y) * (1 - lips) : 0;
    return tone.map((value, k) => value * (1 - lips * [0.2, 0.48, 0.45][k]) * (1 + cheek * [0.1, -0.07, -0.06][k])
      * (1 - jaw * [0.2, 0.15, 0.09][k]) * (1 - socket * 0.22));
  };
}

const TONES = {
  fair: ['skin', [1.12, 1.1, 1.12]], sunburnt: ['skin', [1.02, 0.92, 0.88]], brown: ['tan', [1.05, 1.02, 1]], dark: ['tan', [0.6, 0.58, 0.6]],
};

/** Peau visible : tête et mains. `hasBareArms` : avant-bras nus, et le haut du bras si `isSleeveless`. */
export function flesh(b, human, tone, { isShaven = true, hasBareArms = false, hasBareLegs = false, isSleeveless = false } = {}) {
  const [tile, tint] = TONES[tone];
  const paint = complexion(human, tint, isShaven);
  on(b, PIECE.head, () => {
    b.add(tile, human.skin(['head', 'neck'], null, 620, paint));
    eyes(b);
  });
  both((side) => on(b, armOf(human, side), () => {
    const parts = ['hand', ...(hasBareArms ? ['forearm'] : []), ...(isSleeveless ? ['arm'] : [])];
    b.add(tile, human.skin(parts, side, [230, 320, 440][parts.length - 1], () => tint));
  }));
  if (hasBareLegs) both((side) => on(b, legOf(human, side), () => b.add(tile, human.skin(['shin'], side, 120, () => tint))));
}

/** Culotte : le bassin, puis chaque jambe jusque sous le genou. */
export function breeches(tailor, tile, { until = 0.62, loose = 0.01, puff = 0, fold = 0.005, shade = 0.2 } = {}) {
  const { b, human } = tailor;
  tailor.wrap(tile, { from: 0.475, to: 0.62, loose: loose + 0.004 + puff * 0.35, rows: 4, columns: 14, fold });
  human.trunk.wear(0.4, 0.6, () => loose + puff * 0.8);
  both((side) => on(b, legOf(human, side), () => {
    tailor.tube(tile, human.legs[side], {
      from: 0.02, to: until, rows: 9, columns: 11, fold, shade,
      loose: (v) => loose + puff * Math.sin(Math.min(1, v * 1.08) * Math.PI) ** 0.8 - 0.006 * smooth(0.86, 1, v),
    });
  }));
}

export function stockings(tailor, tile, { from = 0.56, garter = null } = {}) {
  const { b, human } = tailor;
  both((side) => on(b, legOf(human, side), () => {
    tailor.tube(tile, human.legs[side], { from, to: 0.98, loose: 0.003, fold: 0.0012, rows: 6, columns: 9 });
    if (garter) tailor.tube(garter, human.legs[side], { from: from + 0.015, to: from + 0.05, loose: 0.0075, fold: 0, rows: 1, columns: 9 });
  }));
}

/** Bottes montantes, à revers évasé si `cuff`. */
export function boots(tailor, tile, { top = 0.6, cuff = null, flare = 0.02, sole = 'shadow' } = {}) {
  const { b, human } = tailor;
  both((side) => on(b, legOf(human, side), () => {
    const leg = human.legs[side];
    tailor.shoe(tile, side, { loose: 0.008, sole });
    tailor.tube(tile, leg, { from: top, to: 1, loose: (v) => 0.0085 + 0.004 * (1 - v), fold: 0.0035, rows: 7, columns: 10, creases: [[0, 2], [40, 70]], shade: 0.26 });
    if (cuff) tailor.tube(cuff, leg, { from: top - 0.035, to: top + 0.085, loose: (v) => 0.013 + flare * (1 - v), fold: 0.002, rows: 2, columns: 12, isGaping: true });
  }));
}

/** Guêtres boutonnées sur des souliers. */
function gaiters(tailor, tile, { top = 0.55 } = {}) {
  const { b, human } = tailor;
  both((side) => on(b, legOf(human, side), () => {
    const leg = human.legs[side];
    tailor.shoe('coal', side, { buckle: null });
    tailor.tube(tile, leg, { from: top, to: 1.0, loose: (v) => 0.006 + 0.007 * smooth(0.8, 1, v), fold: 0.0015, rows: 6, columns: 10 });
    tailor.tube('leather', leg, { from: top + 0.03, to: top + 0.055, loose: 0.0095, fold: 0, rows: 1, columns: 10 });
    for (let i = 0; i < 5; i++) {
      const at = leg.point(top + 0.09 + i * 0.075, side * 1.25, 0.0085);
      b.add('gold', new THREE.OctahedronGeometry(0.005, 0), at.x, at.y, at.z);
    }
  }));
}

export function shoes(tailor, tile = 'leather', buckle = 'gold') {
  both((side) => on(tailor.b, legOf(tailor.human, side), () => tailor.shoe(tile, side, { buckle })));
}

/** Manches, avec leur manchette de linge et leur parement. */
export function sleeves(tailor, tile, {
  loose = 0.009, until = 0.93, fold = 0.006, linen = 'whiteCloth', cuff = null, trim = null, puff = 0, shade = 0.22,
} = {}) {
  const { b, human } = tailor;
  both((side) => on(b, armOf(human, side), () => {
    const arm = human.arms[side];
    tailor.tube(tile, arm, {
      from: -0.1, to: until, rows: 13, columns: 10, fold, shade,
      loose: (v) => loose + puff * Math.sin(Math.min(1, v * 1.05) * Math.PI) + 0.003 * smooth(0.3, 0.1, v),
    });
    if (linen) tailor.tube(linen, arm, { from: Math.min(until, 0.93), to: Math.min(until, 0.93) + 0.07, loose: (v) => loose * 0.5 + 0.007 * v, fold: 0.003, rows: 2, columns: 10, creases: [[4, 7], [0, 5]] });
    if (!cuff) return;
    tailor.tube(cuff, arm, { from: 0.755, to: 0.945, loose: (v) => loose + 0.008 + 0.012 * (1 - v), fold: 0.001, rows: 2, columns: 11 });
    if (trim) {
      tailor.tube(trim, arm, { from: 0.75, to: 0.778, loose: loose + 0.0225, fold: 0, rows: 1, columns: 11 });
      for (const angle of [-0.5, 0.1, 0.7]) {
        const at = arm.point(0.85, angle, loose + 0.0165);
        b.add(trim, new THREE.OctahedronGeometry(0.0062, 0), at.x, at.y, at.z);
      }
    }
  }));
}

/**
 * Justaucorps ouvert : corps, basques à godets, col, boutons et galons.
 */
export function coat(tailor, tile, {
  trim = null, facing = null, hem = 0.31, waist = 0.6, loose = 0.014, open = 0.32, flare = 0.075, buttons = 'gold', pleats = 7,
} = {}) {
  const { b } = tailor;
  const opening = (v) => 0.22 + (open - 0.22) * smooth(0, 0.8, v) + 0.1 * smooth(0.18, 0, v);
  tailor.wrap(tile, {
    from: 0.836, to: waist, loose: (v) => loose + 0.002 * smooth(0.25, 0, v), open: opening, rows: 10, columns: 24, fold: 0.0035,
  });
  on(b, PIECE.coat, () => tailor.skirt(tile, { waist: waist + 0.004, hem, loose: loose + 0.001, open: [open, open + 0.42], flare, trim, pleats }));
  // Devants : un revers de couleur, bordé et boutonné.
  for (const side of [-1, 1]) {
    if (facing ?? trim) {
      const wide = facing ? 0.2 : 0.07;
      b.add(facing ?? trim, surface(2, 9, (u, v) => {
        const angle = side * (opening(v) + u * wide * (facing ? smooth(1.1, 0.3, v) * 0.8 + 0.35 : 1));
        return [tailor.human.trunk.point(0.836 + (waist - 0.836) * v, angle, loose)];
      }, { isOnBody: true }));
    }
    if (buttons) tailor.buttons(buttons, { from: 0.785, to: waist + 0.015, count: 6, angle: side * (open + (facing ? 0.15 : 0.1)), out: loose + 0.007 });
  }
  // Col droit.
  tailor.wrap(facing ?? tile, { from: 0.822, to: 0.852, loose: (v) => 0.017 - 0.003 * v, open: () => 0.5, rows: 1, columns: 14, fold: 0 });
}

/** Chemise ou veste : du col aux hanches. */
export function shirt(tailor, tile, { to = 0.545, loose = 0.004, fold = 0.004, neck = 0.838, open = null } = {}) {
  tailor.wrap(tile, { from: neck, to, loose, rows: 11, columns: 16, fold, open });
}

/** Cravate et son jabot. */
export function cravat(tailor, tile = 'whiteCloth', long = 0.075) {
  const { b } = tailor;
  tailor.wrap(tile, { from: 0.868, to: 0.832, loose: 0.007, rows: 2, columns: 12, fold: 0.002 });
  b.add(tile, surface(5, 5, (u, v) => {
    const angle = (u - 0.5) * (0.35 + 0.35 * v);
    const depth = Math.sin(u * 17 + v * 3);
    return [tailor.human.trunk.point(0.842 - long * v, angle, 0.006, 0.006 * Math.sin(v * 3) + depth * 0.0025), 1 + depth * 0.12];
  }, { isOnBody: true }));
}

export function belt(tailor, tile, { y = 0.603, loose = 0.02, width = 0.03, buckle = 'gold' } = {}) {
  tailor.band(tile, { middle: y, width, loose });
  if (!buckle) return;
  const at = tailor.on(y, 0, loose + 0.006);
  tailor.b.box(buckle, [0.006, width + 0.008, 0.038], ...at);
  tailor.b.box(tile, [0.0075, width - 0.008, 0.022], ...at);
}

/** Écharpe nouée à la hanche, ses deux pans qui pendent. */
export function sash(tailor, tile, { y = 0.6, loose = 0.02, width = 0.055, side = -1 } = {}) {
  const { b } = tailor;
  tailor.band(tile, { middle: y, width, loose, folds: 2, thick: 0.006 });
  const angle = side * 0.95;
  const [x, high, z] = tailor.on(y, angle, loose + 0.012);
  b.add(tile, new THREE.IcosahedronGeometry(0.02, 1).scale(0.8, 1, 1), x, high, z);
  on(b, PIECE.coat, () => {
    for (const [shift, long] of [[-0.02, 0.17], [0.018, 0.13]]) {
      b.add(tile, tube([
        [x, high, z, 0.012, 0.007], [x + 0.004, high - 0.05, z + shift, 0.005, 0.02],
        [x + 0.012, high - long * 0.7, z + shift * 1.6, 0.0045, 0.027], [x + 0.008, high - long, z + shift * 1.8, 0.003, 0.03],
      ], 6, (u, v) => 1 + 0.16 * Math.sin(u * 19 + v * 4)));
    }
  });
}

/** Baudrier de l'épaule `side` à la hanche opposée. */
export function baldric(tailor, tile, side, { loose = 0.021, width = 0.034, trim = null, low = 0.09 } = {}) {
  const shape = { middle: 0.7, rise: 0.115, side, columns: 26 };
  const fit = (y) => loose + low * 0.1 * smooth(0.62, 0.56, y);
  tailor.band(tile, { ...shape, width, loose: fit });
  if (trim) for (const shift of [-1, 1]) tailor.band(trim, { ...shape, middle: shape.middle + shift * (width / 2), width: 0.006, loose: (y) => fit(y) + 0.002 });
}

/** Giberne, bourse ou gourde pendue à la hanche. */
export function pouch(tailor, tile, angle, { y = 0.545, size = 1, badge = null } = {}) {
  const { b, human } = tailor;
  const at = human.trunk.point(0.6, angle, 0.045);
  b.at(at.x, y, at.z, -angle, () => {
    b.box(tile, [0.032 * size, 0.062 * size, 0.085 * size], 0, 0, 0);
    b.box(tile, [0.008, 0.045 * size, 0.09 * size], 0.02 * size, 0.012 * size, 0, 0, 0, 0.08);
    b.box(tile, [0.044 * size, 0.008, 0.09 * size], 0, 0.034 * size, 0);
    if (badge) b.cylinder(badge, [0.011, 0.011, 0.004, 8], 0.026 * size, 0.005, 0, 0, 0, Math.PI / 2);
  });
}

/** Corne à poudre. */
function powderHorn(tailor, angle) {
  const [x, , z] = tailor.on(0.6, angle, 0.04);
  tailor.b.add('sack', tube([[x - 0.035, 0.575, z, 0.02], [x - 0.005, 0.555, z, 0.018], [x + 0.03, 0.56, z, 0.0125], [x + 0.055, 0.585, z, 0.006]], 7, (u, v) => 1.1 - 0.35 * v));
  tailor.b.add('leather', tube([[x + 0.05, 0.58, z, 0.0072], [x + 0.062, 0.593, z, 0.0055]], 6));
}

/** Fourreau à la hanche gauche. */
function scabbard(tailor, tile = 'leather', long = 0.4) {
  const [x, , z] = tailor.on(0.6, -1.7, 0.036);
  on(tailor.b, PIECE.coat, () => tailor.b.add(tile, tube([[x + 0.05, 0.605, z, 0.006, 0.014], [x - long * 0.45, 0.605 - long * 0.42, z - 0.02, 0.005, 0.012], [x - long * 0.8, 0.605 - long * 0.72, z - 0.03, 0.004, 0.006]], 5)));
}

const shoulderGun = (b, length, look) => on(b, PIECE.gun, () => b.tilted(BUTT, [0, 0, SLOPE], () => gun(b, length, look)));

/** Dessine dans la main droite ; l'arme part vers l'avant, inclinée de `turn`. */
export function inHand(b, limb, turn, draw) {
  const [wrist, knuckle] = [b.human.joint('wrist.R'), b.human.joint('finger3-1.R')];
  const palm = wrist.clone().lerp(knuckle, 0.95);
  on(b, limb, () => b.tilted([palm.x + 0.008, palm.y - 0.022, palm.z - 0.008], [0, 0, turn], draw));
}

/** Croix fleurdelisée de la casaque, cousue sur l'étoffe. */
function cross(tailor, tile, trim, angle, { y = 0.7, size = 0.1 } = {}) {
  const { b, human } = tailor;
  const patch = (color, wide, high, out) => b.add(color, surface(3, 4, (u, v) => (
    [human.trunk.point(y + (0.5 - v) * high, angle + ((u - 0.5) * wide) / 0.1, 0, out)]), { isOnBody: true }));
  for (const [color, more, out] of [[trim, 0.01, 0], [tile, 0, 0.003]]) {
    patch(color, size * 0.24 + more, size * 1.35 + more, out);
    patch(color, size * 0.95 + more, size * 0.24 + more, out + 0.001);
  }
}

/* Mousquetaires français */

const MUSKETEERS = [
  // Mousquetaire du roi : casaque à croix, feutre à plumes, bottes à entonnoir.
  (tailor, fit, turn) => {
    const { b, human } = tailor;
    breeches(tailor, 'whiteCloth', { puff: 0.012 });
    boots(tailor, 'leather', { top: 0.55, cuff: 'leather', flare: 0.026 });
    shirt(tailor, 'whiteCloth');
    sleeves(tailor, 'whiteCloth', { puff: 0.012, fold: 0.009 });
    tailor.wrap('blueCloth', { from: 0.84, to: 0.6, loose: (v) => 0.016 + 0.006 * v, rows: 9, columns: 22, fold: 0.004 });
    on(b, PIECE.coat, () => tailor.skirt('blueCloth', { waist: 0.604, hem: 0.36, loose: 0.023, open: [0.05, 0.25], flare: 0.06, trim: 'gold', pleats: 6 }));
    // Épaules de la casaque.
    both((side) => on(b, armOf(human, side), () => {
      tailor.tube('blueCloth', human.arms[side], { from: -0.105, to: 0.26, loose: (v) => 0.016 + 0.018 * v, fold: 0.004, rows: 6, columns: 12 });
      tailor.tube('gold', human.arms[side], { from: 0.24, to: 0.265, loose: 0.0375, fold: 0, rows: 1, columns: 11 });
    }));
    for (const angle of [0, Math.PI]) cross(tailor, 'whiteCloth', 'gold', angle);
    tailor.wrap('whiteCloth', { from: 0.856, to: 0.812, loose: (v) => 0.01 + 0.014 * v, rows: 3, columns: 18, fold: 0.002, creases: [[5, 9], [0, 4]] });
    belt(tailor, 'leather', { loose: 0.026 });
    scabbard(tailor);
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.095, thick: 0.02, wave: 0.009, tint: [1, 1.9, 1.3][turn % 3] });
      beard(b, fit, { kind: 'goatee', tint: [1, 1.9, 1.3][turn % 3] });
      wideHat(b, fit, { tile: 'darkCloth', band: 'gold', plumes: [['whiteCloth', 0.02], ['whiteCloth', -0.015]], width: 0.098, trim: 'gold' });
    });
  },
  // Fusilier : justaucorps galonné, tricorne, baudriers blancs et guêtres.
  (tailor, fit) => {
    const { b } = tailor;
    breeches(tailor, 'whiteCloth');
    gaiters(tailor, 'whiteCloth');
    shirt(tailor, 'whiteCloth', { loose: 0.007 });
    tailor.buttons('gold', { from: 0.79, to: 0.62, count: 6, angle: 0, out: 0.009 });
    coat(tailor, 'blueCloth', { trim: 'gold', facing: 'redCloth' });
    sleeves(tailor, 'blueCloth', { cuff: 'redCloth', trim: 'gold' });
    cravat(tailor);
    baldric(tailor, 'whiteCloth', 1);
    belt(tailor, 'whiteCloth', { loose: 0.021 });
    pouch(tailor, 'coal', 1.9, { badge: 'gold' });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.05, tail: 'coal', tint: 1.6 });
      tricorne(b, fit, { tile: 'darkCloth', trim: 'gold', knot: 'whiteCloth' });
    });
  },
  // Sergent : justaucorps ouvert, écharpe blanche, tricorne à plume et bottes.
  (tailor, fit) => {
    const { b } = tailor;
    breeches(tailor, 'whiteCloth', { puff: 0.006 });
    boots(tailor, 'coal', { top: 0.6, cuff: 'leather', flare: 0.014 });
    shirt(tailor, 'whiteCloth', { loose: 0.007 });
    tailor.buttons('gold', { from: 0.79, to: 0.62, count: 6, angle: 0, out: 0.009 });
    coat(tailor, 'blueCloth', { trim: 'gold', open: 0.42, hem: 0.28 });
    sleeves(tailor, 'blueCloth', { cuff: 'whiteCloth', trim: 'gold' });
    cravat(tailor, 'whiteCloth', 0.1);
    baldric(tailor, 'leather', -1, { trim: 'gold' });
    sash(tailor, 'redCloth', { loose: 0.019, side: 1 });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.085, thick: 0.017, wave: 0.008, tint: 1.25 });
      beard(b, fit, { kind: 'moustache', tint: 1.25 });
      tricorne(b, fit, { tile: 'darkCloth', trim: 'gold', plumeTile: 'whiteCloth', knot: 'whiteCloth' });
    });
  },
];

function musketeer(b, tailor, fit, index) {
  const look = [0, 1, 2, 1, 0, 1][index];
  flesh(b, tailor.human, ['fair', 'sunburnt', 'fair'][index % 3], { isShaven: true });
  MUSKETEERS[look](tailor, fit, index);
  shoulderGun(b, 0.94, { bayonet: true });
  inHand(b, PIECE.grenade, 0.2, () => grenade(b));
}

/* Conquistadors espagnols */

/** Hauts-de-chausses bouffants à crevés. */
export function trunkHose(tailor, tile, slash) {
  const { b, human } = tailor;
  tailor.wrap(tile, { from: 0.49, to: 0.62, loose: 0.02, rows: 3, columns: 14 });
  human.trunk.wear(0.44, 0.6, () => 0.036);
  both((side) => on(b, legOf(human, side), () => {
    const leg = human.legs[side];
    const loose = (v) => 0.012 + 0.036 * Math.sin(Math.min(1, v * 1.02) * Math.PI) ** 0.7;
    tailor.tube(tile, leg, { from: 0.0, to: 0.38, rows: 6, columns: 14, loose, fold: 0.003, creases: [[4, 7], [0, 3]] });
    for (let i = 0; i < 6; i++) {
      const angle = (i / 6) * Math.PI * 2 + 0.3;
      b.add(slash, surface(1, 5, (u, v) => [leg.point(0.03 + v * 0.32, angle + (u - 0.5) * 0.24, 0)]));
    }
  }));
}

/** Cuirasse à arête, ses bords, ses tassettes et ses épaulières. */
export function cuirass(tailor, { trim = 'gold', hasTassets = true, hasPauldrons = true } = {}) {
  const { b, human } = tailor;
  const plate = (v, angle) => 0.014 + 0.02 * Math.sin(v * Math.PI * 0.9 + 0.3) * Math.max(0, Math.cos(angle)) ** 1.5 + 0.012 * Math.max(0, Math.cos(angle)) ** 24 + 0.008 * smooth(0.85, 1, v);
  tailor.wrap('steel', { from: 0.818, to: 0.598, loose: plate, rows: 10, columns: 24, fold: 0 });
  for (const [y, v] of [[0.816, 0.01], [0.6, 0.99]]) tailor.wrap(trim, { from: y + 0.005, to: y - 0.005, loose: (_, angle) => plate(v, angle) + 0.0035, rows: 1, columns: 24, fold: 0 });
  // Lanières et boucles des côtés.
  both((side) => { for (const y of [0.72, 0.65]) b.box('leather', [0.05, 0.014, 0.006], ...tailor.on(y, side * 1.57, 0.026)); });
  if (hasTassets) {
    on(b, PIECE.coat, () => {
      for (let i = 0; i < 3; i++) {
        tailor.wrap('steel', { from: 0.6 - i * 0.034, to: 0.556 - i * 0.034, loose: (v) => 0.024 + i * 0.013 + 0.011 * v, open: () => 0.12, rows: 1, columns: 22, fold: 0 });
      }
    });
  }
  if (!hasPauldrons) return;
  both((side) => on(b, armOf(human, side), () => {
    for (let i = 0; i < 3; i++) {
      tailor.tube('steel', human.arms[side], { from: i ? 0.02 + i * 0.065 : -0.1, to: 0.1 + i * 0.065, loose: (v) => 0.017 + 0.006 * v, fold: 0, rows: i ? 1 : 5, columns: 12 });
    }
    tailor.tube(trim, human.arms[side], { from: 0.222, to: 0.238, loose: 0.025, fold: 0, rows: 1, columns: 11 });
  }));
}

/** Fraise plissée. */
export function ruff(tailor, tile = 'whiteCloth') {
  tailor.b.add(tile, surface(40, 2, (u, v) => {
    const angle = u * Math.PI * 2;
    const wave = Math.sin(angle * 20);
    return [tailor.human.trunk.point(0.856, angle, 0.004 + v * 0.032).add(new THREE.Vector3(0, wave * 0.0085 * v - 0.004 * v, 0)), 1 + wave * 0.14];
  }, { isClosed: true, isOnBody: true }));
}

/** Manches à crevés : l'étoffe claire ressort entre deux bandes. */
export function slashedSleeves(tailor, tile, slash) {
  const { b, human } = tailor;
  sleeves(tailor, tile, { puff: 0.008, linen: 'whiteCloth' });
  both((side) => on(b, armOf(human, side), () => {
    for (let i = 0; i < 5; i++) {
      const angle = (i / 5) * Math.PI * 2;
      b.add(slash, surface(1, 3, (u, v) => [human.arms[side].point(0.27 + v * 0.17, angle + (u - 0.5) * 0.4)]));
    }
    tailor.tube(slash, human.arms[side], { from: 0.86, to: 0.9, loose: 0.013, fold: 0, rows: 1, columns: 10 });
  }));
}

const CONQUISTADORS = [
  // Cuirassier : armure, hauts-de-chausses rouges à crevés jaunes, fraise.
  (tailor, fit, turn) => {
    const { b } = tailor;
    trunkHose(tailor, 'redCloth', 'yellowCloth');
    stockings(tailor, 'whiteCloth', { from: 0.36, garter: 'yellowCloth' });
    shoes(tailor);
    shirt(tailor, 'redCloth', { loose: 0.007 });
    slashedSleeves(tailor, 'redCloth', 'yellowCloth');
    cuirass(tailor);
    ruff(tailor);
    baldric(tailor, 'redCloth', 1, { loose: 0.036, width: 0.045 });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.06 });
      beard(b, fit, { kind: 'goatee' });
      morion(b, fit, { plumeTile: turn % 2 ? null : 'redCloth' });
    });
  },
  // Arquebusier : pourpoint de buffle, écharpe rouge, bottes.
  (tailor, fit) => {
    const { b } = tailor;
    breeches(tailor, 'redCloth', { puff: 0.02 });
    boots(tailor, 'leather', { top: 0.57, cuff: 'brownCloth', flare: 0.018 });
    shirt(tailor, 'yellowCloth', { loose: 0.008 });
    slashedSleeves(tailor, 'yellowCloth', 'redCloth');
    tailor.wrap('sack', { from: 0.826, to: 0.6, loose: 0.018, open: () => 0.07, rows: 9, columns: 22, fold: 0.002 });
    on(b, PIECE.coat, () => tailor.skirt('sack', { waist: 0.604, hem: 0.44, loose: 0.019, open: [0.07, 0.2], flare: 0.05, pleats: 5, deep: 0.006 }));
    tailor.buttons('gold', { from: 0.79, to: 0.62, count: 7, angle: 0.13, out: 0.023 });
    tailor.wrap('steel', { from: 0.852, to: 0.79, loose: (v) => 0.012 + 0.016 * v, rows: 3, columns: 18, fold: 0 });
    sash(tailor, 'redCloth', { loose: 0.024 });
    // Bandoulière et ses charges de poudre.
    baldric(tailor, 'leather', -1, { loose: 0.026, width: 0.026 });
    for (let i = 0; i < 6; i++) {
      const angle = -1.05 + i * 0.36;
      const [x, y, z] = tailor.on(0.7 - 0.115 * Math.sin(angle) - 0.022, angle, 0.034);
      b.cylinder('planks', [0.007, 0.0085, 0.036, 6], x, y, z);
    }
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.06, tint: 1.3 });
      beard(b, fit, { long: 0.012, tint: 1.3 });
      morion(b, fit, { hasCrest: false, plumeTile: 'yellowCloth' });
    });
  },
  // Vétéran : cuirasse sur casaque jaune et rouge, longue barbe.
  (tailor, fit) => {
    const { b } = tailor;
    trunkHose(tailor, 'yellowCloth', 'redCloth');
    stockings(tailor, 'redCloth', { from: 0.36, garter: 'yellowCloth' });
    shoes(tailor, 'coal');
    shirt(tailor, 'yellowCloth', { loose: 0.007 });
    slashedSleeves(tailor, 'yellowCloth', 'redCloth');
    cuirass(tailor, { hasPauldrons: false });
    cravat(tailor, 'whiteCloth', 0.02);
    sash(tailor, 'redCloth', { loose: 0.032, side: 1 });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.075, tile: 'iron', tint: 1.3 });
      beard(b, fit, { long: 0.035, tile: 'iron', tint: 1.3 });
      morion(b, fit, { plumeTile: 'redCloth' });
    });
  },
];

function conquistador(b, tailor, fit, index) {
  const look = [0, 1, 2, 0, 1, 0][index];
  flesh(b, tailor.human, ['sunburnt', 'brown', 'sunburnt'][index % 3], { isShaven: false });
  CONQUISTADORS[look](tailor, fit, index);
  scabbard(tailor, 'coal', 0.44);
  shoulderGun(b, 0.86, { butt: 'arquebus', wood: 'darkPlanks', isFlared: true, isHeavy: true });
  inHand(b, PIECE.blade, 0.55, () => sword(b, 0.56));
}

/* Boucaniers */

/** Chemise ouverte sur la poitrine : la peau dessous. */
export function openShirt(tailor, tile, tone, { neck = 0.832 } = {}) {
  const { b, human } = tailor;
  const [skin, tint] = TONES[tone];
  b.add(skin, surface(4, 5, (u, v) => [human.trunk.point(0.848 - 0.13 * v, (u - 0.5) * 1.1, 0.0012), tint], { isOnBody: true }));
  tailor.wrap(tile, { from: neck, to: 0.55, loose: 0.009, open: (v) => 0.42 * smooth(0.42, 0, v), rows: 12, columns: 20, fold: 0.006 });
  // Col rabattu.
  tailor.wrap(tile, { from: 0.846, to: 0.806, loose: (v) => 0.009 + 0.012 * v, open: (v) => 0.42 + 0.12 * v, rows: 2, columns: 14, fold: 0.002 });
}

const BUCCANEERS = [
  // Le capitaine de la bande : long manteau noir, tricorne, barbe pleine.
  (tailor, fit, tone) => {
    const { b } = tailor;
    breeches(tailor, 'brownCloth', { puff: 0.016 });
    boots(tailor, 'leather', { top: 0.58, cuff: 'brownCloth' });
    openShirt(tailor, 'linen', tone);
    coat(tailor, 'darkCloth', { hem: 0.25, open: 0.55, trim: null, buttons: 'bronze' });
    sleeves(tailor, 'darkCloth', { cuff: 'wine', trim: 'bronze', linen: 'linen' });
    sash(tailor, 'redCloth', { loose: 0.018 });
    baldric(tailor, 'leather', -1, { width: 0.032 });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.09, thick: 0.019, wave: 0.01 });
      beard(b, fit, { long: 0.045 });
      tricorne(b, fit, { tile: 'darkCloth', trim: 'bronze', plumeTile: 'redCloth' });
    });
  },
  // Matelot : gilet de cuir, foulard, mollets nus.
  (tailor, fit, tone) => {
    const { b } = tailor;
    breeches(tailor, 'wine', { puff: 0.02, until: 0.66 });
    shoes(tailor, 'leather');
    openShirt(tailor, 'linen', tone);
    sleeves(tailor, 'linen', { until: 0.62, puff: 0.014, linen: null, fold: 0.01 });
    tailor.wrap('leather', { from: 0.822, to: 0.575, loose: (v) => 0.015 + 0.005 * v, open: () => 0.62, rows: 8, columns: 20, fold: 0.003 });
    sash(tailor, 'redCloth', { side: 1 });
    baldric(tailor, 'brownCloth', 1, { width: 0.026, loose: 0.023 });
    pouch(tailor, 'leather', -1.8, { size: 0.85 });
    on(b, PIECE.head, () => {
      beard(b, fit, { kind: 'moustache' });
      hair(b, fit, { low: 0.055, high: -0.03 });
      bandana(b, fit);
    });
  },
  // Chasseur : casaque de toile, chapeau de paille, corne à poudre.
  (tailor, fit, tone) => {
    const { b } = tailor;
    breeches(tailor, 'olive', { puff: 0.012, until: 0.64 });
    stockings(tailor, 'linen', { from: 0.6, garter: 'leather' });
    shoes(tailor, 'brownCloth', null);
    openShirt(tailor, 'linen', tone);
    tailor.wrap('brownCloth', { from: 0.826, to: 0.6, loose: 0.015, open: (v) => 0.36 - 0.2 * v, rows: 9, columns: 22, fold: 0.005 });
    on(b, PIECE.coat, () => tailor.skirt('brownCloth', { waist: 0.604, hem: 0.4, loose: 0.016, open: [0.16, 0.42], flare: 0.05, pleats: 5 }));
    sleeves(tailor, 'brownCloth', { until: 0.86, linen: null });
    belt(tailor, 'leather', { loose: 0.021, width: 0.036, buckle: 'bronze' });
    baldric(tailor, 'leather', -1, { width: 0.022 });
    powderHorn(tailor, 1.7);
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.085, tile: 'leather', tint: 1.1, wave: 0.009 });
      beard(b, fit, { long: 0.03, tile: 'leather', tint: 1.1 });
      wideHat(b, fit, { tile: 'straw', band: 'redCloth', isPinned: false, width: 0.088, high: 0.062 });
    });
  },
  // Flibustier au crâne ceint, gilet bleu nuit et bras nus.
  (tailor, fit, tone) => {
    const { b } = tailor;
    breeches(tailor, 'olive', { puff: 0.018, until: 0.65 });
    boots(tailor, 'coal', { top: 0.72, cuff: 'leather', flare: 0.012 });
    openShirt(tailor, 'whiteCloth', tone);
    sleeves(tailor, 'whiteCloth', { until: 0.6, puff: 0.014, linen: null, fold: 0.01 });
    tailor.wrap('darkCloth', { from: 0.822, to: 0.57, loose: 0.016, open: () => 0.5, rows: 8, columns: 20, fold: 0.003 });
    tailor.buttons('gold', { from: 0.77, to: 0.62, count: 5, angle: 0.58, out: 0.021 });
    belt(tailor, 'leather', { width: 0.04 });
    baldric(tailor, 'leather', 1, { width: 0.03 });
    on(b, PIECE.head, () => {
      beard(b, fit, { long: 0.02 });
      hair(b, fit, { low: 0.05, high: -0.03 });
      bandana(b, fit, { tile: 'wine' });
    });
  },
];
const BAND_LOOKS = [[0, 'sunburnt'], [1, 'brown'], [2, 'fair'], [3, 'dark'], [2, 'brown'], [1, 'sunburnt']];

/** Une bande : aucun n'est habillé tout à fait comme un autre. */
function buccaneer(b, tailor, fit, index) {
  const [look, tone] = BAND_LOOKS[index];
  const isSailor = look === 1 || look === 3;
  flesh(b, tailor.human, tone, { isShaven: false, hasBareArms: isSailor, hasBareLegs: look === 1 });
  BUCCANEERS[look](tailor, fit, tone);
  // Pistolet passé dans la ceinture.
  if (look !== 2) {
    const [x, y, z] = tailor.on(0.605, 0.42, 0.032);
    b.tilted([x, y + 0.02, z], [0.35, -0.42, 0], () => pistol(b));
  }
  shoulderGun(b, 1.04, { butt: 'buccaneer', wood: 'darkPlanks', metal: 'bronze' });
  inHand(b, PIECE.blade, 0.6, () => cutlass(b, 0.42, 0.1));
}

/* Fusiliers anglais, pour le jour où ils seront jouables */

function fusilier(b, tailor, fit, index) {
  const isSergeant = index === 2;
  flesh(b, tailor.human, ['fair', 'sunburnt', 'fair'][index % 3]);
  breeches(tailor, 'whiteCloth');
  gaiters(tailor, index % 2 ? 'coal' : 'whiteCloth');
  shirt(tailor, 'whiteCloth', { loose: 0.007 });
  tailor.buttons('pale', { from: 0.79, to: 0.62, count: 6, angle: 0, out: 0.009 });
  coat(tailor, 'redCloth', { trim: isSergeant ? 'gold' : 'whiteCloth', facing: 'blueCloth' });
  sleeves(tailor, 'redCloth', { cuff: 'blueCloth', trim: isSergeant ? 'gold' : 'whiteCloth' });
  cravat(tailor);
  baldric(tailor, 'whiteCloth', 1);
  if (!isSergeant) baldric(tailor, 'whiteCloth', -1);
  belt(tailor, 'whiteCloth', { loose: 0.021 });
  pouch(tailor, 'coal', 1.9, { badge: 'gold' });
  if (isSergeant) sash(tailor, 'wine', { loose: 0.024 });
  on(b, PIECE.head, () => {
    hair(b, fit, { low: 0.05, tail: 'coal', tint: 1 + (index % 3) * 0.5 });
    tricorne(b, fit, { tile: 'darkCloth', trim: isSergeant ? 'gold' : 'whiteCloth', knot: 'coal' });
  });
  shoulderGun(b, 0.94, { bayonet: true });
  inHand(b, PIECE.grenade, 0.2, () => grenade(b));
}

/** Deux rangs serrés pour une troupe, une bande éparse pour les pirates. */
const RANKS = [[1, -1.75], [1, 0], [1, 1.75], [-1.05, -1.75], [-1.05, 0], [-1.05, 1.75]];
const BAND = [[1.45, -0.55], [0.7, 1.35], [0.25, -1.95], [-0.75, 0.15], [-1.25, 1.95], [-1.65, -1.25]];
const TROOPS = {
  english: [fusilier, RANKS],
  french: [musketeer, RANKS],
  spanish: [conquistador, RANKS],
  pirate: [buccaneer, BAND],
};
/** Ombre des recoins, à l'échelle d'un homme d'un mètre. */
const OCCLUSION = { cell: 0.014, reach: 0.16, digits: 3 };

export async function troop([dress, places]) {
  const humans = await Promise.all(BUILDS.map((shape) => Human.create({ shape, pose: POSE })));
  const group = new THREE.Group();
  places.forEach(([x, z], index) => {
    const b = new Builder(31 + index);
    b.human = humans[index % humans.length];
    b.isShading = isShading;
    b.tint = [1, 1, 1].map((value) => value / BRIGHTEST);
    const tailor = new Tailor(b, b.human, index + 1);
    dress(b, tailor, fitOf(b.human), index);
    tailor.finish();
    b.parts = { soldiers: b.parts.atlas };
    const [mesh] = b.build(HEIGHT, OCCLUSION).children;
    const { color } = mesh.geometry.attributes;
    const bytes = Uint8Array.from(color.array, (value) => Math.round(Math.min(Math.max(value, 0), 1) * 255));
    mesh.geometry.setAttribute('color', new THREE.BufferAttribute(bytes, 3, true));
    mesh.name = `soldier_${index}`;
    mesh.position.set(x, 0, z);
    group.add(mesh);
  });
  return group;
}

export const soldiers = Object.fromEntries(Object.entries(TROOPS).map(
  ([faction, look]) => [`soldiers_${faction}`, () => troop(look)],
));

import * as THREE from 'three';
import { Builder } from './builder.js';

/**
 * Personnages d'un mètre de haut, tournés vers +X. Chaque pièce porte le numéro
 * de son membre : `people.gdshader` fait marcher et travailler le personnage.
 */
export const LIMB = { body: 0, leftLeg: 1, rightLeg: 2, leftArm: 3, rightArm: 4, load: 5 };
export const HIP = 0.45;
export const SHOULDER = 0.755;

const LOOKS = {
  english: { coat: 'redCloth', sash: 'whiteCloth', trousers: ['brownCloth', 'olive', 'tealShutter'], hat: 'straw' },
  french: { coat: 'blueCloth', sash: 'redCloth', trousers: ['whiteCloth', 'brownCloth', 'linen'], hat: 'straw' },
  spanish: { coat: 'yellowCloth', sash: 'redCloth', trousers: ['brownCloth', 'terracotta', 'darkCloth'], hat: 'straw' },
  pirate: { coat: 'darkCloth', sash: 'redCloth', trousers: ['wine', 'brownCloth', 'olive'], hat: 'redCloth' },
};
export const SKINS = ['skin', 'tan', 'skin', 'tan'];

export const at = (b, limb, draw) => {
  b.limb = limb;
  draw();
  b.limb = LIMB.body;
};

/** Tronc de cône aplati, du bas vers le haut. */
export function bulk(b, tile, low, high, from, to, sides, flat = 0.72, open = 0) {
  const geometry = new THREE.CylinderGeometry(high, low, to - from, sides, 1, open > 0, Math.PI / 2 + open, Math.PI * 2 - open * 2);
  b.add(tile, geometry.scale(flat, 1, 1), 0, (from + to) / 2, 0);
}

export function leg(b, side, tile, sides, isBare) {
  const z = side * 0.062;
  b.cylinder(tile, [0.058, 0.05, 0.25, sides], 0, HIP - 0.11, z);
  b.cylinder(isBare ? 'skin' : tile, [0.046, 0.036, 0.14, sides], 0, 0.15, z);
  b.cylinder('leather', [0.046, 0.044, 0.12, sides], 0, 0.07, z);
  b.box('leather', [0.15, 0.05, 0.075], 0.026, 0.025, z);
  if (sides < 8) return;
  // Bas de culotte roulé, revers de la botte et boucle.
  b.cylinder(isBare ? tile : 'whiteCloth', [0.056, 0.054, 0.03, sides], 0, 0.225, z);
  b.cylinder('brownCloth', [0.053, 0.05, 0.026, sides], 0, 0.128, z);
  b.box('gold', [0.012, 0.026, 0.034], 0.085, 0.052, z, 0, 0, 0.7);
  b.box('coal', [0.16, 0.014, 0.082], 0.026, 0.004, z);
}

export function arm(b, side, sleeve, skin, sides, bend = 0.35) {
  const z = side * 0.148;
  b.tilted([0, SHOULDER - 0.01, z], [side * -0.1, 0, 0.1], () => {
    b.cylinder(sleeve, [0.047, 0.043, 0.16, sides], 0, -0.07, 0);
    b.tilted([0, -0.14, 0], [0, 0, bend], () => {
      b.cylinder(sleeve, [0.041, 0.046, 0.09, sides], 0, -0.035, 0);
      b.cylinder(skin, [0.029, 0.026, 0.08, sides], 0, -0.11, 0);
      b.add(skin, new THREE.IcosahedronGeometry(0.036, sides > 5 ? 1 : 0), 0.004, -0.165, 0);
      if (sides < 8) return;
      b.cylinder(sleeve === 'linen' ? 'linen' : 'whiteCloth', [0.048, 0.044, 0.03, sides], 0, -0.078, 0);
      b.box(skin, [0.018, 0.045, 0.018], 0.032, -0.165, side * -0.016, 0, 0, 0.35);
      b.box(skin, [0.04, 0.045, 0.05], 0.008, -0.195, 0, 0, 0, 0.2);
    });
  });
}

export const HATS = {
  straw(b, tile, sides) {
    b.cylinder('straw', [0.165, 0.18, 0.018, sides + 3], 0, 0.915, 0);
    b.cylinder('straw', [0.076, 0.096, 0.085, sides + 1], 0, 0.965, 0);
    b.cylinder(tile, [0.098, 0.1, 0.026, sides + 1], 0, 0.936, 0);
  },
  bandana(b, tile, sides) {
    b.add(tile, new THREE.SphereGeometry(0.099, sides + 1, 4, 0, Math.PI * 2, 0, Math.PI * 0.5), 0, 0.885, 0);
    b.cylinder(tile, [0.101, 0.1, 0.03, sides + 1], 0, 0.88, 0);
    b.box(tile, [0.09, 0.03, 0.05], -0.12, 0.86, 0.02, 0, 0.3, 0.7);
  },
  tricorne(b, tile, sides) {
    b.cylinder('darkCloth', [0.07, 0.095, 0.075, sides + 1], 0, 0.955, 0);
    for (let i = 0; i < 3; i++) {
      const angle = (i / 3) * Math.PI * 2 + Math.PI;
      b.box('darkCloth', [0.025, 0.07, 0.24], Math.cos(angle) * 0.095, 0.94, Math.sin(angle) * 0.095, 0, -angle, -0.25);
    }
    b.box('gold', [0.012, 0.03, 0.04], 0.11, 0.95, 0.06);
  },
  bonnet(b, tile, sides) {
    b.add('whiteCloth', new THREE.SphereGeometry(0.108, sides + 1, 5, 0, Math.PI * 2, 0, Math.PI * 0.56), -0.022, 0.884, 0, 0, 0, 0.6);
    b.cylinder(tile, [0.108, 0.108, 0.018, sides + 1], -0.03, 0.9, 0, 0, 0, 0.95);
  },
};

export function head(b, skin, sides, hat, tile, isBearded) {
  b.cylinder(skin, [0.04, 0.045, 0.06, sides], 0, 0.785, 0);
  b.add(skin, new THREE.SphereGeometry(0.09, sides + 1, 6).scale(0.98, 1.1, 0.92), 0.004, 0.868, 0);
  if (sides > 5) {
    b.add(skin, new THREE.ConeGeometry(0.018, 0.04, 4), 0.096, 0.862, 0, 0, 0, -1.2);
    for (const side of [-1, 1]) {
      b.box('bone', [0.012, 0.018, 0.026], 0.083, 0.883, side * 0.035);
      b.box('shadow', [0.012, 0.015, 0.012], 0.0855, 0.882, side * 0.034);
      b.box('hair', [0.014, 0.008, 0.034], 0.083, 0.904, side * 0.036, side * 0.18);
      b.add(skin, new THREE.IcosahedronGeometry(0.02, 0).scale(1, 1.3, 0.6), 0, 0.868, side * 0.088);
      b.add('terracotta', new THREE.IcosahedronGeometry(0.014, 0).scale(0.4, 1, 1), 0.083, 0.85, side * 0.046);
    }
    b.box('wine', [0.01, 0.008, 0.034], 0.083, 0.824, 0);
  }
  // Cheveux sur l'arrière de la tête.
  b.add('hair', new THREE.SphereGeometry(0.097, sides + 1, 5, 0, Math.PI * 2, 0, Math.PI * 0.62), -0.018, 0.872, 0, 0, 0, 0.55);
  if (isBearded) b.add('hair', new THREE.SphereGeometry(0.062, sides, 4), 0.045, 0.822, 0);
  (HATS[hat] ?? hat)(b, tile, sides);
}

const TOOLS = {
  axe(b) {
    b.box('planks', [0.028, 0.44, 0.028], 0, 0.1, 0);
    b.box('steel', [0.12, 0.085, 0.022], 0.055, 0.28, 0);
    b.box('iron', [0.05, 0.06, 0.036], 0, 0.28, 0);
  },
  pick(b) {
    b.box('planks', [0.028, 0.44, 0.028], 0, 0.1, 0);
    for (const side of [-1, 1]) b.box('iron', [0.15, 0.032, 0.03], side * 0.07, 0.295, 0, 0, 0, side * -0.32);
  },
  hammer(b) {
    b.box('planks', [0.026, 0.3, 0.026], 0, 0.05, 0);
    b.box('iron', [0.11, 0.06, 0.055], 0, 0.2, 0);
  },
  basket(b) {
    b.cylinder('straw', [0.1, 0.07, 0.1, 8], 0.03, -0.12, 0.03);
    b.add('strawBand', new THREE.TorusGeometry(0.085, 0.009, 4, 8, Math.PI), 0.03, -0.075, 0.03);
    for (const x of [-0.02, 0.05]) b.add('terracotta', new THREE.IcosahedronGeometry(0.038, 0), x + 0.02, -0.06, 0.03);
  },
};

/** Col, foulard, boutons, boucle et sacoche. */
function clothing(b, look, index, sides) {
  b.cylinder('whiteCloth', [0.052, 0.066, 0.026, sides], 0.004, SHOULDER + 0.034, 0);
  if (index % 2) {
    b.add(look.sash, new THREE.TorusGeometry(0.056, 0.014, 5, sides), 0.006, SHOULDER + 0.028, 0, Math.PI / 2);
    b.sheet(look.sash, [[0.094, 0.775, 0.04], [0.112, 0.688, 0], [0.094, 0.775, -0.04]]);
  } else {
    // Chemise ouverte et son lacet.
    b.sheet(SKINS[index % SKINS.length], [[0.082, 0.776, 0.026], [0.0975, 0.7, 0], [0.082, 0.776, -0.026]]);
  }
  for (const height of [0.54, 0.6, 0.66]) {
    b.box('gold', [0.01, 0.014, 0.014], 0.0905, height, 0.062);
  }
  b.box('gold', [0.012, 0.042, 0.046], 0.106, HIP + 0.057, 0);
  b.beam('leather', [0.075, SHOULDER, -0.085], [0.088, HIP + 0.07, 0.07], 0.022, 0.01);
  b.beam('leather', [-0.075, SHOULDER, -0.085], [-0.095, HIP + 0.07, 0.07], 0.022, 0.01);
  b.box('leather', [0.07, 0.075, 0.03], 0.012, HIP + 0.012, 0.142);
  b.box('brownCloth', [0.074, 0.03, 0.034], 0.012, HIP + 0.04, 0.144);
}

/** Charge portée sur le dos, visible seulement quand le groupe transporte. */
function load(b, kind) {
  if (kind) {
    b.box('planks', [0.15, 0.24, 0.24], -0.17, 0.68, 0);
    for (const y of [0.58, 0.78]) b.box('darkPlanks', [0.165, 0.035, 0.255], -0.17, y, 0);
  } else {
    b.add('sack', new THREE.IcosahedronGeometry(0.13, 1).scale(0.8, 1.15, 1), -0.17, 0.7, 0);
    b.box('sack', [0.05, 0.07, 0.05], -0.16, 0.87, 0);
  }
  for (const side of [-1, 1]) b.beam('leather', [-0.1, 0.8, side * 0.08], [0.085, 0.72, side * 0.075], 0.022, 0.012);
}

/** Dessine un personnage ; `isSimple` allège les marins, vus de plus loin. */
export function person(b, faction, index, { isSimple = false, tool = null, isWoman = false, isSeated = false, hasLoad = !isSimple, hat = null } = {}) {
  const look = LOOKS[faction];
  const sides = isSimple ? 5 : 8;
  const skin = SKINS[index % SKINS.length];
  const trousers = look.trousers[index % 3];
  const isPirate = faction === 'pirate';
  if (isSeated) seatedLegs(b, trousers, sides);
  else {
    at(b, LIMB.leftLeg, () => leg(b, -1, isWoman ? 'whiteCloth' : trousers, sides, !isWoman));
    at(b, LIMB.rightLeg, () => leg(b, 1, isWoman ? 'whiteCloth' : trousers, sides, !isWoman));
  }
  if (isWoman) {
    bulk(b, trousers, 0.19, 0.095, 0.13, 0.55, sides + 2, 0.95);
    b.sheet('whiteCloth', [[0.172, 0.17, 0.09], [0.172, 0.17, -0.09], [0.08, 0.54, -0.06], [0.08, 0.54, 0.06]]);
    bulk(b, look.coat, 0.095, 0.125, 0.54, SHOULDER, sides);
    bulk(b, 'whiteCloth', 0.13, 0.055, SHOULDER - 0.055, SHOULDER + 0.02, sides);
  } else {
    bulk(b, trousers, 0.118, 0.112, HIP - 0.04, HIP + 0.05, sides);
    bulk(b, 'linen', 0.112, 0.13, HIP + 0.03, SHOULDER, sides);
    bulk(b, 'linen', 0.13, 0.05, SHOULDER, SHOULDER + 0.035, sides);
    // Gilet ouvert sur la chemise, puis ceinture d'étoffe.
    if (!isSimple || index % 2) bulk(b, look.coat, 0.135, 0.142, HIP + 0.005, SHOULDER + 0.005, sides, 0.74, 0.42);
    bulk(b, look.sash, 0.128, 0.126, HIP + 0.03, HIP + 0.085, sides, 0.8);
    if (!isSimple) {
      b.box(look.sash, [0.02, 0.13, 0.045], 0.06, HIP - 0.03, 0.098, 0.12);
      clothing(b, look, index, sides);
    }
  }
  at(b, LIMB.leftArm, () => arm(b, -1, isWoman || index % 2 ? look.coat : 'linen', skin, sides));
  at(b, LIMB.rightArm, () => {
    arm(b, 1, isWoman || index % 2 ? look.coat : 'linen', skin, sides, 0.6);
    if (tool) b.tilted([0.125, SHOULDER - 0.28, 0.165], [0, 0, tool === 'basket' ? 0 : 0.5], () => TOOLS[tool](b));
  });
  const [style, tile] = hat ?? (isWoman ? ['bonnet', look.coat]
    : isPirate ? [index % 2 ? 'tricorne' : 'bandana', 'redCloth'] : [index % 3 === 1 ? 'tricorne' : 'straw', look.coat]);
  head(b, skin, sides, style, tile, index % 2 === (isPirate ? 0 : 1) && !isWoman);
  if (hasLoad) at(b, LIMB.load, () => load(b, index % 2));
}

/** Outils des colons, dans l'ordre de `people.gdshader` : un seul se voit à la fois. */
const FIRST_TOOL = 6;
/** Charges, dans l'ordre de `Goods` : or, épices, fourrures, rhum, bois, nourriture, pierre. */
const FIRST_LOAD = 12;
/** Main droite, bras au repos. */
const HAND = [0.125, SHOULDER - 0.28, 0.165];

/** Outil tenu en main : le manche part vers +Y, penché de `turn` bras au repos. */
const held = (b, turn, draw) => b.tilted(HAND, [0, 0, turn], draw);

const KIT = [
  // Hache : le tranchant vers la gauche, pour frapper le tronc de côté.
  (b) => held(b, -2.4, () => {
    b.box('planks', [0.032, 0.54, 0.032], 0, 0.15, 0);
    b.box('iron', [0.045, 0.085, 0.07], 0, 0.38, 0);
    b.box('steel', [0.024, 0.13, 0.12], 0, 0.38, -0.085);
    b.box('pale', [0.012, 0.17, 0.02], 0, 0.38, -0.15);
  }),
  (b) => held(b, -2.4, () => {
    b.box('planks', [0.034, 0.56, 0.034], 0, 0.15, 0);
    b.box('iron', [0.07, 0.06, 0.05], 0, 0.42, 0);
    for (const side of [-1, 1]) {
      b.box('steel', [0.17, 0.042, 0.036], side * 0.095, 0.405, 0, 0, 0, side * -0.25);
      b.box('steel', [0.09, 0.026, 0.026], side * 0.2, 0.37, 0, 0, 0, side * -0.5);
    }
  }),
  // Faux : la lame à plat, au ras du sol une fois le bras avancé.
  (b) => held(b, -2.9, () => {
    b.beam('planks', [0, -0.36, 0], [0, 0.6, 0], 0.032);
    b.beam('planks', [0, 0.02, 0], [0.09, 0.02, 0], 0.028);
    const point = (share) => [0.02, 0.6 - 0.12 * share * share, -0.56 * share];
    for (let i = 0; i < 5; i++) b.beam('steel', point(i / 5), point((i + 1.1) / 5), 0.014, 0.085 - i * 0.014);
  }),
  // Panier au bras gauche.
  (b) => {
    b.cylinder('straw', [0.13, 0.095, 0.13, 10], 0.24, 0.5, -0.12);
    b.add('strawBand', new THREE.TorusGeometry(0.115, 0.012, 5, 10, Math.PI), 0.24, 0.565, -0.12);
    b.add('strawBand', new THREE.TorusGeometry(0.128, 0.012, 4, 10), 0.24, 0.565, -0.12, Math.PI / 2);
    [['redCloth', 0.03, 0.03], ['terracotta', -0.05, 0.02], ['gold', 0.0, -0.055], ['leaf', 0.055, -0.04], ['redCloth', -0.03, -0.03]]
      .forEach(([tile, x, z]) => b.add(tile, new THREE.IcosahedronGeometry(0.045, 0), 0.24 + x, 0.565, -0.12 + z));
  },
  // Fusil de chasse, déjà en joue.
  (b) => {
    b.beam('darkPlanks', [0.03, 0.72, 0.09], [0.2, 0.775, 0.09], 0.036, 0.075);
    b.beam('planks', [0.18, 0.775, 0.09], [0.85, 0.785, 0.09], 0.036, 0.042);
    b.beam('iron', [0.24, 0.81, 0.09], [1.05, 0.81, 0.09], 0.028);
    b.box('gold', [0.02, 0.055, 0.045], 0.6, 0.795, 0.09);
    b.box('steel', [0.03, 0.06, 0.014], 0.25, 0.835, 0.112, 0, 0, 0.5);
  },
  (b) => held(b, -2.1, () => {
    b.box('planks', [0.03, 0.36, 0.03], 0, 0.08, 0);
    b.box('iron', [0.15, 0.08, 0.075], 0, 0.27, 0);
  }),
];

const straps = (b) => {
  for (const side of [-1, 1]) b.beam('leather', [-0.1, 0.8, side * 0.08], [0.085, 0.72, side * 0.075], 0.022, 0.012);
};

/** Ce que les colons rapportent sur le dos, par numéro de `Goods`. */
const LOADS = {
  0: (b) => {
    b.box('darkPlanks', [0.2, 0.22, 0.32], -0.21, 0.62, 0);
    for (const z of [-0.11, 0.11]) b.box('iron', [0.21, 0.23, 0.026], -0.21, 0.62, z);
    [[0, 0, 0.075], [0.03, 0.1, 0.06], [-0.03, -0.1, 0.06], [0.04, -0.04, 0.055], [-0.05, 0.05, 0.05]]
      .forEach(([x, z, size]) => b.add('gold', new THREE.IcosahedronGeometry(size, 0), -0.21 + x, 0.755, z));
  },
  1: (b) => {
    b.cylinder('straw', [0.16, 0.11, 0.34, 10], -0.24, 0.66, 0);
    for (const y of [0.56, 0.7, 0.82]) b.add('strawBand', new THREE.TorusGeometry(0.128 + (y - 0.56) * 0.12, 0.012, 4, 10), -0.24, y, 0, Math.PI / 2);
    ['redCloth', 'terracotta', 'gold', 'redCloth', 'leaf', 'terracotta', 'redCloth'].forEach((tile, i) => {
      const reach = i ? 0.095 : 0;
      b.add(tile, new THREE.IcosahedronGeometry(0.06, 0), -0.24 + Math.cos(i * 1.047) * reach, i ? 0.85 : 0.88, Math.sin(i * 1.047) * reach);
    });
  },
  2: (b) => {
    // Pile de peaux souples, d'où pendent pattes et queues.
    [['brownCloth', 0.56, 0.24], ['terracotta', 0.66, 0.22], ['bone', 0.755, 0.2], ['leather', 0.84, 0.17]].forEach(([tile, y, size], i) => {
      b.add(tile, new THREE.IcosahedronGeometry(size, 1).scale(0.62, 0.3, 1), -0.23, y, 0, 0, i % 2 ? 0.25 : -0.2);
      const side = i % 2 ? 1 : -1;
      b.add(tile, new THREE.IcosahedronGeometry(0.045, 1).scale(0.8, 2.6, 0.9), -0.33, y - 0.09, side * 0.1);
      b.add(tile, new THREE.IcosahedronGeometry(0.036, 0).scale(0.8, 2.2, 0.9), -0.25, y - 0.07, side * -size * 0.95);
    });
    b.add('bone', new THREE.IcosahedronGeometry(0.036, 0), -0.335, 0.45, 0.1);
    for (const z of [-0.08, 0.08]) b.box('rope', [0.3, 0.38, 0.016], -0.23, 0.7, z);
  },
  4: (b) => {
    [[-0.17, 0.6], [-0.29, 0.6], [-0.17, 0.72], [-0.29, 0.72], [-0.23, 0.82]].forEach(([x, y], i) => {
      const length = 0.62 + (i % 3) * 0.05;
      b.cylinder('brownCloth', [0.063, 0.063, length, 8], x, y, 0, Math.PI / 2);
      b.cylinder('straw', [0.05, 0.05, length + 0.008, 8], x, y, 0, Math.PI / 2);
    });
    for (const z of [-0.16, 0.16]) b.box('rope', [0.27, 0.3, 0.02], -0.23, 0.69, z);
  },
  5: (b) => {
    // Gerbe de blé, épis en haut.
    b.cylinder('straw', [0.07, 0.12, 0.36, 9], -0.22, 0.58, 0);
    b.cylinder('straw', [0.17, 0.07, 0.2, 9], -0.22, 0.85, 0);
    b.cylinder('strawBand', [0.082, 0.085, 0.045, 9], -0.22, 0.755, 0);
    for (let i = 0; i < 9; i++) {
      const [x, z] = [Math.cos(i * 0.698) * 0.13, Math.sin(i * 0.698) * 0.13];
      b.add('gold', new THREE.IcosahedronGeometry(0.036, 0).scale(0.8, 2, 0.8), -0.22 + x, 0.98, z, z * 2, 0, -x * 2);
    }
  },
  6: (b) => {
    b.box('planks', [0.24, 0.03, 0.4], -0.23, 0.5, 0);
    for (const z of [-0.15, 0.15]) b.box('planks', [0.03, 0.42, 0.035], -0.115, 0.69, z);
    b.box('stone', [0.2, 0.17, 0.2], -0.23, 0.6, -0.1, 0, 0.1);
    b.box('paleStone', [0.19, 0.15, 0.17], -0.23, 0.59, 0.1, 0, -0.15);
    b.box('paleStone', [0.18, 0.15, 0.24], -0.22, 0.755, 0, 0, 0.25);
  },
};

/** Tous les outils et toutes les charges : le shader montre ceux du moment. */
function equipment(b) {
  b.firstHidden = FIRST_TOOL;
  KIT.forEach((draw, index) => at(b, FIRST_TOOL + index, () => draw(b)));
  Object.entries(LOADS).forEach(([goods, draw]) => at(b, FIRST_LOAD + Number(goods), () => {
    draw(b);
    straps(b);
  }));
}

/** Hauteur d'un colon dans son modèle, avant l'échelle commune du jeu. */
export const HEIGHT = 2.9;
/** Place des quatre colons d'un groupe, en unités de leur modèle. */
const PLACES = [[1.15, -0.95], [0.75, 1.1], [-0.95, -0.7], [-1.2, 0.95]];
const ROLES = [{}, {}, { isWoman: true }, {}];

function settlers(faction) {
  const group = new THREE.Group();
  ROLES.forEach((role, index) => {
    const b = new Builder(11 + index);
    person(b, faction, index, { ...role, hasLoad: false });
    equipment(b);
    b.parts = { people: b.parts.atlas };
    const model = b.build(HEIGHT);
    const [mesh] = model.children;
    mesh.name = `settler_${index}`;
    mesh.position.set(PLACES[index][0], 0, PLACES[index][1]);
    group.add(mesh);
  });
  return group;
}

/** Jambes d'un pêcheur assis au bord du ponton. */
function seatedLegs(b, tile, sides) {
  for (const side of [-1, 1]) {
    b.cylinder(tile, [0.05, 0.06, 0.24, sides], 0.12, HIP - 0.01, side * 0.065, 0, 0, -Math.PI / 2);
    b.cylinder('skin', [0.044, 0.034, 0.2, sides], 0.24, HIP - 0.12, side * 0.065);
    b.box('skin', [0.12, 0.035, 0.05], 0.27, HIP - 0.23, side * 0.065);
  }
}

/** Fusil sur l'épaule. */
function musket(b) {
  b.beam('planks', [0.13, 0.5, 0.15], [-0.05, 0.86, 0.15], 0.026, 0.045);
  b.beam('iron', [-0.02, 0.81, 0.15], [-0.24, 1.25, 0.15], 0.018);
  b.beam('steel', [-0.24, 1.25, 0.15], [-0.29, 1.35, 0.15], 0.008);
}

/** Canne, fil jusqu'à l'eau et bouchon ; l'eau est à `depth` sous le pêcheur. */
function fishingRod(b, depth) {
  b.beam('planks', [0.14, 0.56, 0.15], [1.25, 1.18, 0.1], 0.016);
  b.line([1.25, 1.18, 0.1], [1.32, HIP - depth, 0.1], 0.004, 'pale');
  b.add('redCloth', new THREE.IcosahedronGeometry(0.025, 0), 1.32, HIP - depth, 0.1);
}

/** Poule tournée vers +X, à l'échelle des personnages. */
function hen(b) {
  b.add('terracotta', new THREE.IcosahedronGeometry(0.1, 1).scale(1.25, 0.95, 0.8), 0, 0.17, 0);
  b.add('brownCloth', new THREE.IcosahedronGeometry(0.075, 1).scale(1.2, 0.8, 1.35), -0.01, 0.18, 0);
  for (let i = -1; i <= 1; i++) b.box('darkCloth', [0.1, 0.11, 0.012], -0.13, 0.25, i * 0.016, 0, i * 0.2, 0.6);
  b.cylinder('terracotta', [0.03, 0.055, 0.12, 6], 0.095, 0.26, 0, 0, 0, -0.3);
  b.add('terracotta', new THREE.IcosahedronGeometry(0.038, 1), 0.12, 0.33, 0);
  b.add('gold', new THREE.ConeGeometry(0.014, 0.04, 4), 0.165, 0.325, 0, 0, 0, -Math.PI / 2);
  b.box('redCloth', [0.045, 0.032, 0.01], 0.118, 0.374, 0);
  b.box('redCloth', [0.012, 0.03, 0.01], 0.146, 0.296, 0);
  for (const side of [-1, 1]) {
    b.box('shadow', [0.01, 0.01, 0.004], 0.134, 0.338, side * 0.035);
    b.cylinder('gold', [0.008, 0.008, 0.09, 4], 0.01, 0.045, side * 0.035);
    b.box('gold', [0.05, 0.008, 0.035], 0.022, 0.004, side * 0.035);
  }
}

/** Habitants des ports, par rôle ; `town_life.gd` les place et les anime. */
const RESIDENTS = {
  docker: (b, faction) => person(b, faction, 3, { hat: ['bandana', LOOKS[faction].coat] }),
  woman: (b, faction) => person(b, faction, 2, { tool: 'basket', isWoman: true, hasLoad: false }),
  merchant: (b, faction) => person(b, faction, 1, { hasLoad: false }),
  gardener: (b, faction) => person(b, faction, 0, { tool: 'pick', hasLoad: false, hat: ['straw', LOOKS[faction].sash] }),
  carpenter: (b, faction) => person(b, faction, 0, { tool: 'hammer', hasLoad: false, hat: ['bandana', 'terracotta'] }),
  guard(b, faction) {
    person(b, faction, 1, { hasLoad: false, hat: ['tricorne', LOOKS[faction].coat] });
    musket(b);
  },
  fisher(b, faction) {
    // Assis : les hanches au niveau du ponton.
    b.at(0, -HIP + 0.06, 0, 0, () => {
      person(b, faction, 2, { isSeated: true, hasLoad: false, hat: ['straw', LOOKS[faction].coat] });
      fishingRod(b, 1.02);
    });
  },
  hen,
};

function residents(faction) {
  const group = new THREE.Group();
  Object.entries(RESIDENTS).forEach(([role, draw], index) => {
    const b = new Builder(21 + index);
    draw(b, faction);
    b.parts = { people: b.parts.atlas };
    const [mesh] = b.build(HEIGHT).children;
    mesh.name = role;
    mesh.position.set((index - 3.5) * 2.2, 0, 0);
    group.add(mesh);
  });
  return group;
}

export const people = Object.fromEntries(Object.keys(LOOKS).flatMap((faction) => [
  [`settlers_${faction}`, () => settlers(faction)],
  [`residents_${faction}`, () => residents(faction)],
]));

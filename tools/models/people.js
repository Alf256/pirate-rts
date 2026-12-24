import * as THREE from 'three';
import { Builder } from './builder.js';

/**
 * Personnages d'un mètre de haut, tournés vers +X. Chaque pièce porte le numéro
 * de son membre : `people.gdshader` fait marcher et travailler le personnage.
 */
export const LIMB = { body: 0, leftLeg: 1, rightLeg: 2, leftArm: 3, rightArm: 4, load: 5 };
const HIP = 0.45;
const SHOULDER = 0.755;

const LOOKS = {
  english: { coat: 'redCloth', sash: 'whiteCloth', trousers: ['brownCloth', 'olive', 'tealShutter'], hat: 'straw' },
  french: { coat: 'blueCloth', sash: 'redCloth', trousers: ['whiteCloth', 'brownCloth', 'linen'], hat: 'straw' },
  spanish: { coat: 'yellowCloth', sash: 'redCloth', trousers: ['brownCloth', 'terracotta', 'darkCloth'], hat: 'straw' },
  pirate: { coat: 'darkCloth', sash: 'redCloth', trousers: ['wine', 'brownCloth', 'olive'], hat: 'redCloth' },
};
const SKINS = ['skin', 'tan', 'skin', 'tan'];

const at = (b, limb, draw) => {
  b.limb = limb;
  draw();
  b.limb = LIMB.body;
};

/** Tronc de cône aplati, du bas vers le haut. */
function bulk(b, tile, low, high, from, to, sides, flat = 0.72, open = 0) {
  const geometry = new THREE.CylinderGeometry(high, low, to - from, sides, 1, open > 0, Math.PI / 2 + open, Math.PI * 2 - open * 2);
  b.add(tile, geometry.scale(flat, 1, 1), 0, (from + to) / 2, 0);
}

function leg(b, side, tile, sides, isBare) {
  const z = side * 0.062;
  b.cylinder(tile, [0.058, 0.05, 0.25, sides], 0, HIP - 0.11, z);
  b.cylinder(isBare ? 'skin' : tile, [0.046, 0.036, 0.14, sides], 0, 0.15, z);
  b.cylinder('leather', [0.046, 0.044, 0.12, sides], 0, 0.07, z);
  b.box('leather', [0.15, 0.05, 0.075], 0.026, 0.025, z);
}

function arm(b, side, sleeve, skin, sides, bend = 0.35) {
  const z = side * 0.148;
  b.tilted([0, SHOULDER - 0.01, z], [side * -0.1, 0, 0.1], () => {
    b.cylinder(sleeve, [0.047, 0.043, 0.16, sides], 0, -0.07, 0);
    b.tilted([0, -0.14, 0], [0, 0, bend], () => {
      b.cylinder(sleeve, [0.041, 0.046, 0.09, sides], 0, -0.035, 0);
      b.cylinder(skin, [0.029, 0.026, 0.08, sides], 0, -0.11, 0);
      b.add(skin, new THREE.IcosahedronGeometry(0.036, sides > 5 ? 1 : 0), 0.004, -0.165, 0);
    });
  });
}

const HATS = {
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

function head(b, skin, sides, hat, tile, isBearded) {
  b.cylinder(skin, [0.04, 0.045, 0.06, sides], 0, 0.785, 0);
  b.add(skin, new THREE.SphereGeometry(0.09, sides + 1, 6).scale(0.98, 1.1, 0.92), 0.004, 0.868, 0);
  if (sides > 5) {
    b.add(skin, new THREE.ConeGeometry(0.018, 0.04, 4), 0.096, 0.862, 0, 0, 0, -1.2);
    for (const side of [-1, 1]) b.box('shadow', [0.012, 0.016, 0.018], 0.084, 0.882, side * 0.034);
  }
  // Cheveux sur l'arrière de la tête.
  b.add('hair', new THREE.SphereGeometry(0.097, sides + 1, 5, 0, Math.PI * 2, 0, Math.PI * 0.62), -0.018, 0.872, 0, 0, 0, 0.55);
  if (isBearded) b.add('hair', new THREE.SphereGeometry(0.062, sides, 4), 0.045, 0.822, 0);
  HATS[hat](b, tile, sides);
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
export function person(b, faction, index, { isSimple = false, tool = null, isWoman = false, hat = null } = {}) {
  const look = LOOKS[faction];
  const sides = isSimple ? 5 : 8;
  const skin = SKINS[index % SKINS.length];
  const trousers = look.trousers[index % 3];
  const isPirate = faction === 'pirate';
  at(b, LIMB.leftLeg, () => leg(b, -1, isWoman ? 'whiteCloth' : trousers, sides, !isWoman));
  at(b, LIMB.rightLeg, () => leg(b, 1, isWoman ? 'whiteCloth' : trousers, sides, !isWoman));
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
    if (!isSimple) b.box(look.sash, [0.02, 0.13, 0.045], 0.06, HIP - 0.03, 0.098, 0.12);
  }
  at(b, LIMB.leftArm, () => arm(b, -1, isWoman || index % 2 ? look.coat : 'linen', skin, sides));
  at(b, LIMB.rightArm, () => {
    arm(b, 1, isWoman || index % 2 ? look.coat : 'linen', skin, sides, 0.6);
    if (tool) b.tilted([0.125, SHOULDER - 0.28, 0.165], [0, 0, tool === 'basket' ? 0 : 0.5], () => TOOLS[tool](b));
  });
  const [style, tile] = hat ?? (isWoman ? ['bonnet', look.coat]
    : isPirate ? [index % 2 ? 'tricorne' : 'bandana', 'redCloth'] : [index % 3 === 1 ? 'tricorne' : 'straw', look.coat]);
  head(b, skin, sides, style, tile, index % 2 === (isPirate ? 0 : 1) && !isWoman);
  if (!isSimple) at(b, LIMB.load, () => load(b, index % 2));
}

/** Hauteur d'un colon dans son modèle, avant l'échelle commune du jeu. */
const HEIGHT = 2.9;
/** Place des quatre colons d'un groupe, en unités de leur modèle. */
const PLACES = [[1.15, -0.95], [0.75, 1.1], [-0.95, -0.7], [-1.2, 0.95]];
const ROLES = [{ tool: 'axe' }, { tool: 'pick' }, { tool: 'basket', isWoman: true }, { tool: 'hammer' }];

function settlers(faction) {
  const group = new THREE.Group();
  ROLES.forEach((role, index) => {
    const b = new Builder(11 + index);
    person(b, faction, index, role);
    b.parts = { people: b.parts.atlas };
    const model = b.build(HEIGHT);
    const [mesh] = model.children;
    mesh.name = `settler_${index}`;
    mesh.position.set(PLACES[index][0], 0, PLACES[index][1]);
    group.add(mesh);
  });
  return group;
}

export const people = Object.fromEntries(
  Object.keys(LOOKS).map((faction) => [`settlers_${faction}`, () => settlers(faction)]),
);

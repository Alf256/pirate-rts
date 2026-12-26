import * as THREE from 'three';
import { Builder } from './builder.js';
import {
  arm, at, bulk, HATS, head, HEIGHT, HIP, leg, LIMB, SHOULDER, SKINS,
} from './people.js';

/**
 * Marins de chaque camp, d'un mètre de haut et tournés vers +X. Chacun porte tous les
 * outils du bord : `sailors.gdshader` ne montre que celui du moment.
 */
const SIDES = 7;
const FIRST_TOOL = 6;
/** Main droite, bras au repos. */
const HAND = [0.05, SHOULDER - 0.32, 0.165];
/** Tolet, vu du banc : `OARLOCK` dans `sailors.gdshader`. */
const OARLOCK = [0.34, 0.64, 0.56];

const LOOKS = {
  english: { stripe: 'blueCloth', sash: 'redCloth', trousers: ['whiteCloth', 'linen', 'darkCloth'], hat: 'darkCloth' },
  french: { stripe: 'redCloth', sash: 'blueCloth', trousers: ['blueCloth', 'whiteCloth', 'linen'], hat: 'redCloth' },
  spanish: { stripe: 'yellowCloth', sash: 'redCloth', trousers: ['brownCloth', 'linen', 'redCloth'], hat: 'yellowCloth' },
  pirate: { stripe: 'darkCloth', sash: 'redCloth', trousers: ['wine', 'brownCloth', 'olive'], hat: 'redCloth' },
};

/** Bonnet de laine et son pompon. */
function cap(b, tile) {
  b.add(tile, new THREE.SphereGeometry(0.102, SIDES + 1, 4, 0, Math.PI * 2, 0, Math.PI * 0.5).scale(1, 1.25, 1), -0.008, 0.885, 0);
  b.cylinder('whiteCloth', [0.104, 0.104, 0.035, SIDES + 1], -0.008, 0.89, 0);
  b.add(tile, new THREE.IcosahedronGeometry(0.026, 0), -0.02, 1.02, 0);
}

/** Tricot rayé : des bandes de deux couleurs, un peu plus larges vers les épaules. */
function jersey(b, stripe) {
  const [low, high] = [HIP + 0.03, SHOULDER];
  for (let i = 0; i < 6; i++) {
    const [from, to] = [i / 6, (i + 1) / 6].map((share) => low + (high - low) * share);
    const wide = (share) => 0.112 + 0.02 * share;
    bulk(b, i % 2 ? stripe : 'whiteCloth', wide(i / 6), wide((i + 1) / 6), from, to, SIDES);
  }
  bulk(b, stripe, 0.132, 0.052, SHOULDER, SHOULDER + 0.035, SIDES);
}

/** Torse nu sous une bretelle de cuir. */
function bareChest(b, skin) {
  bulk(b, skin, 0.108, 0.13, HIP + 0.03, SHOULDER, SIDES);
  bulk(b, skin, 0.13, 0.05, SHOULDER, SHOULDER + 0.035, SIDES);
  b.beam('leather', [0.07, SHOULDER, -0.085], [0.09, HIP + 0.07, 0.07], 0.024, 0.012);
  b.beam('leather', [-0.07, SHOULDER, -0.085], [-0.09, HIP + 0.07, 0.07], 0.024, 0.012);
}

/** Dans l'ordre des outils de `sailors.gdshader`. */
const KIT = [
  // Balai à pont, la brosse au ras des planches une fois le bras avancé.
  (b) => b.tilted(HAND, [0, 0, -2.55], () => {
    b.beam('planks', [0, -0.3, 0], [0, 0.56, 0], 0.026);
    b.box('darkPlanks', [0.07, 0.05, 0.2], 0, 0.57, 0);
    b.box('straw', [0.06, 0.09, 0.19], 0, 0.63, 0);
  }),
  // Longue-vue, déjà dans l'axe du regard une fois le bras levé.
  (b) => b.tilted([HAND[0], HAND[1], HAND[2] - 0.06], [0, 0, -2.0], () => {
    b.cylinder('leather', [0.026, 0.026, 0.13, 8], 0.02, 0, 0, 0, 0, -Math.PI / 2);
    b.cylinder('gold', [0.021, 0.021, 0.13, 8], 0.14, 0, 0, 0, 0, -Math.PI / 2);
    b.cylinder('gold', [0.03, 0.03, 0.02, 8], -0.05, 0, 0, 0, 0, -Math.PI / 2);
  }),
  // Écouvillon, tenu à l'horizontale devant soi.
  (b) => b.tilted(HAND, [0, 0, -1.2], () => {
    b.beam('planks', [-0.35, 0, 0], [0.7, 0, 0], 0.026);
    b.cylinder('sack', [0.045, 0.045, 0.14, 8], 0.74, 0, 0, 0, 0, Math.PI / 2);
  }),
  (b) => b.at(HAND[0], HAND[1] - 0.2, HAND[2], 0, () => {
    b.cylinder('planks', [0.085, 0.065, 0.14, 9], 0, 0, 0);
    b.cylinder('iron', [0.087, 0.084, 0.018, 9], 0, 0.04, 0);
    b.cylinder('blueShutter', [0.072, 0.072, 0.01, 9], 0, 0.068, 0);
    b.add('rope', new THREE.TorusGeometry(0.08, 0.008, 4, 9, Math.PI), 0, 0.07, 0);
  }),
  // Sac sur l'épaule droite.
  (b) => {
    b.add('sack', new THREE.IcosahedronGeometry(0.125, 1).scale(1.5, 0.75, 0.9), -0.03, 0.9, 0.17, 0, 0.1, 0.12);
    b.box('sack', [0.06, 0.06, 0.06], 0.17, 0.93, 0.17);
  },
  // Manœuvre qui descend du gréement.
  (b) => {
    b.beam('rope', [0.26, 0.02, 0], [0.3, 2.3, 0], 0.024);
    b.add('rope', new THREE.TorusGeometry(0.1, 0.02, 4, 9), 0.27, 0.03, 0.04, Math.PI / 2);
  },
  // Aviron d'un rameur assis, à plat vers la droite : le shader le fait tourner sur son tolet.
  (b) => {
    const [x, y, z] = OARLOCK;
    b.beam('planks', [x, y, z - 0.52], [x, y, z + 1.5], 0.036);
    b.box('planks', [0.1, 0.022, 0.5], x, y, z + 1.72);
  },
  // Harpon brandi, déjà pointé vers l'avant une fois le bras levé.
  (b) => b.tilted(HAND, [0, 0, -2.75], () => {
    b.beam('planks', [-0.75, 0, 0], [0.45, 0, 0], 0.028);
    b.beam('iron', [0.45, 0, 0], [0.86, 0, 0], 0.016);
    b.add('iron', new THREE.ConeGeometry(0.036, 0.12, 4), 0.9, 0, 0, 0, 0, -Math.PI / 2);
  }),
];

function sailor(b, faction, index) {
  const look = LOOKS[faction];
  const skin = SKINS[(index + 1) % SKINS.length];
  const trousers = look.trousers[index % 3];
  const isBare = faction === 'pirate' && index === 1;
  for (const [limb, side] of [[LIMB.leftLeg, -1], [LIMB.rightLeg, 1]]) {
    at(b, limb, () => leg(b, side, trousers, SIDES, true));
  }
  bulk(b, trousers, 0.118, 0.112, HIP - 0.04, HIP + 0.05, SIDES);
  if (isBare) bareChest(b, skin);
  else if (index === 2) {
    // Quartier-maître : gilet ouvert sur la chemise.
    bulk(b, 'linen', 0.112, 0.13, HIP + 0.03, SHOULDER, SIDES);
    bulk(b, 'linen', 0.13, 0.05, SHOULDER, SHOULDER + 0.035, SIDES);
    bulk(b, look.hat, 0.135, 0.142, HIP + 0.005, SHOULDER + 0.005, SIDES, 0.74, 0.42);
  } else jersey(b, look.stripe);
  bulk(b, look.sash, 0.128, 0.126, HIP + 0.03, HIP + 0.085, SIDES, 0.8);
  b.box(look.sash, [0.02, 0.13, 0.045], 0.03, HIP - 0.03, 0.115, 0.12);
  const sleeve = isBare ? skin : index === 2 ? 'linen' : 'whiteCloth';
  at(b, LIMB.leftArm, () => arm(b, -1, sleeve, skin, SIDES, 0.25));
  at(b, LIMB.rightArm, () => arm(b, 1, sleeve, skin, SIDES, 0.25));
  const style = [cap, 'bandana', index === 2 && faction !== 'spanish' ? 'tricorne' : 'straw'][index];
  head(b, skin, SIDES, HATS[style] ? style : cap, index === 1 ? look.sash : look.hat, index !== 0);
  b.firstHidden = FIRST_TOOL;
  KIT.forEach((draw, tool) => at(b, FIRST_TOOL + tool, () => draw(b)));
}

function sailors(faction) {
  const group = new THREE.Group();
  for (let index = 0; index < 3; index++) {
    const b = new Builder(41 + index);
    sailor(b, faction, index);
    b.parts = { sailors: b.parts.atlas };
    const [mesh] = b.build(HEIGHT).children;
    mesh.name = `sailor_${index}`;
    mesh.position.set(0, 0, (index - 1) * 2);
    group.add(mesh);
  }
  return group;
}

export const crews = Object.fromEntries(Object.keys(LOOKS).map((faction) => [`sailors_${faction}`, () => sailors(faction)]));

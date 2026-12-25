import * as THREE from 'three';
import { Builder } from './builder.js';
import {
  arm, at, bulk, HATS, head, HEIGHT, HIP, leg, LIMB, SHOULDER, SKINS,
} from './people.js';

/**
 * Groupes de six soldats, d'après `docs/style/planche-personnages.jpg`. Chacun porte
 * toutes les armes de son camp : `soldiers.gdshader` ne montre que celle du moment.
 */
const PIECE = { ...LIMB, gun: 6, blade: 7, grenade: 8, head: 9 };
const SIDES = 8;
/** Crosse de l'arme portée à l'épaule, et inclinaison du canon : les mêmes que dans le shader. */
const BUTT = [0.15, 0.47, 0.155];
const SLOPE = 2.0;
/** Main droite, bras au repos. */
const HAND = [0.155, 0.51, 0.165];

/** Fusil le long de +X, la crosse à l'origine. */
function gun(b, length, { wood = 'planks', bayonet = false, isFlared = false } = {}) {
  b.beam(wood, [-0.01, -0.035, 0], [0.13, -0.012, 0], 0.034, 0.075);
  b.beam(wood, [0.11, -0.012, 0], [0.27, 0, 0], 0.032, 0.042);
  b.beam(wood, [0.26, -0.004, 0], [length * 0.86, -0.004, 0], 0.03, 0.03);
  b.beam('iron', [0.24, 0.016, 0], [length, 0.016, 0], 0.024);
  b.box('gold', [0.02, 0.08, 0.038], -0.012, -0.037, 0);
  b.box('iron', [0.075, 0.034, 0.012], 0.27, 0.014, 0.02);
  b.box('steel', [0.02, 0.05, 0.012], 0.255, 0.04, 0.022, 0, 0, 0.5);
  for (const place of [0.42, 0.62, 0.8]) b.box('gold', [0.014, 0.046, 0.038], length * place, 0.006, 0);
  if (isFlared) b.cylinder('iron', [0.026, 0.014, 0.07, SIDES], length, 0.016, 0, 0, 0, -Math.PI / 2);
  if (bayonet) b.beam('pale', [length - 0.02, 0.034, 0], [length + 0.17, 0.034, 0], 0.01, 0.018);
}

/** Lame le long de +X, la poignée à l'origine ; `curve` la courbe vers le haut. */
function blade(b, length, curve) {
  b.beam('leather', [-0.045, 0, 0], [0.035, 0, 0], 0.024);
  b.box('gold', [0.018, 0.09, 0.07], 0.04, 0, 0);
  b.beam('gold', [-0.05, -0.012, 0], [0.04, -0.045, 0], 0.014);
  const point = (share) => [0.045 + length * share, curve * share * share, 0];
  for (let i = 0; i < 4; i++) b.beam('steel', point(i / 4), point((i + 1.12) / 4), 0.012, 0.042 - i * 0.007);
}

function grenade(b) {
  b.add('iron', new THREE.IcosahedronGeometry(0.052, 1), 0.01, -0.01, 0);
  b.cylinder('gold', [0.014, 0.018, 0.03, 6], 0.01, 0.048, 0);
  b.beam('rope', [0.01, 0.06, 0], [0.035, 0.095, 0.01], 0.01);
  b.add('glow', new THREE.IcosahedronGeometry(0.018, 0), 0.037, 0.1, 0.01);
}

const atHand = (b, turn, draw) => b.tilted(HAND, [0, 0, turn], draw);
const shoulderGun = (b, length, look) => at(b, PIECE.gun, () => b.tilted(BUTT, [0, 0, SLOPE], () => gun(b, length, look)));

/** Bottes hautes à revers. */
function boots(b, tile, cuff) {
  [[LIMB.leftLeg, -1], [LIMB.rightLeg, 1]].forEach(([limb, side]) => at(b, limb, () => {
    b.cylinder(tile, [0.055, 0.047, 0.17, SIDES], 0, 0.1, side * 0.062);
    b.cylinder(cuff, [0.071, 0.056, 0.055, SIDES], 0, 0.205, side * 0.062);
  }));
}

function legs(b, trousers, isBare = false) {
  at(b, LIMB.leftLeg, () => leg(b, -1, trousers, SIDES, isBare));
  at(b, LIMB.rightLeg, () => leg(b, 1, trousers, SIDES, isBare));
}

function arms(b, sleeve, skin, cuff) {
  at(b, LIMB.leftArm, () => {
    arm(b, -1, sleeve, skin, SIDES, 0.45);
    if (cuff) b.tilted([0, SHOULDER - 0.01, -0.148], [0.1, 0, 0.1], () => b.tilted([0, -0.14, 0], [0, 0, 0.45], () => b.cylinder(cuff, [0.05, 0.057, 0.05, SIDES], 0, -0.065, 0)));
  });
  at(b, LIMB.rightArm, () => {
    arm(b, 1, sleeve, skin, SIDES, 0.9);
    if (cuff) b.tilted([0, SHOULDER - 0.01, 0.148], [-0.1, 0, 0.1], () => b.tilted([0, -0.14, 0], [0, 0, 0.9], () => b.cylinder(cuff, [0.05, 0.057, 0.05, SIDES], 0, -0.065, 0)));
  });
}

/** Long manteau ouvert devant, avec son galon. */
function coat(b, tile, trim, hem = 0.24) {
  bulk(b, tile, 0.142, 0.148, HIP + 0.02, SHOULDER + 0.012, SIDES + 2, 0.76, 0.3);
  bulk(b, tile, 0.148, 0.06, SHOULDER + 0.01, SHOULDER + 0.045, SIDES + 2, 0.76);
  bulk(b, tile, 0.205, 0.142, hem, HIP + 0.04, SIDES + 2, 0.86, 0.5);
  if (!trim) return;
  bulk(b, trim, 0.211, 0.206, hem - 0.004, hem + 0.024, SIDES + 2, 0.86, 0.5);
  for (const side of [-1, 1]) {
    b.beam(trim, [0.1, SHOULDER, side * 0.05], [0.106, HIP + 0.04, side * 0.052], 0.016, 0.01);
    b.cylinder(trim, [0.05, 0.062, 0.022, SIDES], 0, SHOULDER + 0.012, side * 0.138);
  }
}

/** Baudrier d'une épaule à la hanche opposée, devant et dans le dos. */
function strap(b, tile, side, width = 0.034) {
  for (const x of [1, -1]) {
    b.beam(tile, [x * 0.088, SHOULDER + 0.012, side * -0.09], [x * 0.118, HIP + 0.06, side * 0.085], width, 0.012);
  }
}

function belt(b, tile) {
  bulk(b, tile, 0.152, 0.15, HIP + 0.03, HIP + 0.075, SIDES + 2, 0.8);
  b.box('gold', [0.014, 0.05, 0.056], 0.124, HIP + 0.052, 0);
}

/** Plume couchée vers l'arrière. */
function plume(b, tile, [x, y, z], size) {
  for (let i = 0; i < 4; i++) {
    const share = i / 3;
    b.add(tile, new THREE.IcosahedronGeometry(size, 1).scale(1.7, 0.85 - share * 0.25, 0.75 - share * 0.2),
      x - share * 0.19, y + Math.sin(share * 2.6) * 0.05, z, 0, 0, -1.0 + share * 1.7);
  }
}

/** Chapeau à large bord, relevé d'un côté. */
function wideHat(plumeTile, bandTile) {
  return (b, tile, sides) => {
    b.cylinder(tile, [0.19, 0.196, 0.016, sides + 5], 0, 0.922, 0.012);
    b.cylinder(tile, [0.082, 0.098, 0.095, sides + 2], 0, 0.972, 0);
    b.cylinder(bandTile, [0.099, 0.101, 0.026, sides + 2], 0, 0.944, 0);
    b.box(tile, [0.25, 0.085, 0.014], 0, 0.965, -0.128, -0.3);
    if (plumeTile) plume(b, plumeTile, [0.03, 1.0, -0.105], 0.052);
  };
}

/** Tricorne galonné, comme sur les planches. */
function gildedTricorne(b, tile, sides) {
  HATS.tricorne(b, tile, sides);
  for (let i = 0; i < 3; i++) {
    const angle = (i / 3) * Math.PI * 2 + Math.PI;
    b.box('gold', [0.03, 0.014, 0.246], Math.cos(angle) * 0.104, 0.976, Math.sin(angle) * 0.104, 0, -angle, -0.25);
  }
}

/** Casque à crête, au bord en pointe devant et derrière. */
function morion(plumeTile) {
  return (b, tile, sides) => {
    b.add('steel', new THREE.SphereGeometry(0.106, sides + 4, 5, 0, Math.PI * 2, 0, Math.PI * 0.5).scale(1.06, 1.15, 0.96), 0, 0.905, 0);
    b.add('pale', new THREE.CylinderGeometry(0.112, 0.112, 0.016, 14).rotateX(Math.PI / 2).scale(1.05, 1.1, 1), 0, 0.945, 0);
    b.cylinder('gold', [0.112, 0.113, 0.018, sides + 4], 0, 0.916, 0);
    const position = [];
    const edge = (step, isOuter) => {
      const angle = (step / 16) * Math.PI * 2;
      const tip = Math.cos(angle) ** 2;
      const reach = isOuter ? 0.128 + 0.078 * tip : 0.1;
      return [Math.cos(angle) * reach, 0.905 + (isOuter ? 0.062 * tip - 0.012 : 0), Math.sin(angle) * reach];
    };
    for (let i = 0; i < 16; i++) {
      const [a, c, d, e] = [edge(i, false), edge(i + 1, false), edge(i + 1, true), edge(i, true)];
      position.push(...a, ...c, ...d, ...a, ...d, ...e);
    }
    const brim = new THREE.BufferGeometry();
    brim.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
    b.add('steel', brim);
    if (plumeTile) plume(b, plumeTile, [-0.06, 1.03, 0], 0.042);
  };
}

const withHead = (b, ...look) => at(b, PIECE.head, () => head(b, ...look));

function musketeer(b, index) {
  const skin = SKINS[index % SKINS.length];
  legs(b, 'whiteCloth');
  boots(b, 'coal', 'leather');
  bulk(b, 'whiteCloth', 0.125, 0.135, HIP - 0.03, SHOULDER, SIDES, 0.72);
  coat(b, 'blueCloth', 'gold');
  // Croix blanche de la casaque, devant et dans le dos.
  for (const x of [0.116, -0.116]) {
    b.box('whiteCloth', [0.012, 0.21, 0.036], x, 0.645, 0);
    b.box('whiteCloth', [0.012, 0.036, 0.135], x, 0.68, 0);
  }
  b.cylinder('whiteCloth', [0.062, 0.1, 0.035, SIDES], 0.004, SHOULDER + 0.03, 0);
  strap(b, 'leather', 1);
  belt(b, 'leather');
  b.box('leather', [0.09, 0.08, 0.045], -0.02, HIP - 0.005, -0.165);
  arms(b, 'blueCloth', skin, 'whiteCloth');
  withHead(b, skin, SIDES, wideHat('whiteCloth', 'gold'), 'coal', index % 3 === 1);
  shoulderGun(b, 0.98, { bayonet: true });
  at(b, PIECE.grenade, () => atHand(b, 0, () => grenade(b)));
}

function conquistador(b, index) {
  const skin = SKINS[(index + 1) % SKINS.length];
  legs(b, 'redCloth');
  boots(b, 'leather', 'brownCloth');
  // Culotte bouffante à crevés jaunes.
  [[LIMB.leftLeg, -1], [LIMB.rightLeg, 1]].forEach(([limb, side]) => at(b, limb, () => {
    b.add('redCloth', new THREE.SphereGeometry(0.088, SIDES, 5).scale(1, 1.05, 0.9), 0, HIP - 0.075, side * 0.068);
    for (const turn of [-0.9, 0, 0.9, Math.PI]) {
      b.box('yellowCloth', [0.02, 0.13, 0.026], Math.cos(turn) * 0.08, HIP - 0.075, side * (0.068 + 0.02) + Math.sin(turn) * 0.07, 0, -turn);
    }
  }));
  bulk(b, 'redCloth', 0.12, 0.14, HIP - 0.02, SHOULDER, SIDES, 0.72);
  // Cuirasse, son arête, ses bords dorés et ses tassettes.
  bulk(b, 'steel', 0.13, 0.158, HIP + 0.07, 0.66, SIDES + 2, 0.82);
  bulk(b, 'steel', 0.158, 0.13, 0.66, SHOULDER + 0.01, SIDES + 2, 0.82);
  bulk(b, 'steel', 0.175, 0.132, HIP - 0.035, HIP + 0.075, SIDES + 2, 0.86);
  bulk(b, 'gold', 0.137, 0.137, HIP + 0.062, HIP + 0.086, SIDES + 2, 0.83);
  bulk(b, 'gold', 0.136, 0.13, SHOULDER, SHOULDER + 0.016, SIDES + 2, 0.82);
  b.beam('pale', [0.112, HIP + 0.1, 0], [0.135, 0.665, 0], 0.014, 0.014);
  b.beam('pale', [0.135, 0.665, 0], [0.108, SHOULDER, 0], 0.014, 0.014);
  b.cylinder('whiteCloth', [0.075, 0.07, 0.03, SIDES + 2], 0, SHOULDER + 0.03, 0);
  arms(b, 'redCloth', skin, 'yellowCloth');
  [[LIMB.leftArm, -1], [LIMB.rightArm, 1]].forEach(([limb, side]) => at(b, limb, () => {
    b.add('steel', new THREE.SphereGeometry(0.066, SIDES, 4, 0, Math.PI * 2, 0, Math.PI * 0.6), 0, SHOULDER - 0.025, side * 0.152);
    b.cylinder('yellowCloth', [0.056, 0.053, 0.022, SIDES], 0.006, SHOULDER - 0.085, side * 0.158);
  }));
  // Écharpe rouge par-dessus la cuirasse.
  for (const x of [1, -1]) {
    b.beam('redCloth', [x * 0.112, SHOULDER, -0.075], [x * 0.146, 0.655, 0], 0.044, 0.016);
    b.beam('redCloth', [x * 0.146, 0.665, -0.006], [x * 0.128, HIP + 0.09, 0.075], 0.044, 0.016);
  }
  withHead(b, skin, SIDES, morion(index % 3 === 0 ? 'redCloth' : null), 'steel', true);
  shoulderGun(b, 0.9, { wood: 'darkPlanks', isFlared: true });
  at(b, PIECE.blade, () => atHand(b, 0.55, () => blade(b, 0.5, 0)));
}

const BUCCANEERS = [
  { coat: 'coal', trousers: 'brownCloth', hat: HATS.tricorne, isBearded: true },
  { vest: 'leather', trousers: 'wine', hat: HATS.bandana },
  { coat: 'brownCloth', trousers: 'olive', hat: HATS.bandana, isBearded: true },
  { vest: 'coal', trousers: 'brownCloth', hat: wideHat(null, 'redCloth') },
  { coat: 'darkCloth', trousers: 'wine', hat: HATS.tricorne },
  { vest: 'brownCloth', trousers: 'olive', hat: HATS.bandana, isBearded: true },
];

/** Aucun boucanier n'est habillé comme un autre. */
function buccaneer(b, index) {
  const look = BUCCANEERS[index];
  const skin = SKINS[(index + 1) % SKINS.length];
  legs(b, look.trousers, !look.coat);
  if (look.coat) boots(b, 'leather', 'brownCloth');
  bulk(b, look.trousers, 0.13, 0.12, HIP - 0.06, HIP + 0.05, SIDES);
  bulk(b, 'linen', 0.115, 0.134, HIP + 0.03, SHOULDER, SIDES);
  bulk(b, 'linen', 0.134, 0.052, SHOULDER, SHOULDER + 0.036, SIDES);
  b.sheet(skin, [[0.086, 0.785, 0.04], [0.1, 0.63, 0], [0.086, 0.785, -0.04]]);
  if (look.coat) coat(b, look.coat, null, 0.2 + (index % 3) * 0.03);
  else bulk(b, look.vest, 0.138, 0.146, HIP + 0.005, SHOULDER + 0.008, SIDES, 0.76, 0.5);
  bulk(b, 'redCloth', 0.15, 0.148, HIP + 0.02, HIP + 0.1, SIDES + 2, 0.82);
  b.box('redCloth', [0.02, 0.2, 0.05], 0.08, HIP - 0.06, -0.12, 0.1, 0, 0.1);
  strap(b, 'leather', -1);
  b.beam('planks', [0.13, HIP + 0.1, 0.03], [0.1, HIP - 0.02, 0.075], 0.022, 0.034);
  arms(b, look.coat ?? 'linen', skin);
  withHead(b, skin, SIDES, look.hat, look.hat === HATS.bandana ? 'redCloth' : 'coal', look.isBearded);
  shoulderGun(b, 1.12, { wood: 'darkPlanks' });
  at(b, PIECE.blade, () => atHand(b, 0.6, () => blade(b, 0.46, 0.1)));
}

function fusilier(b, index) {
  const skin = SKINS[index % SKINS.length];
  legs(b, 'whiteCloth');
  boots(b, 'coal', 'leather');
  bulk(b, 'whiteCloth', 0.125, 0.135, HIP - 0.03, SHOULDER, SIDES, 0.72);
  coat(b, 'redCloth', 'whiteCloth');
  strap(b, 'whiteCloth', 1);
  strap(b, 'whiteCloth', -1);
  belt(b, 'whiteCloth');
  b.box('coal', [0.09, 0.08, 0.045], -0.02, HIP - 0.005, -0.165);
  arms(b, 'redCloth', skin, 'whiteCloth');
  withHead(b, skin, SIDES, gildedTricorne, 'coal', false);
  shoulderGun(b, 0.98, { bayonet: true });
  at(b, PIECE.grenade, () => atHand(b, 0, () => grenade(b)));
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

function troop([draw, places]) {
  const group = new THREE.Group();
  places.forEach(([x, z], index) => {
    const b = new Builder(31 + index);
    draw(b, index);
    b.parts = { soldiers: b.parts.atlas };
    const [mesh] = b.build(HEIGHT).children;
    mesh.name = `soldier_${index}`;
    mesh.position.set(x, 0, z);
    group.add(mesh);
  });
  return group;
}

export const soldiers = Object.fromEntries(Object.entries(TROOPS).map(
  ([faction, look]) => [`soldiers_${faction}`, () => troop(look)],
));

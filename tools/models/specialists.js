import * as THREE from 'three';
import { Builder } from './builder.js';
import {
  bandana, beard, hair, morion, tricorne,
} from './headgear.js';
import { smooth } from './human.js';
import { random } from './shared.js';
import {
  armOf, baldric, belt, boots, both, breeches, coat, cravat, cuirass, flesh, inHand, on, openShirt, PIECE, pouch,
  ruff, sash, shirt, shoes, slashedSleeves, sleeves, stockings, troop, trunkHose,
} from './soldiers.js';
import { surface, tube } from './tailor.js';
import { grenade } from './weapons.js';

/**
 * Unités spéciales des casernes : canonniers français, piquiers espagnols et artificiers
 * pirates. Même corps et mêmes gestes que les autres soldats, mais chacun ne porte que
 * l'outil de son métier. Le canon et le baril posé sont des modèles à part.
 */

/** Tablier de cuir, sa bavette et ses liens. */
function apron(tailor, { hem = 0.36, tile = 'leather', top = 0.76 } = {}) {
  const { b, human } = tailor;
  b.add(tile, surface(8, 5, (u, v) => [human.trunk.point(top + (0.6 - top) * v, (u - 0.5) * (1.1 + 0.9 * v), 0.026)], { isOnBody: true }));
  both((side) => b.add(tile, tube([
    [...tailor.on(top, side * 0.5, 0.027), 0.004, 0.007], [...tailor.on(0.815, side * 0.75, 0.024), 0.004, 0.007], [...tailor.on(0.835, side * 1.6, 0.02), 0.004, 0.007],
  ], 4)));
  // Il ne couvre que le devant, et suit les jambes comme les basques d'un manteau.
  on(b, PIECE.coat, () => b.add(tile, surface(12, 7, (u, v) => {
    const y = 0.604 + (hem - 0.604) * v;
    const angle = (u - 0.5) * (2.2 + 0.5 * v);
    const fold = Math.sin(u * 14 + 1) * 0.005 * v;
    return [human.trunk.point(Math.max(y, 0.47), angle, 0.028 + 0.022 * v + fold).setY(y), 1 + Math.sin(u * 14 + 1) * 0.12 * v];
  }, { isOnBody: true })));
  belt(tailor, tile, { loose: 0.032, width: 0.02, buckle: null });
}

/* Canonniers français */

/** Bonnet de servant : calotte bleue, turban rouge galonné et houppe dorée. */
function cap(b, fit) {
  bandana(b, fit, { tile: 'blueShutter' });
  const { skull, top } = b.human;
  for (const [tile, up, wide, high] of [['redCloth', 0.004, 0.0085, 0.021], ['gold', 0.028, 0.0095, 0.0035]]) {
    b.add(tile, tube(Array.from({ length: 21 }, (_, i) => {
      const angle = (i / 20) * Math.PI * 2;
      return [...skull.point(fit.y + up, angle, 0.012).toArray(), wide, high];
    }), 6));
  }
  b.add('gold', new THREE.IcosahedronGeometry(0.015, 1), fit.x, top + 0.02, 0);
}

/** Écouvillon : la longue hampe et sa brosse de mouton. */
function rammer(b) {
  b.beam('planks', [-0.3, 0, 0], [0.72, 0, 0], 0.017);
  b.cylinder('whiteCloth', [0.034, 0.034, 0.13, 9], 0.76, 0, 0, 0, 0, Math.PI / 2);
  for (const x of [0.69, 0.83]) b.cylinder('gold', [0.03, 0.03, 0.012, 9], x, 0, 0, 0, 0, Math.PI / 2);
  b.cylinder('darkPlanks', [0.03, 0.03, 0.06, 9], -0.31, 0, 0, 0, 0, Math.PI / 2);
}

/** Boutefeu : la mèche allumée s'enroule autour de sa hampe fourchue. */
function linstock(b) {
  b.beam('darkPlanks', [-0.16, 0, 0], [0.5, 0, 0], 0.015);
  b.beam('steel', [0.5, 0, 0], [0.57, 0.022, 0], 0.008);
  b.beam('steel', [0.5, 0, 0], [0.57, -0.022, 0], 0.008);
  b.add('rope', tube(Array.from({ length: 15 }, (_, i) => [0.24 + i * 0.022, Math.cos(i * 1.4) * 0.014, Math.sin(i * 1.4) * 0.014, 0.005]), 4));
  b.add('glow', new THREE.IcosahedronGeometry(0.016, 1), 0.585, 0.024, 0);
}

function gunner(b, tailor, fit, index) {
  const { human } = tailor;
  const isChief = index === 0;
  flesh(b, human, ['fair', 'sunburnt', 'brown', 'sunburnt'][index], { isShaven: index % 2 === 0, hasBareArms: !isChief });
  if (isChief) {
    // Maître canonnier : justaucorps à parements rouges, écharpe d'or et boutefeu.
    breeches(tailor, 'redCloth');
    boots(tailor, 'coal', { top: 0.6, cuff: 'leather', flare: 0.014 });
    shirt(tailor, 'whiteCloth', { loose: 0.007 });
    coat(tailor, 'blueCloth', { trim: 'gold', facing: 'redCloth', open: 0.4, hem: 0.36 });
    sleeves(tailor, 'blueCloth', { cuff: 'redCloth', trim: 'gold' });
    cravat(tailor, 'whiteCloth', 0.08);
    sash(tailor, 'yellowCloth', { loose: 0.02, side: 1 });
    on(b, PIECE.head, () => {
      hair(b, fit, { low: 0.06, tail: 'coal', tint: 1.2 });
      beard(b, fit, { kind: 'moustache', tint: 1.2 });
      tricorne(b, fit, { tile: 'darkCloth', trim: 'gold', knot: 'redCloth' });
    });
    inHand(b, PIECE.blade, 0.5, () => linstock(b));
    return;
  }
  // Servants : chemise retroussée, gilet bleu, tablier de cuir et bonnet rouge.
  breeches(tailor, 'whiteCloth', { puff: 0.008 });
  stockings(tailor, index === 2 ? 'redCloth' : 'whiteCloth', { garter: 'leather' });
  shoes(tailor, 'coal');
  shirt(tailor, 'whiteCloth', { loose: 0.008 });
  sleeves(tailor, 'whiteCloth', { until: 0.48, puff: 0.016, linen: null, fold: 0.01 });
  both((side) => on(b, armOf(human, side), () => tailor.tube('linen', human.arms[side], { from: 0.43, to: 0.52, loose: 0.021, fold: 0.003, rows: 2, columns: 11 })));
  tailor.wrap('blueCloth', { from: 0.826, to: 0.57, loose: 0.017, open: (v) => 0.3 + 0.2 * v, rows: 8, columns: 22, fold: 0.003 });
  for (const side of [-1, 1]) tailor.buttons('gold', { from: 0.78, to: 0.7, count: 3, angle: side * 0.42, out: 0.022 });
  apron(tailor, { top: 0.7 });
  on(b, PIECE.head, () => {
    hair(b, fit, { low: 0.055, high: -0.02, tint: [1, 1.7, 1, 1.4][index] });
    beard(b, fit, { kind: ['moustache', 'full', 'goatee'][index - 1], long: 0.012, tint: [1, 1.7, 1, 1.4][index] });
    cap(b, fit);
  });
  if (index === 3) {
    pouch(tailor, 'leather', 1.75, { size: 1.15, badge: 'gold' });
    inHand(b, PIECE.blade, 1.05, () => linstock(b));
  } else inHand(b, PIECE.blade, 1.2, () => rammer(b));
}

/* Piquiers espagnols */

/** Où la main droite tient la pique : le même point que dans `soldiers.gdshader`. */
const PIKE_GRIP = [0.152, 0.566, 0.128];

/** Longue pique debout, son talon près du sol, son fer en feuille et sa flamme. */
function pike(b, hasPennant) {
  const [x, , z] = PIKE_GRIP;
  on(b, PIECE.pike, () => {
    b.add('planks', tube([[x, 0.02, z, 0.0095], [x, 0.6, z, 0.0105], [x, 1.3, z, 0.0095], [x, 1.92, z, 0.0075]], 6));
    b.cylinder('steel', [0.011, 0.007, 0.07, 6], x, 0.03, z);
    b.beam('leather', [x, 0.5, z], [x, 0.64, z], 0.024);
    b.cylinder('steel', [0.013, 0.011, 0.09, 6], x, 1.95, z);
    b.add('pale', tube([[x, 1.98, z, 0.006], [x, 2.03, z, 0.006, 0.026], [x, 2.09, z, 0.005, 0.021], [x, 2.2, z, 0.0008]], 4));
    b.beam('steel', [x, 1.985, z - 0.03], [x, 1.985, z + 0.03], 0.009);
    b.add('redCloth', new THREE.ConeGeometry(0.03, 0.075, 8), x, 1.9, z, Math.PI);
    if (!hasPennant) return;
    // Flamme aux couleurs de l'Espagne, qui flotte vers l'arrière.
    for (const [tile, low, high] of [['redCloth', 0, 0.36], ['yellowCloth', 0.36, 0.64], ['redCloth', 0.64, 1]]) {
      const cloth = (turn) => surface(1, 7, (u, v) => {
        const share = low + (high - low) * (turn ? 1 - u : u);
        const wide = 0.17 * (1 - v * 0.75);
        return [new THREE.Vector3(x - 0.012 - v * 0.42, 1.84 - (share - 0.5) * wide - 0.03 * v, z + Math.sin(v * 7) * 0.022 * v), 1 + 0.16 * Math.sin(v * 7)];
      });
      b.add(tile, cloth(false));
      b.add(tile, cloth(true));
    }
  });
}

/** Brassards et gantelets d'acier, par-dessus la manche. */
function steelArms(tailor) {
  const { b, human } = tailor;
  both((side) => on(b, armOf(human, side), () => {
    const arm = human.arms[side];
    tailor.tube('steel', arm, { from: 0.26, to: 0.44, loose: 0.0165, fold: 0, rows: 3, columns: 11 });
    tailor.tube('steel', arm, { from: 0.45, to: 0.56, loose: (v) => 0.019 + 0.008 * Math.sin(v * Math.PI), fold: 0, rows: 3, columns: 11 });
    tailor.tube('steel', arm, { from: 0.57, to: 0.9, loose: (v) => 0.016 + 0.006 * v, fold: 0, rows: 4, columns: 11 });
    tailor.tube('gold', arm, { from: 0.875, to: 0.895, loose: 0.023, fold: 0, rows: 1, columns: 11 });
  }));
}

/** Cuissards à lames, de la cuirasse au genou. */
function cuisses(tailor) {
  const { b } = tailor;
  on(b, PIECE.coat, () => {
    const blades = 5;
    for (let i = 0; i < blades; i++) {
      for (const side of [-1, 1]) {
        const plate = (from, to, out) => surface(7, 1, (u, v) => {
          const y = 0.588 - i * 0.034 - (from + (to - from) * v) * 0.042;
          const wide = 0.95 - i * 0.06;
          const point = tailor.human.trunk.point(0.56, side * (0.14 + u * wide), 0.03 + i * 0.008 + v * 0.007 + out);
          return [new THREE.Vector3(point.x + 0.012, y, point.z * 1.02), 0.74 + 0.2 * v];
        }, { isOnBody: true });
        b.add('steel', plate(0, 1, 0));
        b.add(i === blades - 1 ? 'gold' : 'iron', plate(0.84, 1, 0.002));
      }
    }
  });
}

/** Courte cape rouge sur le dos. */
function cape(tailor, tile) {
  const { b, human } = tailor;
  on(b, PIECE.coat, () => {});
  for (const out of [0, 0.004]) {
    b.add(out ? tile : 'wine', surface(10, 7, (u, v) => {
      const angle = Math.PI + (u - 0.5) * (1.9 - 0.2 * v) * (out ? 1 : -1);
      const fold = Math.sin(u * 23) * 0.009 * v;
      const point = human.trunk.point(0.83 - 0.28 * v, angle, 0.04 + 0.035 * v + fold + out);
      return [point, 1 + Math.sin(u * 23) * 0.15 * v];
    }));
  }
}

function pikeman(b, tailor, fit, index) {
  const { human } = tailor;
  const isSergeant = index === 1;
  const [main, slash] = ['yellowCloth', 'redCloth'];
  flesh(b, human, ['brown', 'sunburnt', 'sunburnt'][index % 3], { isShaven: false });
  trunkHose(tailor, main, slash);
  stockings(tailor, 'redCloth', { from: 0.36, garter: 'yellowCloth' });
  shoes(tailor, 'coal');
  shirt(tailor, main, { loose: 0.007 });
  slashedSleeves(tailor, main, slash);
  cuirass(tailor, { hasTassets: false });
  cuisses(tailor);
  steelArms(tailor);
  ruff(tailor);
  baldric(tailor, 'redCloth', -1, { loose: 0.038, width: 0.05, trim: 'gold' });
  if (isSergeant) cape(tailor, 'redCloth');
  on(b, PIECE.head, () => {
    hair(b, fit, { low: 0.055, tint: [1, 1.4, 1][index % 3] });
    beard(b, fit, index % 2 ? { long: 0.02, tint: 1.4 } : { kind: 'goatee' });
    morion(b, fit, { plumeTile: isSergeant ? 'yellowCloth' : null });
  });
  pike(b, index % 2 === 1);
}

/* Artificiers pirates */

/** Baril sur le dos, ses cercles, ses bretelles de corde et sa mèche. */
function backBarrel(tailor) {
  const { b } = tailor;
  const [x, y] = [-0.185, 0.7];
  const { range } = random(17);
  b.tilted([x, y, 0], [0, 0, 0.09], () => {
    const staves = 12;
    b.add('planks', surface(staves, 8, (u, v) => {
      const radius = 0.082 + 0.02 * Math.sin(v * Math.PI);
      return [new THREE.Vector3(Math.cos(u * Math.PI * 2) * radius, 0.13 - v * 0.26, Math.sin(u * Math.PI * 2) * radius), 0.86 + 0.24 * range(0, 1)];
    }, { isClosed: true, isOnBody: true }));
    for (const end of [-1, 1]) b.cylinder('darkPlanks', [0.08, 0.08, 0.01, staves], 0, end * 0.122, 0);
    for (const at of [-0.105, -0.055, 0.055, 0.105]) b.cylinder('iron', [0.1035 - Math.abs(at) * 0.15, 0.1035 - Math.abs(at) * 0.15, 0.016, staves], 0, at, 0);
    b.cylinder('redCloth', [0.1035, 0.1035, 0.062, staves], 0, 0, 0);
    // Tête de mort peinte.
    b.add('bone', new THREE.SphereGeometry(0.021, 8, 6).scale(0.5, 1, 1), -0.102, 0.008, 0);
    for (const side of [-1, 1]) b.beam('bone', [-0.105, -0.022, -0.03 * side], [-0.105, 0.0, 0.03 * side], 0.007);
    b.add('rope', tube([[0.02, 0.127, 0, 0.005], [0.022, 0.16, 0.012, 0.005], [-0.012, 0.18, 0.03, 0.0045], [-0.03, 0.165, 0.048, 0.004]], 5));
    b.add('glow', new THREE.IcosahedronGeometry(0.011, 0), -0.032, 0.162, 0.052);
  });
  both((side) => b.add('rope', tube([
    [-0.13, 0.79, side * 0.06, 0.008], [...tailor.on(0.835, side * 1.75, 0.02), 0.008], [...tailor.on(0.8, side * 0.72, 0.02), 0.008],
    [...tailor.on(0.7, side * 0.95, 0.02), 0.008], [...tailor.on(0.63, side * 1.7, 0.022), 0.008], [-0.13, 0.63, side * 0.07, 0.008],
  ], 5)));
}

/** Angles de la torche, tenue haute et sur le côté : la flamme laisse voir le visage. */
const TORCH = { up: 0.85, out: 0.75 };

/** Torche de poix. */
function torch(b) {
  b.tilted([0, 0, 0], [0, -TORCH.out, 0], () => {
    b.add('darkPlanks', tube([[-0.07, 0, 0, 0.011], [0.2, 0, 0, 0.013], [0.27, 0, 0, 0.022]], 6));
    b.cylinder('sack', [0.03, 0.022, 0.08, 8], 0.29, 0, 0, 0, 0, -Math.PI / 2);
    b.cylinder('coal', [0.024, 0.03, 0.02, 8], 0.335, 0, 0, 0, 0, -Math.PI / 2);
    // La flamme monte droit quand le bras est au repos.
    b.tilted([0.33, 0, 0], [0, TORCH.out, 0], () => b.tilted([0, 0, 0], [0, 0, -TORCH.up], () => {
      for (const [i, k, wide, high] of [[0, 0, 0.04, 0.17], [0.022, 0.016, 0.024, 0.1], [-0.02, -0.014, 0.025, 0.12]]) {
        for (const [tile, profile] of [['glow', [[0.4, 0], [1, 0.22], [0.96, 0.34]]], ['gold', [[0.96, 0.34], [0.72, 0.56]]], ['terracotta', [[0.72, 0.56], [0.3, 0.8], [0, 1]]]]) {
          b.add(tile, new THREE.LatheGeometry(profile.map(([r, h]) => new THREE.Vector2(r * wide, h * high)), 7), i, 0, k);
        }
      }
    }));
  });
}

/** Mèches qui fument dans la barbe. */
function fuses(b, fit) {
  for (const side of [-1, 1]) {
    for (const [angle, long] of [[0.5, 0.07], [0.95, 0.055]]) {
      const root = b.human.skull.point(b.human.joint('oris05').y - 0.03, side * angle, 0.012);
      b.add('rope', tube([[root.x, root.y, root.z, 0.004], [root.x + 0.014, root.y - long * 0.6, root.z + side * 0.008, 0.004], [root.x + 0.012, root.y - long, root.z + side * 0.02, 0.0035]], 4));
      b.add('glow', new THREE.IcosahedronGeometry(0.008, 0), root.x + 0.012, root.y - long, root.z + side * 0.02);
    }
  }
  return fit;
}

const BOMBER_LOOKS = [
  { tone: 'sunburnt', pants: 'darkCloth', scarf: 'coal', vest: 'wine', beard: { long: 0.055 }, hasFuses: true, isHatted: true },
  { tone: 'dark', pants: 'wine', scarf: 'redCloth', beard: { long: 0.015 } },
  { tone: 'fair', pants: 'olive', scarf: 'yellowCloth', vest: 'darkCloth', beard: { long: 0.04, tile: 'leather', tint: 1.5 }, hasFuses: true },
  { tone: 'brown', pants: 'brownCloth', scarf: 'wine', beard: { kind: 'moustache' } },
];

function bomber(b, tailor, fit, index) {
  const { human } = tailor;
  const look = BOMBER_LOOKS[index];
  flesh(b, human, look.tone, { isShaven: false, hasBareArms: true, isSleeveless: true, hasBareLegs: index % 2 === 1 });
  breeches(tailor, look.pants, { puff: 0.02, until: 0.66 });
  if (index % 2) shoes(tailor, 'leather', null);
  else boots(tailor, 'coal', { top: 0.68, cuff: 'leather', flare: 0.012 });
  openShirt(tailor, 'linen', look.tone, { neck: 0.826 });
  // Manches arrachées à l'épaule.
  both((side) => on(b, armOf(human, side), () => tailor.tube('linen', human.arms[side], {
    from: -0.1, to: 0.17, loose: (v) => 0.012 + 0.012 * v, fold: 0.008, rows: 4, columns: 11, isGaping: true,
  })));
  if (look.vest) tailor.wrap(look.vest, { from: 0.824, to: 0.57, loose: 0.017, open: (v) => 0.55 + 0.1 * smooth(0, 1, v), rows: 8, columns: 20, fold: 0.004 });
  apron(tailor, { hem: 0.4, tile: index % 2 ? 'brownCloth' : 'leather', top: 0.72 });
  sash(tailor, 'redCloth', { loose: 0.034, width: 0.04, side: index % 2 ? 1 : -1 });
  // Bracelets de cuir et grenades à la ceinture.
  both((side) => on(b, armOf(human, side), () => tailor.tube('leather', human.arms[side], { from: 0.82, to: 0.95, loose: 0.007, fold: 0, rows: 1, columns: 10 })));
  const [x, , z] = tailor.on(0.59, index % 2 ? -1.1 : 1.1, 0.06);
  b.at(x, 0.565, z, 0, () => grenade(b));
  backBarrel(tailor);
  on(b, PIECE.head, () => {
    hair(b, fit, { low: 0.075, high: -0.03, wave: 0.009, tile: look.beard.tile, tint: look.beard.tint });
    beard(b, fit, look.beard);
    if (look.hasFuses) fuses(b, fit);
    if (look.isHatted) tricorne(b, fit, { tile: 'darkCloth', trim: 'bronze', plumeTile: 'redCloth' });
    else bandana(b, fit, { tile: look.scarf });
  });
  inHand(b, PIECE.blade, TORCH.up, () => torch(b));
}

/* Canon de campagne et baril posé */

/** Taille du canon : les hommes font `HEIGHT` unités. */
const WHEEL = { radius: 1, side: 0.86, x: 0 };

function carriageWheel(b) {
  const { radius } = WHEEL;
  b.add('blueShutter', new THREE.TorusGeometry(radius - 0.07, 0.075, 6, 22), 0, 0, 0);
  b.add('iron', new THREE.CylinderGeometry(radius + 0.01, radius + 0.01, 0.13, 22, 1, true), 0, 0, 0, Math.PI / 2);
  for (let i = 0; i < 10; i++) {
    const angle = (i / 10) * Math.PI * 2;
    b.beam('blueShutter', [Math.cos(angle) * 0.14, Math.sin(angle) * 0.14, 0], [Math.cos(angle) * (radius - 0.08), Math.sin(angle) * (radius - 0.08), 0], 0.075);
  }
  b.cylinder('darkPlanks', [0.17, 0.17, 0.3, 10], 0, 0, 0, Math.PI / 2);
  for (const side of [-1, 1]) b.cylinder('iron', [0.185, 0.185, 0.05, 10], 0, 0, side * 0.12, Math.PI / 2);
}

/** Seau pour mouiller l'écouvillon, pendu à l'affût. */
function bucket(b) {
  b.add('steel', new THREE.TorusGeometry(0.17, 0.014, 4, 10, Math.PI), 0, -0.17, 0);
  b.cylinder('planks', [0.19, 0.145, 0.32, 11], 0, -0.33, 0);
  for (const y of [-0.23, -0.42]) b.cylinder('iron', [0.19 + y * 0.03, 0.183 + y * 0.03, 0.04, 11], 0, y, 0);
  b.cylinder('glass', [0.17, 0.17, 0.01, 11], 0, -0.185, 0);
}

/** Affût bleu, bouche de bronze, boulets, refouloir et seaux. La bouche est vers +X. */
function carriage(b) {
  const axle = WHEEL.radius;
  b.cylinder('darkPlanks', [0.1, 0.1, WHEEL.side * 2, 8], 0, axle, 0, Math.PI / 2);
  // Deux flasques qui se rejoignent à la crosse.
  for (const side of [-1, 1]) {
    b.beam('blueShutter', [0.62, axle + 0.26, side * 0.36], [-0.55, axle + 0.12, side * 0.32], 0.13, 0.42);
    b.beam('blueShutter', [-0.5, axle + 0.12, side * 0.32], [-2.5, 0.2, side * 0.15], 0.13, 0.3);
    for (const [x, y, z] of [[0.45, axle + 0.27, 0.37], [-0.4, axle + 0.15, 0.33], [-1.3, 0.76, 0.26], [-2.1, 0.39, 0.19]]) b.box('iron', [0.12, 0.36, 0.16], x, y, side * z, 0, 0, 0.1);
    b.box('iron', [0.34, 0.09, 0.15], 0.22, axle + 0.47, side * 0.36);
  }
  for (const [x, y, wide] of [[0.35, axle + 0.12, 0.6], [-1, 0.86, 0.46], [-2.35, 0.24, 0.36]]) b.box('blueShutter', [0.16, 0.2, wide], x, y, 0);
  b.add('iron', new THREE.TorusGeometry(0.16, 0.04, 5, 10), -2.62, 0.22, 0, Math.PI / 2);
  for (const side of [-1, 1]) {
    b.box('iron', [0.05, 0.05, 0.3], -1.15, 0.88, side * 0.42);
    b.at(-1.15, 0.89, side * 0.52, 0, () => bucket(b));
  }
  // Tube : culasse, bouton, renforts, tourillons, anses et bourrelet.
  b.tilted([0.2, axle + 0.56, 0], [0, 0, -Math.PI / 2 + 0.07], () => {
    const profile = [[0, -1.36], [0.09, -1.33], [0.1, -1.25], [0.05, -1.17], [0.06, -1.12], [0.29, -1.06], [0.31, -0.98], [0.26, -0.94], [0.25, -0.35],
      [0.28, -0.32], [0.28, -0.24], [0.235, -0.2], [0.215, 0.28], [0.24, 0.31], [0.24, 0.37], [0.2, 0.41], [0.165, 1.28], [0.19, 1.31], [0.17, 1.36], [0.24, 1.5], [0.24, 1.58], [0.2, 1.62]];
    b.add('gold', new THREE.LatheGeometry(profile.map((point) => new THREE.Vector2(...point)), 18));
    b.cylinder('shadow', [0.125, 0.125, 0.03, 12], 0, 1.62, 0);
    b.cylinder('gold', [0.09, 0.09, 0.86, 9], 0, -0.02, 0, Math.PI / 2);
    for (const side of [-1, 1]) b.add('gold', new THREE.TorusGeometry(0.12, 0.028, 5, 9, Math.PI), -0.22, 0.06, side * 0.1, 0, 0, Math.PI / 2);
    b.box('shadow', [0.02, 0.08, 0.05], -0.31, -1, 0);
    // Écusson fleurdelisé sur le renfort.
    b.box('pale', [0.03, 0.2, 0.16], -0.255, -0.66, 0);
    b.box('blueCloth', [0.04, 0.14, 0.1], -0.255, -0.66, 0);
  });
  // Vis de pointage.
  b.cylinder('iron', [0.05, 0.05, 0.5, 7], -0.72, axle + 0.24, 0);
  for (let i = 0; i < 2; i++) b.box('iron', [0.34, 0.04, 0.05], -0.72, axle + 0.12, 0, 0, i * Math.PI / 2, 0);
  // Coffret de boulets entre les flasques.
  b.box('darkPlanks', [0.6, 0.24, 0.34], -1.5, 0.92, 0, 0, 0, 0.38);
  for (const [x, z] of [[-1.62, -0.08], [-1.62, 0.09], [-1.4, 0]]) b.add('iron', new THREE.IcosahedronGeometry(0.1, 1), x, 1.12 + (x + 1.62) * 0.4, z);
}

/** L'affût et ses deux roues, que le jeu fait tourner. */
function fieldCannon() {
  const body = new Builder(5);
  carriage(body);
  const model = body.build();
  for (const side of [-1, 1]) {
    const b = new Builder(7);
    carriageWheel(b);
    const wheel = b.build();
    wheel.name = side < 0 ? 'wheel_left' : 'wheel_right';
    wheel.position.set(WHEEL.x, WHEEL.radius, side * WHEEL.side);
    model.add(wheel);
  }
  return model;
}

/** Baril de poudre posé : cercles, bande rouge, tête de mort et mèche. */
function powderBarrel() {
  const b = new Builder(9);
  // `surface` et `tube` donnent des couleurs de sommets : toutes les pièces en ont donc.
  b.tint = [1, 1, 1];
  const staves = 14;
  const { range } = random(19);
  b.add('planks', surface(staves, 8, (u, v) => {
    const radius = 0.32 + 0.08 * Math.sin(v * Math.PI);
    return [new THREE.Vector3(Math.cos(u * Math.PI * 2) * radius, 1 - v, Math.sin(u * Math.PI * 2) * radius)];
  }, { isClosed: true }));
  b.cylinder('darkPlanks', [0.31, 0.31, 0.04, staves], 0, 0.97, 0);
  for (const y of [0.1, 0.28, 0.72, 0.9]) b.cylinder('iron', [0.43 - Math.abs(y - 0.5) * 0.14, 0.43 - Math.abs(y - 0.5) * 0.14, 0.06, staves], 0, y, 0);
  b.cylinder('redCloth', [0.41, 0.41, 0.24, staves], 0, 0.5, 0);
  for (const turn of [0, Math.PI]) {
    b.at(0, 0, 0, turn, () => {
      b.add('bone', new THREE.SphereGeometry(0.09, 9, 7).scale(0.5, 1, 1), 0.4, 0.54, 0);
      for (const side of [-1, 1]) b.beam('bone', [0.415, 0.42, -0.12 * side], [0.415, 0.5, 0.12 * side], 0.03);
    });
  }
  b.add('rope', tube([[0, 0.98, 0, 0.022], [0.02, 1.12, 0.03, 0.022], [-0.05, 1.22, 0.1, 0.02], [-0.02, 1.27, range(0.16, 0.18), 0.018]], 6));
  return b.build();
}

/** Le chef et trois servants autour de la pièce, puis la pique en deux rangs et la bande. */
const CREW = [[-2.2, 1.45], [0.5, -2.05], [-1.3, -1.85], [0.2, 2.15]];
const SQUARE = [[1.05, -1.9], [1.05, 0], [1.05, 1.9], [-1.05, -1.9], [-1.05, 0], [-1.05, 1.9]];
const GANG = [[1.2, -0.7], [0.4, 1.55], [-0.75, -1.75], [-1.4, 0.45]];

export const specialists = {
  gunners: () => troop([gunner, CREW]),
  pikemen: () => troop([pikeman, SQUARE]),
  bombers: () => troop([bomber, GANG]),
  field_cannon: fieldCannon,
  powder_barrel: powderBarrel,
};

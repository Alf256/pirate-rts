import { Builder } from './builder.js';
import { GROUND } from './courts.js';
import { STYLES } from './houses.js';
import { banner, cannonballs, lantern } from './props.js';
import { block, drum, merlons, trimOf, wallOf } from './rampart.js';
import { scan } from './scans.js';
import { SCALE } from './ports.js';
import { pennant } from './upgrade_parts.js';

/**
 * Niveaux 2 à 5 de la Tour à bâtir : elle s'élargit d'une terrasse à chaque niveau, collée à
 * ses murs, avec un canon de plus. Les places des canons sont celles de `PortGun.MOUNTS`.
 * L'avant, avec la porte, regarde vers +X.
 */

/** Terrasses : [x, z, direction, demi-côté, hauteur du sol, canon], des niveaux 2, 3 et 4. */
const TERRACES = [
  [0, 1.75, -Math.PI / 2, 0.95, 1.9, [0, 2.1]],
  [0, -1.75, Math.PI / 2, 0.95, 1.9, [0, -2.1]],
  [-1.85, 0, Math.PI, 0.95, 2.45, [-2.2, 0]],
];
/** Galerie au-dessus de la porte, au niveau 5. */
const GALLERY = { from: 0.95, to: 2.45, half: 0.95, floor: 1.95, gun: 1.95 };
const FOOT = -0.9;

const cloth = ({ faction }) => ({ french: 'blueCloth', spanish: 'yellowCloth' }[faction] ?? 'redCloth');

/** Plancher de bois sur ses poteaux, croisillons et garde-corps. L'extérieur vers +X. */
function woodTerrace(b, half, floor) {
  for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.1, 0.13, floor + 0.55 - FOOT, 7], x * half * 0.88, (floor + 0.55 + FOOT) / 2, z * half * 0.88);
  for (const side of [-1, 1]) {
    b.beam('greyPlanks', [-half * 0.88, 0.1, side * half * 0.9], [half * 0.88, floor - 0.1, side * half * 0.9], 0.08);
    b.beam('greyPlanks', [half * 0.9, 0.1, side * -half * 0.88], [half * 0.9, floor - 0.1, side * half * 0.88], 0.08);
  }
  b.box('greyPlanks', [half * 2.1, 0.1, half * 2.1], 0, floor - 0.05, 0);
  for (let i = 0; i < 6; i++) {
    const along = ((i + 0.5) / 6 - 0.5) * half * 2;
    const tile = i % 3 ? 'greyPlanks' : 'planks';
    // Le canon passe au milieu du bord extérieur.
    if (Math.abs(along) > 0.35) b.box(tile, [0.05, 0.42 + (i % 2) * 0.08, 0.29], half, floor + 0.22, along);
    for (const side of [-1, 1]) b.box(tile, [0.29, 0.42 + (i % 2) * 0.08, 0.05], along, floor + 0.22, side * half);
  }
}

/** Bastion de pierre à créneaux : rond chez les Français, carré chez les Espagnols. */
function stoneTerrace(b, style, half, floor) {
  const [tile, trim] = [wallOf(style), trimOf(style)];
  if (style.faction === 'spanish') {
    block(b, tile, [-half, half], [-half, half], [FOOT, floor], 0.06);
    for (const y of [0.35, floor - 0.04]) b.box(trim, [half * 2 + 0.12, 0.1, half * 2 + 0.12], 0, y, 0);
    for (const turn of [-1, 0, 1]) b.at(0, 0, 0, (turn * Math.PI) / 2, () => merlonsAround(b, style, half - 0.1, half, floor, turn === 0));
    return;
  }
  const radius = half * 1.08;
  drum(b, tile, [radius, radius + 0.14], [FOOT, floor]);
  b.cylinder('paving', [radius, radius, 0.05, 12], 0, floor - 0.02, 0);
  b.cylinder(trim, [radius + 0.07, radius + 0.02, 0.1, 12], 0, floor - 0.06, 0);
  for (let i = -3; i <= 3; i++) {
    if (!i) continue;
    b.at(0, 0, 0, i * 0.52, () => {
      b.box(tile, [0.22, 0.36, 0.34], radius - 0.09, floor + 0.18, 0);
      b.box(trim, [0.28, 0.06, 0.4], radius - 0.09, floor + 0.38, 0);
    });
  }
}

/** Créneaux d'un côté ; ouverts au milieu devant le canon. */
function merlonsAround(b, style, x, half, floor, isOpen) {
  if (!isOpen) {
    merlons(b, style, x, -half, half, floor);
    return;
  }
  for (const side of [-1, 1]) merlons(b, style, x, side > 0 ? 0.35 : -half, side > 0 ? half : -0.35, floor);
}

function terrace(b, style, i) {
  const [x, z, turn, half, floor, [gunX, gunZ]] = TERRACES[i];
  b.at(x, GROUND, z, turn, () => {
    if (style.faction === 'pirate') woodTerrace(b, half, floor);
    else stoneTerrace(b, style, half, floor);
    cannonballs(b, 0.1, floor, 0.55);
  });
  b.mark('gun', gunX, GROUND + floor, gunZ, turn);
}

/** Galerie couverte au-dessus de la porte, avec le cinquième canon, et les fanions. */
function gallery(b, style) {
  const { from, to, half, floor, gun } = GALLERY;
  const isWooden = style.faction === 'pirate';
  const middle = (from + to) / 2;
  b.at(0, GROUND, 0, 0, () => {
    for (const side of [-1, 1]) {
      if (isWooden) b.cylinder('darkPlanks', [0.11, 0.14, floor - FOOT, 7], to - 0.15, (floor + FOOT) / 2, side * (half - 0.12));
      else block(b, wallOf(style), [to - 0.36, to], side > 0 ? [half - 0.36, half] : [-half, -half + 0.36], [FOOT, floor]);
      // Consoles contre le mur.
      b.beam('darkPlanks', [from + 0.1, floor - 0.75, side * (half - 0.2)], [middle, floor - 0.12, side * (half - 0.2)], 0.12);
    }
    b.box(isWooden ? 'greyPlanks' : trimOf(style), [to - from + 0.1, 0.16, half * 2 + 0.12], middle, floor - 0.08, 0);
    if (isWooden) {
      for (const side of [-1, 1]) {
        b.box('greyPlanks', [0.05, 0.45, half - 0.4], to, floor + 0.23, side * (half + 0.4) / 2);
        b.box('planks', [to - from, 0.45, 0.05], middle, floor + 0.23, side * half);
      }
    } else {
      merlonsAround(b, style, to - 0.12, half, floor, true);
      for (const side of [-1, 1]) b.box(wallOf(style), [to - from, 0.4, 0.2], middle, floor + 0.2, side * (half - 0.1));
    }
    b.at(to, 0, 0, Math.PI / 2, () => {
      for (const side of [-1, 1]) lantern(b, side * (half - 0.18), floor - 0.4, 0.06);
      banner(b, style.faction, 0, floor - 0.12, 0, 0.5, 0.5);
    });
    // Un fanion sur chaque terrasse.
    for (const [x, z, , side, height] of TERRACES) {
      const [px, pz] = [x + (x ? side * 0.72 : -side * 0.72), z + Math.sign(z) * side * (z ? 0.72 : 0) + (z ? 0 : side * 0.72)];
      b.cylinder('darkPlanks', [0.03, 0.045, 1.9, 6], px, height + 0.95, pz);
      pennant(b, px, height + 1.75, pz, cloth(style), 0.8);
    }
  });
  b.mark('gun', gun, GROUND + floor, 0, 0);
}

const build = (draw) => {
  const b = new Builder();
  draw(b);
  return b.build(SCALE);
};

/** Le canon des ports, seul : le jeu en pose un sur chaque repère `gun` et le tourne. Vers +X. */
function portCannon(b) {
  scan(b, 'cannon', 0, 0.02, 0, Math.PI / 2, 0.7);
  b.mark('muzzle', 0.62, 0.42, 0);
}

export const towerLevels = {
  port_cannon: () => build(portCannon),
  ...Object.fromEntries(Object.entries(STYLES).flatMap(([faction, style]) => [
    ...[0, 1, 2].map((i) => [`upgrade_tower_${i + 2}_${faction}`, () => build((b) => terrace(b, style, i))]),
    [`upgrade_tower_5_${faction}`, () => build((b) => gallery(b, style))],
  ])),
};

import { harpedCorners } from './hacienda.js';
import { arcade, doorAt, onWalls, windowAt } from './houses.js';
import { banner, cannon, cannonballs, flagpole, lantern } from './props.js';
import { coneRoof, dome, hipRoof } from './roofs.js';
import { fortPiece } from './scans.js';

/** Tour ronde du fort : son sol, sous les créneaux, et le rayon de son mur au ras de la porte. */
const FLOOR = 3.1;
const WALL = 1.4;
const FORT_TOWER = [0.19, 0.27, 0.19];

/** Un canon de la Tour, qui tire vraiment : un de plus à chaque niveau (`Balance.tower_cannons`). */
export function towerGun(b, x, y, z) {
  cannon(b, x, y, z);
  b.mark('gun', x + 0.4, y + 0.35, z);
}

/** Tour de pierre au niveau 0 : porte, bannières, canons et pavillon. */
function stoneTower(b, style, isArmed) {
  fortPiece(b, style, 'tower_round', 0, 0, 0, 0.3, FORT_TOWER);
  onWalls(b, WALL * 2, WALL * 2, (length, name) => {
    if (name === 'front' || name === 'right') {
      b.tilted([0, 0, 0], [-0.05, 0, 0], () => banner(b, style.faction, 0, 2.75, -0.02, 0.62, 1.35));
    }
    if (name !== 'front') return;
    // Porte et ses marches.
    b.picture('door', style.faction, 0.6, 1, 0, 0.62, 0.14);
    for (const side of [-1, 1]) b.box('paleStone', [0.13, 1.1, 0.24], side * 0.36, 0.6, 0.05);
    b.box('paleStone', [0.95, 0.16, 0.26], 0, 1.2, 0.05);
    for (let i = 0; i < 2; i++) b.box('paleStone', [0.9, 0.14, 0.3], 0, 0.02 + (1 - i) * 0.09, 0.27 + i * 0.22);
    lantern(b, 0.62, 0.98, 0.14);
  });
  if (isArmed) towerGun(b, 0.42, FLOOR, 0);
  b.rounds('guard', [[-0.4, FLOOR, 0.62, -Math.PI / 2], [0.05, FLOOR, 0.8, -Math.PI / 4]]);
  if (isArmed) cannonballs(b, -0.55, FLOOR, 0.1);
  if (style.faction !== 'french') {
    b.at(-0.3, FLOOR, -0.4, 0, () => flagpole(b, style.faction, 0, 0, 0, 3));
    return;
  }
  // Toit d'ardoise en poivrière, sur ses poteaux au-dessus des créneaux.
  for (let i = 0; i < 8; i++) {
    const angle = ((i + 0.5) / 8) * Math.PI * 2;
    b.cylinder('darkPlanks', [0.06, 0.07, 1.35, 6], Math.cos(angle) * 1.22, FLOOR + 0.85, Math.sin(angle) * 1.22);
  }
  coneRoof(b, style.roof, FLOOR + 1.5, 1.5, 2.1);
  flagpole(b, style.faction, 0, FLOOR + 3.3, 0, 1.9);
}

/** Échauguette blanche à coupole, accrochée à un angle. */
export function sentryBox(b, style, x, y, z, size = 1) {
  b.cylinder('ochrePlaster', [0.34 * size, 0.1 * size, 0.42 * size, 10], x, y - 0.2 * size, z);
  b.cylinder(style.wall, [0.34 * size, 0.34 * size, 0.8 * size, 10], x, y + 0.4 * size, z);
  for (let i = 0; i < 4; i++) {
    const angle = (i / 4) * Math.PI * 2 + 0.4;
    b.box('shadow', [0.03, 0.34 * size, 0.09], x + Math.cos(angle) * 0.34 * size, y + 0.45 * size, z + Math.sin(angle) * 0.34 * size, 0, -angle, 0);
  }
  b.cylinder('ochrePlaster', [0.4 * size, 0.4 * size, 0.07 * size, 10], x, y + 0.82 * size, z);
  dome(b, style.roof, x, y + 0.86 * size, z, 0.32 * size);
}

/** Tour carrée des Espagnols : murs blancs, échauguettes d'angle et belvédère de tuiles. */
function squareTower(b, style, isArmed) {
  const [side, half] = [2.3, 1.15];
  b.box('ochrePlaster', [side + 0.24, 0.5, side + 0.24], 0, 0.2, 0);
  b.box(style.wall, [side, FLOOR, side], 0, FLOOR / 2, 0);
  for (const [from, to] of [[0.46, 1.58], [1.72, FLOOR - 0.5]]) harpedCorners(b, side, side, from, to - from);
  for (const y of [1.65, FLOOR - 0.06]) b.box('ochrePlaster', [side + 0.12, 0.12, side + 0.12], 0, y, 0);
  onWalls(b, side, side, (length, name) => {
    if (name === 'front') {
      doorAt(b, style, 0, { w: 0.7, h: 1, isArched: true });
      banner(b, style.faction, 0, 2.92, 0.03, 0.62, 1.2);
    } else {
      windowAt(b, style, 0, 2.3, { w: 0.26, h: 0.46, hasShutters: false });
      if (name === 'right') windowAt(b, style, 0, 1.05, { w: 0.26, h: 0.4, hasShutters: false });
    }
    b.box(style.wall, [length + 0.1, 0.46, 0.16], 0, FLOOR + 0.2, -0.04);
    b.box('ochrePlaster', [length + 0.14, 0.07, 0.22], 0, FLOOR + 0.45, -0.04);
  });
  for (const x of [-1, 1]) for (const z of [-1, 1]) sentryBox(b, style, x * half, FLOOR - 0.02, z * half);
  // Belvédère ouvert, au centre de la terrasse.
  b.at(0, FLOOR, 0, 0, () => {
    onWalls(b, 1.3, 1.3, (length) => arcade(b, style, length, 1.25, 1));
    hipRoof(b, style, 1.3, 1.3, 1.28, { pitch: 0.5, over: 0.24 });
  });
  if (isArmed) towerGun(b, 0.78, FLOOR, 0);
  b.rounds('guard', [[-0.4, FLOOR, 0.88, -Math.PI / 2], [0.4, FLOOR, 0.88, -Math.PI / 4]]);
  flagpole(b, style.faction, 0, FLOOR + 1.8, 0, 2.1);
}

/** Corps de garde en planches, entre les pieds de la tour, et sa porte. */
function guardroom(b, style) {
  const [side, height] = [1.9, 1.62];
  b.box('darkPlanks', [side, height, side], 0, height / 2, 0);
  b.box('greyPlanks', [side + 0.3, 0.09, side + 0.3], 0, height, 0, 0.03, 0, 0.02);
  onWalls(b, side, side, (length, name) => {
    for (let i = 0; i < 9; i++) {
      const isLong = i % 3 === 1;
      b.box(isLong ? 'greyPlanks' : 'planks', [length / 9 - 0.02, height - (isLong ? 0.02 : 0.1), 0.04], ((i + 0.5) / 9 - 0.5) * length, height / 2, 0.01);
    }
    if (name === 'front') doorAt(b, style, 0, { w: 0.68, h: 1.08 });
    else windowAt(b, style, 0, 0.95, { w: 0.3, h: 0.34, hasShutters: false });
  });
}

/** Tour de guet sur pilotis, à l'échelle des pirates. */
function woodenTower(b, style, isArmed) {
  const top = 3.35;
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) {
      b.beam('darkPlanks', [x * 1.18, 0, z * 1.18], [x * 0.92, top + 1.35, z * 0.92], 0.16);
    }
  }
  for (const [low, high] of [[0.15, 1.7], [1.7, top - 0.1]]) {
    for (const turn of [0, 1, 2, 3]) {
      b.at(0, 0, 0, (turn * Math.PI) / 2, () => {
        const at = (side, y) => [side * (1.18 - (y / (top + 1.35)) * 0.26), y, 1.18 - (y / (top + 1.35)) * 0.26];
        // Rien ne barre la porte du corps de garde.
        if (turn || low > 1) {
          b.beam('greyPlanks', at(-1, low), at(1, high), 0.09);
          b.beam('greyPlanks', at(1, low), at(-1, high), 0.09);
        }
        b.beam('darkPlanks', at(-1, high), at(1, high), 0.12);
      });
    }
  }
  guardroom(b, style);
  b.box('greyPlanks', [2.7, 0.12, 2.7], 0, top, 0);
  onWalls(b, 2.6, 2.6, (length, name) => {
    for (const y of [0.3, 0.55]) b.box('darkPlanks', [length + 0.1, 0.08, 0.07], 0, top + y, -0.03, 0, 0, name === 'front' ? 0.015 : -0.01);
    for (let i = 0; i < 9; i++) b.box('greyPlanks', [0.22, 0.5, 0.04], ((i + 0.5) / 9 - 0.5) * length, top + 0.3, 0.02, 0, 0, i % 3 ? 0.03 : -0.05);
    if (name === 'front' || name === 'right') banner(b, 'pirate', 0, top + 0.55, 0.05, 0.62, 1.1);
  });
  b.at(0, top + 1.3, 0, 0, () => hipRoof(b, style, 2.3, 2.3, 0, { pitch: 0.42, over: 0.4 }));
  // Échelle.
  for (const side of [-1, 1]) b.beam('planks', [1.62, 0, side * 0.2 - 0.3], [1.2, top + 0.5, side * 0.2 - 0.3], 0.06);
  for (let i = 1; i < 11; i++) b.beam('planks', [1.62 - i * 0.036, i * 0.32, -0.5], [1.62 - i * 0.036, i * 0.32, -0.1], 0.045);
  lantern(b, 1.2, top + 0.9, 1.2);
  if (isArmed) towerGun(b, 0.75, top + 0.06, 0);
  b.rounds('guard', [[-0.7, top + 0.06, 0.85, -Math.PI / 2], [0.5, top + 0.06, 0.85, -Math.PI / 4]]);
  flagpole(b, 'pirate', 0, top + 2.1, 0, 2.6);
}

/** `isArmed` : la Tour à bâtir a son canon ; la vigie d'un port n'en a pas, car elle ne tire pas. */
export function tower(b, style, isArmed = true) {
  const draw = { pirate: woodenTower, spanish: squareTower }[style.faction] ?? stoneTower;
  draw(b, style, isArmed);
}

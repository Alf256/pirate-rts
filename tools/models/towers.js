import { onWalls } from './houses.js';
import { banner, cannon, cannonballs, flagpole, lantern } from './props.js';
import { hipRoof } from './roofs.js';
import { fortPiece } from './scans.js';

/** Tour ronde du fort : son sol, sous les créneaux, et le rayon de son mur au ras de la porte. */
const FLOOR = 3.1;
const WALL = 1.4;
const FORT_TOWER = [0.19, 0.27, 0.19];

/** Tour de pierre au niveau 0 : porte, bannières, canons et pavillon. */
export function stoneTower(b, style) {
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
  for (const z of [-0.42, 0.42]) cannon(b, 0.42, FLOOR, z);
  b.mark('stand_guard', -0.35, FLOOR, 0.62, -Math.PI / 2);
  cannonballs(b, -0.55, FLOOR, 0.1);
  b.at(-0.3, FLOOR, -0.4, 0, () => flagpole(b, style.faction, 0, 0, 0, 3));
}

/** Tour de guet sur pilotis, à l'échelle des pirates. */
export function woodenTower(b, style) {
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
        b.beam('greyPlanks', at(-1, low), at(1, high), 0.09);
        b.beam('greyPlanks', at(1, low), at(-1, high), 0.09);
        b.beam('darkPlanks', at(-1, high), at(1, high), 0.12);
      });
    }
  }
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
  for (const z of [-0.45, 0.45]) cannon(b, 0.75, top + 0.06, z);
  b.mark('stand_guard', -0.1, top + 0.06, 0.8, -Math.PI / 2);
  flagpole(b, 'pirate', 0, top + 2.1, 0, 2.6);
}

export function tower(b, style) {
  if (style.faction === 'pirate') woodenTower(b, style);
  else stoneTower(b, style);
}

import { onWalls } from './houses.js';
import { banner, cannon, cannonballs, flagpole, lantern } from './props.js';
import { hipRoof } from './roofs.js';

const HEIGHT = 3.6;

function squareBody(b, style, radius) {
  const tile = style.tower;
  // Fruit du mur : la base est plus large que le sommet.
  const levels = [[radius * 1.22, 0], [radius * 1.08, 1.1], [radius, HEIGHT]];
  for (let i = 0; i < 2; i++) {
    const [[low, from], [high, to]] = [levels[i], levels[i + 1]];
    for (const [a, c] of [[0, 1], [1, 0], [0, -1], [-1, 0]]) {
      const [ax, cz] = [c, -a];
      const at = (side, reach, y) => [a * reach + ax * side * reach, y, c * reach + cz * side * reach];
      b.sheet(tile, [at(-1, low, from), at(1, low, from), at(1, high, to), at(-1, high, to)]);
    }
  }
  for (const [y, reach] of [[1.1, 1.13], [HEIGHT - 0.42, 1.06]]) {
    b.box(tile, [radius * 2 * reach, 0.1, radius * 2 * reach], 0, y, 0);
  }
}

function roundBody(b, style, radius) {
  const tile = style.tower;
  b.cylinder(tile, [radius * 1.08, radius * 1.26, 1.1, 16], 0, 0.55, 0);
  b.cylinder(tile, [radius, radius * 1.08, HEIGHT - 1.1, 16], 0, (HEIGHT + 1.1) / 2, 0);
  for (const [y, reach] of [[1.1, 1.14], [HEIGHT - 0.42, 1.06]]) {
    b.cylinder(tile, [radius * reach, radius * reach, 0.1, 16], 0, y, 0);
  }
}

/** Parapet en encorbellement et ses créneaux. */
function crown(b, tile, radius, isSquare) {
  const reach = radius * 1.17;
  const y = HEIGHT;
  if (isSquare) {
    b.box(tile, [reach * 2, 0.24, reach * 2], 0, y, 0);
    onWalls(b, reach * 2, reach * 2, (length) => {
      for (let i = 0; i < 7; i++) b.box(tile, [0.13, 0.26, 0.26], ((i + 0.5) / 7 - 0.5) * (length - 0.2), y - 0.24, -0.1);
      b.box(tile, [length, 0.24, 0.24], 0, y + 0.22, -0.12);
      for (let i = 0; i < 4; i++) {
        const x = (i / 3 - 0.5) * (length - 0.42);
        b.box(tile, [0.42, 0.3, 0.25], x, y + 0.48, -0.12);
        b.box(tile, [0.47, 0.07, 0.31], x, y + 0.65, -0.12);
      }
    });
    return;
  }
  b.cylinder(tile, [reach, reach * 0.96, 0.24, 16], 0, y, 0);
  for (let i = 0; i < 16; i++) {
    b.at(0, 0, 0, ((i + 0.5) / 16) * Math.PI * 2, () => {
      b.box(tile, [0.14, 0.26, 0.26], 0, y - 0.24, reach - 0.1);
      b.box(tile, [reach * 0.42, 0.24, 0.22], 0, y + 0.22, reach - 0.12);
      if (i % 2) return;
      b.box(tile, [0.44, 0.3, 0.24], 0, y + 0.48, reach - 0.12);
      b.box(tile, [0.5, 0.07, 0.3], 0, y + 0.65, reach - 0.12);
    });
  }
}

/** Tour de pierre au niveau 0 : meurtrières, bannières, canons et pavillon. */
export function stoneTower(b, style, isSquare) {
  const radius = 1.15;
  (isSquare ? squareBody : roundBody)(b, style, radius);
  crown(b, style.tower, radius, isSquare);
  b.box('planks', [radius * 1.9, 0.05, radius * 1.9], 0, HEIGHT + 0.13, 0, 0, isSquare ? 0 : Math.PI / 4);
  onWalls(b, radius * 2, radius * 2, (length, name) => {
    for (const x of isSquare ? [-0.55, 0.55] : [0]) {
      b.box('paleStone', [0.26, 0.56, 0.1], x, 1.62, 0.04);
      b.box('shadow', [0.09, 0.44, 0.02], x, 1.62, 0.095);
    }
    if (name === 'front' || name === 'right') {
      b.tilted([0, 0, 0], [-0.035, 0, 0], () => banner(b, style.faction, 0, 3.18, 0.1, 0.62, 1.35));
    }
    if (name !== 'front') return;
    // Porte et ses marches.
    b.picture('door', style.faction, 0.6, 1, 0, 0.62, 0.27);
    for (const side of [-1, 1]) b.box('paleStone', [0.13, 1.1, 0.2], side * 0.36, 0.6, 0.2);
    b.box('paleStone', [0.95, 0.16, 0.22], 0, 1.2, 0.2);
    for (let i = 0; i < 2; i++) b.box('paleStone', [0.9, 0.14, 0.3], 0, 0.02 + (1 - i) * 0.09, 0.4 + i * 0.22);
    lantern(b, 0.62, 0.98, 0.26);
  });
  for (const z of [-0.5, 0.5]) cannon(b, 0.62, HEIGHT + 0.16, z);
  b.mark('stand_guard', -0.1, HEIGHT + 0.16, 0.72, -Math.PI / 2);
  cannonballs(b, -0.5, HEIGHT + 0.16, 0.5);
  b.at(-0.25, HEIGHT + 0.12, -0.1, 0, () => flagpole(b, style.faction, 0, 0, 0, 3));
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
  else stoneTower(b, style, style.faction !== 'french');
}

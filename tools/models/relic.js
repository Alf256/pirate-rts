import { Builder } from './builder.js';
import { SCALE } from './ports.js';
import { rocks, shrub } from './props.js';
import { scan } from './scans.js';

/** Oratoire en ruine au fond de l'île : la relique est dans le coffre, au pied de la croix. */
function shrine() {
  const b = new Builder();
  // Deux marches usées et un pan de mur qui tient encore.
  b.box('paleStone', [2.6, 0.22, 2], 0, 0.02, 0);
  b.box('paving', [2, 0.2, 1.5], -0.1, 0.2, 0);
  for (const [z, height] of [[-0.72, 1.15], [-0.36, 1.5], [0, 1.75], [0.36, 1.2], [0.72, 0.6]]) {
    b.box('stone', [0.36, height, 0.37], -0.85, 0.3 + height / 2, z, 0, z * 0.05);
  }
  b.box('paleStone', [0.46, 0.1, 0.8], -0.85, 1.95, -0.18, 0, 0, 0.06);
  // Croix de bois, un peu penchée.
  b.at(-0.5, 0.3, 0, 0.05, () => {
    b.box('darkPlanks', [0.12, 1.9, 0.12], 0, 0.95, 0, 0.04);
    b.box('darkPlanks', [0.11, 0.12, 0.9], 0.02, 1.42, 0.05, 0.04);
  });
  scan(b, 'chest', 0.25, 0.3, 0, Math.PI / 2, 0.8);
  for (const [x, z, size] of [[0.75, 0.55, 0.05], [0.78, 0.42, 0.04], [0.72, -0.55, 0.05]]) {
    b.cylinder('plaster', [size, size, 0.22, 8], x, 0.41, z);
  }
  rocks(b, [[1.35, 0, -0.95, 0.32], [-1.3, 0, 1, 0.38], [1.5, 0, 0.8, 0.22], [-1.55, 0, -0.7, 0.26]]);
  shrub(b, -1.35, 0, -1.2, 0.5, 5, true);
  shrub(b, 1.1, 0, 1.25, 0.4, 9, true);
  return b.build(SCALE);
}

export const relics = { relic_shrine: shrine };

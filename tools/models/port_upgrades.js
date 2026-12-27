import { Builder } from './builder.js';
import { house, STYLES } from './houses.js';
import { GROUND, SCALE } from './ports.js';
import {
  barrel, cannon, cannonballs, crate, lampPost, lantern, rowboat, sacks,
} from './props.js';
import { dome } from './roofs.js';
import { cone, mast, pennant } from './upgrade_parts.js';

/** Détails ajoutés à un port aux niveaux 2 à 5, à la hauteur de son quai. */
const Y = GROUND + 0.02;

/** Second appontement, avec son mât et ses marchandises. */
function portSecond() {
  const b = new Builder();
  b.at(3.3, GROUND, 5, 0, () => {
    b.box('planks', [3.4, 0.14, 1.7], 0, -0.1, 0);
    for (const x of [-1.4, 0, 1.4]) for (const z of [-0.75, 0.75]) b.cylinder('darkPlanks', [0.12, 0.14, 3.4, 7], x, -1.5, z);
    mast(b, 1.45, 0, 0.6, 4.2, 'yellowCloth');
    crate(b, 0.3, 0, 0.35, 0.6, 0.2);
    crate(b, -0.4, 0, 0.4, 0.55, 0.5);
    crate(b, 0, 0.6, 0.35, 0.45, 0.1);
    barrel(b, 0.8, 0, -0.45);
    barrel(b, 1.15, 0, -0.2);
  });
  lampPost(b, 4.8, GROUND, 4.4, 0.4);
  rowboat(b, 3.3, 0.12, 6.5, 0.1);
  return b;
}

/** Phare de pierre au bout du quai. */
function portThird() {
  const b = new Builder();
  b.at(3.5, 0, -5, 0, () => {
    b.cylinder('stone', [1.5, 1.8, 4.4, 10], 0, -0.4, 0);
    b.cylinder('paleStone', [1.55, 1.55, 0.18, 10], 0, 1.85, 0);
    b.cylinder('paleStone', [0.68, 1.05, 5, 12], 0, 4.4, 0);
    b.cylinder('terracotta', [0.81, 0.9, 1.1, 12], 0, 4.7, 0);
    b.cylinder('stone', [1, 0.78, 0.25, 12], 0, 7, 0);
    b.cylinder('glow', [0.42, 0.42, 0.8, 8], 0, 7.5, 0);
    for (let i = 0; i < 6; i++) b.cylinder('iron', [0.04, 0.04, 0.85, 5], Math.cos(i * 1.047) * 0.62, 7.5, Math.sin(i * 1.047) * 0.62);
    b.cylinder('terracotta', [0.06, 0.85, 0.7, 10], 0, 8.25, 0);
    lantern(b, 0, 2.6, 1.05);
  });
  b.box('greyPlanks', [2, 0.12, 0.8], 2.1, GROUND + 0.04, -4.8);
  return b;
}

/** Tour de l'horloge, simple tour de guet sans cadran chez les pirates, qui monte entre les logis et la grange, et les ballots de la douane. */
function portFourth(b, style) {
  const [side, tall, storeys] = [1.45, 1.3, 4];
  const top = tall * storeys + 0.16;
  b.at(-3.15, GROUND, 4.85, 0, () => {
    house(b, style, { w: side, d: side, storeys, tall, hasDoor: false, isPlain: true, roof: 'flat' });
    // Un cadran sur chaque face.
    for (let face = 0; face < 4 && style.faction !== 'pirate'; face++) {
      b.at(0, 0, 0, (face * Math.PI) / 2, () => b.at(0, top - 0.62, side / 2 + style.grow * 3, 0, () => {
        b.cylinder('paleStone', [0.5, 0.5, 0.08, 18], 0, 0, 0.02, Math.PI / 2);
        b.cylinder('pale', [0.42, 0.42, 0.08, 18], 0, 0, 0.05, Math.PI / 2);
        b.beam('coal', [0, 0, 0.11], [0, 0.32, 0.11], 0.05);
        b.beam('coal', [0, 0, 0.11], [0.2, 0.07, 0.11], 0.05);
      }));
    }
    const width = side / 2 + style.grow * 3 + 0.12;
    if (style.faction === 'spanish') dome(b, style.roof, 0, top + 0.12, 0, width);
    else cone(b, style.roof, 0, top + 0.1, 0, width * 1.25, 1.9, 8);
    b.cylinder('darkPlanks', [0.03, 0.04, 1.3, 5], 0, top + 2.3, 0);
    pennant(b, 0, top + 2.8, 0, 'yellowCloth', 1.1);
  });
  for (const [x, up, z, size] of [[-2.9, 0, 0.35, 0.6], [-2.35, 0, 0.75, 0.55], [-2.7, 0.6, 0.5, 0.46]]) crate(b, x, Y + up, z, size, x);
  sacks(b, 0.1, Y, 1.9, 0.4);
}

/** Batterie en demi-lune au pied du phare du quai, et le grand mât du port. */
function portFifth(b) {
  b.at(3.5, 0, -5, 0, () => {
    b.cylinder('stone', [2.35, 2.6, 4, 18], 0, GROUND - 1.75, 0);
    b.cylinder('paleStone', [2.48, 2.4, 0.2, 18], 0, GROUND + 0.2, 0);
    b.cylinder('paving', [2.25, 2.25, 0.06, 18], 0, GROUND + 0.3, 0);
    for (let i = 0; i < 14; i++) {
      const turn = (i / 14) * Math.PI * 2;
      // Le passage reste ouvert du côté du quai.
      if (Math.cos(turn) < -0.75) continue;
      b.box('paleStone', [0.3, 0.46, 0.6], Math.cos(turn) * 2.28, GROUND + 0.55, Math.sin(turn) * 2.28, 0, -turn);
    }
    for (const turn of [-1.12, -0.45, 0.22, 0.9, 1.57]) cannon(b, Math.cos(turn) * 1.75, GROUND + 0.33, Math.sin(turn) * 1.75, -turn);
  });
  for (const z of [-5.35, -4.75]) cannonballs(b, 0.8, Y, z);
  mast(b, 1.15, GROUND, -1.9, 7, 'redCloth');
  pennant(b, 1.15, GROUND + 6.8, -1.9, 'yellowCloth', 1.4);
}

/** Seule la tour de l'horloge change d'une civilisation à l'autre. */
const drawn = (draw, style) => () => {
  const b = new Builder();
  draw(b, style);
  return b.build(SCALE);
};
export const portUpgrades = {
  upgrade_port_2: () => portSecond().build(SCALE),
  upgrade_port_3: () => portThird().build(SCALE),
  ...Object.fromEntries(Object.entries(STYLES).map(([faction, style]) => [`upgrade_port_4_${faction}`, drawn(portFourth, style)])),
  upgrade_port_5: drawn(portFifth),
};

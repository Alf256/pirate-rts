import { Builder } from './builder.js';
import {
  firstLighter, numbered, secondBerth, secondLighter, thirdBerth,
} from './port_bustle.js';
import { house, STYLES } from './houses.js';
import { GROUND, SCALE } from './ports.js';
import {
  barrel, crate, lampPost, rowboat,
} from './props.js';
import { gunTower } from './rampart.js';
import { dome } from './roofs.js';
import { cone, mast, pennant } from './upgrade_parts.js';

/** Détails ajoutés à un port aux niveaux 2 à 5, à la hauteur de son quai. */
const Y = GROUND + 0.02;

/** Second appontement, avec son mât et ses marchandises. */
function portSecond(b) {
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
  secondBerth(b);
}

/** Petite tour à canon au coin du quai : le port tire de là. */
function portThird(b, style) {
  b.at(0.7, 0, -4.75, 0, () => gunTower(b, style));
  firstLighter(b);
}

/** Tour de l'horloge, simple tour de guet sans cadran chez les pirates, qui monte entre les logis et la grange, et les ballots de la douane. */
function portFourth(b, style) {
  const [side, tall, storeys] = [1.45, 1.3, 4];
  const top = tall * storeys + 0.16;
  b.paving = GROUND;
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
  thirdBerth(b);
}

/** Le grand mât du port. */
function portFifth(b) {
  mast(b, 1.15, GROUND, -1.9, 7, 'redCloth');
  pennant(b, 1.15, GROUND + 6.8, -1.9, 'yellowCloth', 1.4);
  secondLighter(b);
}

/** Ces deux tours changent d'une civilisation à l'autre. */
const drawn = (level, draw, style) => () => {
  const b = new Builder();
  numbered(b, level);
  draw(b, style);
  return b.build(SCALE);
};
export const portUpgrades = {
  upgrade_port_2: drawn(2, portSecond),
  ...Object.fromEntries(Object.entries(STYLES).flatMap(([faction, style]) => [
    [`upgrade_port_3_${faction}`, drawn(3, portThird, style)],
    [`upgrade_port_4_${faction}`, drawn(4, portFourth, style)],
  ])),
  upgrade_port_5: drawn(5, portFifth),
};

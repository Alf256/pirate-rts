import { HOUSES as BAKEHOUSES, OVENS } from './bakeries.js';
import { SIZES } from './farm_mills.js';
import { GROUND, SCALE } from './ports.js';
import { layered, scaffold, supplies } from './worksite_parts.js';

/**
 * Échafaudages et matériaux autour de ce que l'on améliore (`UpgradeWorks`), dans le repère de
 * chaque modèle. Les bâtiments et les autres extensions reprennent ceux de leur chantier
 * (`worksites.js`, `extension_sites.js`) : ceux-ci s'ajustent au niveau, ou n'ont pas de chantier.
 */

/** Maison d'une exploitation de chaque niveau (`farmhouses.js`) : milieu, largeur, profondeur, hauteur. */
const HOUSES = [
  { at: [0.7, -0.2], w: 1.95, d: 1.5, tall: 1.2 },
  { at: [0.8, -0.5], w: 2.7, d: 1.75, tall: 1.6 },
  { at: [0.75, -0.75], w: 3.4, d: 1.9, tall: 1.9 },
  { at: [0.6, -1.15], w: 3.5, d: 2, tall: 2.7 },
];

/** Devant la façade, et sur le côté qui ne sert à rien d'autre. */
function houseWorks({ at: [x, z], w, d, tall }) {
  const on = (b, draw) => b.at(x, 0, z, 0, draw);
  return layered({
    '1_4': (b) => on(b, () => supplies(b, -w / 2 - 0.35, 0, d / 2 + 0.5, Math.PI / 2)),
    '2_4': (b) => on(b, () => {
      b.at(0, 0, d / 2 + 0.12, 0, () => scaffold(b, w, tall, { reach: 0.6 }));
      b.at(w / 2 + 0.12, 0, 0, Math.PI / 2, () => scaffold(b, d, tall, { hasLadder: false }));
    }),
  }, SCALE);
}

/** De chaque côté du moulin, hors du chemin des ailes ; plus loin autour d'un balcon. */
function millWorks(level) {
  const { height, radius } = SIZES[level - 1];
  const out = radius + (level >= 3 ? 0.34 : 0.04);
  // Un appentis occupe un côté au quatrième niveau.
  const sides = level >= 4 ? [1] : [-1, 1];
  return layered({
    '1_4': (b) => supplies(b, 0.1, 0, -radius - 1.05),
    '2_4': (b) => {
      for (const side of sides) {
        b.at(0, 0, -0.12, (side * Math.PI) / 2, () => b.at(0, 0, out, 0, () => scaffold(b, radius * 1.7, height - 0.3, { hasLadder: side > 0, reach: 0.42 })));
      }
    },
  }, SCALE);
}

/** Autour de la tour du four, puis de la maison. */
function bakeryWorks(level) {
  const { x, z, radius, tall: high } = OVENS[level - 1];
  const house = BAKEHOUSES[level - 1];
  return layered({
    '1_4': (b) => supplies(b, -1.6, 0, 1.25),
    '2_4': (b) => {
      b.at(x + radius, 0, z, Math.PI / 2, () => scaffold(b, radius * 2, high, { hasLadder: !house, reach: 0.4 }));
      if (!house) return;
      const tall = house.tall + 0.1;
      b.at(house.x, 0, house.z + house.d / 2 + 0.1, 0, () => scaffold(b, house.w, tall, { reach: 0.95 }));
      b.at(house.x - house.w / 2 - 0.1, 0, house.z, -Math.PI / 2, () => scaffold(b, house.d, tall, { hasLadder: false, reach: 0.42 }));
    },
  }, SCALE);
}

/** Autour de la tour, au même endroit dans tous les camps, à tous les niveaux. */
function portWorks() {
  return layered({
    '1_4': (b) => supplies(b, -2.2, GROUND, -4.6, Math.PI / 2),
    '2_4': (b) => b.at(-4.1, GROUND, -4, 0, () => {
      for (const turn of [-Math.PI / 2, Math.PI]) {
        b.at(0, 0, 0, turn, () => b.at(0, 0, 1.42, 0, () => scaffold(b, 2.6, 3.1, { hasLadder: turn < 0, reach: 0.5 })));
      }
      b.at(1.42, 0, 0, Math.PI / 2, () => scaffold(b, 2.6, 3.1, { reach: 0.5 }));
    }),
  }, SCALE);
}

export const upgradeWorks = {
  works_port: portWorks,
  ...Object.fromEntries(HOUSES.map((house, i) => [`works_farmhouse_${i + 1}`, () => houseWorks(house)])),
  ...Object.fromEntries([1, 2, 3, 4].map((level) => [`works_bakery_${level}`, () => bakeryWorks(level)])),
  ...Object.fromEntries([1, 2, 3, 4].map((level) => [`works_farm_mill_${level}`, () => millWorks(level)])),
};

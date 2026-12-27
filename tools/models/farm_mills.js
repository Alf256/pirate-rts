import * as THREE from 'three';
import { Builder } from './builder.js';
import { STYLES } from './houses.js';
import { SCALE } from './ports.js';
import { sacks } from './props.js';
import { cone } from './upgrade_parts.js';

/**
 * Moulin à vent d'une ferme, derrière sa grange : tour de pierre et ardoise chez les Français,
 * tour blanche et tuiles chez les Espagnols, cage de planches sur un pivot chez les Pirates.
 * `town_life.gd` accroche les ailes au repère `vane` et les fait tourner.
 */

/** Le pied de la tour, dans le repère de la maison. */
const PLACE = [-3.4, -3.0];
/** Une ferme, puis une grande ferme et un manoir : du sol au toit, et rayon du pied. */
const SIZES = [{ height: 5.3, radius: 0.8 }, { height: 6.4, radius: 0.92 }];
/** Rayon des ailes. */
const SPAN = 1.5;

/** Petite fenêtre sombre et son cadre, sur la face +Z. */
function slit(b, frame, y, z) {
  b.box(frame, [0.3, 0.38, 0.06], 0, y, z);
  b.box('shadow', [0.18, 0.26, 0.08], 0, y, z + 0.01);
}

/** Tour ronde, qui se resserre vers le haut. */
function roundTower(b, style, { height, radius }) {
  const top = radius * 0.78;
  const isSpanish = style.faction === 'spanish';
  b.cylinder('stone', [radius * 1.02, radius * 1.08, 1, 14], 0, 0.02, 0);
  b.cylinder(style.wall, [top, radius, height, 14], 0, height / 2, 0);
  b.cylinder(isSpanish ? 'ochrePlaster' : 'stone', [top * 1.09, top * 1.09, 0.12, 14], 0, height - 0.1, 0);
  // La porte du meunier, puis un jour à chaque étage.
  b.box(style.frame, [0.56, 1, 0.16], 0, 0.5, radius * 0.95);
  b.box('planks', [0.42, 0.88, 0.18], 0, 0.44, radius * 0.96);
  for (let y = 1.5; y < height - 0.9; y += 0.9) slit(b, style.frame, y, radius - (radius - top) * (y / height) - 0.02);
  cone(b, style.roof, 0, height, 0, top * 1.24, height * 0.24, 14);
}

/** Cage de planches sur son pivot : quatre jambes, une échelle et un toit de chaume. */
function postMill(b, { height, radius }) {
  const floor = height * 0.42;
  const side = radius * 1.4;
  b.cylinder('darkPlanks', [0.13, 0.17, floor + 0.4, 8], 0, floor / 2 - 0.1, 0);
  for (const [x, z] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    b.beam('darkPlanks', [x * radius, -0.2, z * radius], [x * 0.1, floor, z * 0.1], 0.12);
  }
  b.box('greyPlanks', [side, height - floor, side], 0, (height + floor) / 2, 0);
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) b.box('darkPlanks', [0.1, height - floor + 0.06, 0.1], (x * side) / 2, (height + floor) / 2, (z * side) / 2);
  }
  b.box('planks', [side * 0.5, 0.34, 0.05], -side * 0.16, floor + 0.55, side / 2 + 0.02, 0, 0, 0.12);
  b.box('darkPlanks', [side + 0.12, 0.1, side + 0.12], 0, floor, 0);
  cone(b, 'thatch', 0, height, 0, side * 0.82, height * 0.2, 8);
  for (const x of [-0.16, 0.16]) b.beam('planks', [x + 0.5, -0.1, side / 2 + 0.75], [x + 0.2, floor, side / 2], 0.05);
  for (let i = 1; i < 6; i++) {
    b.box('planks', [0.34, 0.04, 0.05], 0.5 - i * 0.05, (floor * i) / 6, side / 2 + 0.75 - (i * 0.75) / 6);
  }
}

function mill(b, style, size) {
  const { height, radius } = size;
  const isPirate = style.faction === 'pirate';
  b.at(PLACE[0], 0, PLACE[1], 0, () => {
    if (isPirate) postMill(b, size);
    else roundTower(b, style, size);
    const hub = height - 0.32;
    const front = isPirate ? radius * 1.05 : radius * 0.8;
    b.cylinder('darkPlanks', [0.09, 0.09, 0.5, 8], 0, hub, front + 0.02, Math.PI / 2);
    b.mark(`vane_${SIZES.indexOf(size) + 1}`, 0, hub, front + 0.26);
    sacks(b, radius + 0.35, 0, 0.45, 0.4);
  });
}

/** Quatre ailes et leur moyeu, l'arbre vers +Z : un bras, son treillis et sa toile, rapiécée chez les Pirates. */
function sails(b, cloth, isRagged) {
  b.cylinder('darkPlanks', [0.13, 0.13, 0.2, 8], 0, 0, 0, Math.PI / 2);
  b.add('iron', new THREE.SphereGeometry(0.09, 7, 5), 0, 0, 0.12);
  for (let arm = 0; arm < 4; arm++) {
    b.at(0, 0, 0, 0, () => {
      const spin = (arm * Math.PI) / 2;
      const spot = (out, aside, depth = 0) => [
        Math.cos(spin) * out - Math.sin(spin) * aside, Math.sin(spin) * out + Math.cos(spin) * aside, depth,
      ];
      b.beam('darkPlanks', spot(0, 0), spot(SPAN, 0), 0.075);
      const width = 0.42;
      const [start, end] = [0.38, SPAN - 0.04];
      b.beam('planks', spot(start, width), spot(end, width), 0.035);
      for (let i = 0; i <= 5; i++) {
        const out = start + ((end - start) * i) / 5;
        b.beam('planks', spot(out, -0.06), spot(out, width), 0.035);
      }
      const reach = isRagged && arm % 2 ? 0.7 : 0.97;
      const corners = [
        spot(start + 0.03, 0.03, 0.035), spot(start + (end - start) * reach, 0.03, 0.035),
        spot(start + (end - start) * (isRagged ? reach - 0.14 : reach), width - 0.02, 0.05), spot(start + 0.03, width - 0.02, 0.05),
      ];
      const tile = isRagged && arm % 2 ? 'redCloth' : cloth;
      b.sheet(tile, corners);
      b.sheet(tile, [...corners].reverse());
    });
  }
}

const built = (draw) => () => {
  const b = new Builder();
  draw(b);
  return b.build(SCALE);
};

export const farmMills = {
  ...Object.fromEntries(['french', 'spanish', 'pirate'].flatMap((faction) => SIZES.map((size, i) => [
    `farm_mill_${faction}_${i + 1}`, built((b) => mill(b, STYLES[faction], size)),
  ]))),
  farm_mill_sails: built((b) => sails(b, 'whiteCloth', false)),
  farm_mill_sails_pirate: built((b) => sails(b, 'whiteCloth', true)),
};

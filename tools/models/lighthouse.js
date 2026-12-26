import * as THREE from 'three';
import { GROUND } from './courts.js';
import { arcade, doorAt, house, onWalls, windowAt } from './houses.js';
import { banner, barrel, coil, crate, flagpole, planksPile, rocks } from './props.js';
import { coneRoof, dome } from './roofs.js';
import { random } from './shared.js';

/**
 * Phares de pierre : tour ronde blanche et ardoise des Français, tour carrée à crépi blanc des
 * Espagnols, et la maison du gardien contre elle. Plus la lanterne du feu de port.
 */

const Y = GROUND + 0.02;
const TOWARDS_SEA = Math.PI / 2;
/** Cour, et pied de la tour dans cette cour. */
export const LIGHTHOUSE_DECK = [4.5, 5];
const TOWER = [-0.45, GROUND, -0.95];
/** Sol de la galerie, au-dessus du pied. */
const GALLERY = 6.1;

/** Repère de la tour : sa porte vers la mer, en +Z. */
export function lighthouseAt(b, draw) {
  b.at(...TOWER, TOWARDS_SEA, draw);
}

/** Garde-corps de fer autour d'une galerie, rond ou carré selon le nombre de côtés. */
function railing(b, y, radius, sides, spin = 0) {
  const at = (i, up) => {
    const angle = spin + (i / sides) * Math.PI * 2;
    return [Math.sin(angle) * radius, y + up, Math.cos(angle) * radius];
  };
  const posts = sides > 4 ? 1 : 5;
  for (let i = 0; i < sides; i++) {
    for (const up of [0.24, 0.44]) b.beam('iron', at(i, up), at(i + 1, up), up > 0.3 ? 0.055 : 0.03);
    for (let k = 0; k < posts; k++) {
      const [from, to] = [at(i, 0), at(i + 1, 0)];
      const [x, , z] = from.map((value, axis) => value + ((to[axis] - value) * k) / posts);
      b.cylinder('iron', [0.022, 0.028, 0.46, 5], x, y + 0.23, z);
    }
  }
}

/** Le grand feu : un bassin de fer, ses braises, et les repères que le jeu allume. */
function fireBowl(b, y) {
  b.cylinder('iron', [0.4, 0.22, 0.3, 10], 0, y + 0.15, 0);
  b.cylinder('glow', [0.34, 0.34, 0.06, 10], 0, y + 0.3, 0);
  for (const [x, z, turn] of [[-0.12, 0, 0.5], [0.1, 0.06, 2], [0, -0.1, 3.4]]) {
    b.cylinder('darkPlanks', [0.05, 0.05, 0.5, 5], x, y + 0.36, z, 0, turn, Math.PI / 2 + 0.25);
  }
  b.mark('fire', 0, y + 0.3, 0);
  b.mark('smoke', 0, y + 2.6, 0);
}

/** Tour ronde qui s'affine, ceinte de bandeaux, et sa lanterne sous un toit pointu. */
function roundTower(b, style) {
  const [low, high] = [1.14, 0.8];
  const radius = (y) => low + (high - low) * (y / GALLERY);
  b.cylinder('stone', [1.24, 1.36, 0.5, 20], 0, 0.2, 0);
  b.cylinder('pale', [1.2, 1.27, 0.1, 20], 0, 0.49, 0);
  // Blanchie à la chaux chez les Français, quelques pierres à nu.
  const shaft = style.faction === 'french' ? 'whitePlaster' : style.tower;
  b.cylinder(shaft, [high, radius(0.5), GALLERY - 0.5, 20], 0, (GALLERY + 0.5) / 2, 0);
  const { range } = random(83);
  for (let i = 0; i < 34; i++) {
    const [angle, y] = [range(0, Math.PI * 2), range(0.8, GALLERY - 0.6)];
    b.at(0, 0, 0, angle, () => b.box('paleStone', [range(0.2, 0.36), range(0.12, 0.17), 0.06], 0, y, radius(y) - 0.012, -0.055));
  }
  for (const y of [2.25, 4.05]) b.cylinder('pale', [radius(y) + 0.06, radius(y) + 0.08, 0.14, 20], 0, y, 0);
  // Fenêtres de l'escalier, vers la mer et vers le joueur.
  for (const [turn, heights] of [[0, [1.75, 3.1, 4.8]], [Math.PI / 2, [1.3, 3.5, 5.1]], [-Math.PI / 2, [1.3, 3.5, 5.1]]]) {
    for (const y of heights) {
      b.at(0, 0, 0, turn, () => b.tilted([0, y, radius(y)], [-0.055, 0, 0], () => windowAt(b, style, 0, 0, { w: 0.26, h: 0.44, hasShutters: false })));
    }
  }
  b.at(0, 0, radius(0.5) - 0.04, 0, () => b.at(0, 0.02, 0.1, 0, () => doorAt(b, style, 0, { w: 0.54, h: 0.96, isArched: true })));
  // Encorbellement et galerie.
  for (let i = 0; i < 14; i++) {
    const angle = (i / 14) * Math.PI * 2;
    b.at(0, 0, 0, angle, () => b.beam('pale', [0, GALLERY - 0.42, 0.78], [0, GALLERY - 0.02, 1.12], 0.12));
  }
  b.cylinder('pale', [1.28, 1.2, 0.14, 20], 0, GALLERY, 0);
  railing(b, GALLERY + 0.07, 1.2, 14);
  // Lanterne : un muret, des montants de fer ouverts au vent, un toit d'ardoise.
  const floor = GALLERY + 0.07;
  b.cylinder(shaft, [0.7, 0.74, 0.3, 16], 0, floor + 0.15, 0);
  b.cylinder('pale', [0.76, 0.76, 0.07, 16], 0, floor + 0.32, 0);
  fireBowl(b, floor + 0.3);
  for (let i = 0; i < 8; i++) {
    const angle = ((i + 0.5) / 8) * Math.PI * 2;
    b.cylinder('iron', [0.035, 0.04, 1.35, 6], Math.sin(angle) * 0.68, floor + 1, Math.cos(angle) * 0.68);
  }
  b.cylinder('iron', [0.74, 0.74, 0.08, 16], 0, floor + 1.68, 0);
  coneRoof(b, style.roof, floor + 1.74, 0.84, 1.05);
  // Girouette au-dessus du toit.
  b.box('gold', [0.5, 0.16, 0.02], 0.12, floor + 3.12, 0);
}

/** Tour carrée à trois étages en retrait, chaînes d'ocre, beffroi ouvert et coupole. */
function squareTower(b, style) {
  const storeys = [[2.3, 0, 2.5], [2, 2.5, 4.6], [1.72, 4.6, GALLERY]];
  b.box('paleStone', [2.54, 0.4, 2.54], 0, 0.12, 0);
  for (const [side, from, to] of storeys) {
    const height = to - from;
    b.box(style.tower, [side, height, side], 0, from + height / 2, 0);
    for (const x of [-1, 1]) {
      for (const z of [-1, 1]) {
        for (let y = from + 0.42; y + 0.12 < to; y += 0.42) {
          const wide = Math.round(y / 0.42) % 2 ? 0.34 : 0.24;
          b.box('ochrePlaster', [wide, 0.24, 0.58 - wide], x * (side / 2 - wide / 2 + 0.03), y, z * (side / 2 - (0.58 - wide) / 2 + 0.03));
        }
      }
    }
    b.box('paleStone', [side + 0.22, 0.13, side + 0.22], 0, to, 0);
  }
  onWalls(b, 2.3, 2.3, (length, name) => {
    if (name === 'front') doorAt(b, style, 0, { w: 0.6, h: 1.05, isArched: true });
    else if (name !== 'back') windowAt(b, style, 0, 1.4, { w: 0.34, h: 0.54 });
    if (name === 'front') windowAt(b, style, 0, 1.96, { w: 0.28, h: 0.4, hasShutters: false });
  });
  onWalls(b, 2, 2, (length, name) => {
    if (name !== 'back') windowAt(b, style, 0, 3.5, { w: 0.34, h: 0.62, flowers: name === 'front' ? 3 : 0 });
  });
  onWalls(b, 1.72, 1.72, (length, name) => {
    if (name === 'front' || name === 'right') banner(b, style.faction, 0, 5.86, 0, 0.6, 1.1);
  });
  // Beffroi : quatre arcades ouvertes autour du feu.
  b.box('paleStone', [2.26, 0.14, 2.26], 0, GALLERY + 0.03, 0);
  railing(b, GALLERY + 0.1, 1.5, 4, Math.PI / 4);
  const floor = GALLERY + 0.1;
  const [side, height] = [1.36, 1.55];
  b.at(0, floor, 0, 0, () => onWalls(b, side, side, () => arcade(b, { ...style, wall: style.tower }, side, height, 1)));
  fireBowl(b, floor);
  b.box('paleStone', [side + 0.26, 0.12, side + 0.26], 0, floor + height - 0.1, 0);
  dome(b, style.roof, 0, floor + height - 0.06, 0, 0.72);
}

/** La tour seule, celle qui monte pendant le chantier. */
export function lighthouseTower(b, style) {
  lighthouseAt(b, () => (style.faction === 'spanish' ? squareTower : roundTower)(b, style));
}

/** Phare fini : la tour, le logis du gardien contre elle, le bois et l'huile du feu. */
export function lighthouse(b, style) {
  lighthouseTower(b, style);
  b.at(-0.5, GROUND, 1.12, TOWARDS_SEA, () => house(b, style, { w: 1.9, d: 1.75, storeys: 1, isPlain: true, chimney: true }));
  rocks(b, [[-2, Y - 0.05, -2.2, 0.42], [1.95, Y - 0.08, -2.25, 0.4], [-2.2, Y - 0.05, 0.1, 0.34]], 23);
  // Les barils d'huile de baleine, prêts à monter.
  for (const [x, z] of [[1.15, -1.95], [1.5, -1.75], [1.32, -1.42]]) barrel(b, x, Y, z);
  crate(b, 1.75, Y, 0.35, 0.42, 0.25);
  planksPile(b, 1.55, Y, 2, 0.12, 1.1);
  coil(b, 1.35, Y, 0.95);
  flagpole(b, style.faction, 1.95, Y, -0.85, 3.1);
  b.mark('stand_guard', TOWER[0] + (style.faction === 'spanish' ? 0.89 : 1), GROUND + GALLERY + 0.1, TOWER[2] + 0.1, 0);
  b.route('docker', [[1.5, Y, -0.25], [1.38, Y, -0.6], [1.22, Y, -0.9]]);
}

/** Feu de port : trois pieux liés au bout du quai et leur grosse lanterne, le pied dans l'eau. */
export function harbourLight(b) {
  const top = 1.55;
  for (const angle of [0.4, 2.5, 4.6]) {
    const [x, z] = [Math.cos(angle), Math.sin(angle)];
    b.beam('darkPlanks', [x * 0.5, -1.6, z * 0.5], [x * 0.17, top, z * 0.17], 0.2);
  }
  for (const y of [0.75, 1.32]) b.cylinder('rope', [0.33, 0.37, 0.14, 9], 0, y, 0);
  b.cylinder('planks', [0.42, 0.42, 0.08, 9], 0, top + 0.02, 0);
  b.cylinder('darkPlanks', [0.07, 0.09, 1.15, 7], 0, top + 0.6, 0);
  b.at(0, top + 1.15, 0, 0.3, () => {
    b.box('iron', [0.46, 0.06, 0.46], 0, 0.02, 0);
    for (const x of [-1, 1]) for (const z of [-1, 1]) b.box('iron', [0.045, 0.52, 0.045], x * 0.19, 0.3, z * 0.19);
    b.box('glow', [0.2, 0.3, 0.2], 0, 0.24, 0);
    b.box('iron', [0.46, 0.05, 0.46], 0, 0.57, 0);
    b.cylinder('iron', [0.05, 0.36, 0.26, 4], 0, 0.72, 0, 0, Math.PI / 4);
    b.add('iron', new THREE.TorusGeometry(0.07, 0.02, 4, 8), 0, 0.92, 0);
    b.mark('fire', 0, 0.12, 0);
  });
}

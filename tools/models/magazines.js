import * as THREE from 'three';
import { doorAt, windowAt } from './houses.js';
import { slatedVault } from './chateau.js';
import { GROUND } from './courts.js';
import { sacks } from './props.js';
import { dome } from './roofs.js';
import { random } from './shared.js';

/** Magasins à poudre : voûte de pierre, rotonde blanche ou abri de rondins enterré. */

export const atMagazine = (b, draw) => b.at(-1.1, GROUND, 0, 0, draw);

/** Porte bardée de fer, vers la mer. */
function ironDoor(b, style, x, w = 0.85) {
  b.at(x, 0, 0, Math.PI / 2, () => {
    doorAt(b, style, 0, { w, h: 1.02, hasLantern: false });
    for (const y of [0.3, 0.8]) b.box('iron', [w, 0.07, 0.04], 0, y, 0.03);
  });
}

/** Longue voûte ; les Français la couvrent d'ardoise. */
function vaulted(b, style) {
  const isFrench = style.faction === 'french';
  b.box('stone', [2.6, 1.55, 2.9], 0, 0.75, 0);
  b.box('paleStone', [2.75, 0.16, 3.05], 0, 1.55, 0);
  b.add('stone', new THREE.CylinderGeometry(1.4, 1.4, 2.6, 14, 1, false, 0, Math.PI), 0, 1.55, 0, 0, 0, Math.PI / 2);
  if (isFrench) {
    b.at(0, 1.55, 0, 0, () => slatedVault(b, 2.36, 1.48));
    for (const x of [-1.24, 1.24]) {
      b.add('paleStone', new THREE.CylinderGeometry(1.54, 1.54, 0.16, 14, 1, false, 0, Math.PI), x, 1.55, 0, 0, 0, Math.PI / 2);
      b.cylinder('gold', [0.03, 0.08, 0.34, 6], x, 3.22, 0);
    }
  }
  for (const side of [-1, 1]) for (const x of [-0.85, 0, 0.85]) b.box('paleStone', [0.3, 1.35, 0.35], x, 0.67, side * 1.55);
  ironDoor(b, style, 1.31);
}

/** Rotonde blanche sous sa coupole de tuiles. */
function rotunda(b, style) {
  b.cylinder('ochrePlaster', [1.52, 1.56, 0.4, 18], 0, 0.2, 0);
  b.cylinder(style.wall, [1.4, 1.46, 1.9, 18], 0, 0.95, 0);
  b.cylinder('ochrePlaster', [1.52, 1.52, 0.14, 18], 0, 1.92, 0);
  dome(b, style.roof, 0, 1.98, 0, 1.3);
  for (const angle of [-0.75, 0.75, 2.2, 3.9]) {
    b.at(Math.cos(angle) * 1.42, 0, -Math.sin(angle) * 1.42, angle + Math.PI / 2, () => {
      windowAt(b, style, 0, 1.25, { w: 0.2, h: 0.34, hasShutters: false });
    });
  }
  b.box(style.wall, [0.5, 1.45, 1.2], 1.25, 0.72, 0);
  b.box('ochrePlaster', [0.56, 0.12, 1.3], 1.26, 1.46, 0);
  b.at(0.18, 0, 0, 0, () => ironDoor(b, style, 1.33, 0.72));
}

/** Toit de terre bombé, retenu par les rondins et couvert d'herbes folles. */
function turf(b, range) {
  const [middle, halfW, halfD] = [-0.24, 1.18, 1.3];
  const height = (u, v) => 1.42 + 0.62 * (1 - Math.abs(u) ** 3) * (1 - Math.abs(v) ** 3) + 0.05 * Math.sin(u * 5 + v * 7);
  const mound = new THREE.PlaneGeometry(2, 2, 10, 10).rotateX(-Math.PI / 2);
  const points = mound.attributes.position;
  for (let i = 0; i < points.count; i++) {
    const [u, v] = [points.getX(i), points.getZ(i)];
    points.setXYZ(i, u * halfW, height(u, v), v * halfD);
  }
  mound.computeVertexNormals();
  b.add('leaf', mound, middle, 0, 0);
  for (let i = 0; i < 260; i++) {
    const [u, v] = [range(-1, 1), range(-1, 1)];
    const size = range(0.13, 0.26);
    b.add(['olive', 'leaf', 'straw'][i % 3], new THREE.ConeGeometry(size * 0.34, size, 4), middle + u * halfW,
      height(u, v) + size * 0.36, v * halfD, range(-0.6, 0.6), range(0, 3), range(-0.6, 0.6));
  }
}

/** Abri de rondins, à demi couvert de terre et d'herbe. */
function dugout(b, style) {
  const { range } = random(97);
  const [w, d] = [2.5, 2.5];
  for (let row = 0; row < 7; row++) {
    const y = 0.12 + row * 0.2;
    for (const side of [-1, 1]) {
      b.cylinder('darkPlanks', [0.115, 0.115, w + 0.35, 7], range(-0.05, 0.05), y, side * (d / 2), range(0, 3), 0, Math.PI / 2);
      b.cylinder('darkPlanks', [0.115, 0.115, d + 0.35, 7], side * (w / 2), y + 0.1, range(-0.05, 0.05), Math.PI / 2, range(0, 3), 0);
    }
  }
  turf(b, range);
  for (let i = 0; i < 9; i++) b.cylinder('greyPlanks', [0.1, 0.1, 0.7, 6], 1.2, 1.5, (i - 4) * 0.27, range(0, 3), 0, Math.PI / 2);
  ironDoor(b, style, 1.4, 0.8);
  for (const side of [-1, 1]) sacks(b, 1.55, 0, side * 0.95, side);
}

const MAGAZINES = { spanish: rotunda, pirate: dugout };

export function magazine(b, style) {
  atMagazine(b, () => (MAGAZINES[style.faction] ?? vaulted)(b, style));
}

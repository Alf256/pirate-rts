import * as THREE from 'three';
import { Builder } from './builder.js';
import { cannon } from './props.js';
import { random } from './shared.js';
import { surface, tube } from './tubes.js';

/** Canon de campagne, dont le jeu fait tourner les roues, et baril de poudre posé. */

/** Taille du canon : les hommes font `HEIGHT` unités. */
const WHEEL = { radius: 1, side: 0.86, x: 0 };

function carriageWheel(b) {
  const { radius } = WHEEL;
  b.add('blueShutter', new THREE.TorusGeometry(radius - 0.07, 0.075, 6, 22), 0, 0, 0);
  b.add('iron', new THREE.CylinderGeometry(radius + 0.01, radius + 0.01, 0.13, 22, 1, true), 0, 0, 0, Math.PI / 2);
  for (let i = 0; i < 10; i++) {
    const angle = (i / 10) * Math.PI * 2;
    b.beam('blueShutter', [Math.cos(angle) * 0.14, Math.sin(angle) * 0.14, 0], [Math.cos(angle) * (radius - 0.08), Math.sin(angle) * (radius - 0.08), 0], 0.075);
  }
  b.cylinder('darkPlanks', [0.17, 0.17, 0.3, 10], 0, 0, 0, Math.PI / 2);
  for (const side of [-1, 1]) b.cylinder('iron', [0.185, 0.185, 0.05, 10], 0, 0, side * 0.12, Math.PI / 2);
}

/** Seau pour mouiller l'écouvillon, pendu à l'affût. */
function bucket(b) {
  b.add('steel', new THREE.TorusGeometry(0.17, 0.014, 4, 10, Math.PI), 0, -0.17, 0);
  b.cylinder('planks', [0.19, 0.145, 0.32, 11], 0, -0.33, 0);
  for (const y of [-0.23, -0.42]) b.cylinder('iron', [0.19 + y * 0.03, 0.183 + y * 0.03, 0.04, 11], 0, y, 0);
  b.cylinder('glass', [0.17, 0.17, 0.01, 11], 0, -0.185, 0);
}

/** Affût bleu, bouche de bronze, boulets, refouloir et seaux. La bouche est vers +X. */
function carriage(b) {
  const axle = WHEEL.radius;
  b.cylinder('darkPlanks', [0.1, 0.1, WHEEL.side * 2, 8], 0, axle, 0, Math.PI / 2);
  // Deux flasques qui se rejoignent à la crosse.
  for (const side of [-1, 1]) {
    b.beam('blueShutter', [0.62, axle + 0.26, side * 0.36], [-0.55, axle + 0.12, side * 0.32], 0.13, 0.42);
    b.beam('blueShutter', [-0.5, axle + 0.12, side * 0.32], [-2.5, 0.2, side * 0.15], 0.13, 0.3);
    for (const [x, y, z] of [[0.45, axle + 0.27, 0.37], [-0.4, axle + 0.15, 0.33], [-1.3, 0.76, 0.26], [-2.1, 0.39, 0.19]]) b.box('iron', [0.12, 0.36, 0.16], x, y, side * z, 0, 0, 0.1);
    b.box('iron', [0.34, 0.09, 0.15], 0.22, axle + 0.47, side * 0.36);
  }
  for (const [x, y, wide] of [[0.35, axle + 0.12, 0.6], [-1, 0.86, 0.46], [-2.35, 0.24, 0.36]]) b.box('blueShutter', [0.16, 0.2, wide], x, y, 0);
  b.add('iron', new THREE.TorusGeometry(0.16, 0.04, 5, 10), -2.62, 0.22, 0, Math.PI / 2);
  for (const side of [-1, 1]) {
    b.box('iron', [0.05, 0.05, 0.3], -1.15, 0.88, side * 0.42);
    b.at(-1.15, 0.89, side * 0.52, 0, () => bucket(b));
  }
  // Tube : culasse, bouton, renforts, tourillons, anses et bourrelet.
  b.tilted([0.2, axle + 0.56, 0], [0, 0, -Math.PI / 2 + 0.07], () => {
    const profile = [[0, -1.36], [0.09, -1.33], [0.1, -1.25], [0.05, -1.17], [0.06, -1.12], [0.29, -1.06], [0.31, -0.98], [0.26, -0.94], [0.25, -0.35],
      [0.28, -0.32], [0.28, -0.24], [0.235, -0.2], [0.215, 0.28], [0.24, 0.31], [0.24, 0.37], [0.2, 0.41], [0.165, 1.28], [0.19, 1.31], [0.17, 1.36], [0.24, 1.5], [0.24, 1.58], [0.2, 1.62]];
    b.add('gold', new THREE.LatheGeometry(profile.map((point) => new THREE.Vector2(...point)), 18));
    b.cylinder('shadow', [0.125, 0.125, 0.03, 12], 0, 1.62, 0);
    b.cylinder('gold', [0.09, 0.09, 0.86, 9], 0, -0.02, 0, Math.PI / 2);
    for (const side of [-1, 1]) b.add('gold', new THREE.TorusGeometry(0.12, 0.028, 5, 9, Math.PI), -0.22, 0.06, side * 0.1, 0, 0, Math.PI / 2);
    b.box('shadow', [0.02, 0.08, 0.05], -0.31, -1, 0);
    // Écusson fleurdelisé sur le renfort.
    b.box('pale', [0.03, 0.2, 0.16], -0.255, -0.66, 0);
    b.box('blueCloth', [0.04, 0.14, 0.1], -0.255, -0.66, 0);
  });
  // Vis de pointage.
  b.cylinder('iron', [0.05, 0.05, 0.5, 7], -0.72, axle + 0.24, 0);
  for (let i = 0; i < 2; i++) b.box('iron', [0.34, 0.04, 0.05], -0.72, axle + 0.12, 0, 0, i * Math.PI / 2, 0);
  // Coffret de boulets entre les flasques.
  b.box('darkPlanks', [0.6, 0.24, 0.34], -1.5, 0.92, 0, 0, 0, 0.38);
  for (const [x, z] of [[-1.62, -0.08], [-1.62, 0.09], [-1.4, 0]]) b.add('iron', new THREE.IcosahedronGeometry(0.1, 1), x, 1.12 + (x + 1.62) * 0.4, z);
}

/** L'affût et ses deux roues, que le jeu fait tourner. */
function fieldCannon() {
  const body = new Builder(5);
  carriage(body);
  const model = body.build();
  for (const side of [-1, 1]) {
    const b = new Builder(7);
    carriageWheel(b);
    const wheel = b.build();
    wheel.name = side < 0 ? 'wheel_left' : 'wheel_right';
    wheel.position.set(WHEEL.x, WHEEL.radius, side * WHEEL.side);
    model.add(wheel);
  }
  return model;
}

/** Baril de poudre posé : cercles, bande rouge, tête de mort et mèche. */
function powderBarrel() {
  const b = new Builder(9);
  // `surface` et `tube` donnent des couleurs de sommets : toutes les pièces en ont donc.
  b.tint = [1, 1, 1];
  const staves = 14;
  const { range } = random(19);
  b.add('planks', surface(staves, 8, (u, v) => {
    const radius = 0.32 + 0.08 * Math.sin(v * Math.PI);
    return [new THREE.Vector3(Math.cos(u * Math.PI * 2) * radius, 1 - v, Math.sin(u * Math.PI * 2) * radius)];
  }, { isClosed: true }));
  b.cylinder('darkPlanks', [0.31, 0.31, 0.04, staves], 0, 0.97, 0);
  for (const y of [0.1, 0.28, 0.72, 0.9]) b.cylinder('iron', [0.43 - Math.abs(y - 0.5) * 0.14, 0.43 - Math.abs(y - 0.5) * 0.14, 0.06, staves], 0, y, 0);
  b.cylinder('redCloth', [0.41, 0.41, 0.24, staves], 0, 0.5, 0);
  for (const turn of [0, Math.PI]) {
    b.at(0, 0, 0, turn, () => {
      b.add('bone', new THREE.SphereGeometry(0.09, 9, 7).scale(0.5, 1, 1), 0.4, 0.54, 0);
      for (const side of [-1, 1]) b.beam('bone', [0.415, 0.42, -0.12 * side], [0.415, 0.5, 0.12 * side], 0.03);
    });
  }
  b.add('rope', tube([[0, 0.98, 0, 0.022], [0.02, 1.12, 0.03, 0.022], [-0.05, 1.22, 0.1, 0.02], [-0.02, 1.27, range(0.16, 0.18), 0.018]], 6));
  return b.build();
}

/** Canon d'un sabord, vers +X : seul le tube dépasse, plus gros que nature pour se voir de loin. */
function portBarrel() {
  const b = new Builder();
  b.cylinder('brass', [0.17, 0.23, 1.4, 10], 0.6, 0, 0, 0, 0, -Math.PI / 2);
  b.cylinder('brass', [0.23, 0.23, 0.16, 10], 1.24, 0, 0, 0, 0, -Math.PI / 2);
  b.cylinder('shadow', [0.11, 0.11, 0.02, 8], 1.325, 0, 0, 0, 0, -Math.PI / 2);
  b.mark('muzzle', 1.34, 0, 0);
  return b.build();
}

/** Mantelet relevé d'un sabord armé. Il ne recule pas avec le canon. */
function portLid() {
  const b = new Builder();
  b.at(0, 0.03, 0, Math.PI / 2, () => b.box('wine', [0.62, 0.5, 0.1], 0, 0.6, 0.24, -1.05));
  return b.build();
}

/** Canon sur affût d'un pont, vers +X. */
function deckCannon() {
  const b = new Builder();
  cannon(b, 0, 0, 0);
  b.mark('muzzle', 0.46, 0.3, 0);
  return b.build();
}

export const artillery = {
  field_cannon: fieldCannon, powder_barrel: powderBarrel, ship_barrel: portBarrel, ship_lid: portLid, ship_cannon: deckCannon,
};

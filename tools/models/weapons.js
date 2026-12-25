import * as THREE from 'three';
import { surface, tube } from './tailor.js';

/** Armes des soldats, en mètres pour un homme d'un mètre. */

/** Bois d'un fusil : profil [x, bas, haut, demi-largeur] le long du canon. */
function stock(b, tile, profile) {
  const last = profile.length - 1;
  b.add(tile, surface(8, last, (u, v) => {
    const [x, low, high, half] = profile[Math.round(v * last)];
    const angle = u * Math.PI * 2;
    // Entre l'ovale et le rectangle : des arêtes douces.
    const soft = (value) => Math.sign(value) * Math.abs(value) ** 0.7;
    return [new THREE.Vector3(x, (low + high) / 2 + (soft(Math.sin(angle)) * (high - low)) / 2, soft(Math.cos(angle)) * half)];
  }, { isClosed: true }));
  const [x, low, high, half] = profile[0];
  b.box(tile, [0.004, (high - low) * 0.82, half * 1.5], x, (low + high) / 2, 0);
}

const BUTTS = {
  // Crosse droite et large d'un mousquet.
  musket: [[-0.012, -0.075, 0.004, 0.017], [0.05, -0.058, 0.006, 0.016], [0.11, -0.03, 0.008, 0.013], [0.15, -0.018, 0.012, 0.012]],
  // Crosse courbe et courte d'une arquebuse.
  arquebus: [[-0.01, -0.095, -0.028, 0.015], [0.03, -0.075, -0.018, 0.016], [0.08, -0.036, 0, 0.015], [0.14, -0.018, 0.01, 0.014]],
  // Large crosse en pied de vache d'un fusil boucanier.
  buccaneer: [[-0.02, -0.105, 0.012, 0.017], [0.03, -0.075, 0.008, 0.017], [0.075, -0.038, 0.006, 0.014], [0.14, -0.018, 0.011, 0.012]],
};

/**
 * Fusil le long de +X, l'épaule à l'origine : bois, canon, platine à silex, baguette et
 * capucines. `length` : jusqu'à la bouche.
 */
export function gun(b, length, { butt = 'musket', wood = 'planks', metal = 'gold', bayonet = false, isFlared = false, isHeavy = false } = {}) {
  const thick = isHeavy ? 1.25 : 1;
  const end = length * (isHeavy ? 0.94 : 0.9);
  stock(b, wood, [...BUTTS[butt], [0.2, -0.022, 0.012, 0.0125], [0.3, -0.016, 0.009, 0.0105], [end, -0.011, 0.007, 0.008]]);
  b.box(metal, [0.006, 0.07, 0.03], butt === 'arquebus' ? -0.013 : -0.018, butt === 'musket' ? -0.036 : -0.052, 0);
  b.cylinder('iron', [0.0085 * thick, 0.0125 * thick, length - 0.17, 7], (length + 0.17) / 2, 0.016, 0, 0, 0, -Math.PI / 2);
  b.cylinder('shadow', [0.006 * thick, 0.006 * thick, 0.004, 6], length + 0.001, 0.016, 0, 0, 0, -Math.PI / 2);
  // Platine, bassinet, chien et silex, pontet et détente.
  b.box('steel', [0.068, 0.022, 0.006], 0.19, 0.0, 0.0145);
  b.box(metal, [0.018, 0.01, 0.014], 0.213, 0.016, 0.02);
  b.beam('steel', [0.172, 0.006, 0.019], [0.163, 0.036, 0.019], 0.007, 0.009);
  b.beam('steel', [0.163, 0.034, 0.019], [0.186, 0.044, 0.019], 0.007);
  b.beam('steel', [0.214, 0.018, 0.019], [0.226, 0.046, 0.019], 0.014, 0.005);
  b.beam(metal, [0.135, -0.022, 0], [0.155, -0.042, 0], 0.007, 0.004);
  b.beam(metal, [0.155, -0.042, 0], [0.2, -0.04, 0], 0.007, 0.004);
  b.beam(metal, [0.2, -0.04, 0], [0.218, -0.02, 0], 0.007, 0.004);
  b.beam('rope', [0.3, -0.015, 0], [length * 0.95, -0.007, 0], 0.005);
  for (const share of isHeavy ? [0.5, 0.86] : [0.42, 0.64, 0.86]) {
    b.cylinder(metal, [0.0175 * thick, 0.0175 * thick, 0.013, 8], end * share, 0.004, 0, 0, 0, -Math.PI / 2);
  }
  if (isFlared) b.cylinder('iron', [0.022, 0.0115, 0.045, 9], length, 0.016, 0, 0, 0, -Math.PI / 2);
  else b.box('iron', [0.008, 0.008, 0.004], length - 0.015, 0.027, 0);
  if (!bayonet) return;
  b.cylinder('steel', [0.0115, 0.0115, 0.04, 7], length - 0.012, 0.016, 0, 0, 0, -Math.PI / 2);
  b.add('pale', tube([[length - 0.02, 0.034, 0, 0.004], [length + 0.02, 0.037, 0, 0.0075, 0.005], [length + 0.1, 0.034, 0, 0.0065, 0.004], [length + 0.18, 0.03, 0, 0.0008]], 4));
}

/** Lame à deux tranchants d'une rapière ou d'une épée, le long de +X, la main à l'origine. */
export function sword(b, length, { hilt = 'gold' } = {}) {
  b.cylinder('rope', [0.0085, 0.0085, 0.07, 6], 0, 0, 0, 0, 0, -Math.PI / 2);
  b.add(hilt, new THREE.IcosahedronGeometry(0.014, 1), -0.045, 0, 0);
  b.beam(hilt, [0.038, -0.062, 0], [0.038, 0.062, 0], 0.008);
  // Coquille ajourée et branche de garde.
  b.add(hilt, surface(9, 2, (u, v) => {
    const angle = u * Math.PI * 2;
    const radius = 0.036 * Math.sin(v * 1.5);
    return [new THREE.Vector3(0.045 - 0.03 * Math.cos(v * 1.5) + 0.012, Math.cos(angle) * radius, Math.sin(angle) * radius)];
  }, { isClosed: true }));
  b.add(hilt, tube([[0.036, -0.05, 0, 0.004], [0.005, -0.045, 0, 0.004], [-0.04, -0.012, 0, 0.004]], 4));
  b.add('steel', tube([[0.04, 0, 0, 0.003, 0.012], [length * 0.6, 0, 0, 0.0025, 0.0095], [length * 0.94, 0, 0, 0.002, 0.006], [length, 0, 0, 0.0005]], 4));
  b.beam('pale', [0.05, 0, 0], [length * 0.7, 0, 0], 0.0068, 0.003);
}

/** Sabre court et large de boucanier ; `curve` le courbe vers le haut. */
export function cutlass(b, length, curve) {
  b.cylinder('leather', [0.0095, 0.0095, 0.07, 6], 0, 0, 0, 0, 0, -Math.PI / 2);
  b.add('gold', surface(6, 3, (u, v) => {
    const angle = -0.5 + u * 2.4;
    return [new THREE.Vector3(0.042 - 0.09 * v * v, -Math.sin(angle) * 0.038 * Math.sin(0.4 + v * 2.2), (Math.cos(angle) - 0.4) * 0.03)];
  }));
  b.add('gold', new THREE.IcosahedronGeometry(0.0125, 1), -0.043, 0.002, 0);
  const stop = (share, wide) => [0.04 + length * share, curve * share * share, 0, 0.003, wide];
  b.add('steel', tube([stop(0, 0.014), stop(0.3, 0.0155), stop(0.6, 0.018), stop(0.84, 0.0185), stop(1, 0.002)], 4));
}

/** Grenade ronde, sa mèche allumée et son étincelle. */
export function grenade(b) {
  b.add('iron', new THREE.IcosahedronGeometry(0.04, 2), 0.01, -0.005, 0);
  b.cylinder('bronze', [0.011, 0.014, 0.022, 7], 0.01, 0.04, 0);
  b.add('rope', tube([[0.01, 0.045, 0, 0.004], [0.02, 0.068, 0.004, 0.004], [0.036, 0.078, 0.01, 0.004]], 4));
  b.add('glow', new THREE.IcosahedronGeometry(0.013, 0), 0.039, 0.081, 0.011);
}

/** Pistolet passé à la ceinture, canon vers -Y. */
export function pistol(b) {
  b.add('planks', tube([[0.028, 0.055, 0, 0.012, 0.014], [0.006, 0.045, 0, 0.009, 0.011], [0, 0.01, 0, 0.009, 0.011], [0, -0.07, 0, 0.007, 0.008]], 6));
  b.add('gold', new THREE.IcosahedronGeometry(0.014, 1), 0.033, 0.058, 0);
  b.cylinder('iron', [0.0085, 0.007, 0.14, 6], -0.007, -0.04, 0);
  b.box('steel', [0.008, 0.035, 0.006], -0.003, 0.01, 0.011);
  b.beam('steel', [-0.012, 0.024, 0.012], [-0.028, 0.03, 0.012], 0.006);
}

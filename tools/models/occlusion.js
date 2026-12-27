import * as THREE from 'three';
import { random } from './shared.js';

/** Taille d'une case de la grille, et distance où une forme en assombrit une autre. */
const CELL = 0.14;
const REACH = 1.7;
const RAYS = 26;

/** Directions réparties autour de +Z, plus serrées vers le haut. */
const RAY_DIRECTIONS = (() => {
  const { next } = random(97);
  return Array.from({ length: RAYS }, (_, i) => {
    const turn = i * 2.399963;
    const out = Math.sqrt((i + next()) / RAYS);
    return new THREE.Vector3(out * Math.cos(turn), out * Math.sin(turn), Math.sqrt(1 - out * out));
  });
})();

function fillGrid(geometries, box, CELL) {
  const size = box.getSize(new THREE.Vector3()).divideScalar(CELL).ceil().addScalar(1);
  const cells = new Uint8Array(size.x * size.y * size.z);
  const at = (x, y, z) => {
    const [i, j, k] = [x - box.min.x, y - box.min.y, z - box.min.z].map((v) => Math.floor(v / CELL));
    if (i < 0 || j < 0 || k < 0 || i >= size.x || j >= size.y || k >= size.z) return -1;
    return i + size.x * (j + size.y * k);
  };
  const [a, b, c] = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  for (const geometry of geometries) {
    const position = geometry.attributes.position;
    for (let i = 0; i < position.count; i += 3) {
      a.fromBufferAttribute(position, i);
      b.fromBufferAttribute(position, i + 1).sub(a);
      c.fromBufferAttribute(position, i + 2).sub(a);
      const steps = Math.ceil(Math.max(b.length(), c.length()) / (CELL * 0.7)) + 1;
      for (let u = 0; u <= steps; u++) {
        for (let v = 0; v <= steps - u; v++) {
          const [s, t] = [u / steps, v / steps];
          const cell = at(a.x + b.x * s + c.x * t, a.y + b.y * s + c.y * t, a.z + b.z * s + c.z * t);
          if (cell >= 0) cells[cell] = 1;
        }
      }
    }
  }
  return (x, y, z) => {
    const cell = at(x, y, z);
    return cell >= 0 && cells[cell] === 1;
  };
}

/**
 * Lumière reçue par chaque sommet, de 0 à 1, dans une deuxième paire de
 * coordonnées de texture : les recoins restent sombres sans coûter à l'affichage.
 * La deuxième valeur est le membre que ce sommet suit, pour les personnages : un
 * nombre, ou une fonction de sa place. `cell`, `reach` et `digits` se règlent pour un petit modèle.
 */
export function bakeOcclusion(solids, all, { cell = CELL, reach = REACH, digits = 2 } = {}) {
  const box = new THREE.Box3();
  for (const geometry of solids) {
    geometry.computeBoundingBox();
    box.union(geometry.boundingBox);
  }
  const isFull = fillGrid(solids, box, cell);
  const [point, normal, ray] = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  const turn = new THREE.Quaternion();
  const up = new THREE.Vector3(0, 0, 1);
  const known = new Map();
  for (const geometry of all) {
    const { position, normal: normals } = geometry.attributes;
    const light = [];
    for (let i = 0; i < position.count; i++) {
      point.fromBufferAttribute(position, i);
      normal.fromBufferAttribute(normals, i).normalize();
      const key = [...point.toArray(), ...normal.toArray()].map((v) => v.toFixed(digits)).join();
      if (!known.has(key)) {
        turn.setFromUnitVectors(up, normal);
        let blocked = 0;
        for (const direction of RAY_DIRECTIONS) {
          ray.copy(direction).applyQuaternion(turn);
          for (let far = cell * 1.9; far < reach; far += cell) {
            if (isFull(point.x + ray.x * far, point.y + ray.y * far, point.z + ray.z * far)) {
              blocked += 1 - far / reach;
              break;
            }
          }
        }
        known.set(key, 1 - blocked / RAYS);
      }
      const { limb = 0, light: least = 0 } = geometry.userData;
      light.push(Math.max(known.get(key), least), typeof limb === 'function' ? limb(point) : limb);
    }
    geometry.setAttribute('uv1', new THREE.Float32BufferAttribute(light, 2));
  }
}

import * as THREE from 'three';
import { painted, random } from './shared.js';

const LEAVES = ['#5f7a33', '#46662c', '#7d8a3c'];

function palm() {
  const { range } = random(11);
  const curve = new THREE.QuadraticBezierCurve3(
    new THREE.Vector3(), new THREE.Vector3(0.1, 1.2, 0), new THREE.Vector3(0.75, 2.5, 0),
  );
  const parts = [{ geometry: new THREE.TubeGeometry(curve, 5, 0.1, 5), color: '#8a6b48' }];
  const count = 10;
  for (let i = 0; i < count; i++) {
    const length = range(1.15, 1.55);
    const rise = range(0.25, 0.65);
    const leaf = new THREE.PlaneGeometry(length, 0.5, 6, 2)
      .rotateX(-Math.PI / 2).translate(length / 2, 0, 0);
    const position = leaf.attributes.position;
    for (let k = 0; k < position.count; k++) {
      const along = position.getX(k) / length;
      const side = position.getZ(k);
      const width = Math.sin(Math.PI * Math.min(1, 0.12 + along * 0.88));
      position.setZ(k, side * width * ((k % 7) % 2 ? 1.15 : 0.65));
      position.setY(k, rise * along - 1.25 * along * along - Math.abs(side) * 0.5);
    }
    leaf.computeVertexNormals();
    leaf.rotateY((i / count) * Math.PI * 2 + range(-0.2, 0.2)).translate(0.75, 2.5, 0);
    parts.push({ geometry: leaf, color: LEAVES[i % 3], shade: (x, y) => 0.75 + (y - 1.2) * 0.25 });
  }
  return painted(parts);
}

/** Boule irrégulière, à facettes comme les feuillages de l'image de référence. */
export function lump(seed, detail, roughness) {
  const { range } = random(seed);
  const geometry = new THREE.IcosahedronGeometry(1, detail);
  const position = geometry.attributes.position;
  const scales = new Map();
  for (let i = 0; i < position.count; i++) {
    const key = [position.getX(i), position.getY(i), position.getZ(i)]
      .map((value) => value.toFixed(3)).join();
    if (!scales.has(key)) scales.set(key, range(1 - roughness, 1 + roughness * 0.4));
    const scale = scales.get(key);
    position.setXYZ(
      i, position.getX(i) * scale, position.getY(i) * scale, position.getZ(i) * scale,
    );
  }
  geometry.computeVertexNormals();
  return geometry;
}

function tree() {
  const crown = (y) => 0.72 + 0.3 * y;
  return painted([
    { geometry: new THREE.CylinderGeometry(0.08, 0.13, 1.1, 5).translate(0, 0.5, 0), color: '#6f5438' },
    {
      geometry: lump(3, 1, 0.3).scale(0.85, 0.75, 0.85).translate(0, 1.6, 0),
      color: LEAVES[1], shade: (x, y) => crown(y - 1.2),
    },
    {
      geometry: lump(8, 1, 0.3).scale(0.55, 0.5, 0.55).translate(0.55, 1.25, 0.25),
      color: LEAVES[0], shade: (x, y) => crown(y - 0.9),
    },
  ]);
}

const bush = () => painted([{
  geometry: lump(5, 1, 0.3).scale(1, 0.75, 1).translate(0, 0.35, 0),
  color: LEAVES[0], shade: (x, y) => 0.7 + 0.35 * y,
}]);

const rock = () => painted([{
  geometry: lump(21, 1, 0.4).scale(1, 0.7, 0.85),
  color: '#8d8270', shade: (x, y) => 0.8 + 0.3 * y,
}]);

export const nature = { palm, tree, bush, rock };

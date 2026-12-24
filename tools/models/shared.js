import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

/** Hasard reproductible : le même modèle sort identique à chaque fabrication. */
export function random(seed) {
  let state = seed;
  const next = () => {
    state = (state * 16807) % 2147483647;
    return state / 2147483647;
  };
  return { next, range: (from, to) => from + next() * (to - from) };
}

/** Boule irrégulière à facettes. */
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

const DARKEST = 0.4;
const LIGHTEST = 1.4;

/** Une ligne par couleur, de la plus sombre à la plus claire. */
function palette(colors) {
  const canvas = document.createElement('canvas');
  canvas.width = 32;
  canvas.height = colors.length * 4;
  const context = canvas.getContext('2d');
  colors.forEach((color, row) => {
    for (let x = 0; x < canvas.width; x++) {
      const light = DARKEST + ((LIGHTEST - DARKEST) * x) / (canvas.width - 1);
      context.fillStyle = new THREE.Color(color).multiplyScalar(light).getStyle();
      context.fillRect(x, row * 4, 1, 4);
    }
  });
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.flipY = false;
  return texture;
}

/**
 * Réunit des pièces { geometry, color, shade } en un seul maillage. Les couleurs
 * passent par une texture : Godot assombrit les couleurs de sommets en OpenGL.
 */
export function painted(parts) {
  const colors = [...new Set(parts.map((part) => part.color))];
  const geometries = parts.map(({ geometry, color, shade }) => {
    const plain = geometry.index ? geometry.toNonIndexed() : geometry;
    const row = (colors.indexOf(color) + 0.5) / colors.length;
    const position = plain.attributes.position;
    const uv = [];
    for (let i = 0; i < position.count; i++) {
      const light = shade ? shade(position.getX(i), position.getY(i), position.getZ(i)) : 1;
      const share = (light - DARKEST) / (LIGHTEST - DARKEST);
      uv.push(THREE.MathUtils.clamp(share, 0.02, 0.98), row);
    }
    plain.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    return plain;
  });
  return new THREE.Mesh(
    mergeGeometries(geometries),
    new THREE.MeshStandardMaterial({
      map: palette(colors), roughness: 0.9, metalness: 0, side: THREE.DoubleSide,
    }),
  );
}

/** Prisme à deux pans, faîte selon X, posé à zéro. */
export function gable(width, rise, depth) {
  const outline = new THREE.Shape([
    new THREE.Vector2(-depth / 2, 0), new THREE.Vector2(depth / 2, 0), new THREE.Vector2(0, rise),
  ]);
  return new THREE.ExtrudeGeometry(outline, { depth: width, bevelEnabled: false })
    .translate(0, 0, -width / 2).rotateY(Math.PI / 2);
}

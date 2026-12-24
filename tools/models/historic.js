import * as THREE from 'three';
import { MeshoptSimplifier } from 'meshoptimizer';

/**
 * Navires historiques de Poly Haven : lecture, allègement et textures.
 * Cotes en mètres, l'avant ramené vers +X.
 */

const SIZES = { SCALAR: 1, VEC2: 2, VEC3: 3 };
const ARRAYS = { 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };

/** Pièces d'un navire, par nom de matière : { hull, rigging… }. */
export async function loadShip(name) {
  const gltf = await (await fetch(`/sources/${name}/${name}.gltf`)).json();
  const data = await (await fetch(`/sources/${name}/${gltf.buffers[0].uri}`)).arrayBuffer();
  const read = (index) => {
    const accessor = gltf.accessors[index];
    const view = gltf.bufferViews[accessor.bufferView];
    const start = (view.byteOffset ?? 0) + (accessor.byteOffset ?? 0);
    return new ARRAYS[accessor.componentType](data, start, accessor.count * SIZES[accessor.type]);
  };
  const parts = {};
  for (const { primitives: [{ attributes, indices, material }] } of gltf.meshes) {
    parts[gltf.materials[material].name.replace(`${name}_`, '')] = {
      position: read(attributes.POSITION).slice(),
      normal: read(attributes.NORMAL).slice(),
      uv: read(attributes.TEXCOORD_0).slice(),
      index: Uint32Array.from(read(indices)),
    };
  }
  const reach = (axis) => Math.max(...gltf.meshes.map(
    ({ primitives: [{ attributes }] }) => gltf.accessors[attributes.POSITION].max[axis],
  ));
  if (reach(2) > reach(0)) {
    for (const { position, normal } of Object.values(parts)) {
      for (const values of [position, normal]) {
        for (let i = 0; i < values.length; i += 3) [values[i], values[i + 2]] = [values[i + 2], -values[i]];
      }
    }
  }
  return parts;
}

/** Morceaux séparés d'une pièce : leur boîte, leurs triangles et leur place dans l'image. */
export function pieces({ position, uv, index }) {
  const places = new Map();
  const same = Array.from({ length: position.length / 3 }, (_, i) => {
    const key = [0, 1, 2].map((k) => Math.round(position[i * 3 + k] * 200)).join();
    if (!places.has(key)) places.set(key, i);
    return places.get(key);
  });
  const parent = same.map((_, i) => i);
  const root = (i) => {
    while (parent[i] !== i) i = parent[i] = parent[parent[i]];
    return i;
  };
  for (let i = 0; i < index.length; i += 3) {
    const [a, b, c] = [0, 1, 2].map((k) => root(same[index[i + k]]));
    parent[b] = a;
    parent[root(c)] = a;
  }
  const found = new Map();
  for (let i = 0; i < index.length; i += 3) {
    const key = root(same[index[i]]);
    if (!found.has(key)) found.set(key, { box: new THREE.Box3(), triangles: [], columns: [Infinity, -Infinity] });
    const piece = found.get(key);
    piece.triangles.push(i);
    for (let k = 0; k < 3; k++) {
      const vertex = index[i + k];
      piece.box.expandByPoint(new THREE.Vector3().fromArray(position, vertex * 3));
      piece.columns = [Math.min(piece.columns[0], uv[vertex * 2]), Math.max(piece.columns[1], uv[vertex * 2])];
    }
  }
  return [...found.values()];
}

export function keepPieces(part, isKept) {
  const index = pieces(part).filter(isKept)
    .flatMap(({ triangles }) => triangles.flatMap((i) => [...part.index.slice(i, i + 3)]));
  return { ...part, index: Uint32Array.from(index) };
}

/** Épaissit ce que `isThin` désigne d'après sa place dans l'image : les cordages. */
export function thicken(part, isThin, amount) {
  const position = part.position.slice();
  for (let i = 0; i < position.length / 3; i++) {
    if (!isThin(part.uv[i * 2])) continue;
    for (let k = 0; k < 3; k++) position[i * 3 + k] += part.normal[i * 3 + k] * amount;
  }
  return { ...part, position };
}

/** Garde la part `share` des triangles, sans abîmer la silhouette ni l'image de plus que `error`. */
export function lighten(part, share, error = 0.02, flags = []) {
  const count = part.position.length / 3;
  const shades = new Float32Array(count * 5);
  for (let i = 0; i < count; i++) {
    shades.set(part.normal.subarray(i * 3, i * 3 + 3), i * 5);
    shades.set(part.uv.subarray(i * 2, i * 2 + 2), i * 5 + 3);
  }
  const target = Math.floor((part.index.length * share) / 3) * 3;
  const [index] = MeshoptSimplifier.simplifyWithAttributes(
    part.index, part.position, 3, shades, 5, [0.35, 0.35, 0.35, 1.5, 1.5], null, target, error, flags,
  );
  return { ...part, index };
}

export const readySimplifier = () => MeshoptSimplifier.ready;

/** Réunit des pièces ; `region` place chacune dans l'image commune. */
export function toGeometry(parts) {
  const [position, normal, uv, index] = [[], [], [], []];
  for (const { part, region: [x, y, width, height] } of parts) {
    const kept = new Map();
    for (const vertex of part.index) {
      if (!kept.has(vertex)) {
        kept.set(vertex, position.length / 3);
        for (let k = 0; k < 3; k++) {
          position.push(part.position[vertex * 3 + k]);
          normal.push(part.normal[vertex * 3 + k]);
        }
        uv.push(x + part.uv[vertex * 2] * width, y + part.uv[vertex * 2 + 1] * height);
      }
      index.push(kept.get(vertex));
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('normal', new THREE.Float32BufferAttribute(normal, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  // Ombre des recoins : déjà dans l'image.
  geometry.setAttribute('uv1', new THREE.Float32BufferAttribute(
    Array.from({ length: position.length / 3 }, () => [1, 0]).flat(), 2,
  ));
  geometry.setIndex(index);
  return geometry;
}

async function pixels({ model, part, resolution = '2k' }, map, [width, height]) {
  const image = new Image();
  image.src = `/sources/${model}/textures/${[model, part, map, resolution].filter(Boolean).join('_')}.jpg`;
  await image.decode();
  const canvas = Object.assign(document.createElement('canvas'), { width, height });
  const context = canvas.getContext('2d', { willReadFrequently: true });
  context.drawImage(image, 0, 0, width, height);
  return { canvas, context };
}

/** Couleur d'une matière, assombrie dans les recoins, multipliée par `gain` (une valeur, ou une par couleur), grisée de `grey` et découpée si c'est une feuille. */
export async function colorOf(source, [width, height]) {
  const { gain = 1, grey = 0, isCutOut = false, isShaded = true } = source;
  const gains = Array.isArray(gain) ? gain : [gain, gain, gain];
  const read = async (map) => (await pixels(source, map, [width, height])).context.getImageData(0, 0, width, height);
  const [image, shade, cut] = await Promise.all([read('diff'), isShaded && read('arm'), isCutOut && read('alpha')]);
  for (let i = 0; i < image.data.length; i += 4) {
    const light = shade ? 0.25 + (0.75 * shade.data[i]) / 255 : 1;
    const mean = (image.data[i] + image.data[i + 1] + image.data[i + 2]) / 3;
    for (let k = 0; k < 3; k++) image.data[i + k] = (image.data[i + k] * (1 - grey) + mean * grey) * light * gains[k];
    if (cut) image.data[i + 3] = cut.data[i];
  }
  const canvas = Object.assign(document.createElement('canvas'), { width, height });
  canvas.getContext('2d').putImageData(image, 0, 0);
  return canvas;
}

/** Image commune à plusieurs matières { model, part, resolution, cell }, chacune dans sa case [x, y, largeur, hauteur]. */
export async function sheetOf(map, [width, height], sources) {
  const canvas = Object.assign(document.createElement('canvas'), { width, height });
  const context = canvas.getContext('2d');
  for (const source of sources) {
    const [x, y, ...size] = source.cell;
    const image = map === 'color' ? await colorOf(source, size) : (await pixels(source, 'nor_gl', size)).canvas;
    context.drawImage(image, x, y);
  }
  return canvas;
}

/** Image des pièces d'un même navire, chacune dans sa case [x, y, taille]. */
export const sheet = (model, map, size, cells) => sheetOf(map, size, Object.entries(cells).map(
  ([part, [x, y, side]]) => ({ model, part, cell: [x, y, side, side] }),
));

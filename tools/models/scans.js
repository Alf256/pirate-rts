import * as THREE from 'three';
import { lighten, readySimplifier, sheetOf, toGeometry } from './historic.js';

/**
 * Modèles libres de Poly Haven posés dans les ports : fort, ponton et marchandises.
 * Tous partagent deux images, `fort` pour la pierre et `goods` pour le reste.
 */

const SIZES = { SCALAR: 1, VEC2: 2, VEC3: 3 };
const ARRAYS = { 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };

/** Pièces d'un modèle, à leur place : { nom : { matière : sommets } }. */
export async function load(name, folder = `/sources/${name}`) {
  const gltf = await (await fetch(`${folder}/${name}.gltf`)).json();
  const data = await (await fetch(`${folder}/${gltf.buffers[0].uri}`)).arrayBuffer();
  const read = (index) => {
    const accessor = gltf.accessors[index];
    const view = gltf.bufferViews[accessor.bufferView];
    const start = (view.byteOffset ?? 0) + (accessor.byteOffset ?? 0);
    return new ARRAYS[accessor.componentType](data, start, accessor.count * SIZES[accessor.type]).slice();
  };
  const shorten = (text) => text.replace(`${name}_`, '');
  return Object.fromEntries(gltf.nodes.filter(({ mesh }) => mesh !== undefined).map((node) => {
    const turn = new THREE.Quaternion(...(node.rotation ?? [0, 0, 0, 1]));
    const shift = new THREE.Vector3(...(node.translation ?? [0, 0, 0]));
    const point = new THREE.Vector3();
    const parts = gltf.meshes[node.mesh].primitives.map(({ attributes, indices, material }) => {
      const [position, normal] = [read(attributes.POSITION), read(attributes.NORMAL)];
      for (let i = 0; i < position.length; i += 3) {
        point.fromArray(position, i).applyQuaternion(turn).add(shift).toArray(position, i);
        point.fromArray(normal, i).applyQuaternion(turn).toArray(normal, i);
      }
      return [shorten(gltf.materials[material].name), {
        position, normal, uv: read(attributes.TEXCOORD_0), index: Uint32Array.from(read(indices)),
      }];
    });
    return [shorten(node.name), Object.fromEntries(parts)];
  }));
}

export function join(parts) {
  const total = (key) => parts.reduce((sum, part) => sum + part[key].length, 0);
  const joined = {
    position: new Float32Array(total('position')), normal: new Float32Array(total('normal')),
    uv: new Float32Array(total('uv')), index: new Uint32Array(total('index')),
  };
  const at = { position: 0, normal: 0, uv: 0, index: 0 };
  for (const part of parts) {
    const first = at.position / 3;
    for (const key of ['position', 'normal', 'uv']) {
      joined[key].set(part[key], at[key]);
      at[key] += part[key].length;
    }
    joined.index.set(part.index.map((vertex) => vertex + first), at.index);
    at.index += part.index.length;
  }
  return joined;
}

/** Réduit une pièce au nombre de triangles voulu. */
export const reduce = (part, triangles, error = 0.06, flags = ['Prune', 'Permissive']) => lighten(
  part, Math.min(1, (triangles * 3) / part.index.length), error, flags,
);

/** Côté de l'image commune, partagée en cases de 512 pixels. */
const SHEET = 2048;
const CELL = 512;
/** Case de chaque matière : [modèle, matière si le modèle en a plusieurs]. */
const CELLS = [
  ['cannon_01'], ['wine_barrel_01'], ['wooden_crate_01'], ['wooden_crate_02'],
  ['treasure_chest'], ['wooden_lantern_01'], ['wooden_bucket_01'], ['wicker_basket_01'],
  ['large_castle_door'], ['large_iron_gate'], ['modular_wooden_pier', 'poles'], ['modular_wooden_pier', 'planks'],
];
const place = (index) => [(index % (SHEET / CELL)) * CELL, Math.floor(index / (SHEET / CELL)) * CELL, CELL, CELL];
const regionOf = (model, material) => place(
  CELLS.findIndex(([name, part]) => name === model && (!part || part === material)),
).map((value) => value / SHEET);

/** Hauteur du tablier du ponton dans son modèle. */
const DECK = 2.65;
/** Objets : { modèle, triangles gardés, pièces et matière voulues, hauteur mise à zéro }. */
const GOODS = {
  cannon: { model: 'cannon_01', triangles: 1500, isWanted: (node) => !node.startsWith('ball') },
  barrel: { model: 'wine_barrel_01', triangles: 420 },
  crate: { model: 'wooden_crate_02', triangles: 420 },
  box: { model: 'wooden_crate_01', triangles: 420 },
  chest: { model: 'treasure_chest', triangles: 1300 },
  // Sans ses vitres : la flamme se voit mieux.
  lantern: { model: 'wooden_lantern_01', triangles: 420, only: 'wooden_lantern_01' },
  bucket: { model: 'wooden_bucket_01', triangles: 380 },
  basket: { model: 'wicker_basket_01', triangles: 420 },
  door: { model: 'large_castle_door', triangles: 1100 },
  gate: { model: 'large_iron_gate', triangles: 3200 },
  ...Object.fromEntries([1, 2, 3].map((i) => [`pier_${i}`, {
    model: 'modular_wooden_pier', triangles: 1900, level: DECK, isWanted: (node) => node === `section_0${i}`,
  }])),
};

/** Le mur occupe le haut de l'image du fort, les parements le bas. Elle se répète en largeur. */
const FORT_REGIONS = { wall_1: [0, 0, 1, 0.5], trim_1: [0, 0.5, 1, 0.5] };
/** Part des triangles gardée. */
const FORT_SHARES = {
  tower_round: 0.6, wall_thin_gate_01: 0.6, wall_thin_straight_01: 0.75, wall_thin_straight_03: 1, wall_thin_straight_04: 1,
};

/** Centre la pièce, et met à zéro la hauteur `level`, son pied par défaut. */
function settle(geometry, level) {
  geometry.computeBoundingBox();
  const { min, max } = geometry.boundingBox;
  return geometry.translate(-(min.x + max.x) / 2, -(level ?? min.y), -(min.z + max.z) / 2);
}

async function prepare() {
  await readySimplifier();
  const names = [...new Set(Object.values(GOODS).map(({ model }) => model))];
  const [fort, ...models] = await Promise.all(['modular_fort_01', ...names].map((name) => load(name)));
  const goods = Object.fromEntries(Object.entries(GOODS).map(([kind, { model, triangles, isWanted = () => true, only, level }]) => {
    const nodes = Object.entries(models[names.indexOf(model)]).filter(([node]) => isWanted(node));
    const materials = [...new Set(nodes.flatMap(([, parts]) => Object.keys(parts)))].filter((name) => !only || name === only);
    const parts = materials.map((name) => [name, join(nodes.flatMap(([, found]) => found[name] ?? []))]);
    const total = parts.reduce((sum, [, part]) => sum + part.index.length / 3, 0);
    return [kind, settle(toGeometry(parts.map(([name, part]) => ({
      part: reduce(part, (triangles * part.index.length) / 3 / total), region: regionOf(model, name),
    }))), level)];
  }));
  const walls = Object.fromEntries(Object.entries(FORT_SHARES).map(([piece, share]) => [
    piece, settle(toGeometry(Object.entries(fort[piece]).map(([name, part]) => ({
      part: lighten(part, share, 0.02), region: FORT_REGIONS[name],
    })))),
  ]));
  return { goods, walls };
}

const { goods, walls } = await prepare();

const scaled = (geometry, size) => geometry.clone().scale(...(Array.isArray(size) ? size : [size, size, size]));

/** Objet posé au sol, ou ponton dont le tablier est à la hauteur `y`. `size` agrandit, ou étire selon [x, y, z]. */
export function scan(b, kind, x, y, z, turn = 0, size = 1) {
  b.at(x, y, z, turn, () => b.raw('goods', scaled(goods[kind], size)));
}

/** Pièce du fort, dans la pierre de la civilisation. */
export function fortPiece(b, style, piece, x, y, z, turn = 0, size = 1) {
  b.at(x, y, z, turn, () => b.raw(`fort_${style.faction}`, scaled(walls[piece], size)));
}

const goodsCells = CELLS.map(([model, part], i) => ({ model, part, resolution: '1k', cell: place(i) }));
const halve = (cells) => cells.map((source) => ({ ...source, cell: source.cell.map((value) => value / 2) }));
const fortCells = [
  { model: 'modular_fort_01', part: 'wall', resolution: '1k', cell: [0, 0, 1024, 1024] },
  { model: 'modular_fort_01', part: 'trim', resolution: '1k', cell: [0, 1024, 1024, 1024] },
];
export const scanTextures = {
  fort: () => sheetOf('color', [1024, 2048], fortCells),
  fort_normal: () => sheetOf('normal', [1024, 2048], fortCells),
  goods: () => sheetOf('color', [SHEET, SHEET], goodsCells),
  goods_normal: () => sheetOf('normal', [SHEET / 2, SHEET / 2], halve(goodsCells)),
};

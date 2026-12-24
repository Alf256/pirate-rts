import * as THREE from 'three';
import { colorOf, readySimplifier } from './historic.js';
import { join, load, reduce } from './scans.js';
import { random } from './shared.js';

/**
 * Falaises, rochers et plantes de Poly Haven, allégés. Chacun a sa case dans
 * l'image des feuillages, comme les plantes peintes.
 */

const source = (model, part, options) => ({ model, part, resolution: '1k', ...options });
const leaves = (model, gain, part) => source(model, part, { isCutOut: true, gain });
/** Matière de chaque case ajoutée à l'image des feuillages. */
const SOURCES = {
  cliff: source('coastal_cliff_02', null, { gain: 1.3 }),
  coastRock: source('coast_rocks_05', null, { gain: 1.25, grey: 0.35 }),
  mossStones: source('rock_moss_set_01', null, { gain: 1.1, grey: 0.5, isShaded: false }),
  driftwood: source('dead_tree_trunk_02', null, { gain: 1.4, grey: 0.4 }),
  fernLeaf: leaves('fern_02', 1.7),
  anthurium: leaves('anthurium_botany_01', 1.9),
  calathea: leaves('calathea_orbifolia_01', 1.6),
  pachira: leaves('pachira_aquatica_01', 1.9, 'leaves'),
  pachiraBark: source('pachira_aquatica_01', 'bark'),
  islandBark: source('island_tree_02', null, { gain: 1.2 }),
};

/** Garde les triangles dont le centre convient. */
function select(part, isWanted) {
  const index = [];
  const center = new THREE.Vector3();
  for (let i = 0; i < part.index.length; i += 3) {
    center.set(0, 0, 0);
    for (let k = 0; k < 3; k++) {
      const vertex = part.index[i + k] * 3;
      center.x += part.position[vertex] / 3;
      center.y += part.position[vertex + 1] / 3;
      center.z += part.position[vertex + 2] / 3;
    }
    if (isWanted(center)) index.push(part.index[i], part.index[i + 1], part.index[i + 2]);
  }
  return { ...part, index: Uint32Array.from(index) };
}

/** Géométrie d'une pièce, déplacée, tournée autour de Y et agrandie. Les coordonnées de texture restent celles d'origine. */
function shape(part, { shift = [0, 0, 0], turn = 0, size = 1 } = {}) {
  const geometry = new THREE.BufferGeometry();
  for (const [name, values, count] of [['position', part.position, 3], ['normal', part.normal, 3], ['uv', part.uv, 2]]) {
    geometry.setAttribute(name, new THREE.Float32BufferAttribute(values, count));
  }
  geometry.setIndex([...part.index]);
  return geometry.toNonIndexed().translate(...shift).rotateY(turn).scale(size, size, size);
}

/** Pans de la falaise, dont les bords ne servent pas : ils s'amincissent. */
export const CLIFF_PANELS = 4;
const CLIFF_REACH = 19.5;
/** Épaisseur gardée derrière la paroi : le plateau est déjà celui de l'île. */
const CLIFF_DEPTH = 7;

/** La falaise coupée en pans d'une unité de haut, de près et de loin, la paroi vers +X et son pied à l'origine. */
function cliffs(part) {
  const width = (2 * CLIFF_REACH) / CLIFF_PANELS;
  return Array.from({ length: CLIFF_PANELS }, (_, i) => {
    const from = i * width - CLIFF_REACH;
    const slice = select(part, ({ x }) => x >= from && x < from + width);
    const place = (vertex, axis) => slice.position[vertex * 3 + axis];
    const vertices = [...new Set(slice.index)];
    const side = Math.sign(vertices.reduce((sum, vertex) => sum + slice.normal[vertex * 3 + 2], 0));
    const foot = Math.max(...vertices.map((vertex) => side * place(vertex, 2)));
    const panel = select(slice, ({ z }) => side * z > foot - CLIFF_DEPTH);
    const top = Math.max(...[...new Set(panel.index)].map((vertex) => place(vertex, 1)));
    const options = { shift: [-from - width / 2, 0, -side * foot], turn: (side * Math.PI) / 2, size: 1 / top };
    // Sans fusionner les bords de la texture : elle se plisserait.
    return [[1000, 0.08], [280, 0.5]].map(([triangles, error]) => (
      shape(reduce(panel, triangles, error, ['Prune']), options)));
  });
}

/** Rameau de l'arbre des îles, photographié de face pour en couvrir la couronne. */
async function drawClump({ island_tree_02_LOD0: tree } = {}, size) {
  const [center, reach] = [new THREE.Vector3(0.75, 2.45, 1.1), 0.62];
  const renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(size, size, false);
  const scene = new THREE.Scene();
  for (const [part, options] of [['leaves', { isCutOut: true, gain: [0.78, 1.12, 0.8] }], ['branches', { gain: 0.8 }]]) {
    const map = new THREE.CanvasTexture(await colorOf(source('island_tree_02', part, options), [1024, 1024]));
    map.flipY = false;
    map.colorSpace = THREE.SRGBColorSpace;
    const near = select(tree[part], ({ x, y, z }) => (
      Math.hypot(x - center.x, y - center.y) < reach * (0.8 + 0.18 * Math.sin(x * 19 + z * 7) * Math.sin(y * 23))));
    const geometry = shape(near, { shift: center.clone().negate().toArray() });
    // Le fond du rameau reste dans l'ombre.
    const depth = geometry.attributes.position;
    const shade = Array.from({ length: depth.count }, (_, i) => {
      const light = THREE.MathUtils.clamp(0.72 + (0.12 * depth.getZ(i) + 0.3 * depth.getY(i)) / reach, 0.35, 1.1);
      return [light, light, light];
    });
    geometry.setAttribute('color', new THREE.Float32BufferAttribute(shade.flat(), 3));
    scene.add(new THREE.Mesh(geometry, new THREE.MeshBasicMaterial({
      map, vertexColors: true, alphaTest: 0.5, side: THREE.DoubleSide,
    })));
  }
  const camera = new THREE.OrthographicCamera(-reach, reach, reach, -reach, -5, 5);
  renderer.render(scene, camera);
  const canvas = Object.assign(document.createElement('canvas'), { width: size, height: size });
  canvas.getContext('2d').drawImage(renderer.domElement, 0, 0);
  renderer.dispose();
  return canvas;
}

/** Points bien répartis dans le feuillage de l'arbre. */
function spread({ position }, count) {
  const { next } = random(19);
  const points = Array.from({ length: 1500 }, () => (
    new THREE.Vector3().fromArray(position, Math.floor((next() * position.length) / 3) * 3)));
  const chosen = [points[0]];
  while (chosen.length < count) {
    const away = (point) => Math.min(...chosen.map((other) => other.distanceTo(point)));
    chosen.push(points.reduce((best, point) => (away(point) > away(best) ? point : best)));
  }
  return chosen;
}

async function prepare() {
  await readySimplifier();
  const [cliff, coast, moss, trunk, fern, anthurium, calathea, pachira, island] = await Promise.all([
    'coastal_cliff_02', 'coast_rocks_05', 'rock_moss_set_01', 'dead_tree_trunk_02', 'fern_02',
    'anthurium_botany_01', 'calathea_orbifolia_01', 'pachira_aquatica_01', 'island_tree_02',
  ].map(load));
  const only = (model) => join(Object.values(model).flatMap((parts) => Object.values(parts)));
  const [tree] = Object.values(island);
  return {
    cliffs: cliffs(only(cliff)), coast: only(coast), moss, trunk: only(trunk), fern, anthurium, calathea, pachira, tree,
    crown: spread(tree.leaves, 60),
  };
}
const models = await prepare();

/** Un modèle en deux versions, de près et de loin, avec le nombre de triangles de chacune. */
const both = (part, near, far, { rough = 1, ...options } = {}) => [
  shape(reduce(part, near, 0.2), options), shape(reduce(part, far, rough), options),
];
const [, bark] = Object.entries(models.tree).find(([name]) => !['leaves', 'branches'].includes(name));

export const WILD_SHAPES = {
  cliffs: models.cliffs,
  /** Cailloux moussus du plus large au plus haut. */
  stones: [1, 2, 3, 4, 5, 6].map((i) => {
    const part = Object.values(models.moss[`rock0${i}`])[0];
    const box = new THREE.Box3().setFromArray(part.position);
    const middle = box.getCenter(new THREE.Vector3());
    return both(part, 180, 36, { shift: [-middle.x, 0, -middle.z] });
  }),
  coast: both(models.coast, 420, 90, { rough: 0.45, shift: [-0.17, 0, 0.2] }),
  trunk: both(models.trunk, 260, 50),
  fern: both(models.fern.b['fern_02'] ?? join(Object.values(models.fern.b)), 220, 60),
  anthurium: both(join(Object.values(models.anthurium.a)), 220, 60, { shift: [1, 0, 0] }),
  calathea: both(join(Object.values(models.calathea.a)), 220, 60, { shift: [1, 0, 0] }),
  pachira: ['leaves', 'bark'].map((part) => both(models.pachira[`${part}_c`][part], part === 'leaves' ? 230 : 50, 40, { shift: [-1.98, 0, 0] })),
  treeBark: both(bark, 300, 50),
  treeCrown: models.crown,
};

/** Dessine les cases de ces modèles dans l'image des feuillages. */
export async function paintWilds(context, cells) {
  for (const [name, options] of Object.entries(SOURCES)) {
    const [x, y, width, height] = cells[name];
    context.drawImage(await colorOf(options, [width, height]), x, y);
  }
  const [x, y, width] = cells.islandClump;
  context.drawImage(await drawClump({ island_tree_02_LOD0: models.tree }, width), x, y);
}

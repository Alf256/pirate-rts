import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { colorOf, readySimplifier } from './historic.js';
import { join, load, reduce } from './scans.js';
import { random } from './shared.js';

/**
 * Les plants des champs et des plantations, d'après deux modèles libres allégés : le maïs
 * « Corn! Corn! Corn! » de Tiia Tuulia (CC BY 4.0, dossier `corn/`) et, pour le buisson à
 * épices, une plante de Poly Haven (CC0) à laquelle on ajoute ses piments.
 */

const CORN = '/corn';
const BUSH = 'nettle_plant';
/** Triangles d'un plant : un champ en compte plusieurs centaines. */
const DETAIL = { leaves: 120, cobs: 26, bush: 54 };
/** Dans l'image d'origine du maïs : la feuille et l'épi, [x, largeur]. Tout le reste est vide. */
const LEAF = [0, 0.225];
const COB = [0.275, 0.235];
/** Leur part de la case, puis celle du feuillage dans la case du buisson. Le rouge des piments est dessous. */
const LEAF_SHARE = 0.5;
const BUSH_SHARE = 0.9;

/** Un plant d'un mètre de haut, son pied à l'origine : { position, normal, uv }, sans index. */
function stand({ position, normal, uv, index }, { up = (p) => p, cell = (p) => p, foot = 0.12 } = {}) {
  const geometry = new THREE.BufferGeometry();
  const points = [];
  const normals = [];
  const cells = [];
  for (const vertex of index) {
    points.push(...up(position.slice(vertex * 3, vertex * 3 + 3)));
    normals.push(...up(normal.slice(vertex * 3, vertex * 3 + 3)));
    cells.push(...cell(uv.slice(vertex * 2, vertex * 2 + 2)));
  }
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(points, 3));
  geometry.setAttribute('normal', new THREE.Float32BufferAttribute(normals, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(cells, 2));
  geometry.computeBoundingBox();
  const { min, max } = geometry.boundingBox;
  // Le pied : le milieu des points les plus bas.
  const low = new THREE.Box3();
  for (let i = 0; i < points.length; i += 3) {
    if (points[i + 1] < min.y + (max.y - min.y) * foot) low.expandByPoint(new THREE.Vector3(...points.slice(i, i + 3)));
  }
  const root = low.getCenter(new THREE.Vector3());
  const size = 1 / (max.y - min.y);
  return geometry.translate(-root.x, -min.y, -root.z).scale(size, size, size);
}

/** Des épis grossis autour de leur axe : à la distance de jeu, ils ne se verraient pas. */
function swollen(part, size) {
  const position = part.position.slice();
  for (const { vertices, center } of clumps(part)) {
    for (const vertex of vertices) {
      for (let k = 0; k < 3; k++) position[vertex * 3 + k] = center[k] + (part.position[vertex * 3 + k] - center[k]) * size;
    }
  }
  return { ...part, position };
}

/** Les morceaux séparés d'une pièce, avec leur milieu. */
function clumps({ position, index }) {
  const found = [];
  const reach = 3;
  for (const vertex of new Set(index)) {
    const at = position.slice(vertex * 3, vertex * 3 + 3);
    const near = found.filter(({ points }) => points.some((point) => Math.hypot(...point.map((v, k) => v - at[k])) < reach));
    const whole = { vertices: [vertex, ...near.flatMap((c) => c.vertices)], points: [at, ...near.flatMap((c) => c.points)] };
    for (const old of near) found.splice(found.indexOf(old), 1);
    found.push(whole);
  }
  return found.map(({ vertices, points }) => ({
    vertices, center: [0, 1, 2].map((k) => points.reduce((sum, point) => sum + point[k], 0) / points.length),
  }));
}

/** Un buisson : trois tiges du même pied, penchées chacune de son côté. */
function bushy(stems, seed) {
  const { range } = random(seed);
  return mergeGeometries(stems.map((stem, i) => {
    const size = range(0.78, 1);
    return stem.clone().scale(size * 1.5, size, size * 1.5).rotateY(range(0, 6)).rotateX(range(0.3, 0.45))
      .rotateY((i * Math.PI * 2) / 3 + range(-0.3, 0.3));
  }));
}

/** Des piments pendus dans le feuillage : trois faces chacun. */
function peppers(geometry, seed, count) {
  const { range } = random(seed);
  const leaves = geometry.attributes.position;
  const kept = { position: [...leaves.array], normal: [...geometry.attributes.normal.array], uv: [...geometry.attributes.uv.array] };
  for (let i = 0; i < count; i++) {
    const at = new THREE.Vector3().fromBufferAttribute(leaves, Math.floor(range(0, leaves.count)));
    at.y = THREE.MathUtils.clamp(at.y, 0.3, 0.92);
    const pod = new THREE.ConeGeometry(0.06, 0.26, 3, 1, true).rotateX(Math.PI + range(-0.4, 0.4))
      .rotateY(range(0, 6)).translate(at.x * 1.05, at.y - 0.05, at.z * 1.05).toNonIndexed();
    kept.position.push(...pod.attributes.position.array);
    kept.normal.push(...pod.attributes.normal.array);
    const tone = range(0.05, 0.95);
    for (let k = 0; k < pod.attributes.position.count; k++) kept.uv.push(tone, (1 + BUSH_SHARE) / 2);
  }
  const whole = new THREE.BufferGeometry();
  for (const [name, size] of [['position', 3], ['normal', 3], ['uv', 2]]) {
    whole.setAttribute(name, new THREE.Float32BufferAttribute(kept[name], size));
  }
  return whole;
}

async function prepare() {
  await readySimplifier();
  const [corn, bush] = await Promise.all([load('corn', CORN), load(BUSH)]);
  const [stalk] = Object.values(corn).flatMap((parts) => Object.values(parts))
    .sort((a, b) => b.index.length - a.index.length);
  const cell = ([u, v]) => [
    u < (LEAF[1] + COB[0]) / 2 ? ((u - LEAF[0]) / LEAF[1]) * LEAF_SHARE : LEAF_SHARE + ((u - COB[0]) / COB[1]) * (1 - LEAF_SHARE), v,
  ];
  const isCob = (vertex) => stalk.uv[vertex * 2] > (LEAF[1] + COB[0]) / 2;
  const [leaves, cobs] = [false, true].map((wanted) => ({
    ...stalk, index: stalk.index.filter((_, i) => isCob(stalk.index[i - (i % 3)]) === wanted),
  }));
  const stems = ['tall_a', 'tall_b', 'medium_a'].map((name) => {
    const [part] = Object.values(Object.entries(bush).find(([key]) => key.includes(name))[1]);
    return stand(reduce(part, DETAIL.bush, 0.5), { cell: ([u, v]) => [u, v * BUSH_SHARE] });
  });
  return {
    corn: [stand(join([reduce(leaves, DETAIL.leaves, 0.5), swollen(reduce(cobs, DETAIL.cobs, 0.5), 1.7)]), { up: ([x, y, z]) => [x, -z, y], cell })],
    spices: [0, 1, 2].map((i) => peppers(bushy(stems, 61 + i), 71 + i, 6)),
  };
}

export const CROP_SHAPES = await prepare();

/** Plante un de ses modèles. Ses feuilles s'éclairent comme une masse, plus claire vers le haut. */
export function grow(p, { tile, shapes, width, height }, x, z, turn, size) {
  const { position, normal, uv } = shapes[Math.floor(p.next() * shapes.length)].attributes;
  const [cos, sin] = [Math.cos(turn) * width, Math.sin(turn) * width];
  const scale = height * size;
  const facing = new THREE.Vector3();
  for (let i = 0; i < position.count; i++) {
    const [a, up, c] = [position.getX(i), position.getY(i), position.getZ(i)];
    const at = new THREE.Vector3(x + (a * cos - c * sin) * scale, up * scale - 0.02, z + (a * sin + c * cos) * scale);
    facing.set(normal.getX(i), Math.abs(normal.getY(i)), normal.getZ(i)).applyAxisAngle(new THREE.Vector3(0, 1, 0), -turn);
    facing.y += 0.7;
    p.vertex(at, facing.normalize(), [uv.getX(i), uv.getY(i)], tile, up * 0.7, 0.1 + 0.95 * up);
  }
}

/** Étend les couleurs de la feuille sur le vide qui l'entoure : son contour vient du modèle. */
function spreadLeaf(context, width, height) {
  const image = context.getImageData(0, 0, width, height);
  const isLeaf = (i) => image.data[i + 1] > image.data[i + 2] * 1.6 && image.data[i + 1] > 60;
  for (let y = 0; y < height; y++) {
    const row = Array.from({ length: width }, (_, x) => (y * width + x) * 4);
    const inside = row.filter(isLeaf).slice(2, -2);
    if (!inside.length) continue;
    const [first, last] = [inside[0], inside.at(-1)];
    for (const i of row) {
      const from = i < first ? first : i > last ? last : i;
      for (let k = 0; k < 3; k++) image.data[i + k] = image.data[from + k];
    }
  }
  context.putImageData(image, 0, 0);
}

/** Dessine leurs deux cases dans l'image des feuillages. */
export async function paintCrops(context, cells) {
  const picture = new Image();
  picture.src = `${CORN}/corn.png`;
  await picture.decode();
  const leaf = Object.assign(document.createElement('canvas'), { width: Math.round(LEAF[1] * picture.width), height: picture.height });
  const draft = leaf.getContext('2d', { willReadFrequently: true });
  draft.drawImage(picture, 0, 0);
  spreadLeaf(draft, leaf.width, leaf.height);
  // La photo est très claire : au soleil du jeu, la feuille virerait au jaune.
  draft.globalCompositeOperation = 'multiply';
  draft.fillStyle = '#9cc08e';
  draft.fillRect(0, 0, leaf.width, leaf.height);
  const [x, y, w, h] = cells.corn;
  context.drawImage(leaf, x, y, w * LEAF_SHARE, h);
  context.drawImage(picture, COB[0] * picture.width, 0, COB[1] * picture.width, picture.height, x + w * LEAF_SHARE, y, w * (1 - LEAF_SHARE), h);

  const [bx, by, bw, bh] = cells.spiceBush;
  const top = Math.round(bh * BUSH_SHARE);
  context.clearRect(bx, by, bw, bh);
  context.drawImage(await colorOf({ model: BUSH, resolution: '1k', isCutOut: true, gain: [1.25, 1.42, 1] }, [bw, top]), bx, by);
  const red = context.createLinearGradient(bx, 0, bx + bw, 0);
  red.addColorStop(0, '#d8361c');
  red.addColorStop(0.6, '#b81f16');
  red.addColorStop(1, '#e0701e');
  context.fillStyle = red;
  context.fillRect(bx, by + top, bw, bh - top);
}

import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { ATLAS_COLUMNS, FACTIONS, SWATCHES, TILES } from './textures.js';

const MARGIN = 0.01;

/** Rectangle [x, y, largeur, hauteur] d'une matière, origine en haut à gauche. */
function region(name) {
  const cell = 1 / ATLAS_COLUMNS;
  const swatch = Object.keys(SWATCHES).indexOf(name);
  if (swatch >= 0) {
    const [x, y] = region('swatches');
    return [x + ((swatch % 4) + 0.4) * cell / 4, y + (Math.floor(swatch / 4) + 0.4) * cell / 4,
      cell / 40, cell / 40];
  }
  const index = TILES.indexOf(name);
  if (index < 0) throw new Error(`Matière inconnue : ${name}`);
  return [(index % ATLAS_COLUMNS) * cell, Math.floor(index / ATLAS_COLUMNS) * cell, cell, cell];
}

export function clothRegion(faction, row) {
  const column = FACTIONS.indexOf(faction);
  return [column / 4, row / 3, 1 / 4, row === 2 ? 0.65 / 3 : 1 / 3];
}

export function hullRegion(faction) {
  return [0, FACTIONS.indexOf(faction) / 4, 1, 1 / 4];
}

export function fitUv(geometry, [x, y, width, height]) {
  const uv = geometry.attributes.uv;
  for (let i = 0; i < uv.count; i++) {
    uv.setXY(
      i,
      x + width * (MARGIN + uv.getX(i) * (1 - 2 * MARGIN)),
      y + height * (MARGIN + uv.getY(i) * (1 - 2 * MARGIN)),
    );
  }
  return geometry;
}

/** Plaque une matière face par face. `size` : longueur couverte par une image. */
function project(source, size) {
  const geometry = source.index ? source.toNonIndexed() : source;
  geometry.computeBoundingBox();
  const { min, max } = geometry.boundingBox;
  const position = geometry.attributes.position;
  const uv = [];
  const corners = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  const normal = new THREE.Vector3();
  const triangle = new THREE.Triangle();
  for (let i = 0; i < position.count; i += 3) {
    corners.forEach((corner, k) => corner.fromBufferAttribute(position, i + k));
    triangle.set(...corners).getNormal(normal);
    const [x, y, z] = normal.toArray().map(Math.abs);
    // Axe horizontal puis vertical de l'image ; le grain suit la plus grande longueur.
    let [across, down] = y >= x && y >= z ? ['x', 'z'] : x >= z ? ['z', 'y'] : ['x', 'y'];
    const length = (axis) => max[axis] - min[axis];
    if (size.grain && length(down) > length(across)) [across, down] = [down, across];
    for (const corner of corners) {
      uv.push(
        (corner[across] - min[across]) / Math.max(size.length, length(across)),
        (max[down] - corner[down]) / Math.max(size.length, length(down)),
      );
    }
  }
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  return geometry;
}

/** Assemble des pièces, réunies par matériau dans le modèle exporté. */
export class Builder {
  constructor() {
    this.parts = {};
    this.matrix = new THREE.Matrix4();
  }

  /** Ajoute une pièce dont les coordonnées de texture sont déjà faites. */
  raw(material, geometry) {
    const plain = geometry.index ? geometry.toNonIndexed() : geometry.clone();
    if (!plain.attributes.normal) plain.computeVertexNormals();
    plain.applyMatrix4(this.matrix);
    (this.parts[material] ??= []).push(plain);
  }

  add(tile, geometry, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
    const grain = /planks/i.test(tile);
    const mapped = fitUv(project(geometry, { length: 3.2, grain }), region(tile));
    mapped.applyMatrix4(
      new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz)).setPosition(x, y, z),
    );
    this.raw('atlas', mapped);
  }

  box(tile, [w, h, d], x, y, z, rx, ry, rz) {
    this.add(tile, new THREE.BoxGeometry(w, h, d), x, y, z, rx, ry, rz);
  }

  cylinder(tile, [top, bottom, height, sides = 8], x, y, z, rx, ry, rz) {
    this.add(tile, new THREE.CylinderGeometry(top, bottom, height, sides), x, y, z, rx, ry, rz);
  }

  line(from, to, radius = 0.015) {
    const start = new THREE.Vector3(...from);
    const step = new THREE.Vector3(...to).sub(start);
    const geometry = new THREE.CylinderGeometry(radius, radius, step.length(), 3, 1, true);
    geometry.applyQuaternion(
      new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), step.clone().normalize()),
    );
    const middle = start.addScaledVector(step, 0.5);
    this.add('rope', geometry, middle.x, middle.y, middle.z);
  }

  /** Pavillon tenu par son bord gauche, à partir du point donné. */
  flag(faction, x, y, z, width, height, turn = 0) {
    const geometry = new THREE.PlaneGeometry(width, height, 8, 2).translate(width / 2, 0, 0);
    flipV(geometry);
    this.raw('cloth', fitUv(geometry, clothRegion(faction, 2)).applyMatrix4(
      new THREE.Matrix4().makeRotationY(turn).setPosition(x, y, z),
    ));
  }

  /** Exécute `draw` dans un repère déplacé et tourné. */
  at(x, y, z, turn, draw) {
    const saved = this.matrix.clone();
    this.matrix.multiply(new THREE.Matrix4().makeRotationY(turn).setPosition(x, y, z));
    draw();
    this.matrix.copy(saved);
  }

  build(scale = 1) {
    const model = new THREE.Group();
    for (const [name, geometries] of Object.entries(this.parts)) {
      const mesh = new THREE.Mesh(
        mergeGeometries(geometries).scale(scale, scale, scale),
        new THREE.MeshStandardMaterial({ name }),
      );
      mesh.name = name;
      model.add(mesh);
    }
    return model;
  }
}

/** three.js compte les images depuis le bas, Godot depuis le haut. */
export function flipV(geometry) {
  const uv = geometry.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setY(i, 1 - uv.getY(i));
  return geometry;
}

import * as THREE from 'three';
import { mergeGeometries, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { bakeOcclusion } from './occlusion.js';
import { random } from './shared.js';
import { PICTURES } from './pictures.js';
import {
  ATLAS_COLUMNS, ATLAS_ROWS, FACTIONS, SWATCHES, SWATCH_COLUMNS, TILES,
} from './textures.js';

const MARGIN = 0.01;

/** Rectangle [x, y, largeur, hauteur] d'une matière, origine en haut à gauche. */
function region(name) {
  const [width, height] = [1 / ATLAS_COLUMNS, 1 / ATLAS_ROWS];
  const swatch = Object.keys(SWATCHES).indexOf(name);
  if (swatch >= 0) {
    const [x, y] = region('swatches');
    const [w, h] = [width / SWATCH_COLUMNS, height / SWATCH_COLUMNS];
    return [x + ((swatch % SWATCH_COLUMNS) + 0.4) * w,
      y + (Math.floor(swatch / SWATCH_COLUMNS) + 0.4) * h, w / 10, h / 10];
  }
  const index = TILES.indexOf(name);
  if (index < 0) throw new Error(`Matière inconnue : ${name}`);
  return [(index % ATLAS_COLUMNS) * width, Math.floor(index / ATLAS_COLUMNS) * height, width, height];
}

/** Porte, fenêtre ou bannière d'une civilisation. */
function pictureRegion(name, faction) {
  const [x, y, w, h] = PICTURES[name].map((value) => value / 512);
  const [width, height] = [1 / ATLAS_COLUMNS, 1 / ATLAS_ROWS];
  return [(FACTIONS.indexOf(faction) + x) * width, (ATLAS_ROWS - 1 + y) * height, w * width, h * height];
}

export function clothRegion(faction, row) {
  const column = FACTIONS.indexOf(faction);
  return [column / 4, row / 3, 1 / 4, row === 2 ? 0.65 / 3 : 1 / 3];
}

/** Longue flamme de tête de mât, peinte sous le pavillon. */
export function pennantRegion(faction) {
  return [FACTIONS.indexOf(faction) / 4, 2.7 / 3, 1 / 4, 0.14 / 3];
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

/** Les points qui tiennent les toiles suivent le modèle qu'on déplace ou agrandit. */
export function moveHolds(cloth, matrix) {
  const { uv, uv1 } = cloth.attributes;
  const point = new THREE.Vector3();
  for (let i = 0; i < uv1.count; i++) {
    const isFlag = uv.getY(i) > 2 / 3;
    if (isFlag) point.set(uv1.getX(i), 0, uv1.getY(i)).applyMatrix4(matrix);
    else if (uv1.getX(i) > 0) point.set(0, uv1.getX(i), 0).applyMatrix4(matrix);
    else continue;
    uv1.setXY(i, isFlag ? point.x : point.y, isFlag ? point.z : 0);
  }
}

/** Longueur du modèle couverte par une image, et taille des carreaux d'une face. */
const TILE_LENGTH = 3.2;
/** Longueur couverte par une image de pavés au port : `WingFloor.PAVERS` dans le jeu. */
export const PAVERS = 0.8;
/** Rang de pierres entre les pavés et le pied d'un mur : largeur, puis longueur d'une pierre. */
const HEM_WIDTH = 0.26;
const HEM_STONE = 0.42;
/** Le mur tout proche noircirait ces pierres : elles gardent au moins cette part de lumière. */
const HEM_LIGHT = 0.82;
const PANE = 1.1;
/** Matières dont le dessin suit la longueur de la pièce. */
const hasGrain = (tile) => /planks/i.test(tile);

/** Plaque une matière face par face sur une forme quelconque. */
function project(source, isGrained) {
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
    if (isGrained && length(down) > length(across)) [across, down] = [down, across];
    for (const corner of corners) {
      uv.push(
        (corner[across] - min[across]) / Math.max(TILE_LENGTH, length(across)),
        (max[down] - corner[down]) / Math.max(TILE_LENGTH, length(down)),
      );
    }
  }
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  return geometry;
}

/** Découpe une longueur : nombre de carreaux et place de chaque bord dans l'image. */
function measure(length, offset) {
  if (length <= TILE_LENGTH) {
    const start = offset * (TILE_LENGTH - length);
    return {
      count: Math.max(1, Math.ceil(length / PANE - 0.01)),
      place: (share) => (start + share * length) / TILE_LENGTH,
    };
  }
  // L'image se répète en miroir, sans couture.
  const repeats = Math.round(length / TILE_LENGTH);
  return {
    count: repeats * Math.ceil(length / repeats / PANE - 0.01),
    place: (share) => {
      const turn = (share * repeats) % 2;
      return turn > 1 ? 2 - turn : turn;
    },
  };
}

/** Garde la part d'un polygone convexe comprise entre deux valeurs d'un axe. */
function slice(points, axis, low, high) {
  for (const [limit, side] of [[low, 1], [high, -1]]) {
    const kept = [];
    points.forEach((point, i) => {
      const other = points[(i + 1) % points.length];
      const [a, b] = [point, other].map((p) => (p[axis] - limit) * side);
      if (a >= 0) kept.push(point);
      if (a * b < 0) kept.push(point.map((value, k) => value + ((other[k] - value) * a) / (a - b)));
    });
    points = kept;
  }
  return points;
}

/** Coupe une forme sans index à cette hauteur. */
function cutAbove(geometry, height) {
  const names = Object.keys(geometry.attributes);
  const sizes = names.map((name) => geometry.attributes[name].itemSize);
  // La position d'abord : la hauteur est la deuxième valeur de chaque sommet.
  const order = names.map((_, i) => i).sort((a, b) => (names[b] === 'position') - (names[a] === 'position'));
  const vertex = (i) => order.flatMap((k) => (
    Array.from({ length: sizes[k] }, (_, c) => geometry.attributes[names[k]].getComponent(i, c))));
  const kept = [];
  for (let i = 0; i < geometry.attributes.position.count; i += 3) {
    const face = slice([vertex(i), vertex(i + 1), vertex(i + 2)], 1, -1e6, height);
    for (let k = 1; k + 1 < face.length; k++) kept.push(face[0], face[k], face[k + 1]);
  }
  const cut = new THREE.BufferGeometry();
  let start = 0;
  for (const k of order) {
    const end = start + sizes[k];
    cut.setAttribute(names[k], new THREE.Float32BufferAttribute(kept.flatMap((point) => point.slice(start, end)), sizes[k]));
    start = end;
  }
  return cut;
}

/** Assemble des pièces, réunies par matériau dans le modèle exporté. */
export class Builder {
  constructor(seed = 11) {
    this.parts = {};
    this.matrix = new THREE.Matrix4();
    this.random = random(seed);
    // Membre animé auquel appartiennent les pièces suivantes (voir people.js), ou une
    // fonction qui le donne en chaque point (voir soldiers.js).
    this.limb = 0;
    // Part de lumière que gardent les pièces suivantes, même dans un recoin.
    this.light = 0;
    // Teinte [r, g, b] des pièces suivantes. Si `null`, le modèle n'a pas de couleurs de sommets.
    this.tint = null;
    this.top = Infinity;
    // Hauteur du sol pavé : `hem` y borde les murs. Sans pavés, il ne dessine rien.
    this.paving = null;
    this.marks = [];
    /** Premier numéro de ses repères, pour un modèle posé sur un autre. */
    this.firstMark = 0;
    this.routes = 0;
  }

  /**
   * Repère que le jeu lit dans le modèle, l'avant vers +X : `town_life.gd` y met la
   * fumée d'une cheminée (`smoke`) ou un habitant (`stand_guard`).
   */
  mark(kind, x = 0, y = 0, z = 0, turn = 0) {
    this.marks.push([kind, this.matrix.clone().multiply(placed(x, y, z, 0, turn, 0))]);
  }

  /** Chemin d'un habitant, qui va et vient entre le premier et le dernier point. */
  route(kind, points) {
    this.routes += 1;
    for (const point of points) this.mark(`walk_${kind}_${this.routes}`, ...point);
  }

  /** Postes [x, y, z, tour] d'un habitant, qui travaille à chacun puis marche au suivant. */
  rounds(kind, places) {
    this.routes += 1;
    for (const place of places) this.mark(`round_${kind}_${this.routes}`, ...place);
  }

  /** Coins [x, z] du terrain dégagé où se promènent les bêtes : convexe, sans rien dedans. */
  pen(kind, y, corners) {
    this.routes += 1;
    for (const [x, z] of corners) this.mark(`pen_${kind}_${this.routes}`, x, y, z);
  }

  /** Ne garde que ce que `draw` dessine sous cette hauteur du modèle. */
  below(height, draw) {
    this.top = height;
    draw();
    this.top = Infinity;
  }

  /**
   * Dessine une étoffe pendue à cette hauteur : `solid.gdshader` la soulève au vent
   * d'une tempête. Une hauteur négative marque un volet ouvert, qui se ferme.
   */
  hang(height, draw) {
    this.limb = height < 0 ? -1 : new THREE.Vector3(0, height, 0).applyMatrix4(this.matrix).y;
    draw();
    this.limb = 0;
  }

  /**
   * Ajoute une pièce dont les coordonnées de texture sont déjà faites. `hold` : point
   * qui tient une toile, `mast` pour un drapeau et `yard` pour une voile. Dans une
   * tempête, elle tourne ou se replie autour (`cloth.gdshader`).
   */
  raw(material, geometry, hold = {}) {
    let plain = geometry.index ? geometry.toNonIndexed() : geometry.clone();
    if (!plain.attributes.normal) plain.computeVertexNormals();
    plain.applyMatrix4(this.matrix);
    if (this.top < Infinity) plain = cutAbove(plain, this.top);
    if (!plain.attributes.position.count) return;
    plain.userData.limb = this.limb;
    plain.userData.light = this.light;
    if (this.tint) dye(plain, this.tint);
    if (material === 'cloth') {
      const { x, y, z } = new THREE.Vector3(...(hold.mast ?? hold.yard ?? [0, 0, 0])).applyMatrix4(this.matrix);
      const pair = hold.mast ? [x, z] : [hold.yard ? y : 0, 0];
      const count = plain.attributes.position.count;
      plain.setAttribute('uv1', new THREE.Float32BufferAttribute(Array.from({ length: count }, () => pair).flat(), 2));
    }
    (this.parts[material] ??= []).push(plain);
  }

  add(tile, geometry, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
    const mapped = fitUv(project(geometry, hasGrain(tile)), region(tile));
    mapped.applyMatrix4(placed(x, y, z, rx, ry, rz));
    this.raw('atlas', mapped);
  }

  /**
   * Face plane vue de l'extérieur : `corner` en haut à gauche, `across` vers la
   * droite et `down` vers le bas. Les tuiles descendent donc toujours le toit.
   */
  panel(tile, corner, across, down) {
    this.raw('atlas', fitUv(this.#face(tile, corner, across, down), region(tile)));
  }

  /**
   * Face plane quelconque : sommets donnés dans le sens inverse des aiguilles
   * d'une montre, vus de l'extérieur. `isUpright` : planches posées debout. `size` :
   * longueur du modèle couverte par une image ; plus courte, elle donne des pierres plus fines.
   */
  sheet(tile, corners, isUpright = false, size = TILE_LENGTH) {
    const points = corners.map((corner) => new THREE.Vector3(...corner));
    const [origin] = points;
    const normal = points[1].clone().sub(origin).cross(points[2].clone().sub(origin)).normalize();
    const down = Math.abs(normal.y) > 0.99 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(0, -1, 0);
    down.addScaledVector(normal, -down.dot(normal)).normalize();
    const across = normal.clone().cross(down);
    const flat = points.map((point) => {
      const gap = point.clone().sub(origin);
      return [gap.dot(across), gap.dot(down)];
    });
    // L'image commence ailleurs à chaque face, et se répète en miroir.
    const shift = [0, 1].map((axis) => Math.min(...flat.map((point) => point[axis]))
      - this.random.next() * size);
    const shifted = flat.map((point) => point.map((value, axis) => value - shift[axis]));
    // Assez de sommets pour l'ombre du pied des murs, sans découper davantage les petits pavés.
    const step = size / (size < TILE_LENGTH ? Math.round(size / 0.8) : 3);
    const cells = [0, 1].map((axis) => Math.ceil(Math.max(...shifted.map((p) => p[axis])) / step));
    const mirrored = (value) => {
      const turn = (value / size) % 2;
      return turn > 1 ? 2 - turn : turn;
    };
    const [position, uv] = [[], []];
    for (let i = 0; i < cells[0]; i++) {
      const column = slice(shifted, 0, i * step, (i + 1) * step);
      for (let j = 0; column.length > 2 && j < cells[1]; j++) {
        const piece = slice(column, 1, j * step, (j + 1) * step);
        for (let k = 1; k + 1 < piece.length; k++) {
          for (const [x, y] of [piece[0], piece[k], piece[k + 1]]) {
            position.push(...origin.clone().addScaledVector(across, x + shift[0])
              .addScaledVector(down, y + shift[1]).toArray());
            uv.push(...(isUpright ? [mirrored(y), mirrored(x)] : [mirrored(x), mirrored(y)]));
          }
        }
      }
    }
    this.raw('atlas', fitUv(flatGeometry(position, uv, normal), region(tile)));
  }

  /** Dalle pavée, vue de dessus : `depth` est son épaisseur, `y` le milieu de sa hauteur. */
  paved([width, height, depth], x, y, z) {
    this.box('paleStone', [width, height, depth], x, y - 0.01, z);
    const [w, top, d] = [width / 2, y + height / 2, depth / 2];
    this.sheet('paving', [[x - w, top, z + d], [x + w, top, z + d], [x + w, top, z - d], [x - w, top, z - d]], false, PAVERS);
  }

  /**
   * Rang de pierres au pied d'un mur, là où il touche les pavés. `line` : points [x, z] du
   * pied, les pavés à droite quand on le suit vu du ciel.
   */
  hem(line, y = 0) {
    const height = new THREE.Vector3(0, y, 0).applyMatrix4(this.matrix).y;
    if (this.paving === null || Math.abs(height - this.paving) > 0.12) return;
    const { range } = random(41);
    this.light = HEM_LIGHT;
    const last = line.length - 2;
    const isClosed = line[0].join() === line.at(-1).join();
    for (let i = 0; i <= last; i++) {
      const [[x0, z0], [x1, z1]] = [line[i], line[i + 1]];
      // Un rang finit dans l'angle, le suivant part du mur.
      const length = Math.hypot(x1 - x0, z1 - z0) + (i < last || isClosed ? HEM_WIDTH : 0);
      const count = Math.max(1, Math.round(length / HEM_STONE));
      const step = length / count;
      this.at(x0, y + this.paving - height, z0, -Math.atan2(z1 - z0, x1 - x0), () => {
        for (let k = 0; k < count; k++) {
          const width = HEM_WIDTH + range(-0.02, 0.03);
          this.box(k % 3 === 1 ? 'stone' : 'paleStone', [step - 0.03, 0.12, width], (k + 0.5) * step, range(-0.02, -0.008), width / 2);
        }
      });
    }
    this.light = 0;
  }

  /** `hem` tout autour d'un bâtiment centré, de cette largeur et de cette profondeur. */
  hemAround(w, d, y = 0) {
    const [a, c] = [w / 2, d / 2];
    this.hem([[-a, c], [a, c], [a, -c], [-a, -c], [-a, c]], y);
  }

  /** `hem` autour d'une tour ronde. */
  hemRound(radius, y = 0, sides = 14) {
    this.hem(Array.from({ length: sides + 1 }, (_, i) => {
      const angle = -((i % sides) / sides) * Math.PI * 2;
      return [Math.cos(angle) * radius, Math.sin(angle) * radius];
    }), y);
  }

  /** Triangles dont les coordonnées de texture sont données dans l'image de cette matière. */
  mapped(tile, position, uv) {
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
    geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    geometry.computeVertexNormals();
    this.raw('atlas', fitUv(geometry, region(tile)));
  }

  /** Image d'une civilisation, centrée sur le point donné et tournée vers +Z. */
  picture(name, faction, width, height, x = 0, y = 0, z = 0) {
    const geometry = new THREE.PlaneGeometry(width, height).translate(x, y, z);
    this.raw('atlas', fitUv(flipV(geometry), pictureRegion(name, faction)));
  }

  #face(tile, corner, across, down) {
    const [origin, right, low] = [corner, across, down].map((v) => new THREE.Vector3(...v));
    const [width, height] = [right.length(), low.length()];
    const columns = measure(width, this.random.next());
    const rows = measure(height, this.random.next());
    const isTurned = hasGrain(tile) && height > width;
    const normal = new THREE.Vector3().crossVectors(low, right).normalize();
    const position = [];
    const uv = [];
    for (let i = 0; i < columns.count; i++) {
      for (let j = 0; j < rows.count; j++) {
        for (const [a, b] of [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]) {
          const [s, t] = [(i + a) / columns.count, (j + b) / rows.count];
          position.push(...origin.clone().addScaledVector(right, s).addScaledVector(low, t).toArray());
          const place = [columns.place(s), rows.place(t)];
          uv.push(...(isTurned ? place.reverse() : place));
        }
      }
    }
    return flatGeometry(position, uv, normal);
  }

  box(tile, [w, h, d], x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
    const [a, b, c] = [w / 2, h / 2, d / 2];
    const faces = [
      [[-a, b, c], [w, 0, 0], [0, -h, 0]], [[a, b, -c], [-w, 0, 0], [0, -h, 0]],
      [[a, b, c], [0, 0, -d], [0, -h, 0]], [[-a, b, -c], [0, 0, d], [0, -h, 0]],
      [[-a, b, -c], [w, 0, 0], [0, 0, d]], [[-a, -b, c], [w, 0, 0], [0, 0, -d]],
    ].map(([corner, across, down]) => this.#face(tile, corner, across, down));
    const geometry = fitUv(mergeGeometries(faces), region(tile));
    this.raw('atlas', geometry.applyMatrix4(placed(x, y, z, rx, ry, rz)));
  }

  cylinder(tile, [top, bottom, height, sides = 8], x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
    const geometry = new THREE.CylinderGeometry(
      top, bottom, height, sides, Math.max(1, Math.ceil(height / 1.6)),
    );
    const uv = geometry.attributes.uv;
    const position = geometry.attributes.position;
    const normal = geometry.attributes.normal;
    const around = Math.min(1, (Math.PI * 2 * Math.max(top, bottom)) / TILE_LENGTH);
    const along = Math.min(1, height / TILE_LENGTH);
    const [u, v] = [this.random.next() * (1 - along), this.random.next() * (1 - around)];
    for (let i = 0; i < uv.count; i++) {
      if (Math.abs(normal.getY(i)) > 0.99) {
        uv.setXY(i, 0.5 + position.getX(i) / TILE_LENGTH, 0.5 + position.getZ(i) / TILE_LENGTH);
      } else {
        const place = [v + uv.getX(i) * around, u + (1 - uv.getY(i)) * along];
        uv.setXY(i, ...(hasGrain(tile) ? place.reverse() : place));
      }
    }
    this.raw('atlas', fitUv(geometry, region(tile)).applyMatrix4(placed(x, y, z, rx, ry, rz)));
  }

  /** Poutre carrée d'un point à un autre. */
  beam(tile, from, to, width, depth = width) {
    const start = new THREE.Vector3(...from);
    const step = new THREE.Vector3(...to).sub(start);
    const middle = start.clone().addScaledVector(step, 0.5);
    const turn = new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion()
      .setFromUnitVectors(new THREE.Vector3(1, 0, 0), step.clone().normalize()));
    const saved = this.matrix.clone();
    this.matrix.multiply(turn.setPosition(middle));
    this.box(tile, [step.length(), depth, width]);
    this.matrix.copy(saved);
  }

  line(from, to, radius = 0.015, tile = 'rope') {
    const start = new THREE.Vector3(...from);
    const step = new THREE.Vector3(...to).sub(start);
    const geometry = new THREE.CylinderGeometry(radius, radius, step.length(), 3, 1, true);
    geometry.applyQuaternion(
      new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), step.clone().normalize()),
    );
    const middle = start.addScaledVector(step, 0.5);
    this.add(tile, geometry, middle.x, middle.y, middle.z);
  }

  /** Pavillon tenu par son bord gauche, à partir du point donné. */
  flag(faction, x, y, z, width, height, turn = 0) {
    const geometry = new THREE.PlaneGeometry(width, height, 8, 2).translate(width / 2, 0, 0);
    flipV(geometry);
    this.raw('cloth', fitUv(geometry, clothRegion(faction, 2)).applyMatrix4(
      new THREE.Matrix4().makeRotationY(turn).setPosition(x, y, z),
    ), { mast: [x, y, z] });
  }

  /** Exécute `draw` dans un repère déplacé et tourné. */
  at(x, y, z, turn, draw) {
    this.tilted([x, y, z], [0, turn, 0], draw);
  }

  tilted([x, y, z], [rx, ry, rz], draw) {
    const saved = this.matrix.clone();
    this.matrix.multiply(placed(x, y, z, rx, ry, rz));
    draw();
    this.matrix.copy(saved);
  }

  /** `occlusion` : réglages de `bakeOcclusion`. */
  build(scale = 1, occlusion = {}) {
    const model = new THREE.Group();
    const solids = Object.entries(this.parts)
      .filter(([name]) => name !== 'cloth').flatMap(([, geometries]) => geometries);
    if (solids.length) bakeOcclusion(solids, solids);
    for (const [name, geometries] of Object.entries(this.parts)) {
      const merged = mergeGeometries(geometries).scale(scale, scale, scale);
      const held = merged.attributes.uv1;
      if (name === 'cloth') moveHolds(merged, new THREE.Matrix4().makeScale(scale, scale, scale));
      for (let i = 0; name === 'atlas' && i < held.count; i++) {
        if (held.getY(i) > 0) held.setY(i, held.getY(i) * scale);
      }
      const mesh = new THREE.Mesh(mergeVertices(merged), new THREE.MeshStandardMaterial({ name }));
      mesh.name = name;
      model.add(mesh);
    }
    this.marks.forEach(([kind, matrix], i) => {
      const mark = new THREE.Object3D();
      mark.name = `${kind}_${this.firstMark + i}`;
      matrix.decompose(mark.position, mark.quaternion, mark.scale);
      mark.position.multiplyScalar(scale);
      model.add(mark);
    });
    return model;
  }
}

/** Multiplie par cette teinte les couleurs de sommets, ou les crée. */
function dye(geometry, tint) {
  const { position, color } = geometry.attributes;
  const values = Array.from({ length: position.count * 3 }, (_, i) => tint[i % 3] * (color ? color.array[i] : 1));
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(values, 3));
}

function flatGeometry(position, uv, normal) {
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geometry.setAttribute('normal', new THREE.Float32BufferAttribute(
    Array.from({ length: position.length / 3 }, () => normal.toArray()).flat(), 3,
  ));
  return geometry;
}

/** Surface définie par une grille de points et de coordonnées de texture. */
export function grid(columns, rows, place) {
  const position = [];
  const uv = [];
  const index = [];
  for (let i = 0; i <= columns; i++) {
    for (let j = 0; j <= rows; j++) {
      const [point, texture] = place(i / columns, j / rows);
      position.push(...point);
      uv.push(...texture);
      if (i < columns && j < rows) {
        const a = i * (rows + 1) + j;
        const b = a + rows + 1;
        index.push(a, b, a + 1, b, b + 1, a + 1);
      }
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geometry.setIndex(index);
  geometry.computeVertexNormals();
  return geometry;
}

function placed(x, y, z, rx, ry, rz) {
  return new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz)).setPosition(x, y, z);
}

/** three.js compte les images depuis le bas, Godot depuis le haut. */
export function flipV(geometry) {
  const uv = geometry.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setY(i, 1 - uv.getY(i));
  return geometry;
}

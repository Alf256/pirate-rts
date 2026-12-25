import * as THREE from 'three';
import { Builder, clothRegion, fitUv, grid, moveHolds, pennantRegion } from './builder.js';
import {
  keepPieces, lighten, loadShip, readySimplifier, sheet, thicken, toGeometry,
} from './historic.js';
import { Deck, Solid } from './decks.js';
import {
  anchor, barrel, cannon, cannonballs, coil, crate, helmWheel, lantern, sacks,
} from './props.js';

/**
 * Un navire historique par civilisation (modèles CC0 de Poly Haven), avec les
 * voiles, les pavillons, les canons et l'équipage de sa civilisation.
 * Cotes en mètres : +X vers l'avant, 0 au niveau de la quille d'origine.
 */

/** Longueur commune des modèles exportés, beaupré compris. */
const LENGTH = 12.6;
const WHOLE = [0, 0, 1, 1];
/** Dans l'image du gréement, les cordages sont à gauche de cette colonne, les mâts à droite. */
const ROPE_COLUMN = 0.085;

/** Une vergue : ses deux bouts, de bâbord à tribord. */
const yard = (x, y, half, brace = 0, z = 0) => [[x - brace, y, z - half], [x + brace, y, z + half]];

const GALLEON_IMAGE = 'galleon';

/** Un plan par type de navire. `stretch` : hauteur et largeur, pour la silhouette. */
const PLANS = {
  // Galion : le plus haut et le plus large.
  galleon: {
    source: 'dutch_ship_large_01',
    image: GALLEON_IMAGE,
    stretch: [1.14, 1.3],
    size: [-13.8, 20.4],
    middle: 0.7,
    water: 0.55,
    materials: { hull: { hull: WHOLE } },
    share: 0.85,
    rope: 0.02,
    ropeShare: 0.75,
    yards: {
      main: yard(-0.55, 12.9, 4.1, 1.05, 0.03),
      mainTop: yard(-0.77, 22.85, 3, 0.8, 0.1),
      fore: yard(10.34, 9.35, 3.6, 0.95, 0.02),
      foreTop: yard(10.5, 19.15, 2.95, 0.8, -0.1),
    },
    sails: [['main', 7.7], ['mainTop', 'main'], ['fore', 6.4], ['foreTop', 'fore']],
    lateen: [[-12.7, 20.7, 0.35], [-5.1, 10.7, 0.35], [-12.3, 10.6, 0.7]],
    heads: { main: [-0.8, 30], fore: [10.35, 21.9], mizzen: [-8.7, 19] },
    staff: [-13.65, 14.3],
    bower: [10.6, 4.6],
    guns: [[-5.55, 3.7], [-3.1, 3.47], [-1.1, 3.25], [1.4, 3.13], [3.87, 3.1], [6.4, 3.13], [8.7, 3.3],
      [-4.45, 2.2], [-2.1, 1.98], [0.3, 1.9], [2.7, 1.9], [5.2, 1.95], [7.5, 2.1]],
    crew: [[-10.6, 0.9], [-7, -1.2], [-3.4, -1.5], [2.6, 1.9], [3.4, -2], [7.2, -1.4], [9.2, 1.1]],
    scale: 1,
    helm: [-7.6, 0],
    deckGuns: [-0.2, 6.4],
    lanterns: { stern: null, sides: [-9, 7.4] },
  },
  // Frégate : longue et basse, trois mâts à trois étages de voiles.
  frigate: {
    source: 'ship_pinnace',
    image: 'pinnace',
    size: [-18.9, 20.9],
    middle: -0.25,
    water: 0.45,
    share: 0.6,
    rope: 0.012,
    ropeShare: 0.55,
    yards: {
      main: yard(-1.42, 11.55, 4.65),
      mainTop: yard(-1.28, 18.2, 3.8),
      mainHigh: yard(-1.5, 23.9, 2.75),
      fore: yard(9.47, 10.75, 4.05),
      foreTop: yard(9.74, 16.7, 3.45),
      foreHigh: yard(9.72, 20.65, 2.45),
      mizzen: yard(-11.3, 12.05, 3.85),
      mizzenTop: yard(-11.22, 17.75, 3.3),
      mizzenHigh: yard(-11.4, 21.55, 2.35),
    },
    sails: [['main', 7.6], ['mainTop', 'main'], ['mainHigh', 'mainTop'], ['fore', 7.6], ['foreTop', 'fore'],
      ['foreHigh', 'foreTop'], ['mizzenTop', 'mizzen'], ['mizzenHigh', 'mizzenTop']],
    heads: { main: [-1.66, 30], fore: [9.5, 22.55], mizzen: [-11.45, 23.35] },
    staff: [-18.75, 14.3],
    bower: [11.8, 4.6],
    guns: [[-11.66, 4.17], [-8.85, 3.85], [-5.97, 3.63], [-3.1, 3.44], [-0.22, 3.41], [2.4, 3.39], [4.9, 3.36],
      [7.43, 3.36], [10, 3.44], [-10.34, 2.29], [-1.64, 1.75], [6.19, 1.78]],
    crew: [[-15, 1.2], [-9.6, 1.6], [-4.6, 1.5], [1.6, 2.4], [2.6, -2.5], [6.8, -1.8], [10.8, 1.5]],
    scale: 1,
    helm: [-10.35, 0],
    deckGuns: [-7, 5.6],
    lanterns: { stern: null, sides: [-12, 8.6] },
  },
  // Brigantin : petit, deux mâts, une grande voile à l'arrière du second.
  brig: {
    source: 'dutch_ship_medium',
    image: GALLEON_IMAGE,
    isKept: ({ box }) => box.max.x > -3.4,
    stretch: [0.95, 0.88],
    size: [-10, 13.75],
    middle: -0.3,
    gun: 0.75,
    water: -0.25,
    share: 1,
    rope: 0.012,
    ropeShare: 0.6,
    yards: {
      main: yard(-0.03, 8.62, 3.35, 0.86, -0.14),
      mainTop: yard(-0.8, 16.72, 2.42, 0.62),
      fore: yard(6.6, 7.7, 2.9, 0.75),
      foreTop: yard(6.7, 15.68, 2.4, 0.62, -0.1),
    },
    sails: [['main', 5], ['mainTop', 'main'], ['fore', 5.2], ['foreTop', 'fore']],
    lateen: [[-7.8, 14.6, 0.3], [-1.4, 6.2, 0.3], [-9.2, 5.6, 0.6]],
    heads: { main: [-1.06, 22.5], fore: [6.42, 17.95] },
    staff: [-9.95, 9.45],
    bower: [7, 2.6],
    guns: [[-5.8, 1.75], [-4.2, 1.5], [-2.6, 1.32], [-1, 1.25], [0.7, 1.22], [2.4, 1.22], [4.1, 1.3], [5.6, 1.5]],
    crew: [[-8.8, 0], [-7.2, 0.8], [-6.6, -0.9], [-3.6, 1], [1.6, 1.5], [2.4, -1.5], [5.4, -0.9]],
    scale: 0.72,
    helm: [-7.4, 0],
    deckGuns: [-4.6, 3.2],
    gear: 3,
    lanterns: { stern: null, sides: [-6.6, 5.2] },
  },
};

/** Le navire de chaque civilisation, et ceux que les pirates peuvent capturer. */
const SHIPS = {
  ship_english: ['frigate', 'english'],
  ship_french: ['frigate', 'french'],
  ship_spanish: ['galleon', 'spanish'],
  ship_pirate: ['brig', 'pirate'],
  ship_frigate_pirate: ['frigate', 'pirate'],
  ship_galleon_pirate: ['galleon', 'pirate'],
};

/** Voile carrée entre deux lignes, gonflée vers l'avant. */
function squareSail(b, faction, [left, right], [lowLeft, lowRight], isMarked) {
  const [a, c, d, e] = [left, right, lowLeft, lowRight].map((point) => new THREE.Vector3(...point));
  const along = c.clone().sub(a).normalize();
  const forward = new THREE.Vector3(along.z, 0, -along.x);
  const height = a.y - d.y;
  const belly = Math.min(height * 0.32, 1.9);
  const geometry = grid(10, 8, (u, v) => {
    const point = d.clone().lerp(e, u).lerp(a.clone().lerp(c, u), v);
    const arch = Math.sin(Math.PI * u);
    point.addScaledVector(forward, 0.25 + belly * arch ** 0.55 * Math.sin(Math.PI * Math.min(1, v * 0.86 + 0.1)) ** 0.7);
    // Les points d'écoute tirent les coins vers le bas.
    point.y += arch * height * 0.11 * (1 - v);
    return [point.toArray(), [u, 1 - v]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, isMarked ? 0 : 1)), { yard: a.clone().lerp(c, 0.5).toArray() });
}

function addSails(b, faction, { yards, sails, lateen }) {
  const inward = ([a, c], share, drop) => [a, c].map((point, i) => {
    const other = i ? a : c;
    return point.map((value, k) => (value + other[k]) / 2 + ((value - other[k]) / 2) * share - (k === 1 ? drop : 0));
  });
  for (const [name, low] of sails) {
    const head = inward(yards[name], 0.92, 0.12);
    const isCourse = typeof low === 'number';
    const foot = isCourse
      ? inward(yards[name], 0.97, yards[name][0][1] - low)
      : inward(yards[low], 0.92, -0.35);
    squareSail(b, faction, head, foot, !isCourse && name.endsWith('Top'));
    // Écoutes des basses voiles, vers la muraille.
    if (isCourse) for (const [x, y, z] of foot) b.line([x + 0.25, y, z], [x - 4.2, y - 2.6, z * 0.96], 0.04);
  }
  if (!lateen) return;
  const [peak, tack, clew] = lateen.map((point) => new THREE.Vector3(...point));
  const geometry = grid(8, 8, (u, v) => {
    const point = peak.clone().lerp(tack, u).lerp(clew.clone().lerp(tack, u), v);
    point.z += Math.sin(Math.PI * u) * Math.sin(Math.PI * v) * 1.1;
    return [point.toArray(), [0.05 + u * 0.9, 0.04 + v * 0.9]];
  });
  b.raw('cloth', fitUv(geometry, clothRegion(faction, 1)));
  b.line(clew.toArray(), [clew.x + 0.6, clew.y - 1.6, 0.4], 0.04);
}

function pennant(b, faction, x, y, length) {
  const geometry = grid(12, 1, (u, v) => [
    [u * length, (0.5 - v) * 0.9 * (1 - u * 0.75) - 0.6 * u * u, 0], [u, v],
  ]);
  b.raw('cloth', fitUv(geometry, pennantRegion(faction)).applyMatrix4(
    new THREE.Matrix4().makeRotationY(Math.PI - 0.45).setPosition(x, y, 0),
  ), { mast: [x, y, 0] });
}

function addFlags(b, faction, { size, heads, staff }) {
  const scale = (size[1] - size[0]) / 34;
  const [x, y] = heads.main;
  b.cylinder('darkPlanks', [0.06, 0.08, 4 * scale, 6], x, y + 1.2 * scale, 0);
  b.flag(faction, x, y + 1.5 * scale, 0, 5.2 * scale, 3.3 * scale, Math.PI - 0.5);
  for (const head of [heads.fore, heads.mizzen].filter(Boolean)) pennant(b, faction, head[0], head[1] - 0.3, 6 * scale);
  b.flag(faction, staff[0] + 0.15, staff[1] - 1.5 * scale, 0, 4.4 * scale, 2.9 * scale, Math.PI - 0.35);
}

/** Point de la coque touché depuis `from`, un peu à côté s'il y a un jour entre deux planches. */
function probe(hull, [x, y, z], direction) {
  for (const gap of [0, 0.1, -0.1, 0.25, -0.25]) {
    const ray = new THREE.Raycaster(new THREE.Vector3(x + gap, y + gap, z), new THREE.Vector3(...direction));
    const [hit] = ray.intersectObject(hull);
    if (hit) return hit.point;
  }
  throw new Error(`Rien à toucher depuis ${x}, ${y}, ${z}`);
}

/** Sabords ouverts, leurs mantelets relevés et leurs canons. */
function addGuns(b, hull, { guns }, size) {
  for (const side of [-1, 1]) {
    for (const [x, y] of guns) {
      const [z, next] = [x - 0.4, x + 0.4].map((at) => probe(hull, [at, y, side * 30], [0, 0, -side]).z);
      const turn = Math.atan2(-(next - z) / 0.8, 1) * side + (side < 0 ? Math.PI : 0);
      b.at(x, y, (z + next) / 2, turn, () => {
        const m = size;
        b.box('darkPlanks', [0.84 * m, 0.8 * m, 0.14], 0, 0, 0);
        b.box('shadow', [0.62 * m, 0.58 * m, 0.16], 0, 0, 0.01);
        b.box('wine', [0.62 * m, 0.5 * m, 0.08], 0, 0.6 * m, 0.24 * m, -1.05);
        b.cylinder('iron', [0.13 * m, 0.18 * m, 1.1 * m, 8], 0, -0.03, 0.45 * m, Math.PI / 2);
        b.cylinder('iron', [0.17 * m, 0.17 * m, 0.14 * m, 8], 0, -0.03, 0.95 * m, Math.PI / 2);
      });
    }
  }
}

/** Dessine à `size` fois la taille des ports, posé en ce point. */
function sized(b, [x, y, z], turn, size, draw) {
  b.at(x, y, z, turn, () => {
    b.matrix.scale(new THREE.Vector3(size, size, size));
    draw();
  });
}

/** Tourne ce qui regarde vers +X vers bâbord (-1) ou tribord (1). */
const outward = (side) => (-side * Math.PI) / 2;

/** Canons sur affût le long du bord. Rend leurs places. */
function addDeckGuns(b, deck, { deckGuns: [from, to] }, size) {
  const guns = [];
  for (const side of [-1, 1]) {
    for (const [x, y, z] of deck.railPoints(side, 2.7, [from, to])) {
      const inside = z + side * (deck.rail([x, y, z], side) - 0.95 * size);
      sized(b, [x, y, inside], outward(side), 1.7 * size, () => cannon(b, 0, 0, 0));
      guns.push({ side, x, y, z: inside });
    }
  }
  return guns;
}

/** Places plates et libres du pont, loin les unes des autres et de `taken`. */
function freeDeck(deck, count, taken) {
  const others = taken.map(([x, z]) => [x, z]);
  const gap = ([x, , z]) => Math.min(...others.map(([a, c]) => Math.hypot(x - a, z - c)));
  return Array.from({ length: count }, () => {
    const best = deck.points.reduce((a, c) => (gap(c) > gap(a) ? c : a));
    others.push([best[0], best[2]]);
    return best;
  });
}

/** Ce qui encombre un pont en mer : vivres, cordages et boulets. Rend les places prises. */
function addGear(b, deck, { gear: count = 6 }, size, taken) {
  const kinds = [
    () => { barrel(b, 0, 0, 0); barrel(b, 0.34, 0, 0.12, 0.85); },
    () => coil(b, 0, 0, 0, 1.4),
    () => crate(b, 0, 0, 0, 0.42, 0.3),
    () => cannonballs(b, 0, 0, 0),
    () => sacks(b, -0.15, 0, -0.15),
    () => coil(b, 0, 0, 0, 1.2),
  ];
  return freeDeck(deck, count, taken).map((place, i) => {
    sized(b, place, i * 2.1, size, kinds[i]);
    return [place[0], place[2], 0.28 * size];
  });
}

/** Une ancre pend à chaque bossoir. */
function addAnchors(b, hull, { bower: [x, y] }, size) {
  for (const side of [-1, 1]) {
    const { z } = probe(hull, [x, y, side * 30], [0, 0, -side]);
    sized(b, [x, y - 1.2 * size, z + side * 0.25], 0, size * 1.5, () => anchor(b, 0, 0, 0, 0, 0));
  }
}

/** Haut du bord touché depuis le large, en descendant : [distance, hauteur]. */
function brim(solid, from, direction, top) {
  for (let y = top; y > 1; y -= 0.1) {
    const reach = solid.hit([from[0], y, from[1]], direction, 14);
    if (reach < Infinity) return [reach, y];
  }
  throw new Error(`Pas de bord depuis ${from}`);
}

/** Fanaux de poupe et des deux bords, au bout de leur potence : un au moins se voit de partout. */
function addLanterns(b, solid, { lanterns: { stern, sides }, }, size) {
  const hang = ([x, y, z], [dx, dz]) => {
    b.beam('iron', [x, y - 0.3, z], [x, y + 0.75 * size, z], 0.09 * size);
    const end = [x + dx * 0.55 * size, y + 0.75 * size, z + dz * 0.55 * size];
    b.beam('iron', [x, y + 0.75 * size, z], end, 0.08 * size);
    sized(b, [end[0], end[1] - 0.42 * size, end[2]], 0, 3.6 * size, () => lantern(b, 0, 0, 0));
  };
  if (stern) hang([stern[0], stern[1], 0], [-1, 0]);
  for (const x of sides) {
    for (const side of [-1, 1]) {
      const [reach, y] = brim(solid, [x, side * 12], [0, 0, -side], 9);
      hang([x, y, side * (12 - reach)], [0, side]);
    }
  }
}

/** Postes de travail et vergues, que `ship_deck.gd` lit par leur nom. */
function markPosts(b, deck, plan, guns) {
  const post = (kind, [x, y, z], turn) => b.mark(`post_${kind}`, x, y, z, turn);
  post('helm', deck.points[deck.add(plan.helm)], 0);
  const reached = new Set();
  for (const { side, x: gun, y, z: middle } of guns) {
    for (const along of [-0.75, 0.75]) {
      const place = deck.points[deck.nearest([gun + along * plan.scale, middle - side * 0.5 * plan.scale])];
      const isBeside = Math.hypot(place[0] - gun, place[2] - middle) < 1.7 && Math.abs(place[1] - y) < 0.6;
      if (reached.has(place) || !isBeside) continue;
      reached.add(place);
      post(side < 0 ? 'larboard' : 'starboard', place, outward(side));
    }
  }
  for (const side of [-1, 1]) {
    for (const place of deck.railPoints(side, 1.8 * plan.scale)) if (!reached.has(place)) post('rope', place, outward(side));
  }
  const ahead = deck.points.reduce((a, c) => (c[0] - Math.abs(c[2]) > a[0] - Math.abs(a[2]) ? c : a));
  post('lookout', ahead, 0);
  for (const side of [-1, 1]) {
    const astern = deck.railPoints(side, 1)[0];
    if (astern) post('lookout', astern, outward(side));
  }
  // Les gabiers vont et viennent le long des basses vergues.
  for (const [a, c] of [plan.yards.main, plan.yards.fore]) {
    for (const span of [[0.12, 0.42], [0.58, 0.88]]) {
      for (const share of span) {
        const place = a.map((value, k) => value + (c[k] - value) * share);
        post('yard', [place[0] - 0.25, place[1], place[2]], 0);
      }
    }
  }
}

/** Pièces de la pinasse réunies dans une seule image : [x, y, taille] en pixels. */
const PINNACE_SHEET = [4096, 2048];
const PINNACE_CELLS = {
  hull: [0, 0, 2048], aft: [2048, 0, 1024], details: [3072, 0, 1024], deck: [2048, 1024, 1024], interior: [3072, 1024, 1024],
};
const pinnaceRegion = (part) => {
  const [x, y, size] = PINNACE_CELLS[part];
  return [x / PINNACE_SHEET[0], y / PINNACE_SHEET[1], size / PINNACE_SHEET[0], size / PINNACE_SHEET[1]];
};

/** Pièces d'un type de navire, et sa coque allégée. */
async function loadHull(plan) {
  const parts = await loadShip(plan.source);
  await readySimplifier();
  const isPinnace = plan.image === 'pinnace';
  const names = isPinnace ? Object.keys(PINNACE_CELLS) : ['hull'];
  const hull = toGeometry(names.map((name) => ({
    part: lighten(parts[name], plan.share), region: isPinnace ? pinnaceRegion(name) : WHOLE,
  })));
  return { parts, hull };
}

/** Des cotes du navire d'origine à celles du modèle exporté. */
function placeOf({ size: [stern, bow], stretch: [tall, wide] = [1, 1], middle, water }) {
  const scale = LENGTH / (bow - stern);
  return new THREE.Matrix4().makeScale(scale, scale * tall, scale * wide)
    .multiply(new THREE.Matrix4().makeTranslation(-middle, -water, 0));
}

/** Coque seule d'un type de navire, à sa place dans le modèle exporté. */
export async function hullOf(type) {
  const { hull } = await loadHull(PLANS[type]);
  return hull.applyMatrix4(placeOf(PLANS[type]));
}

/** Tout ce qu'on pose sur la coque nue. Rend le pont où marche l'équipage. */
function furnish(b, hull, masts, plan) {
  const size = plan.scale;
  const height = 2.3 * size;
  const [floor, solid] = [new Solid([hull.geometry]), new Solid([hull.geometry, masts])];
  const bare = new Deck(floor, solid, plan, height, [], plan.crew);
  const guns = addDeckGuns(b, bare, plan, size);
  const [x, z] = plan.helm;
  const wheel = [x + 0.75 * size, z];
  sized(b, [wheel[0], floor.floor(...wheel), z], 0, 1.7 * size, () => helmWheel(b, 0, 0, 0));
  const taken = [[...wheel, 0.35 * size], ...guns.map((gun) => [gun.x, gun.z, 0.45 * size])];
  taken.push(...addGear(b, bare, plan, 1.6 * size, [plan.helm, ...taken]));
  addAnchors(b, hull, plan, 1.6 * size);
  addLanterns(b, floor, plan, size);
  const deck = new Deck(floor, solid, plan, height, taken, bare.points.map(([a, , c]) => [a, c]));
  markPosts(b, deck, plan, guns);
  return deck;
}

async function ship(type, faction) {
  const plan = PLANS[type];
  const { parts, hull } = await loadHull(plan);
  // La voile latine est établie : on retire celle qui était serrée.
  const rigging = keepPieces(parts.rigging, (piece) => (
    !(piece.columns[0] > 0.3 && piece.box.max.x - piece.box.min.x > 5) && (plan.isKept?.(piece) ?? true)));
  const ropes = toGeometry([{
    part: lighten(thicken(rigging, (column) => column < ROPE_COLUMN, plan.rope), plan.ropeShare), region: WHOLE,
  }]);

  const b = new Builder();
  const solid = new THREE.Mesh(hull, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }));
  addSails(b, faction, plan);
  addFlags(b, faction, plan);
  addGuns(b, solid, plan, plan.gun ?? 1);
  const deck = furnish(b, solid, toGeometry([{
    part: keepPieces(parts.rigging, (piece) => piece.columns[0] > ROPE_COLUMN && (plan.isKept?.(piece) ?? true)), region: WHOLE,
  }]), plan);
  const model = b.build();
  for (const [name, geometry] of [[`${plan.image}_${faction}`, hull], [`${plan.image}_rigging`, ropes]]) {
    const mesh = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial({ name }));
    mesh.name = name;
    model.add(mesh);
  }
  const place = placeOf(plan);
  model.add(deck.mesh(new THREE.Matrix4()));
  // Taille d'un marin dans le modèle exporté.
  const sailor = new THREE.Object3D();
  sailor.name = 'sailor';
  sailor.scale.setScalar(deck.size);
  model.add(sailor);
  sailor.scale.multiplyScalar(place.elements[0]);
  for (const part of model.children) {
    if (part.geometry) part.geometry.applyMatrix4(place);
    else part.position.applyMatrix4(place);
    if (part.name === 'cloth') moveHolds(part.geometry, place);
  }
  return model;
}

export const ships = Object.fromEntries(
  Object.entries(SHIPS).map(([name, [type, faction]]) => [name, () => ship(type, faction)]),
);

/** Images des navires, fabriquées avec leurs modèles. */
const GALLEON_SOURCE = 'dutch_ship_large_01';
export const shipTextures = {
  galleon: () => sheet(GALLEON_SOURCE, 'color', [2048, 2048], { hull: [0, 0, 2048] }),
  galleon_normal: () => sheet(GALLEON_SOURCE, 'normal', [2048, 2048], { hull: [0, 0, 2048] }),
  galleon_rigging: () => sheet(GALLEON_SOURCE, 'color', [1024, 1024], { rigging: [0, 0, 1024] }),
  pinnace: () => sheet('ship_pinnace', 'color', PINNACE_SHEET, PINNACE_CELLS),
  pinnace_normal: () => sheet('ship_pinnace', 'normal', PINNACE_SHEET.map((value) => value / 2), Object.fromEntries(
    Object.entries(PINNACE_CELLS).map(([name, cell]) => [name, cell.map((value) => value / 2)]),
  )),
  pinnace_rigging: () => sheet('ship_pinnace', 'color', [1024, 1024], { rigging: [0, 0, 1024] }),
};

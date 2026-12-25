import * as THREE from 'three';
import { Builder, moveHolds } from './builder.js';
import {
  keepPieces, lighten, sheet, thicken, toGeometry,
} from './historic.js';
import { Deck, Solid } from './decks.js';
import {
  PINNACE_CELLS, PINNACE_SHEET, WHOLE, loadHull, mover, placeOf, reshape,
} from './hulls.js';
import {
  anchor, barrel, cannon, cannonballs, coil, crate, helmWheel, lantern, sacks,
} from './props.js';
import { addFlags, addLateen, addSquareSails } from './rigs.js';
import { PLANS } from './ship_plans.js';

/**
 * Navires historiques (modèles CC0 de Poly Haven), refaçonnés et gréés selon leur plan,
 * avec leurs canons, leur équipage et leurs lanternes.
 * Cotes en mètres : +X vers l'avant, 0 au niveau de la quille d'origine.
 */

/** Dans l'image du gréement, les cordages sont à gauche de cette colonne, les mâts à droite. */
const ROPE_COLUMN = 0.085;
/** La marque et les pavillons : ceux de la première colonne. Le jeu glisse à celle du camp (`cloth.gdshader`). */
const FIRST_COLUMN = 'english';

/** Nom de chaque modèle et son plan. Le jeu en peint la coque et les voiles aux couleurs du camp. */
const SHIPS = {
  ship_frigate: PLANS.frigate,
  ship_galleon: PLANS.galleon,
  ship_brig: PLANS.brig,
  ship_of_the_line: PLANS.shipOfTheLine,
  ship_whaler: PLANS.whaler,
  ship_schooner: PLANS.schooner,
  ship_xebec: PLANS.xebec,
  ship_patache: PLANS.patache,
  ship_aviso: PLANS.aviso,
};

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
function addDeckGuns(b, deck, { deckGuns }, size) {
  const guns = [];
  if (!deckGuns) return guns;
  for (const side of [-1, 1]) {
    for (const [x, y, z] of deck.railPoints(side, 2.7, deckGuns)) {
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
      // Sur un pont étroit, le point le plus proche peut être de l'autre bord.
      const place = deck.points[deck.nearest([gun + along * plan.scale, middle - side * 0.5 * plan.scale], side)];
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
  for (const [a, c] of [plan.yards?.main, plan.yards?.fore].filter(Boolean)) {
    for (const span of [[0.12, 0.42], [0.58, 0.88]]) {
      for (const share of span) {
        const place = a.map((value, k) => value + (c[k] - value) * share);
        post('yard', [place[0] - 0.25, place[1], place[2]], 0);
      }
    }
  }
}

/** Coque seule d'un navire, à sa place dans le modèle exporté. */
export async function hullOf(name) {
  const { hull } = await loadHull(SHIPS[name]);
  return hull.applyMatrix4(placeOf(SHIPS[name]));
}

/** Tout ce qu'on pose sur la coque nue. `masts` : ceux du modèle d'origine. Rend le pont où marche l'équipage. */
function furnish(b, hull, masts, plan, rail) {
  const size = plan.scale;
  const height = 2.3 * size;
  const [floor, solid] = [new Solid([hull.geometry]), new Solid([hull.geometry, ...masts])];
  // Pieds des mâts gréés à la main, puis ce que le navire a en propre.
  const fixed = (plan.masts ?? []).map(([[x, y], [a, c]]) => [x + ((a - x) * 2) / (c - y), 0, 0.5]);
  fixed.push(...plan.fit?.(b, rail, (...place) => floor.floor(...place)) ?? []);
  const bare = new Deck(floor, solid, plan, height, fixed, plan.crew);
  const guns = addDeckGuns(b, bare, plan, size);
  const [x, z] = plan.helm;
  const wheel = [x + 0.75 * size, z];
  sized(b, [wheel[0], floor.floor(...wheel), z], 0, 1.7 * size, () => helmWheel(b, 0, 0, 0));
  const taken = [...fixed, [...wheel, 0.35 * size], ...guns.map((gun) => [gun.x, gun.z, 0.45 * size])];
  taken.push(...addGear(b, bare, plan, 1.6 * size, [plan.helm, ...taken]));
  addAnchors(b, hull, plan, 1.6 * size);
  addLanterns(b, floor, plan, size);
  const deck = new Deck(floor, solid, plan, height, taken, bare.points.map(([a, , c]) => [a, c]));
  markPosts(b, deck, plan, guns);
  markFittings(b, plan, floor);
  return deck;
}

/** Repères que le jeu lit par leur nom : voiles renforcées, caisses et fanion de l'explorateur. */
function markFittings(b, plan, floor) {
  for (const [x, y] of plan.stormJib) b.mark('jib', x, y, 0);
  const [x, z] = plan.hold;
  b.mark('hold', x, floor.floor(x, z), z);
  const [front, top] = plan.heads.fore ?? plan.heads.main;
  b.mark('explorer', front + 1, top * 0.68, 0);
}

/** Mâts et cordages du modèle d'origine : sans la voile latine, qui était serrée, ni ce que le plan écarte. */
function riggingOf({ rigging }, plan) {
  if (plan.hasOwnRig) return null;
  return reshape(keepPieces(rigging, (piece) => (
    !(piece.columns[0] > 0.3 && piece.box.max.x - piece.box.min.x > 5) && (plan.isKept?.(piece) ?? true))), plan);
}

/** Le gréement suit la coque : vergues et têtes de mât se donnent sur le navire d'origine. */
function followHull(plan) {
  if (!plan.sheer && !plan.raise) return plan;
  const move = mover(plan);
  const lifted = (values) => Object.fromEntries(Object.entries(values).map(([name, value]) => (
    [name, Array.isArray(value[0]) ? value.map(move) : move([...value, 0]).slice(0, 2)])));
  return plan.hasOwnRig ? plan : { ...plan, yards: lifted(plan.yards), heads: lifted(plan.heads) };
}

async function ship(source) {
  const { parts, hull } = await loadHull(source);
  const plan = followHull(source);
  const rigging = riggingOf(parts, plan);
  const b = new Builder();
  const solid = new THREE.Mesh(hull, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }));
  const sides = new Solid([hull]);
  const rail = (x, side) => {
    const [reach, y] = brim(sides, [x, side * 12], [0, 0, -side], 11);
    return [side * (12 - reach), y];
  };
  addSquareSails(b, FIRST_COLUMN, plan);
  addLateen(b, FIRST_COLUMN, plan);
  plan.draw?.(b, FIRST_COLUMN, rail);
  addFlags(b, FIRST_COLUMN, plan);
  addGuns(b, solid, plan, plan.gun ?? 1);
  const masts = rigging ? [toGeometry([{
    part: keepPieces(rigging, (piece) => piece.columns[0] > ROPE_COLUMN), region: WHOLE,
  }])] : [];
  const deck = furnish(b, solid, masts, plan, rail);
  const model = b.build();
  const meshes = [[plan.paint ?? plan.image, hull]];
  if (rigging) {
    meshes.push([`${plan.image}_rigging`, toGeometry([{
      part: lighten(thicken(rigging, (column) => column < ROPE_COLUMN, plan.rope), plan.ropeShare), region: WHOLE,
    }])]);
  }
  for (const [name, geometry] of meshes) {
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
  Object.entries(SHIPS).map(([name, plan]) => [name, () => ship(plan)]),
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

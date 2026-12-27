import * as THREE from 'three';
import { worker } from './benches.js';
import { random } from './shared.js';
import { GROUND } from './courts.js';
import {
  anchor, barrel, coil, crate, lantern, pot, sacks,
} from './props.js';
import { cover, dormer } from './roofs.js';
import { cask, netHeap, sign } from './yards.js';

/**
 * Taverne des pirates, où l'on recrute : salle basse en pierre, étage de planches et sa
 * galerie, cuisine en appentis, et dans la cour la table de l'enrôleur. Rien n'y dépasse la
 * taille d'un vrai port : ce sont les objets des hommes qui disent ce qu'on y fait.
 */

const TOWARDS_SEA = Math.PI / 2;
const Y = GROUND + 0.02;
const GALLERY = { height: 1.34, depth: 0.82 };

/** Galerie de l'étage : poteaux, écharpes, plancher et garde-corps. */
function gallery(b, width, front) {
  const { height, depth } = GALLERY;
  const { range } = random(83);
  const half = width / 2;
  b.at(0, 0, front, 0, () => {
    const posts = [-half + 0.06, -half / 3, half / 3, half - 0.06];
    for (const x of posts) {
      b.box('stone', [0.2, 0.16, 0.2], x, 0.05, depth - 0.08);
      b.box('darkPlanks', [0.11, height + 0.5, 0.11], x, (height + 0.5) / 2, depth - 0.08);
      for (const side of [-1, 1]) {
        if (Math.abs(x + side * 0.3) < half) b.beam('darkPlanks', [x, height - 0.36, depth - 0.08], [x + side * 0.28, height - 0.05, depth - 0.08], 0.06);
      }
      b.beam('darkPlanks', [x, height - 0.06, 0], [x, height - 0.06, depth + 0.08], 0.09, 0.1);
    }
    b.box('darkPlanks', [width + 0.12, 0.12, 0.1], 0, height - 0.06, depth - 0.08);
    const count = 7;
    for (let i = 0; i < count; i++) {
      b.box(['planks', 'greyPlanks', 'darkPlanks'][(i * 2) % 3], [width + range(0.02, 0.16), 0.05, depth / count - 0.012], range(-0.03, 0.03), height + 0.02, ((i + 0.5) / count) * depth);
    }
    for (const up of [0.24, 0.46]) b.box('darkPlanks', [width, up > 0.4 ? 0.07 : 0.04, 0.05], 0, height + up, depth - 0.08, 0, 0, range(-0.006, 0.006));
    for (const side of [-1, 1]) for (const up of [0.24, 0.46]) b.box('darkPlanks', [0.05, 0.05, depth - 0.1], side * (half - 0.04), height + up, depth / 2);
    const bars = 19;
    for (let i = 0; i < bars; i++) {
      // Il manque un barreau.
      if (i !== 5) b.box('greyPlanks', [0.035, 0.42, 0.03], ((i + 0.5) / bars - 0.5) * (width - 0.1), height + 0.24, depth - 0.08, 0, 0, range(-0.05, 0.05));
    }
  });
}

/** Vieille voile tendue du toit au garde-corps, au-dessus d'une moitié de la galerie. */
function sailcloth(b, from, to, front, eave) {
  const [out, low] = [front + GALLERY.depth + 0.12, GALLERY.height + 0.86];
  const rows = 4;
  const at = (share, x) => [x, eave + (low - eave) * share - 0.1 * Math.sin(share * Math.PI), front + 0.24 + (out - front - 0.24) * share];
  for (let i = 0; i < rows; i++) {
    const [a, c] = [i / rows, (i + 1) / rows];
    b.sheet('linen', [at(c, from), at(c, to), at(a, to), at(a, from)]);
    b.sheet('sack', [at(c, to), at(c, from), at(a, from), at(a, to)].map(([x, y, z]) => [x, y - 0.012, z]));
  }
  for (const x of [from + 0.04, to - 0.04]) b.box('darkPlanks', [0.06, 0.44, 0.06], x, GALLERY.height + 0.66, front + GALLERY.depth - 0.08);
  b.beam('rope', at(1, from), at(1, to), 0.03);
  // Deux pièces cousues.
  for (const [x, share, tile] of [[from + 0.34, 0.62, 'sack'], [to - 0.42, 0.36, 'brownCloth']]) {
    const [, y, z] = at(share, x);
    b.box(tile, [0.3, 0.012, 0.24], x, y + 0.02, z, Math.atan2(eave - low, out - front - 0.24), 0.12, 0);
  }
}

/** Cuisine en appentis contre le pignon, et sa cheminée de pierre. */
function kitchen(b, side, wall) {
  const [w, d, high, low] = [0.98, 1.5, 1.72, 1.12];
  b.at(side * (wall + w / 2), 0, -0.12, 0, () => {
    b.box('stone', [w, low, d], 0, low / 2, 0);
    const [near, far] = [-side * (w / 2), side * (w / 2)];
    for (const z of [-d / 2, d / 2]) {
      const rim = [[far, low, z], [near, low, z], [near, high, z]];
      b.sheet('stone', (z > 0) === (side < 0) ? rim : rim.reverse());
    }
    const [eave, half] = [far + side * 0.2, d / 2 + 0.16];
    const slope = [[eave, low - 0.06, half], [eave, low - 0.06, -half], [near, high + 0.06, -half], [near, high + 0.06, half]];
    const [low1, low2, high2, high1] = slope;
    if (side > 0) cover(b, 'shingles', [low1, low2], [high1, high2]);
    else cover(b, 'shingles', [low2, low1], [high2, high1]);
    b.sheet('darkPlanks', (side > 0 ? [...slope].reverse() : slope).map(([x, y, z]) => [x, y - 0.05, z]));
    for (const z of [-half, half]) b.beam('darkPlanks', [eave, low - 0.09, z], [near, high + 0.03, z], 0.06, 0.12);
    // Porte basse et billot, côté cour.
    b.at(0.06, 0, d / 2, 0, () => {
      b.box('shadow', [0.4, 0.78, 0.02], 0, 0.42, 0.01);
      for (const edge of [-1, 1]) b.box('darkPlanks', [0.07, 0.84, 0.08], edge * 0.23, 0.42, 0.02);
      b.box('darkPlanks', [0.56, 0.09, 0.1], 0, 0.86, 0.03);
      b.box('glow', [0.2, 0.16, 0.02], 0.04, 0.32, 0.012);
    });
    // La souche déborde du mur et porte la fumée des fourneaux.
    b.at(side * (w / 2 - 0.02), 0, -0.3, 0, () => {
      b.box('stone', [0.42, 1.2, 0.62], 0, 0.6, 0);
      b.box('stone', [0.34, 1.9, 0.4], 0, 1.9, 0);
      b.box('stone', [0.44, 0.1, 0.5], 0, 2.76, 0);
      b.box('coal', [0.22, 0.04, 0.28], 0, 2.82, 0);
      b.mark('smoke', 0, 2.95, 0);
    });
  });
}

/** Pavillon noir à taille d'homme, au bout du faîte. */
function colours(b, x, y, faction) {
  b.cylinder('darkPlanks', [0.03, 0.045, 1.55, 6], x, y + 0.7, 0);
  b.cylinder('rope', [0.055, 0.055, 0.12, 6], x, y + 0.12, 0);
  b.flag(faction, x, y + 1.18, 0, 0.92, 0.58, -Math.PI / 4);
}

const mug = (b, x, y, z) => b.cylinder('bronze', [0.035, 0.04, 0.09, 7], x, y + 0.045, z);

/** Longue table à tréteaux, ses deux bancs, ses chopes et un broc. */
function trestle(b, x, z, turn, seed) {
  const { range } = random(seed);
  b.at(x, Y, z, turn, () => {
    for (let i = 0; i < 3; i++) b.box(i % 2 ? 'greyPlanks' : 'planks', [1.24 + range(-0.04, 0.04), 0.045, 0.145], 0, 0.44, (i - 1) * 0.155);
    for (const end of [-0.45, 0.45]) {
      for (const lean of [-1, 1]) b.beam('darkPlanks', [end, 0, lean * 0.24], [end, 0.42, lean * -0.02], 0.055);
    }
    for (const side of [-1, 1]) {
      b.box('darkPlanks', [1.16, 0.045, 0.17], 0, 0.25, side * 0.42);
      for (const end of [-0.42, 0.42]) b.box('darkPlanks', [0.06, 0.24, 0.15], end, 0.12, side * 0.42);
    }
    for (let i = 0; i < 5; i++) mug(b, range(-0.52, 0.52), 0.46, range(-0.17, 0.17));
    b.cylinder('terracotta', [0.045, 0.075, 0.17, 8], range(-0.1, 0.1), 0.55, 0);
    b.box('planks', [0.24, 0.02, 0.15], 0.3, 0.475, 0.02, 0, 0.3, 0);
    b.add('straw', new THREE.IcosahedronGeometry(0.06, 1).scale(1.5, 0.8, 1), 0.3, 0.52, 0.02);
  });
}

/** Table de l'enrôleur : le registre, la solde et le pavillon jeté sur le devant. */
function enlistment(b, x, z, turn) {
  b.at(x, Y, z, turn, () => {
    b.box('planks', [0.92, 0.05, 0.46], 0, 0.46, 0);
    for (const i of [-0.4, 0.4]) for (const k of [-0.17, 0.17]) b.box('darkPlanks', [0.06, 0.45, 0.06], i, 0.22, k);
    b.box('darkCloth', [0.7, 0.012, 0.47], 0, 0.49, 0.01);
    b.box('darkCloth', [0.7, 0.34, 0.014], 0, 0.32, 0.245);
    // Deux os en croix cousus sur l'étoffe.
    for (const side of [-1, 1]) b.beam('bone', [side * -0.13, 0.24, 0.256], [side * 0.13, 0.4, 0.256], 0.03, 0.01);
    // Registre ouvert, encrier et plume.
    for (const side of [-1, 1]) b.box('linen', [0.15, 0.02, 0.21], side * 0.078, 0.507, 0.02, 0, 0, side * -0.09);
    b.box('leather', [0.33, 0.012, 0.23], 0, 0.498, 0.02);
    b.cylinder('iron', [0.022, 0.032, 0.05, 7], 0.24, 0.52, -0.06);
    b.beam('pale', [0.24, 0.53, -0.06], [0.3, 0.68, -0.1], 0.012, 0.03);
    // Solde : trois piles et une bourse.
    [0.05, 0.09, 0.03].forEach((tall, i) => b.cylinder('gold', [0.028, 0.028, tall, 9], -0.3 + i * 0.065, 0.497 + tall / 2, 0.09 - (i % 2) * 0.06));
    b.add('leather', new THREE.IcosahedronGeometry(0.06, 1).scale(1, 0.85, 1), -0.32, 0.54, -0.1);
    // Tabouret de l'enrôleur.
    b.cylinder('darkPlanks', [0.15, 0.13, 0.28, 8], 0, 0.14, -0.5);
  });
}

/** Panneau d'affiches : l'équipage qu'on cherche. */
function noticeBoard(b, x, z, turn) {
  b.at(x, Y, z, turn, () => {
    for (const side of [-1, 1]) b.cylinder('darkPlanks', [0.045, 0.055, 1.24, 6], side * 0.42, 0.62, 0, 0, 0, side * 0.02);
    for (let i = 0; i < 4; i++) b.box(i % 2 ? 'greyPlanks' : 'planks', [0.92, 0.145, 0.035], 0, 0.62 + i * 0.15, 0.03);
    for (const side of [-1, 1]) b.sheet('shingles', side > 0
      ? [[-0.56, 1.2, 0.2], [0.56, 1.2, 0.2], [0.56, 1.34, 0], [-0.56, 1.34, 0]]
      : [[0.56, 1.2, -0.2], [-0.56, 1.2, -0.2], [-0.56, 1.34, 0], [0.56, 1.34, 0]]);
    for (const [i, up, w, h, lean, tile] of [[-0.27, 0.88, 0.24, 0.32, 0.05, 'linen'], [0.04, 0.82, 0.26, 0.38, -0.04, 'pale'], [0.3, 0.92, 0.18, 0.24, 0.1, 'linen']]) {
      b.box(tile, [w, h, 0.012], i, up, 0.055, 0, 0, lean);
      for (let row = 0; row < 3; row++) b.box('shadow', [w * (row ? 0.66 : 0.5), row ? 0.014 : 0.035, 0.006], i, up + h * (0.3 - row * 0.2), 0.063, 0, 0, lean);
      b.cylinder('wine', [0.02, 0.02, 0.012, 7], i + w * 0.3, up - h * 0.34, 0.064, Math.PI / 2);
    }
  });
}

/** Râtelier contre le mur : fusils debout, sabres pendus par la garde. */
function armsRack(b, x, z) {
  b.at(x, 0, z, 0, () => {
    for (const side of [-1, 1]) b.box('darkPlanks', [0.06, 0.96, 0.07], side * 0.52, 0.52, 0.03);
    b.box('darkPlanks', [1.12, 0.06, 0.12], 0, 0.72, 0.06);
    b.box('darkPlanks', [1.12, 0.07, 0.16], 0, 0.14, 0.07);
    for (let i = 0; i < 4; i++) {
      b.at(-0.4 + i * 0.15, 0.17, 0.1, 0, () => {
        b.box('planks', [0.045, 0.2, 0.07], 0, 0.1, 0.015);
        b.box('planks', [0.032, 0.5, 0.035], 0, 0.42, 0);
        b.cylinder('iron', [0.012, 0.015, 0.64, 6], 0, 0.52, 0.022);
        b.box('gold', [0.04, 0.045, 0.05], 0, 0.24, 0.012);
      });
    }
    for (let i = 0; i < 3; i++) {
      b.tilted([0.2 + i * 0.13, 0.76, 0.14], [0, 0, 0.1 - i * 0.05], () => {
        b.box('leather', [0.028, 0.1, 0.028], 0, 0.04, 0);
        b.box('gold', [0.095, 0.022, 0.05], 0, -0.01, 0);
        b.box('steel', [0.038, 0.4, 0.012], 0.006, -0.22, 0, 0, 0, 0.04);
      });
    }
  });
}

/** Barriques couchées sur leur chantier, trois dessous et deux dessus. */
function casks(b, x, z, turn) {
  b.at(x, GROUND, z, turn, () => {
    for (const [k, up] of [[-0.5, 0], [0, 0], [0.5, 0], [-0.25, 0.42], [0.25, 0.42]]) b.at(0, up, k, 0, () => cask(b, 0.235, 0.62));
    b.cylinder('darkPlanks', [0.13, 0.1, 0.16, 8], 0.52, 0.1, 0);
  });
}

/** Lanternes de la cour, pendues à un fil entre trois poteaux. */
function lights(b, posts) {
  for (const [x, z] of posts) b.cylinder('darkPlanks', [0.04, 0.055, 1.62, 6], x, GROUND + 0.8, z, 0, 0, 0.02);
  posts.slice(1).forEach(([x, z], i) => {
    const [from, to] = [posts[i], [x, z]];
    const at = (share) => [from[0] + (to[0] - from[0]) * share, GROUND + 1.56 - 0.2 * Math.sin(share * Math.PI), from[1] + (to[1] - from[1]) * share];
    const steps = 6;
    for (let k = 0; k < steps; k++) b.line(at(k / steps), at((k + 1) / steps), 0.011);
    for (const share of [1 / 3, 2 / 3]) {
      const [a, y, c] = at(share);
      lantern(b, a, y - 0.13, c);
    }
  });
}

export function tavern(b, style, { x, z, plan: { w, d } }) {
  b.at(x, GROUND, z, TOWARDS_SEA, () => {
    const front = d / 2;
    const eave = 2.36;
    gallery(b, w, front);
    sailcloth(b, -0.02, w / 2 - 0.02, front, eave);
    kitchen(b, -1, w / 2);
    for (const side of [-0.78, 0.78]) dormer(b, style, style.faction, side, eave + 0.16, front - 0.12);
    colours(b, w / 2 + 0.2, eave + 0.95, style.faction);
    armsRack(b, 0.98, front + 0.02);
    b.at(-w / 2 + 0.06, 0, front + GALLERY.depth - 0.06, 0, () => sign(b, 0, 1.3, 0));
    for (const side of [-0.52, 0.52]) lantern(b, side, GALLERY.height - 0.28, front + GALLERY.depth - 0.08);
    // À l'étage : une paillasse roulée, un tonnelet et du linge sur la rampe.
    b.cylinder('sack', [0.1, 0.1, 0.5, 9], -1.12, GALLERY.height + 0.15, front + 0.2, 0, 0, Math.PI / 2);
    barrel(b, 0.35, GALLERY.height + 0.05, front + 0.3, 0.6);
    b.hang(GALLERY.height + 0.5, () => {
      for (const [at, wide, long, tile] of [[-1.02, 0.34, 0.36, 'wine'], [-0.62, 0.24, 0.26, 'linen']]) {
        b.box(tile, [wide, long, 0.02], at, GALLERY.height + 0.48 - long / 2, front + GALLERY.depth - 0.035);
      }
    });
    b.box('stone', [0.9, 0.08, 0.5], 0, 0.02, front + 0.24);
  });
  enlistment(b, 1.15, -1.2, TOWARDS_SEA - 0.15);
  noticeBoard(b, 0.62, -2, 0.25);
  trestle(b, 1.45, 0.35, 0.12, 5);
  trestle(b, 1.75, 1.5, -0.2, 9);
  casks(b, 0.05, 1.86, 0.06);
  lights(b, [[2.72, -1.95], [2.72, 0.05], [2.72, 2.02]]);
  sacks(b, -1.1, Y, 1.85, 0.8);
  crate(b, 2.2, Y, -1.95, 0.36, 0.4);
  crate(b, 1.8, Y, -2, 0.3, 0.1);
  barrel(b, 2.42, Y, -1.52, 0.9);
  coil(b, 2.35, Y, 0.95, 0.8);
  netHeap(b, 2.25, Y, -0.55, 0.6);
  anchor(b, -0.02, Y, -1.98, -0.1, 0.3);
  pot(b, 0.35, Y, 1.15, 3);
  b.mark('stand_merchant', 0.38, Y, -1.28);
  b.mark('stand_guard', 2.05, Y, -1.1, 0);
  worker(b, 'drinker', 0.92, 1.66, -0.2);
  worker(b, 'fiddler', 0.66, -0.42);
  worker(b, 'dancer', 1.4, -0.5);
  // La nuit, il y a du monde.
  b.mark('night_reveller', 1.75, Y, -0.5, Math.PI);
  b.mark('night_tippler', 2.55, Y, 1.4, Math.PI - 0.2);
  b.route('woman', [[0.62, Y, 0.55], [0.85, Y, 0.95], [2, Y, 0.95]]);
}

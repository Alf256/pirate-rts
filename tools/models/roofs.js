import * as THREE from 'three';
import { grid } from './builder.js';
import { slatedLathe, slatedTiers, slates } from './chateau.js';
import { tiledDome, tiledTiers, tiles } from './hacienda.js';

/** Toits, cheminées et lucarnes. La pente suit toujours les tuiles. L'ardoise et la tuile canal se posent rang par rang. */
const SLATE = 'blueRoof';
/** Ce qui couvre un pan, de son bas à son haut ; les autres matières restent à plat. */
const COURSES = { blueRoof: slates, orangeRoof: tiles };
const TIERS = { blueRoof: slatedTiers, orangeRoof: tiledTiers };
export const cover = (b, tile, foot, head) => (COURSES[tile] ? COURSES[tile](b, foot, head) : b.sheet(tile, [...foot, head[1], head[0]]));

const caps = (b, tile, from, to, radius = 0.075) => {
  const [start, end] = [from, to].map((point) => new THREE.Vector3(...point));
  const step = end.clone().sub(start);
  const count = Math.max(2, Math.round(step.length() / 0.36));
  const turn = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), step.clone().normalize());
  for (let i = 0; i < count; i++) {
    const piece = new THREE.CylinderGeometry(radius * 0.86, radius * 1.08, step.length() / count + 0.03, 6, 1, true)
      .applyQuaternion(turn);
    const middle = start.clone().addScaledVector(step, (i + 0.5) / count);
    b.add(tile, piece, middle.x, middle.y, middle.z);
  }
};

/**
 * Toit à deux pans, faîte selon X, posé à la hauteur `y` d'un corps de `w` × `d`.
 * Les pans s'adoucissent en bas, et l'avant-toit déborde de `over`.
 */
export function gableRoof(b, style, w, d, y, { pitch = 0.6, over = 0.26, wall = style.wall } = {}) {
  const rise = d * pitch;
  const slope = rise / (d / 2);
  const half = w / 2 + over;
  const line = (z) => y + rise + 0.09 - slope * z;
  const out = d / 2 + over;
  const profile = [[0, line(0)], [d * 0.34, line(d * 0.34)], [out, line(out) + over * slope * 0.5 + 0.03]];
  const [, , [, eave]] = profile;
  for (const side of [-1, 1]) {
    for (let i = 0; i < 2; i++) {
      const [[z0, y0], [z1, y1]] = [profile[i], profile[i + 1]];
      const at = (x, height, z) => [side * x, height, side * z];
      const [foot, head] = [[at(-half, y1, z1), at(half, y1, z1)], [at(-half, y0, z0), at(half, y0, z0)]];
      cover(b, style.roof, foot, head);
      b.sheet('darkPlanks', [at(half, y1 - 0.07, z1), at(-half, y1 - 0.07, z1), at(-half, y0 - 0.07, z0), at(half, y0 - 0.07, z0)]);
      for (const end of [-1, 1]) {
        b.beam(style.trim, [end * half, y0 - 0.05, side * z0], [end * half, y1 - 0.05, side * z1], 0.07, 0.15);
      }
    }
    b.box(style.trim, [half * 2, 0.08, 0.06], 0, eave - 0.05, side * out);
    const count = Math.round((w + over) / 0.42);
    for (let i = 0; i <= count; i++) {
      b.box('darkPlanks', [0.06, 0.08, over + 0.1], (i / count - 0.5) * w, eave - 0.05, side * (d / 2 + over / 2 - 0.05), side * 0.3);
    }
    const end = side * (w / 2);
    b.sheet(wall, [[end, y, side * (d / 2)], [end, y, -side * (d / 2)], [end, y + rise, 0]], style.isBoarded);
  }
  if (style.roof === SLATE) b.cylinder('steel', [0.06, 0.06, half * 2 + 0.06, 7], 0, line(0) + 0.02, 0, 0, 0, Math.PI / 2);
  else caps(b, style.roof, [-half - 0.02, line(0) + 0.01, 0], [half + 0.02, line(0) + 0.01, 0]);
  return { rise, eave, ridge: line(0), heightAt: line };
}

/** Pans superposés : chaque étage est [demi-largeur, demi-profondeur, hauteur]. */
export function tieredRoof(b, tile, levels, { cap = tile, soffit = 'darkPlanks' } = {}) {
  const corner = ([x, z, y], [i, k]) => [i * x, y, k * z];
  const corners = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
  TIERS[tile]?.(b, levels);
  for (let level = 0; level + 1 < levels.length; level++) {
    const [low, high] = [levels[level], levels[level + 1]];
    corners.forEach((from, i) => {
      const to = corners[(i + 1) % 4];
      const face = [corner(low, from), corner(low, to), corner(high, to), corner(high, from)];
      const [, , right, left] = face;
      const isPoint = right.every((value, axis) => Math.abs(value - left[axis]) < 1e-4);
      if (!TIERS[tile]) b.sheet(tile, isPoint ? face.slice(0, 3) : face);
      if (tile !== SLATE) caps(b, cap, corner(low, from), corner(high, from), 0.055);
    });
  }
  const [x, z, y] = levels[0];
  b.box(soffit, [x * 2 - 0.03, 0.07, z * 2 - 0.03], 0, y - 0.04, 0);
  const [ridge, , top] = levels.at(-1);
  if (ridge > 0.1 && tile === SLATE) b.cylinder('steel', [0.05, 0.05, ridge * 2 + 0.06, 7], 0, top + 0.01, 0, 0, 0, Math.PI / 2);
  else if (ridge > 0.1) caps(b, cap, [-ridge, top + 0.02, 0], [ridge, top + 0.02, 0]);
}

/** Toit à quatre pans, faîte dans la longueur, avec un avant-toit adouci. */
export function hipRoof(b, style, w, d, y, { pitch = 0.42, over = 0.3 } = {}) {
  const rise = d * pitch;
  const ridge = Math.max(0, (w - d) / 2);
  const bend = 0.62;
  tieredRoof(b, style.roof, [
    [w / 2 + over, d / 2 + over, y - 0.02],
    [ridge + (w / 2 - ridge) * bend, (d / 2) * bend, y + 0.02 + rise * (1 - bend) * 0.92],
    [ridge, 0, y + rise],
  ], { cap: style.ridge ?? style.roof });
  return { rise, ridge: y + rise };
}

/** Toit-terrasse à la mode des Espagnols : parapet, tuiles de rive et poutres qui dépassent. */
export function flatRoof(b, style, w, d, y) {
  const [over, height] = [0.05, 0.36];
  b.box('terracotta', [w - 0.1, 0.06, d - 0.1], 0, y + 0.05, 0);
  // Joints clairs du carrelage.
  for (const [length, isAlong] of [[w, true], [d, false]]) {
    const joints = Math.round(length / 0.3);
    for (let i = 1; i < joints; i++) {
      const at = (i / joints - 0.5) * length;
      b.box('ochrePlaster', isAlong ? [0.022, 0.01, d - 0.2] : [w - 0.2, 0.01, 0.022], isAlong ? at : 0, y + 0.084, isAlong ? 0 : at);
    }
  }
  for (const side of [-1, 1]) {
    b.box(style.wall, [w + over * 2, height, 0.16], 0, y + height / 2, side * (d / 2 - 0.03));
    b.box(style.wall, [0.16, height, d + over * 2], side * (w / 2 - 0.03), y + height / 2, 0);
    caps(b, style.roof, [-w / 2 - over, y + height + 0.03, side * (d / 2 - 0.03)], [w / 2 + over, y + height + 0.03, side * (d / 2 - 0.03)], 0.1);
    caps(b, style.roof, [side * (w / 2 - 0.03), y + height + 0.03, -d / 2 - over], [side * (w / 2 - 0.03), y + height + 0.03, d / 2 + over], 0.1);
    const count = Math.round(w / 0.42);
    for (let i = 0; i < count; i++) {
      b.cylinder('darkPlanks', [0.05, 0.05, 0.34, 5], ((i + 0.5) / count - 0.5) * w, y - 0.09, side * (d / 2 + 0.1), Math.PI / 2);
    }
  }
  return y + height + 0.1;
}

/** Vieille coque retournée, la quille en l'air et l'étrave vers +X. */
export function hullRoof(b, w, d, y) {
  const [length, rise] = [w + 1.15, d * 0.62];
  const widthAt = (s) => (d / 2 + 0.34) * (s < 0.5 ? 1 - 0.3 * (1 - s * 2) ** 2 : Math.max(1 - (s * 2 - 1) ** 2.6, 0));
  const at = (s, t, swell = 0) => {
    const angle = t * Math.PI;
    const lift = 0.16 * Math.abs(s * 2 - 1) ** 2;
    return [(s - 0.5) * length + (s > 0.5 ? 0.25 * Math.sin(angle) * (s * 2 - 1) ** 3 : 0),
      y - 0.12 + lift + (rise + swell - lift * 0.4) * Math.sin(angle) ** 0.8,
      -Math.cos(angle) * (widthAt(s) + swell)];
  };
  b.add('darkPlanks', grid(16, 12, (u, v) => [at(u, v), [u, v]]));
  // Virures : chaque bordé recouvre un peu celui du dessous.
  for (let row = 1; row < 12; row++) {
    if (row === 6) continue;
    for (let i = 0; i < 12; i++) {
      b.beam(row % 3 ? 'darkPlanks' : 'greyPlanks', at(i / 12, row / 12, 0.02), at((i + 1) / 12, row / 12, 0.02), 0.045, 0.045);
    }
  }
  for (const t of [0, 1]) for (let i = 0; i < 12; i++) b.beam('planks', at(i / 12, t, 0.03), at((i + 1) / 12, t, 0.03), 0.09, 0.09);
  for (let i = 0; i < 14; i++) b.beam('planks', at(i / 14, 0.5, 0.06), at((i + 1) / 14, 0.5, 0.06), 0.1, 0.16);
  // Tableau arrière et son gouvernail.
  const stern = Array.from({ length: 9 }, (_, i) => at(0, i / 8));
  b.sheet('wine', stern, true);
  b.sheet('wine', [...stern].reverse(), true);
  b.box('planks', [0.09, 0.95, 0.42], -length / 2 - 0.05, y + rise * 0.72, 0);
  // Planches clouées sur une voie d'eau.
  for (const [s, t] of [[0.32, 0.3], [0.62, 0.72], [0.45, 0.68]]) {
    const [x, height, z] = at(s, t, 0.05);
    b.box('planks', [0.6, 0.05, 0.3], x, height, z, (0.5 - t) * -2.4, 0.15, 0);
  }
  return y - 0.12 + rise;
}

/** Cône d'ardoise d'une tour ronde. */
export function coneRoof(b, tile, y, radius, height) {
  const profile = [[1.12, 0], [0.8, 0.24], [0.4, 0.62], [0.02, 1]].map(([r, h]) => [r * radius, h * height]);
  if (tile === SLATE) b.at(0, y, 0, 0, () => slatedLathe(b, profile));
  else b.add(tile, new THREE.LatheGeometry(profile.map((point) => new THREE.Vector2(...point)), 14), 0, y, 0);
  b.cylinder('darkPlanks', [radius * 1.08, radius * 1.02, 0.07, 14], 0, y - 0.03, 0);
  b.cylinder('gold', [0.03, 0.07, 0.4, 6], 0, y + height + 0.12, 0);
}

/** Lucarne tournée vers +Z, dont le mur est au point donné. */
export function dormer(b, style, faction, x, y, z, turn = 0) {
  b.at(0, 0, 0, turn, () => {
    const [w, h, depth] = [0.5, 0.5, 0.62];
    b.box(style.wall, [w, h, depth], x, y + h / 2, z - depth / 2);
    b.picture('window', faction, 0.26, 0.34, x, y + h * 0.5, z + 0.012);
    for (const side of [-1, 1]) b.box(style.frame, [0.05, h, 0.05], x + side * 0.17, y + h / 2, z);
    b.box(style.frame, [w, 0.05, 0.09], x, y + 0.04, z + 0.02);
    const [top, half, front, back] = [y + h + 0.24, w / 2 + 0.09, z + 0.1, z - depth];
    b.sheet(style.wall, [[x - w / 2, y + h, z], [x + w / 2, y + h, z], [x, y + h + 0.2, z]]);
    const eave = y + h - 0.04;
    for (const [foot, head] of [
      [[[x + half, eave, front], [x + half, eave, back]], [[x, top, front], [x, top, back]]],
      [[[x - half, eave, back], [x - half, eave, front]], [[x, top, back], [x, top, front]]],
    ]) {
      cover(b, style.roof, foot, head);
    }
    for (const side of [-1, 1]) {
      b.beam(style.trim, [x, top - 0.03, front], [x + side * half, y + h - 0.07, front], 0.04, 0.07);
    }
  });
}

/** Souche de cheminée, du point donné jusqu'à `top`. */
export function chimney(b, tile, x, y, z, top, width = 0.36) {
  b.box(tile, [width, top - y, width], x, (top + y) / 2, z);
  b.box(tile, [width + 0.12, 0.09, width + 0.12], x, top - 0.12, z);
  b.box('coal', [width * 0.75, 0.05, width * 0.75], x, top + 0.005, z);
  for (const side of [-1, 1]) {
    b.cylinder('terracotta', [0.055, 0.075, 0.2, 7], x + side * width * 0.22, top + 0.1, z);
  }
  b.mark('smoke', x, top + 0.2, z);
}

/** Coupole sur son tambour, avec un épi doré. */
export function dome(b, tile, x, y, z, radius) {
  const profile = [[1.12, 0], [1, 0.12], [0.93, 0.42], [0.72, 0.72], [0.4, 0.94], [0.1, 1.04]];
  if (tile === SLATE) b.at(x, y, z, 0, () => slatedLathe(b, profile.map(([r, h]) => [r * radius, h * radius]), 12));
  else if (tile === 'orangeRoof') b.at(x, y, z, 0, () => tiledDome(b, profile.map(([r, h]) => [r * radius, h * radius]), radius > 0.45 ? 10 : 7));
  else b.add(tile, new THREE.LatheGeometry(profile.map(([r, h]) => new THREE.Vector2(r * radius, h * radius)), 12), x, y, z);
  for (let i = 0; tile !== 'orangeRoof' && i < 6; i++) {
    const angle = (i / 6) * Math.PI * 2;
    for (let k = 1; k + 1 < profile.length; k++) {
      const [from, to] = [profile[k], profile[k + 1]].map(([r, h]) => [
        x + Math.cos(angle) * r * radius * 1.01, y + h * radius + 0.01, z + Math.sin(angle) * r * radius * 1.01,
      ]);
      b.beam(tile === SLATE ? 'steel' : tile, from, to, 0.05, 0.05);
    }
  }
  b.cylinder('gold', [0.07, 0.1, 0.12, 7], x, y + radius * 1.06, z);
  b.cylinder('gold', [0.012, 0.03, 0.42, 5], x, y + radius * 1.06 + 0.25, z);
  b.add('gold', new THREE.SphereGeometry(0.06, 6, 5), x, y + radius * 1.06 + 0.3, z);
}

import { Builder } from './builder.js';
import { court, GROUND } from './courts.js';
import { house, STYLES } from './houses.js';
import { barrel, coil, crate, lampPost, planksPile } from './props.js';
import { gableRoof } from './roofs.js';
import { SCALE } from './ports.js';

/**
 * La charpenterie fine, l'extension française de la scierie, un modèle par niveau : un petit
 * atelier de pierre et son établi, puis un séchoir ouvert où les planches reposent entre des
 * lattes, des fermes de charpente assemblées dans la cour, une chèvre de levage et enfin une
 * carcasse de navire sur cale. La façade regarde +Z ; le milieu du modèle est celui de sa cour.
 */

const F = STYLES.french;
/** Les toits sont d'ardoise grise : le bleu vif des anciens toits français est refusé. */
const SLATED = { ...F, trim: 'pale' };

/** Un apprenti charpentier : `town_life.gd` y pose un villageois. */
const apprentice = (b, x, y, z, turn = 0) => b.mark('stand_carpenter', x, y, z, turn);

/** Chevalet : deux A de bois et une poutre. */
function trestle(b, x, z, turn = 0, length = 1.1, height = 0.5) {
  b.at(x, 0, z, turn, () => {
    for (const s of [-1, 1]) for (const k of [-1, 1]) b.beam('darkPlanks', [(s * length) / 2, 0, k * 0.2], [(s * length) / 2 * 0.92, height, 0], 0.04);
    b.box('darkPlanks', [length + 0.1, 0.07, 0.13], 0, height, 0);
  });
}

/** Des planches qui sèchent, empilées entre des lattes. */
function drying(b, x, z, turn = 0, length = 1.5, rows = 6) {
  b.at(x, 0, z, turn, () => {
    for (const s of [-0.6, 0.6]) b.box('darkPlanks', [0.1, 0.12, 0.62], (s * length) / 1.5, 0.06, 0);
    for (let r = 0; r < rows; r++) {
      for (const s of [-0.62, -0.1, 0.42]) b.box('darkPlanks', [0.05, 0.035, 0.52], (s * length) / 1.5, 0.15 + r * 0.115, 0);
      for (let i = 0; i < 3; i++) b.box(i % 2 ? 'planks' : 'greyPlanks', [length, 0.07, 0.16], 0, 0.2 + r * 0.115, (i - 1) * 0.18);
    }
  });
}

/** Établi : plateau, pieds, étau et rabot. */
function bench(b, x, z, turn = 0, length = 1.3) {
  b.at(x, 0, z, turn, () => {
    b.box('planks', [length, 0.07, 0.42], 0, 0.62, 0);
    for (const s of [-1, 1]) for (const k of [-1, 1]) b.box('darkPlanks', [0.07, 0.62, 0.07], s * (length / 2 - 0.08), 0.31, k * 0.15);
    b.box('darkPlanks', [length - 0.2, 0.05, 0.09], 0, 0.22, 0);
    b.box('iron', [0.1, 0.16, 0.08], length / 2 - 0.1, 0.7, 0.24);
    b.box('darkPlanks', [0.34, 0.04, 0.07], -0.2, 0.67, 0.04);
    b.box('planks', [0.2, 0.1, 0.09], -0.4, 0.7, -0.08);
  });
}

/** Ferme de charpente assemblée sur deux chevalets : l'entrait, deux arbalétriers, un poinçon. */
function truss(b, x, z, turn, span, rise) {
  b.at(x, 0, z, turn, () => {
    trestle(b, -span / 2 + 0.1, 0, Math.PI / 2, 0.5, 0.45);
    trestle(b, span / 2 - 0.1, 0, Math.PI / 2, 0.5, 0.45);
    const y = 0.55;
    b.box('planks', [span, 0.12, 0.12], 0, y, 0);
    b.beam('planks', [-span / 2, y, 0], [0, y + rise, 0], 0.06);
    b.beam('planks', [span / 2, y, 0], [0, y + rise, 0], 0.06);
    b.box('planks', [0.09, rise * 0.9, 0.09], 0, y + rise * 0.45, 0);
    for (const s of [-1, 1]) b.beam('darkPlanks', [0, y + 0.02, 0], [s * span * 0.28, y + rise * 0.55, 0], 0.04);
  });
}

/** Chèvre de levage : deux jambes, une flèche, un palan et une poutre suspendue. */
function gin(b, x, z, turn, height = 2.4) {
  b.at(x, 0, z, turn, () => {
    for (const k of [-1, 1]) b.beam('darkPlanks', [0, 0, k * 0.5], [0, height, 0], 0.07);
    b.beam('darkPlanks', [0.9, 0, 0], [0, height, 0], 0.06);
    b.beam('planks', [-0.2, height, 0], [-1.25, height - 0.15, 0], 0.055);
    b.line([-1.15, height - 0.14, 0], [-1.15, 1.25, 0], 0.016);
    b.box('planks', [1.2, 0.14, 0.14], -1.15, 1.18, 0, 0, 0, 0.12);
    b.cylinder('iron', [0.06, 0.06, 0.18, 8], 0, height, 0, 0, 0, Math.PI / 2);
    b.cylinder('darkPlanks', [0.14, 0.14, 0.4, 8], 0.9, 0.3, 0, Math.PI / 2, 0, 0);
  });
}

/** Une membrure de navire : un U de bois. */
function rib(b, x, width, height) {
  const points = Array.from({ length: 9 }, (_, i) => {
    const a = Math.PI * (i / 8);
    return [x, height - Math.sin(a) * height * 0.96, Math.cos(a) * width];
  });
  for (let i = 0; i < 8; i++) b.beam('planks', points[i], points[i + 1], 0.05);
}

/** Carcasse d'un navire sur cale : quille, étrave, étambot, membrures et premières virures. */
function hullFrame(b, x, z, turn, length) {
  b.at(x, 0, z, turn, () => {
    for (let i = -3; i <= 3; i++) b.box('darkPlanks', [0.14, 0.16, 0.9], (i * length) / 6, 0.08, 0);
    b.box('planks', [length, 0.12, 0.16], 0, 0.28, 0);
    b.beam('planks', [length / 2, 0.28, 0], [length / 2 + 0.18, 0.95, 0], 0.06);
    b.beam('planks', [-length / 2, 0.28, 0], [-length / 2 - 0.1, 0.85, 0], 0.06);
    for (let i = -3; i <= 3; i++) rib(b, (i * length) / 7, 0.5 * Math.cos((i / 3) * 0.9) * 0.9 + 0.1, 0.55 + 0.06 * Math.abs(i));
    for (const y of [0.45, 0.72]) for (const s of [-1, 1]) b.beam('planks', [-length / 2.4, y, s * 0.42], [length / 2.3, y + 0.08, s * 0.38], 0.03);
  });
}

/** Le séchoir : quatre poteaux, des poutres et un toit d'ardoise, ouvert devant. */
function shed(b, w, d, h) {
  for (const i of [-1, 0, 1]) for (const k of [-1, 1]) b.box('darkPlanks', [0.13, h + 0.5, 0.13], (i * w) / 2, h / 2 - 0.25, (k * d) / 2);
  for (const k of [-1, 1]) b.box('darkPlanks', [w + 0.2, 0.13, 0.13], 0, h, (k * d) / 2);
  for (const i of [-1, 0, 1]) b.box('darkPlanks', [0.1, 0.12, d], (i * w) / 2, h, 0);
  b.box('planks', [w, h - 0.15, 0.08], 0, h / 2 - 0.05, -d / 2);
  gableRoof(b, { ...SLATED, wall: 'planks', isBoarded: true }, w, d, h + 0.05, { pitch: 0.45, over: 0.22, wall: 'planks' });
}

/** Le niveau `level` (1 à 5) de la charpenterie, dans le repère de sa cour. */
function carpentry(b, level) {
  const wide = level >= 4 ? 6.8 : level >= 2 ? 6.2 : 4.4;
  court(b, 'wood', level >= 4 ? 0.2 : level >= 2 ? 0.0 : -1.2, 0.1, wide, level >= 3 ? 4.6 : 3.8);
  b.at(-2.0, 0, -0.9, 0, () => house(b, F, { w: 2.2, d: 1.7, storeys: 1, tall: 1.15, isPlain: true, roof: 'steep', chimney: true, dress: 1 }));
  bench(b, -2.3, 1.2, 0.2, 1.4);
  planksPile(b, -1.1, 0, 1.75, 0.1, 1.3);
  apprentice(b, -1.8, 0, 1.5, 2.8);
  if (level >= 2) {
    b.at(1.3, 0, -1.2, 0, () => {
      shed(b, 3.0, 1.6, 1.5);
      drying(b, -0.8, 0, 0, 1.2, 5);
      drying(b, 0.8, 0, 0, 1.2, level >= 5 ? 7 : 5);
    });
    barrel(b, 1.4, GROUND, 1.9, 1);
  }
  if (level >= 3) {
    truss(b, 0.0, 1.6, 0.0, 2.8, 0.9);
    coil(b, 1.25, GROUND, 2.05, 1.0);
    lampPost(b, -3.0, 0, 0.4, 0);
    apprentice(b, 0.2, 0, 2.2, 3.1);
  }
  if (level >= 4) {
    truss(b, 2.8, 1.5, 0.3, 1.8, 0.6);
    gin(b, 3.35, -0.15, Math.PI, 2.3);
    crate(b, -2.9, GROUND, -1.9, 0.5, 0.2);
    apprentice(b, 1.4, 0, 2.2, 3.0);
  }
  if (level >= 5) {
    hullFrame(b, 1.5, 0.45, 0.0, 2.3);
    barrel(b, 2.0, GROUND, 2.1, 1);
    apprentice(b, 0.4, 0, -1.1, 0.4);
  }
}

export { carpentry };

function built(level) {
  const b = new Builder();
  carpentry(b, level);
  return b.build(SCALE);
}

export const carpentries = Object.fromEntries([1, 2, 3, 4, 5].map((level) => [`carpentry_${level}`, () => built(level)]));

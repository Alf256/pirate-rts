import { arsenalShell } from './arsenal.js';
import { Builder } from './builder.js';
import {
  atHall, atTower, DECKS, HALL_KINDS, hallOf, LANDMARKS,
} from './buildings.js';
import { leaning, levelsOf, roof, STYLES, walls } from './houses.js';
import { missionShell } from './landmarks.js';
import { atMagazine, magazine } from './magazines.js';
import { mintShell } from './mint.js';
import { GROUND, platform } from './courts.js';
import { SCALE } from './ports.js';
import { tower } from './towers.js';
import { footings, layered, places, scaffold, stakes, supplies, wallTop } from './worksite_parts.js';
import { lightTower } from './wreckers_light.js';
import { lighthouseAt, lighthouseTower } from './lighthouse.js';

/**
 * Chantiers des bâtiments : fondations, charpente, murs, toit. Chaque couche porte
 * le nom des stades où elle se voit : `stage_2_4` va de la charpente au toit.
 */

/** Poteaux, sablières et écharpes de chaque étage, avant les murs. */
function posts(b, levels) {
  for (const { w, d, from, height } of levels) {
    for (const y of [from, from + height - 0.06]) {
      for (const side of [-1, 1]) {
        b.box('planks', [w + 0.12, 0.13, 0.13], 0, y, (side * d) / 2);
        b.box('planks', [0.13, 0.13, d + 0.12], (side * w) / 2, y, 0);
      }
    }
    for (const side of [-1, 1]) {
      for (const x of places(w)) b.box('planks', [0.12, height, 0.12], x, from + height / 2, (side * d) / 2);
      for (const z of places(d).slice(1, -1)) b.box('planks', [0.12, height, 0.12], (side * w) / 2, from + height / 2, z);
      for (const end of [-1, 1]) {
        b.beam('planks', [end * (w / 2 - 0.05), from + 0.1, (side * d) / 2], [end * (w / 2 - 0.6), from + height - 0.12, (side * d) / 2], 0.08);
        b.beam('planks', [(side * w) / 2, from + 0.1, end * (d / 2 - 0.05)], [(side * w) / 2, from + height - 0.12, end * (d / 2 - 0.5)], 0.08);
      }
    }
  }
}

/** Faîte plus court que le corps : 0 pour un toit à deux pans. */
const hipOf = ({ faction }, { w, d, isPlain, roof: shape }) => {
  if (shape) return w;
  if (faction === 'spanish') return w - d;
  if (faction !== 'french') return w;
  return isPlain ? w - d : w - 0.8;
};

/** Fermes, faîtière et lattes : un toit sans ses tuiles. */
function rafters(b, { w, d, from, height }, ridge, length) {
  const y = from + height;
  const [half, top] = [length / 2, ridge - 0.14];
  const isHipped = length < w - 0.1;
  for (const x of places(length, 0.7)) {
    for (const side of [-1, 1]) b.beam('planks', [x, y, (side * d) / 2], [x, top, 0], 0.09);
    b.box('planks', [0.09, 0.1, d], x, y + 0.02, 0);
    b.box('planks', [0.07, top - y, 0.07], x, (y + top) / 2, 0);
  }
  b.box('planks', [length + 0.2, 0.11, 0.1], 0, top, 0);
  if (isHipped) {
    for (const end of [-1, 1]) {
      for (const side of [-1, 0, 1]) b.beam('planks', [(end * w) / 2, y, (side * d) / 2], [end * half, top, 0], 0.09);
    }
  }
  for (const share of [0.25, 0.5, 0.75]) {
    const reach = half + (w / 2 - half) * (1 - share);
    for (const side of [-1, 1]) {
      const [height_, z] = [y + (top - y) * share + 0.05, side * (d / 2) * (1 - share)];
      b.beam('darkPlanks', [-reach, height_, z], [reach, height_, z], 0.05);
    }
  }
}

/** Ce qui monte avec les murs d'un corps de logis, et sa hauteur aux deux derniers stades. */
const SHELLS = {
  mission: { draw: missionShell, cuts: [1.9, 2.6] },
  royal_arsenal: { draw: arsenalShell, cuts: [1.7, 3.1] },
  mint: { draw: mintShell, cuts: [2.05, 3.1] },
};

/** Chantier d'un bâtiment dont le corps de logis est une maison. */
function hallSite(kind, style) {
  const hall = hallOf(kind, style);
  const { plan, deck } = hall;
  const levels = levelsOf(style, plan);
  const last = levels.at(-1);
  const top = last.from + last.height;
  const ridge = roof(new Builder(), style, plan);
  const length = hipOf(style, { ...plan, w: last.w, d: last.d });
  const shell = SHELLS[kind];
  const inHall = (draw) => (b) => atHall(b, hall, () => leaning(b, style, () => draw(b)));
  return layered({
    '1_1': inHall((b) => stakes(b, plan.w, plan.d)),
    '1_2': inHall((b) => footings(b, plan.w, plan.d)),
    '1_4': (b) => {
      if (deck) {
        platform(b, style, ...deck);
        supplies(b, 1.45, GROUND + 0.02, 0.45, Math.PI / 2);
      } else supplies(b, -0.4, 0, plan.d / 2 + 1.5);
    },
    '2_2': inHall((b) => posts(b, levels)),
    '2_4': inHall((b) => {
      rafters(b, last, ridge, length);
      b.at(0, 0, last.d / 2, 0, () => scaffold(b, last.w, top - 0.35));
      b.at(-last.w / 2, 0, 0, -Math.PI / 2, () => scaffold(b, last.d, top - 0.35, { hasLadder: false }));
    }),
    '3_4': inHall((b) => {
      walls(b, style, plan);
      if (!plan.isOpen) wallTop(b, style.isBoarded ? 'darkPlanks' : style.wall, last.w, last.d, top);
    }),
    ...(shell && {
      '3_3': (b) => b.below(GROUND + shell.cuts[0], () => shell.draw(b, style, hall)),
    }),
    // Les tuiles montent depuis l'avant-toit.
    '4_4': (b) => {
      const height = (deck ? GROUND : 0) + top + (ridge - top) * 0.5;
      inHall(() => b.below(height, () => roof(b, style, { ...plan, chimney: false, dormers: null })))(b);
      if (shell) b.below(GROUND + shell.cuts[1], () => shell.draw(b, style, hall));
    },
  }, SCALE);
}

/** Chantier d'un ouvrage qui monte d'un bloc : `cuts` donne sa hauteur aux trois derniers stades. */
function risingSite(style, { deck, at, size: [w, d], cuts, draw, top = () => {}, frame = () => {}, supply }) {
  const cut = (i) => (b) => {
    b.below(GROUND + cuts[i], () => draw(b, style));
    at(b, () => top(b, cuts[i]));
  };
  return layered({
    '1_1': (b) => at(b, () => stakes(b, w, d)),
    '1_2': (b) => at(b, () => footings(b, w - 0.3, d - 0.3)),
    '1_4': (b) => {
      platform(b, style, ...deck);
      supplies(b, ...supply);
    },
    '2_2': cut(0),
    '3_3': cut(1),
    '4_4': cut(2),
    '2_4': (b) => at(b, () => frame(b)),
  }, SCALE);
}

/** Dessus d'une tour ronde coupée. */
function roundTop(b, y, tile = 'stone') {
  b.cylinder(tile, [1.36, 1.36, 0.05, 18], 0, y - 0.03, 0);
  b.cylinder('darkPlanks', [0.95, 0.95, 0.05, 14], 0, y, 0);
}

function towerSite(style) {
  const isWooden = style.faction === 'pirate';
  const squareTop = (b, y) => wallTop(b, style.wall, 2.3, 2.3, y);
  return risingSite(style, {
    deck: DECKS.tower,
    at: atTower,
    size: [2.8, 2.8],
    supply: [1.35, GROUND + 0.02, 1.05, 0.2],
    cuts: isWooden ? [1.75, 3.42, 4.7] : [1.05, 2.1, 3.12],
    draw: (b) => atTower(b, () => tower(b, style)),
    top: { pirate: () => {}, spanish: squareTop }[style.faction] ?? roundTop,
    frame: (b) => {
      for (const turn of [0, Math.PI / 2]) {
        b.at(0, 0, 0, turn + Math.PI, () => b.at(0, 0, 1.38, 0, () => scaffold(b, 2.6, 3.1, { hasLadder: !turn, reach: 0.5 })));
      }
    },
  });
}

function magazineSite(style) {
  const [w, d] = [2.6, 2.9];
  const isVaulted = style.faction === 'french' || style.faction === 'english';
  const tops = {
    spanish: (b, y) => { if (y < 2) roundTop(b, y, style.wall); },
    pirate: (b, y) => { if (y < 1.5) wallTop(b, 'darkPlanks', 2.4, 2.4, y); },
  };
  return risingSite(style, {
    deck: DECKS.powder_mill,
    at: atMagazine,
    size: [w, d],
    supply: [1.35, GROUND + 0.02, -0.5, Math.PI / 2],
    cuts: { spanish: [0.75, 1.9, 2.7], pirate: [0.62, 1.3, 2] }[style.faction] ?? [0.75, 1.63, 2.3],
    draw: (b) => magazine(b, style),
    top: tops[style.faction] ?? ((b, y) => { if (y < 2) wallTop(b, 'stone', w, d, y); }),
    frame: (b) => {
      // Cintres de bois qui portent la voûte.
      for (const x of isVaulted ? [-1.1, -0.4, 0.4, 1.1] : []) {
        const at = (i) => [x, 1.55 + Math.sin((i / 8) * Math.PI) * 1.33, Math.cos((i / 8) * Math.PI) * 1.33];
        for (let i = 0; i < 8; i++) b.beam('planks', at(i), at(i + 1), 0.1);
        b.box('planks', [0.1, 1.33, 0.1], x, 2.2, 0);
        b.box('planks', [0.1, 1.5, 0.1], x, 0.8, 0);
      }
      b.at(w / 2, 0, 0, Math.PI / 2, () => scaffold(b, d, 1.9));
    },
  });
}

function lightSite(style) {
  return risingSite(style, {
    deck: DECKS.wreckers_light,
    at: (b, draw) => b.at(-0.75, GROUND, -0.35, 0, draw),
    size: [2.3, 2.3],
    supply: [1.35, GROUND + 0.02, 0.6, Math.PI / 2],
    cuts: [1.5, 3.2, 5],
    draw: lightTower,
    top: (b, y) => {
      const radius = 1.12 - y * 0.085;
      b.cylinder('darkPlanks', [radius - 0.06, radius - 0.06, 0.05, 14], 0, y - 0.03, 0);
      b.cylinder('shadow', [radius - 0.2, radius - 0.2, 0.05, 14], 0, y, 0);
    },
    frame: (b) => {
      for (const turn of [Math.PI / 2, 0]) {
        b.at(0, 0, 0, turn, () => b.at(0, 0, 1.3, 0, () => scaffold(b, 2.3, 4.6, { hasLadder: turn > 0, reach: 0.5 })));
      }
    },
  });
}

function lighthouseSite(style) {
  const isSquare = style.faction === 'spanish';
  return risingSite(style, {
    deck: DECKS.lighthouse,
    at: lighthouseAt,
    size: [2.5, 2.5],
    supply: [1.2, GROUND + 0.02, 1.2, Math.PI / 2],
    cuts: [1.6, 3.8, 5.9],
    draw: lighthouseTower,
    top: (b, y) => {
      if (isSquare) {
        const side = y < 2.5 ? 2.3 : y < 4.6 ? 2 : 1.72;
        wallTop(b, style.wall, side, side, y);
        return;
      }
      const radius = 1.14 - y * 0.056;
      b.cylinder('darkPlanks', [radius - 0.05, radius - 0.05, 0.05, 18], 0, y - 0.03, 0);
      b.cylinder('shadow', [radius - 0.22, radius - 0.22, 0.05, 18], 0, y, 0);
    },
    frame: (b) => {
      for (const turn of [0, Math.PI / 2]) {
        b.at(0, 0, 0, turn, () => b.at(0, 0, 1.36, 0, () => scaffold(b, 2.5, 5.7, { hasLadder: !turn, reach: 0.5 })));
      }
    },
  });
}

/** Chantiers des bâtiments uniques sans corps de logis. */
const RISING = { wreckers_light: lightSite };
const OTHERS = { tower: towerSite, powder_mill: magazineSite };

export const worksites = Object.fromEntries(
  Object.keys(STYLES).flatMap((faction) => [
    ...[
      ...HALL_KINDS.filter((kind) => !Object.values(LANDMARKS).flat().includes(kind)), ...(LANDMARKS[faction] ?? []),
    ].map((kind) => [
      `site_${kind}_${faction}`,
      () => RISING[kind]?.(STYLES[faction]) ?? hallSite(kind, STYLES[faction]),
    ]),
    ...Object.entries(OTHERS).map(([kind, draw]) => [`site_${kind}_${faction}`, () => draw(STYLES[faction])]),
    ...(faction === 'pirate' ? [] : [[`site_lighthouse_${faction}`, () => lighthouseSite(STYLES[faction])]]),
  ]),
);

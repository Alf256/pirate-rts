import * as THREE from 'three';
import { cross, FLAGS, lily } from './emblems.js';
import { foliage } from './foliage.js';
import { paintPictures } from './pictures.js';
import { canvas, fractal, Relief, shade } from './relief.js';
import { random } from './shared.js';

/** Place de chaque matière dans l'image commune, en cases de 512 pixels. */
export const TILES = [
  'planks', 'darkPlanks', 'greyPlanks', 'stone',
  'redRoof', 'blueRoof', 'orangeRoof', 'shingles',
  'plaster', 'whitePlaster', 'ochrePlaster', 'paleStone',
  'swatches', 'paving', 'thatch', 'crateSide',
];
export const SWATCHES = {
  iron: '#2a2c31', gold: '#e0a93f', glass: '#1f2c38', rope: '#4a3521', pale: '#e8dcc0', wine: '#7a2622',
  tealShutter: '#3f6f73', blueShutter: '#2f4f93', redShutter: '#8d3022', skin: '#c98f63', tan: '#9c6540',
  hair: '#2b1c12',
  redCloth: '#a32a24', whiteCloth: '#e5dcc4', blueCloth: '#2c57a8', yellowCloth: '#d3a13a',
  darkCloth: '#33302b', brownCloth: '#6f4a2c',
  sand: '#c8a873', leaf: '#5f7a33', shadow: '#17110c', terracotta: '#b5562f', straw: '#dcb866',
  strawBand: '#7b4a26',
  glow: '#ffdf8e', bronze: '#8a6a35', steel: '#9aa1a8', linen: '#d6c39a', olive: '#6a6a3c', coal: '#1b1a19',
  flower: '#d6456a', leafDark: '#33501f', sack: '#b08f5e', leather: '#5b3820', greenCloth: '#4fb35c', bone: '#e6dcc4',
};
/** Trente-six teintes au plus : au-delà, elles débordent sur la matière voisine. */
export const SWATCH_COLUMNS = 6;
export const FACTIONS = ['english', 'french', 'spanish', 'pirate'];
export const ATLAS_COLUMNS = 4;
/** Les matières, puis une rangée d'images : portes, fenêtres et bannières. */
export const ATLAS_ROWS = 5;
const CELL = 512;

const { next, range } = random(7);

function speckle(context, w, h, count, strength) {
  for (let i = 0; i < count; i++) {
    context.fillStyle = `rgba(${next() < 0.5 ? '40,25,10' : '255,245,220'},${next() * strength})`;
    context.fillRect(next() * w, next() * h, range(1, 9), range(1, 4));
  }
}

/** Planches le long de l'image, avec leurs joints, leurs clous et leurs fentes. */
function boards(relief, color, rows, { from = 0, height = relief.height, wear = 0.2 } = {}) {
  const { width: w } = relief;
  const size = height / rows;
  relief.rect(shade(color, 0.16), 0.05, 0, from, w, height);
  for (let row = 0; row < rows; row++) {
    let x = -range(0, 260);
    const y = from + row * size;
    while (x < w) {
      const length = range(230, 420);
      const tint = shade(color, range(0.78, 1.2), range(-0.012, 0.012));
      relief.slab(tint, range(0.72, 0.9), x + 1.5, y + 1.5, length - 3, size - 3, 3, 3);
      for (const end of [x + 9, x + length - 9]) {
        for (const place of [0.25, 0.75]) {
          relief.fill('#1a120b', 0.45, (context) => context.arc(end, y + size * place, 2.2, 0, 7));
        }
      }
      if (next() < 0.5 + wear) {
        // Fente qui suit le fil du bois.
        const start = x + range(20, length * 0.6);
        relief.rect(shade(color, 0.3), 0.35, start, y + size * range(0.25, 0.75), range(30, 110), 1.6, 1);
      }
      if (next() < 0.35) {
        const [kx, ky] = [x + range(30, length - 30), y + size * range(0.3, 0.7)];
        relief.fill(shade(color, 0.5), 0.6, (context) => context.ellipse(kx, ky, 7, 4, 0, 0, 7));
        relief.fill(shade(color, 0.3), 0.5, (context) => context.ellipse(kx, ky, 3.5, 2, 0, 0, 7));
      }
      x += length;
    }
  }
}

const planks = (color, rows = 8, options = {}) => (relief) => {
  boards(relief, color, rows, options);
  relief.finish({ grain: [70, 3.2], tone: 0.42, rough: 0.12, stain: options.stain ?? 0.3, bump: 4 });
};

/** Tuiles rondes : des rangs de dos et de creux qui se recouvrent. */
function roundTiles(color) {
  const [columns, rows] = [12, 10];
  const tones = Array.from({ length: 400 }, () => range(0.72, 1.2));
  return (relief) => {
    const { width: w, height: h } = relief;
    relief.rect(color, 0.5, 0, 0, w, h);
    const cell = (x, y) => {
      const column = Math.floor((x / w) * columns);
      const across = ((x / w) * columns) % 1;
      const isBack = across < 0.62;
      const along = ((y / h) * rows + (isBack ? 0 : 0.5) + tones[column + 40] * 0.16) % 1;
      const row = Math.floor((y / h) * rows + (isBack ? 0 : 0.5));
      const arch = isBack ? Math.sin((across / 0.62) * Math.PI) ** 0.7 : 0.12;
      return {
        height: 0.18 + arch * 0.55 + along * 0.22,
        hollow: (isBack ? 0.24 * (1 - arch) : 0.28) + (along < 0.1 ? 0.26 : 0),
        light: tones[(column * 31 + row * 7 + (isBack ? 0 : 97)) % 400] * (along > 0.93 ? 1.2 : 1),
      };
    };
    relief.finish({ grain: [7, 9], tone: 0.24, rough: 0.05, stain: 0.45, dirt: '#5b4a38', bump: 9, shape: cell });
  };
}

/** Ardoises ou bardeaux : des rangs décalés de plaques inégales. */
function flatTiles(color, rows, width, { rugged = 0, dirt = '#39403a' } = {}) {
  return (relief) => {
    const { width: w, height: h } = relief;
    const size = h / rows;
    relief.rect(shade(color, 0.22), 0.05, 0, 0, w, h);
    for (let row = rows; row >= -1; row--) {
      let x = -range(0, width);
      while (x < w) {
        const length = width * range(1 - rugged, 1 + rugged * 0.8);
        const drop = size * (1.12 + range(-0.5, 0.5) * rugged * 0.5);
        const tint = shade(color, range(0.72, 1.24), range(-0.015, 0.015));
        for (const [step, height] of [[0, 0.35], [0.35, 0.55], [0.7, 0.8]]) {
          relief.rect(tint, height, x + 1.2, row * size + drop * step, length - 2.4, drop * (1 - step), [0, 0, 4, 4]);
        }
        relief.rect(shade(color, 0.3), 0.2, x + 1.2, row * size + drop - 1.5, length - 2.4, 3);
        x += length;
      }
    }
    relief.finish({
      grain: rugged ? [3, 40] : [16, 10], tone: rugged ? 0.4 : 0.2, rough: 0.07, stain: 0.5, dirt, bump: 5,
    });
  };
}

/** Crépi taché, fendu, et tombé par endroits sur la brique. */
function plaster(color, bricks = 2) {
  return (relief) => {
    const { width: w, height: h } = relief;
    relief.rect(color, 0.7, 0, 0, w, h);
    for (let i = 0; i < bricks; i++) {
      const [x, y] = [range(60, w - 110), range(60, h - 90)];
      const edge = Array.from({ length: 16 }, (_, k) => {
        const angle = (k / 16) * Math.PI * 2;
        return [x + Math.cos(angle) * range(24, 36), y + Math.sin(angle) * range(13, 21)];
      });
      const hole = (context) => edge.forEach((point) => context.lineTo(...point));
      relief.fill(shade(color, 0.5), 0.35, hole);
      relief.clip(hole);
      for (let row = -1; row < 2; row++) {
        for (let k = -1; k < 1; k++) {
          const at = x + k * 25 + (row & 1) * 12;
          relief.slab(shade('#a86a4c', range(0.8, 1.15)), 0.52, at, y + row * 13 - 5, 23, 11, 2, 2);
        }
      }
      relief.unclip();
    }
    for (let i = 0; i < 5; i++) {
      let [x, y] = [range(0, w), range(0, h)];
      for (let k = 0; k < 14; k++) {
        relief.rect(shade(color, 0.55), 0.5, x, y, 1.6, range(5, 12));
        x += range(-5, 5);
        y += 8;
      }
    }
    relief.finish({ grain: [11, 11], tone: 0.13, rough: 0.12, stain: 0.42, dirt: '#8d7750', bump: 3 });
  };
}

/** Pierres de taille inégales, au dos arrondi. */
function stones(color, joint, { rows = 8, long = [44, 112], moss = 0.35 } = {}) {
  return (relief) => {
    const { width: w, height: h } = relief;
    relief.rect(joint, 0.08, 0, 0, w, h);
    const size = h / rows;
    for (let row = 0; row < rows; row++) {
      let x = -range(0, 60);
      while (x < w) {
        const length = range(...long);
        const tint = shade(color, range(0.8, 1.16), range(-0.02, 0.02));
        relief.slab(tint, range(0.7, 0.95), x + 2, row * size + 2, length - 4, size - 4, 9, 6);
        x += length;
      }
    }
    relief.finish({ grain: [13, 11], tone: 0.3, rough: 0.2, stain: moss, dirt: '#59603a', bump: 5, dark: 0.8 });
  };
}

function thatch(relief) {
  const { width: w, height: h } = relief;
  relief.rect('#6d5526', 0.2, 0, 0, w, h);
  for (let y = -30; y < h; y += 6) {
    for (let x = 0; x < w; x += 4) {
      relief.rect(shade('#c9a552', range(0.55, 1.2)), range(0.4, 0.9), x + range(-3, 3), y + range(-8, 8), 2.4, range(26, 52), 1);
    }
  }
  relief.finish({ grain: [3, 40], tone: 0.3, rough: 0.1, stain: 0.3, bump: 4 });
}

/** Côté de caisse : planches, cadre et écharpe. */
function crateSide(relief) {
  const { width: w, height: h } = relief;
  boards(relief, '#a9793f', 5);
  const edge = w * 0.13;
  for (const [x, y, a, b] of [[0, 0, w, edge], [0, h - edge, w, edge], [0, 0, edge, h], [w - edge, 0, edge, h]]) {
    relief.slab(shade('#8a5f30', range(0.9, 1.1)), 1, x + 2, y + 2, a - 4, b - 4, 4, 5);
  }
  relief.fill(shade('#7d552b', 1), 0.95, (context) => {
    context.moveTo(edge, h - edge * 1.9);
    context.lineTo(w - edge * 1.9, edge);
    context.lineTo(w - edge, edge * 1.9);
    context.lineTo(edge * 1.9, h - edge);
  });
  relief.finish({ grain: [60, 4], tone: 0.35, rough: 0.1, stain: 0.3, bump: 4 });
}

function swatches(relief) {
  const { width: w, height: h } = relief;
  const size = w / SWATCH_COLUMNS;
  Object.values(SWATCHES).forEach((color, index) => {
    relief.rect(color, 0.5, (index % SWATCH_COLUMNS) * size, Math.floor(index / SWATCH_COLUMNS) * size, size, size);
  });
  relief.finish({ tone: 0, rough: 0, stain: 0, bump: 0 });
}

const PAINTERS = {
  planks: planks('#a87440'),
  darkPlanks: planks('#5f3d24', 7),
  greyPlanks: planks('#7b6a53', 8, { wear: 0.5, stain: 0.45 }),
  stone: stones('#a89880', '#6a5e4c', { moss: 0.22 }),
  redRoof: roundTiles('#99432f'),
  blueRoof: flatTiles('#3d5f97', 11, 38),
  orangeRoof: roundTiles('#c0683a'),
  shingles: flatTiles('#7a6349', 9, 34, { rugged: 0.45, dirt: '#4a4f36' }),
  plaster: plaster('#ddc9a0'),
  whitePlaster: plaster('#e9e0c9', 1),
  ochrePlaster: plaster('#dfbd84', 2),
  paleStone: stones('#d3bb90', '#8c7850', { rows: 7, moss: 0.14 }),
  swatches,
  paving: stones('#b7a17a', '#85714f', { rows: 9, long: [50, 84], moss: 0.16 }),
  thatch,
  crateSide,
};

/** Dessine les matières une seule fois pour la couleur et pour le relief. */
const once = (paint) => {
  let made;
  return () => (made ??= paint());
};

function assemble(width, height, pieces) {
  const [color, bump] = [canvas(width, height), canvas(width, height)];
  for (const { relief, x, y } of pieces) {
    color.getContext('2d').drawImage(relief.color.canvas, x, y);
    bump.getContext('2d').drawImage(relief.depth.canvas, x, y);
  }
  return { color, bump };
}

const atlas = once(() => {
  const place = (index) => ({
    x: (index % ATLAS_COLUMNS) * CELL, y: Math.floor(index / ATLAS_COLUMNS) * CELL,
  });
  const drawn = (paint, index) => {
    const relief = new Relief(CELL, CELL);
    paint(relief);
    return { relief, ...place(index) };
  };
  return assemble(CELL * ATLAS_COLUMNS, CELL * ATLAS_ROWS, [
    ...TILES.map((name, index) => drawn(PAINTERS[name], index)),
    ...FACTIONS.map((faction, index) =>
      drawn((relief) => paintPictures(relief, faction), TILES.length + index)),
  ]);
});

const HULLS = {
  english: { wood: '#8a5a30', band: '#23406f', trim: '#d9a74c' },
  french: { wood: '#b8823f', band: '#2b57ac', trim: '#eec05a' },
  spanish: { wood: '#80492a', band: '#6b2a1c', trim: '#f0bb42' },
  pirate: { wood: '#463630', band: '#7c211c', trim: '#6b5743' },
};

/** Une bande par civilisation : la muraille du navire, de la poupe à la proue. */
const hulls = once(() => {
  const [w, h] = [2048, 512];
  return assemble(w, h * FACTIONS.length, FACTIONS.map((faction, index) => {
    const { wood, band, trim } = HULLS[faction];
    const relief = new Relief(w, h);
    boards(relief, wood, 15, { wear: 0.3 });
    boards(relief, band, 2, { from: h * 0.13, height: h * 0.16 });
    // Carène goudronnée, puis préceintes et moulures en relief.
    boards(relief, shade(wood, 0.42), 4, { from: h * 0.74, height: h * 0.26 });
    for (const [y, height] of [[0.42, 0.035], [0.56, 0.035]]) {
      relief.slab(shade(wood, 0.62), 1, -5, h * y, w + 10, h * height, 2, 4);
    }
    for (const [y, height] of [[0, 0.03], [0.11, 0.022], [0.29, 0.022]]) {
      relief.slab(trim, 1, -5, h * y, w + 10, h * height, 2, 3);
    }
    if (faction !== 'pirate') {
      // Frise dorée sur la bande peinte.
      for (let x = 14; x < w; x += 44) {
        relief.fill(trim, 0.95, (context) => context.ellipse(x, h * 0.21, 5, 11, 0.5, 0, 7));
      }
    }
    relief.finish({ grain: [90, 4], tone: 0.4, rough: 0.1, stain: 0.3, bump: 4 });
    return { relief, x: 0, y: index * h };
  }));
});

const SAIL_MARKS = {
  english: (context, s) => {
    context.save();
    context.translate(s * 0.3, s * 0.28);
    cross(context, s * 0.4, s * 0.44, 'rgba(172,40,32,.88)', s * 0.09);
    context.restore();
  },
  french: (context, s) => lily(context, s / 2, s / 2, s * 0.24, 'rgba(38,82,170,.88)'),
  spanish: (context, s) => {
    context.strokeStyle = 'rgba(178,40,28,.88)';
    context.lineWidth = s * 0.075;
    context.beginPath();
    context.moveTo(s * 0.28, s * 0.28);
    context.lineTo(s * 0.72, s * 0.72);
    context.moveTo(s * 0.72, s * 0.28);
    context.lineTo(s * 0.28, s * 0.72);
    context.stroke();
  },
  pirate: () => {},
};

function sail(context, s, faction, marked) {
  const isPirate = faction === 'pirate';
  context.fillStyle = isPirate ? '#cdb98f' : '#efe2c2';
  context.fillRect(0, 0, s, s);
  if (isPirate) {
    context.fillStyle = 'rgba(138,34,27,.88)';
    for (let i = 0; i < 7; i += 2) context.fillRect((i * s) / 7, 0, s / 7, s);
  }
  // Laizes cousues, bandes de ris et leurs garcettes.
  for (let i = 1; i < 9; i++) {
    context.fillStyle = 'rgba(110,80,40,.3)';
    context.fillRect((i * s) / 9, 0, 2, s);
    context.fillStyle = 'rgba(255,250,235,.3)';
    context.fillRect((i * s) / 9 + 2, 0, 2, s);
  }
  for (const y of [0.16, 0.3]) {
    context.fillStyle = 'rgba(120,90,50,.28)';
    context.fillRect(0, s * y, s, s * 0.022);
    context.fillStyle = 'rgba(90,62,32,.75)';
    for (let i = 0; i < 14; i++) context.fillRect(((i + 0.5) * s) / 14, s * y, 2.5, s * 0.055);
  }
  // Ralingue sur les bords.
  context.strokeStyle = 'rgba(96,66,34,.7)';
  context.lineWidth = s * 0.018;
  context.strokeRect(0, 0, s, s);
  speckle(context, s, s, 700, 0.06);
  const image = context.getImageData(0, 0, s, s);
  for (let i = 0; i < s * s; i++) {
    // Plis verticaux et taches de sel.
    const [x, y] = [i % s, Math.floor(i / s)];
    const fold = fractal(x / 34, y / 150, 3) - 0.5;
    const spot = Math.max(0, fractal(x / 60 + 40, y / 60, 4) - 0.52) * 0.9;
    for (let k = 0; k < 3; k++) image.data[i * 4 + k] *= 1 + fold * 0.5 - spot * (0.5 + k * 0.2);
  }
  context.putImageData(image, 0, 0);
  if (marked) SAIL_MARKS[faction](context, s);
  if (isPirate) {
    // Voiles trouées et déchirées.
    context.globalCompositeOperation = 'destination-out';
    for (const [x, y, r] of [[0.25, 0.62, 0.035], [0.7, 0.45, 0.045], [0.55, 0.8, 0.03]]) {
      context.beginPath();
      context.arc(x * s, y * s, r * s, 0, 7);
      context.fill();
    }
    for (let i = 0; i < 9; i++) {
      const x = ((i + 0.5) * s) / 9;
      context.beginPath();
      context.moveTo(x - s * 0.035, s);
      context.lineTo(x, s * range(0.86, 0.95));
      context.lineTo(x + s * 0.035, s);
      context.fill();
    }
    context.globalCompositeOperation = 'source-over';
  }
}

/** Bandes de la flamme, du haut vers le bas. */
const PENNANTS = {
  english: ['#b3261f', '#f3ead6', '#b3261f'],
  french: ['#2551a8'],
  spanish: ['#b3261f', '#eeb62f', '#b3261f'],
  pirate: ['#15130f'],
};

/** Une colonne par civilisation : voile marquée, voile simple, pavillon et flamme. */
function cloth() {
  const s = 512;
  const image = canvas(s * FACTIONS.length, s * 3);
  const context = image.getContext('2d');
  FACTIONS.forEach((faction, column) => {
    const paint = (row, height, painter) => {
      const piece = canvas(s, height);
      painter(piece.getContext('2d'));
      context.drawImage(piece, column * s, row * s);
    };
    paint(0, s, (piece) => sail(piece, s, faction, true));
    paint(1, s, (piece) => sail(piece, s, faction, false));
    paint(2, s, (piece) => {
      FLAGS[faction](piece, s, s * 0.66);
      PENNANTS[faction].forEach((color, i, all) => {
        piece.fillStyle = color;
        const share = 0.18 / all.length;
        piece.fillRect(0, s * (0.68 + i * share), s, s * share + 1);
      });
    });
  });
  return image;
}

export const textures = {
  atlas: () => atlas().color,
  atlas_normal: () => atlas().bump,
  hulls: () => hulls().color,
  hulls_normal: () => hulls().bump,
  cloth,
  foliage,
};

import * as THREE from 'three';
import { foliage } from './foliage.js';
import { random } from './shared.js';

/** Place de chaque matière dans l'image commune, en cases de 512 pixels. */
export const TILES = [
  'planks', 'darkPlanks', 'greyPlanks', 'stone',
  'redRoof', 'blueRoof', 'orangeRoof', 'shingles',
  'plaster', 'whitePlaster', 'ochrePlaster', 'paleStone',
  'swatches',
];
export const SWATCHES = {
  iron: '#23252a', gold: '#d9a441', glass: '#27313a', rope: '#2c1d12',
  tealShutter: '#3f6f73', blueShutter: '#2f4f93', redCloth: '#a32a24', skin: '#c98f63',
  whiteCloth: '#e5dcc4', blueCloth: '#2c57a8', yellowCloth: '#d3a13a', darkCloth: '#33302b',
  sand: '#c8a873', leaf: '#5f7a33', shadow: '#17110c', terracotta: '#b5562f',
};
export const FACTIONS = ['english', 'french', 'spanish', 'pirate'];
export const ATLAS_COLUMNS = 4;
const CELL = 512;

const { next, range } = random(7);

function canvas(width, height) {
  const element = document.createElement('canvas');
  element.width = width;
  element.height = height;
  return element;
}

const shade = (color, amount) =>
  new THREE.Color(color).multiplyScalar(amount).getStyle();

function speckle(context, w, h, count, strength) {
  for (let i = 0; i < count; i++) {
    context.fillStyle = `rgba(${next() < 0.5 ? '40,25,10' : '255,245,220'},${next() * strength})`;
    context.fillRect(next() * w, next() * h, range(1, 9), range(1, 4));
  }
}

function planks(color, rows = 8) {
  return (context, w, h) => {
    for (let i = 0; i < rows; i++) {
      context.fillStyle = shade(color, range(0.65, 1.2));
      context.fillRect(0, (i * h) / rows, w, h / rows);
      context.fillStyle = 'rgba(25,12,5,.6)';
      context.fillRect(0, (i * h) / rows, w, 5);
      context.fillRect(next() * w, (i * h) / rows, 5, h / rows);
    }
    speckle(context, w, h, 900, 0.16);
  };
}

function roof(color) {
  return (context, w, h) => {
    context.fillStyle = shade(color, 0.35);
    context.fillRect(0, 0, w, h);
    for (let row = 0; row < 11; row++) {
      for (let column = -1; column < 12; column++) {
        const x = column * 43 + (row % 2) * 21;
        const y = row * 47;
        context.fillStyle = shade(color, range(0.65, 1.3));
        context.beginPath();
        context.roundRect(x + 1, y - 6, 40, 50, [0, 0, 16, 16]);
        context.fill();
        context.fillStyle = 'rgba(255,230,190,.16)';
        context.fillRect(x + 9, y, 8, 34);
      }
    }
  };
}

function plaster(color) {
  return (context, w, h) => {
    context.fillStyle = color;
    context.fillRect(0, 0, w, h);
    speckle(context, w, h, 1500, 0.09);
  };
}

function stones(color, joint) {
  return (context, w, h) => {
    context.fillStyle = joint;
    context.fillRect(0, 0, w, h);
    for (let row = 0; row < 8; row++) {
      let x = -next() * 60;
      while (x < w) {
        const length = range(55, 120);
        context.fillStyle = shade(color, range(0.68, 1.18));
        context.beginPath();
        context.roundRect(x + 2, row * 64 + 2, length - 5, 59, 9);
        context.fill();
        x += length;
      }
    }
    speckle(context, w, h, 1500, 0.13);
  };
}

function swatches(context, w, h) {
  Object.values(SWATCHES).forEach((color, index) => {
    context.fillStyle = color;
    context.fillRect(((index % 4) * w) / 4, (Math.floor(index / 4) * h) / 4, w / 4, h / 4);
  });
}

const PAINTERS = {
  planks: planks('#9a6a3c'),
  darkPlanks: planks('#5d3b22'),
  greyPlanks: planks('#74624c'),
  stone: stones('#a99c84', '#574e41'),
  redRoof: roof('#a63a28'),
  blueRoof: roof('#33589c'),
  orangeRoof: roof('#c4602f'),
  shingles: roof('#6e5a44'),
  plaster: plaster('#dcc79c'),
  whitePlaster: plaster('#e6dcc3'),
  ochrePlaster: plaster('#d9b67c'),
  paleStone: stones('#cbb68d', '#7d6b4c'),
  swatches,
};

function atlas() {
  const image = canvas(CELL * ATLAS_COLUMNS, CELL * ATLAS_COLUMNS);
  const context = image.getContext('2d');
  TILES.forEach((name, index) => {
    context.save();
    context.translate((index % ATLAS_COLUMNS) * CELL, Math.floor(index / ATLAS_COLUMNS) * CELL);
    context.beginPath();
    context.rect(0, 0, CELL, CELL);
    context.clip();
    PAINTERS[name](context, CELL, CELL);
    context.restore();
  });
  return image;
}

const HULLS = {
  english: { wood: '#80522c', band: '#22375f', trim: '#c99a45' },
  french: { wood: '#a8743d', band: '#2b57ac', trim: '#e3b856' },
  spanish: { wood: '#7a4524', band: '#8c2a1e', trim: '#eab63f' },
  pirate: { wood: '#40302a', band: '#7c211c', trim: '#5d4a38' },
};

/** Une bande par civilisation : la muraille du navire, de la poupe à la proue. */
function hulls() {
  const w = 1024;
  const h = 256;
  const image = canvas(w, h * FACTIONS.length);
  const context = image.getContext('2d');
  for (const faction of FACTIONS) {
    const { wood, band, trim } = HULLS[faction];
    planks(wood, 13)(context, w, h);
    context.fillStyle = band;
    context.fillRect(0, h * 0.13, w, h * 0.17);
    context.fillStyle = trim;
    context.fillRect(0, 0, w, 9);
    context.fillRect(0, h * 0.11, w, 6);
    context.fillRect(0, h * 0.3, w, 6);
    if (faction === 'spanish') context.fillRect(0, h * 0.52, w, 7);
    for (let i = 0; i < 9; i++) {
      const x = w * (0.17 + i * 0.077);
      context.fillStyle = trim;
      context.fillRect(x - 12, h * 0.35, 24, 30);
      context.fillStyle = '#120c08';
      context.fillRect(x - 8, h * 0.35 + 5, 16, 20);
    }
    context.translate(0, h);
  }
  return image;
}

function cross(context, w, h, color, thickness) {
  context.fillStyle = color;
  context.fillRect(w / 2 - thickness / 2, 0, thickness, h);
  context.fillRect(0, h / 2 - thickness / 2, w, thickness);
}

function lily(context, x, y, size, color) {
  context.save();
  context.translate(x, y);
  context.scale(size, size);
  context.fillStyle = color;
  context.beginPath();
  context.moveTo(0, -1);
  context.quadraticCurveTo(0.5, -0.3, 0, 0.45);
  context.quadraticCurveTo(-0.5, -0.3, 0, -1);
  context.fill();
  for (const side of [-1, 1]) {
    context.beginPath();
    context.moveTo(side * 0.08, 0.35);
    context.quadraticCurveTo(side * 0.3, -0.75, side * 0.75, -0.35);
    context.quadraticCurveTo(side * 0.95, 0, side * 0.6, 0.12);
    context.quadraticCurveTo(side * 0.62, -0.25, side * 0.42, -0.1);
    context.quadraticCurveTo(side * 0.22, 0.1, side * 0.25, 0.45);
    context.fill();
  }
  context.fillRect(-0.5, 0.25, 1, 0.16);
  context.beginPath();
  context.moveTo(-0.1, 0.4);
  context.lineTo(0, 1);
  context.lineTo(0.1, 0.4);
  context.fill();
  context.restore();
}

function skull(context, x, y, size, color) {
  context.save();
  context.translate(x, y);
  context.scale(size, size);
  context.strokeStyle = color;
  context.fillStyle = color;
  context.lineWidth = 0.2;
  context.lineCap = 'round';
  context.beginPath();
  context.moveTo(-0.85, 0.15);
  context.lineTo(0.85, 0.95);
  context.moveTo(0.85, 0.15);
  context.lineTo(-0.85, 0.95);
  context.stroke();
  context.beginPath();
  context.arc(0, -0.35, 0.52, 0, 7);
  context.fill();
  context.fillRect(-0.28, 0, 0.56, 0.38);
  context.fillStyle = '#15130f';
  for (const side of [-1, 1]) {
    context.beginPath();
    context.arc(side * 0.2, -0.3, 0.14, 0, 7);
    context.fill();
  }
  context.restore();
}

const FLAGS = {
  english(context, w, h) {
    context.fillStyle = '#f3ead6';
    context.fillRect(0, 0, w, h);
    cross(context, w, h, '#b3261f', h * 0.22);
  },
  french(context, w, h) {
    context.fillStyle = '#2551a8';
    context.fillRect(0, 0, w, h);
    lily(context, w / 2, h / 2, h * 0.36, '#f0c24f');
  },
  spanish(context, w, h) {
    context.fillStyle = '#b3261f';
    context.fillRect(0, 0, w, h);
    context.fillStyle = '#eeb62f';
    context.fillRect(0, h * 0.27, w, h * 0.46);
  },
  pirate(context, w, h) {
    context.fillStyle = '#15130f';
    context.fillRect(0, 0, w, h);
    skull(context, w / 2, h / 2, h * 0.36, '#efe6d2');
  },
};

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
  context.fillStyle = isPirate ? '#cbb68c' : '#eadcb8';
  context.fillRect(0, 0, s, s);
  if (isPirate) {
    context.fillStyle = 'rgba(128,30,25,.85)';
    for (let i = 0; i < 7; i += 2) context.fillRect((i * s) / 7, 0, s / 7, s);
  }
  context.fillStyle = 'rgba(110,80,40,.25)';
  for (let i = 1; i < 7; i++) context.fillRect((i * s) / 7, 0, 2, s);
  for (const y of [0.18, 0.36]) context.fillRect(0, s * y, s, 3);
  speckle(context, s, s, 350, 0.08);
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

/** Une colonne par civilisation : voile marquée, voile simple, pavillon. */
function cloth() {
  const s = 256;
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
    paint(2, s, (piece) => FLAGS[faction](piece, s, s * 0.66));
  });
  return image;
}

export const textures = { atlas, hulls, cloth, foliage };

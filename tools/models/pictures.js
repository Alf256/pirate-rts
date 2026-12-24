import { cross, lily, skull } from './emblems.js';
import { shade } from './relief.js';

/** Place des images d'une civilisation dans sa case de 512 pixels : x, y, largeur, hauteur. */
export const PICTURES = {
  banner: [0, 0, 200, 512],
  door: [208, 0, 200, 380],
  window: [416, 0, 96, 130],
  shutter: [416, 140, 96, 240],
  awning: [208, 392, 304, 120],
};

const LOOKS = {
  english: { door: '#4f6a5c', wood: '#5a3b24', shutter: '#4a777a', field: '#efe5cf', sign: '#a92b24', stripe: '#b4382d' },
  french: { door: '#2f4b80', wood: '#7a5a36', shutter: '#375a9e', field: '#28509f', sign: '#ecc052', stripe: '#345fa8' },
  spanish: { door: '#6b3d22', wood: '#5b3820', shutter: '#7d4526', field: '#a92b20', sign: '#ecb83a', stripe: '#c8732f' },
  pirate: { door: '#4a3a2c', wood: '#3c2d20', shutter: '#55402e', field: '#1b1815', sign: '#e8dfc9', stripe: '#8e2a22' },
};

function banner(relief, faction, look, [x, y, w, h]) {
  relief.rect(look.field, 0.5, x, y, w, h);
  const [middle, center] = [x + w / 2, y + h * 0.42];
  const { color } = relief;
  if (faction === 'english') {
    color.save();
    color.translate(x, y);
    cross(color, w, h * 0.84, look.sign, w * 0.24);
    color.restore();
  } else if (faction === 'french') {
    lily(color, middle, center, w * 0.42, look.sign);
  } else if (faction === 'spanish') {
    relief.rect(look.sign, 0.5, x + w * 0.27, y, w * 0.46, h);
    relief.rect(look.field, 0.5, middle - 26, center - 34, 52, 60, 12);
    relief.rect(look.sign, 0.5, middle - 14, center - 22, 28, 34, 6);
    relief.rect('#7a5320', 0.5, middle - 28, center - 48, 56, 12, 3);
  } else {
    skull(color, middle, center, w * 0.42, look.sign);
  }
  // Galon et franges.
  const hem = faction === 'pirate' ? '#5d221c' : '#d2a243';
  for (const side of [x, x + w - 10]) relief.rect(hem, 0.7, side, y, 10, h);
  for (let i = 0; i < 20; i++) relief.rect(shade(hem, i % 2 ? 0.7 : 1), 0.6, x + i * 10, y + h - 26, 9, 26);
  // Plis du tissu.
  for (const [place, light] of [[0.18, 0.1], [0.4, 0.16], [0.68, 0.12], [0.88, 0.16]]) {
    relief.rect(`rgba(20,12,8,${light})`, 0.4, x + w * place, y, 16, h);
  }
}

function door(relief, faction, look, [x, y, w, h]) {
  relief.rect(shade(look.wood, 0.5), 0.1, x, y, w, h);
  if (faction === 'french') {
    // Deux battants à panneaux.
    for (const side of [0, 1]) {
      const left = x + 6 + side * (w / 2 - 4);
      relief.slab(look.door, 0.6, left, y + 6, w / 2 - 8, h - 8, 3, 4);
      for (const [top, height] of [[0.06, 0.3], [0.41, 0.24], [0.7, 0.24]]) {
        relief.slab(shade(look.door, 1.25), 0.85, left + 14, y + h * top, w / 2 - 36, h * height, 3, 6);
      }
    }
    relief.rect('#dcae48', 1, x + w / 2 + 6, y + h * 0.55, 10, 18, 5);
  } else {
    const count = faction === 'pirate' ? 5 : 6;
    for (let i = 0; i < count; i++) {
      const size = (w - 8) / count;
      relief.slab(shade(look.door, [0.9, 1.14, 0.98, 1.2, 0.86, 1.06][i]), 0.6, x + 5 + i * size, y + 5, size - 3, h - 6, 2, 4);
    }
    for (const place of [0.16, 0.74]) {
      if (faction === 'pirate') relief.slab(shade(look.wood, 1.5), 0.9, x + 8, y + h * place, w - 16, 30, 2, 5);
      else {
        relief.rect('#1d1c1e', 0.9, x + 5, y + h * place, w * 0.76, 13, 6);
        for (let i = 0; i < 4; i++) relief.rect('#55565a', 1, x + 16 + i * 38, y + h * place + 3, 7, 7, 4);
      }
    }
    if (faction === 'spanish') {
      for (let row = 0; row < 7; row++) {
        for (let i = 0; i < 5; i++) relief.rect('#b98d45', 1, x + 18 + i * 38, y + 22 + row * 50, 10, 10, 5);
      }
    }
    relief.rect('#17161a', 1, x + w - 34, y + h * 0.5, 14, 26, 7);
  }
}

function glazing(relief, faction, look, [x, y, w, h]) {
  relief.rect('#1c2a35', 0.2, x, y, w, h);
  // Reflet du ciel en haut, lumière chaude en bas.
  relief.rect('rgba(126,168,186,.55)', 0.2, x, y, w, h * 0.34);
  relief.rect('rgba(240,176,84,.34)', 0.2, x, y + h * 0.55, w, h * 0.45);
  const bar = faction === 'pirate' || faction === 'spanish' ? look.wood : '#e4d8bd';
  const [columns, rows] = faction === 'pirate' ? [2, 2] : [3, 4];
  for (let i = 1; i < columns; i++) relief.rect(bar, 0.8, x + (w * i) / columns - 3.5, y, 7, h);
  for (let i = 1; i < rows; i++) relief.rect(bar, 0.8, x, y + (h * i) / rows - 3.5, w, 7);
  for (const [a, b, c, d] of [[0, 0, w, 9], [0, h - 9, w, 9], [0, 0, 9, h], [w - 9, 0, 9, h]]) {
    relief.rect(bar, 0.9, x + a, y + b, c, d);
  }
}

function shutter(relief, look, [x, y, w, h]) {
  relief.rect(shade(look.shutter, 0.55), 0.3, x, y, w, h);
  for (let i = 0; i < 15; i++) {
    relief.slab(shade(look.shutter, 1.1), 0.7, x + 14, y + 14 + i * 14.6, w - 28, 10, 2, 3);
  }
  for (const [a, b, c, d] of [[0, 0, w, 14], [0, h / 2 - 8, w, 16], [0, h - 14, w, 14], [0, 0, 14, h], [w - 14, 0, 14, h]]) {
    relief.rect(look.shutter, 0.95, x + a, y + b, c, d);
  }
}

function awning(relief, look, [x, y, w, h]) {
  for (let i = 0; i < 9; i++) {
    relief.rect(i % 2 ? '#e9dcbd' : look.stripe, 0.5, x + (i * w) / 9, y, w / 9 + 1, h);
  }
}

/** Porte, fenêtre, volet, toile rayée et bannière d'une civilisation. */
export function paintPictures(relief, faction) {
  const look = LOOKS[faction];
  relief.rect(look.wood, 0.4, 0, 0, relief.width, relief.height);
  banner(relief, faction, look, PICTURES.banner);
  door(relief, faction, look, PICTURES.door);
  glazing(relief, faction, look, PICTURES.window);
  shutter(relief, look, PICTURES.shutter);
  awning(relief, look, PICTURES.awning);
  relief.finish({ grain: [6, 34], tone: 0.2, rough: 0.05, stain: 0.18, bump: 3, dark: 0.9 });
}

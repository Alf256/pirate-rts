import * as THREE from 'three';
import { frenchFloor, frenchRoof, slates } from './chateau.js';
import { awning, banner, lantern, pot, sacks } from './props.js';
import { chimney, dormer, flatRoof, gableRoof, hipRoof, hullRoof, mansardRoof } from './roofs.js';
import { random } from './shared.js';
import { sign } from './yards.js';

/** Matières de chaque civilisation. */
export const STYLES = {
  english: {
    faction: 'english', ground: 'stone', wall: 'plaster', roof: 'redRoof', trim: 'darkPlanks', frame: 'darkPlanks',
    tower: 'stone', door: 'darkPlanks', grow: 0.13,
  },
  french: {
    faction: 'french', ground: 'stone', wall: 'paleStone', roof: 'blueRoof', trim: 'pale', frame: 'pale',
    tower: 'paleStone', door: 'paleStone', grow: 0,
  },
  spanish: {
    faction: 'spanish', ground: 'paleStone', wall: 'whitePlaster', roof: 'orangeRoof', trim: 'darkPlanks',
    frame: 'ochrePlaster', tower: 'whitePlaster', door: 'ochrePlaster', grow: 0,
  },
  pirate: {
    faction: 'pirate', ground: 'greyPlanks', wall: 'greyPlanks', roof: 'shingles', trim: 'darkPlanks',
    frame: 'darkPlanks', tower: 'greyPlanks', door: 'darkPlanks', grow: 0, isBoarded: true,
  },
};

const PLINTH = 0.16;
const storeyHeight = (level) => (level ? 1.02 : 1.16);

/** Dessine sur chaque mur : x vers la droite, y vers le haut, z vers le dehors. */
export function onWalls(b, w, d, draw) {
  const walls = [['front', 0, d / 2, 0, w], ['right', w / 2, 0, Math.PI / 2, d],
    ['back', 0, -d / 2, Math.PI, w], ['left', -w / 2, 0, -Math.PI / 2, d]];
  for (const [name, x, z, turn, length] of walls) b.at(x, 0, z, turn, () => draw(length, name));
}

/** Fenêtre centrée en (x, y), avec son cadre, son appui et ses volets ouverts. */
export function windowAt(b, style, x, y, { w = 0.32, h = 0.46, hasShutters = true, flowers = 0 } = {}) {
  b.picture('window', style.faction, w, h, x, y, 0.02);
  for (const side of [-1, 1]) b.box(style.frame, [0.055, h + 0.06, 0.07], x + side * (w / 2 + 0.02), y, 0.02);
  b.box(style.frame, [w + 0.14, 0.07, 0.09], x, y + h / 2 + 0.03, 0.03);
  b.box(style.frame, [w + 0.2, 0.055, 0.15], x, y - h / 2 - 0.03, 0.06);
  if (hasShutters) {
    for (const side of [-1, 1]) {
      b.at(x + side * (w / 2 + 0.05), y, 0.05, side * -0.28, () => b.hang(-1, () => {
        b.box(style.trim === 'pale' ? 'blueShutter' : 'darkPlanks', [w * 0.52, h + 0.02, 0.025], side * w * 0.27, 0, 0);
        b.picture('shutter', style.faction, w * 0.52, h + 0.02, side * w * 0.27, 0, 0.016);
      }));
    }
  }
  if (flowers) {
    b.box('darkPlanks', [w + 0.12, 0.1, 0.13], x, y - h / 2 - 0.02, 0.15);
    const { range } = random(flowers * 53);
    for (let i = 0; i < 6; i++) {
      b.add(i % 3 ? 'flower' : 'leaf', new THREE.IcosahedronGeometry(0.055, 0),
        x + (i / 5 - 0.5) * w * 1.1, y - h / 2 + range(0.05, 0.1), 0.15 + range(-0.03, 0.03));
    }
  }
}

/** Fenêtre ou porte au sommet arrondi : le cintre de pierre et son remplissage. */
function archOver(b, tile, x, y, radius, fill) {
  if (fill) {
    b.add(fill, new THREE.CircleGeometry(radius, 8, 0, Math.PI), x, y, 0.025);
  }
  const stones = 7;
  for (let i = 0; i < stones; i++) {
    const angle = ((i + 0.5) / stones) * Math.PI;
    b.box(tile, [0.09, (Math.PI * (radius + 0.05)) / stones - 0.012, i === 3 ? 0.13 : 0.09],
      x + Math.cos(angle) * (radius + 0.04), y + Math.sin(angle) * (radius + 0.04), 0.03, 0, 0, angle);
  }
}

export function doorAt(b, style, x, { w = 0.68, h = 1.08, hasLantern = true, isArched = false } = {}) {
  b.picture('door', style.faction, w, h, x, h / 2 + 0.04, 0.025);
  for (const side of [-1, 1]) b.box(style.door, [0.13, h + 0.06, 0.16], x + side * (w / 2 + 0.05), h / 2 + 0.03, 0.05);
  if (isArched) archOver(b, style.door, x, h + 0.04, w / 2, 'darkPlanks');
  else b.box(style.door, [w + 0.36, 0.13, 0.19], x, h + 0.1, 0.06);
  doorstep(b, style, x, w);
  if (hasLantern) {
    b.box('iron', [0.03, 0.03, 0.18], x + w / 2 + 0.2, h + 0.02, 0.09);
    lantern(b, x + w / 2 + 0.2, h - 0.12, 0.17);
  }
}

/** Seuil de plain-pied : une large dalle, ou des planches chez les pirates. */
function doorstep(b, style, x, w) {
  b.box(style.ground === 'greyPlanks' ? 'planks' : 'paleStone', [w + 0.46, 0.07, 0.52], x, 0.015, 0.27);
}

/** Grande porte d'entrepôt, ses deux battants ouverts de chaque côté. */
function barnDoorAt(b, style, x) {
  const [w, h] = [1.04, 1.1];
  const leaf = w / 2;
  b.box('shadow', [w, h, 0.03], x, h / 2 + 0.03, 0.02);
  // Une lanterne allumée au fond : l'entrée se voit même à l'ombre du toit.
  b.box('glow', [0.13, 0.17, 0.02], x, h - 0.2, 0.045);
  for (const side of [-1, 1]) {
    b.box(style.door, [0.13, h + 0.06, 0.18], x + side * (w / 2 + 0.05), h / 2 + 0.03, 0.05);
    b.at(x + side * (w / 2 + 0.1), 0, 0.14, side * -0.35, () => {
      b.sheet('planks', [0, 1, 2, 3].map((i) => [side * (i === 1 || i === 2 ? 1 : 0) * leaf, 0.06 + (i > 1 ? h - 0.06 : 0), 0]), true);
      b.box('planks', [leaf, h - 0.06, 0.04], (side * leaf) / 2, h / 2 + 0.03, -0.025);
      for (const y of [0.18, h - 0.14]) b.box(style.door, [leaf, 0.09, 0.03], (side * leaf) / 2, y, 0.01);
      b.beam(style.door, [side * 0.03, 0.22, 0.01], [side * (leaf - 0.03), h - 0.18, 0.01], 0.08, 0.03);
    });
  }
  b.box(style.door, [w + 0.4, 0.14, 0.2], x, h + 0.1, 0.06);
  doorstep(b, style, x, w);
}

/** Milieu de chaque baie d'un mur. */
function bays(length, spacing = 0.95) {
  const count = Math.max(1, Math.round(length / spacing));
  return Array.from({ length: count }, (_, i) => -length / 2 + ((i + 0.5) * length) / count);
}

/** Pans de bois : poteaux, sablières et écharpes. */
function timbers(b, length, from, height, isUpper) {
  const wood = 'darkPlanks';
  for (const y of [0.05, height - 0.05]) b.box(wood, [length + 0.06, 0.1, 0.07], 0, from + y, 0.015);
  const places = bays(length);
  const gap = length / places.length;
  for (let i = 0; i <= places.length; i++) {
    b.box(wood, [i % places.length ? 0.075 : 0.12, height, 0.07], -length / 2 + i * gap, from + height / 2, 0.018);
  }
  if (!isUpper) return;
  b.box(wood, [length, 0.065, 0.06], 0, from + 0.31, 0.015);
  places.forEach((x, i) => {
    const side = i < places.length / 2 ? 1 : -1;
    const [a, c] = [x - side * gap * 0.46, x + side * gap * 0.46];
    b.beam(wood, [a, from + 0.08, 0.012], [c, from + 0.3, 0.012], 0.05, 0.05);
    if (i === 0 || i === places.length - 1) {
      b.beam(wood, [a, from + height - 0.1, 0.012], [a + side * 0.17, from + 0.34, 0.012], 0.05, 0.05);
    }
  });
}

/** Chaînages d'angle, en pierres alternées. */
function quoins(b, w, d, from, height) {
  const count = Math.round(height / 0.21);
  for (const x of [-1, 1]) {
    for (const z of [-1, 1]) {
      for (let i = 0; i < count; i++) {
        const isLong = i % 2 === 0;
        const [a, c] = isLong ? [0.3, 0.18] : [0.18, 0.3];
        b.box('pale', [a, height / count - 0.018, c],
          x * (w / 2 - a / 2 + 0.03), from + ((i + 0.5) * height) / count, z * (d / 2 - c / 2 + 0.03));
      }
    }
  }
}

function band(b, tile, w, d, y, reach, height = 0.09) {
  b.box(tile, [w + reach * 2, height, d + reach * 2], 0, y, 0);
}

const FLOORS = {
  english(b, style, { w, d, from, height, level, hasDoor, door }) {
    b.box(style.wall, [w, height, d], 0, from + height / 2, 0);
    onWalls(b, w, d, (length, name) => {
      timbers(b, length, from, height, level > 0);
      bays(length).forEach((x, i, all) => {
        if (hasDoor && name === 'front' && i === all.length >> 1) {
          b.at(0, from - PLINTH, 0, 0, () => door(b, style, x));
        } else {
          windowAt(b, style, x, from + (level ? 0.63 : 0.66), { w: 0.3, h: level ? 0.44 : 0.46, hasShutters: !level, flowers: name === 'front' && level ? i + 1 : 0 });
        }
      });
      if (level) {
        // Bouts de solives sous l'encorbellement.
        const count = Math.round(length / 0.36);
        for (let i = 0; i <= count; i++) {
          b.box('darkPlanks', [0.075, 0.1, 0.2], (i / count - 0.5) * (length - 0.1), from - 0.05, -0.04);
        }
      }
    });
  },
  french(b, style, { w, d, from, height, level, hasDoor, door, isFine }) {
    if (isFine) {
      frenchFloor(b, { w, d, from, height, level, hasDoor, door: (x) => door(b, style, x), onWalls, bays, plinth: PLINTH });
      return;
    }
    b.box(style.wall, [w, height, d], 0, from + height / 2, 0);
    quoins(b, w, d, from, height);
    if (level) band(b, 'paleStone', w, d, from, 0.05);
    onWalls(b, w, d, (length, name) => bays(length).forEach((x, i, all) => {
      if (hasDoor && name === 'front' && i === all.length >> 1) {
        b.at(0, from - PLINTH, 0, 0, () => {
          door(b, style, x);
          if (door !== doorAt) return;
          // Fronton.
          b.sheet('paleStone', [[x - 0.54, 1.24, 0.12], [x + 0.54, 1.24, 0.12], [x, 1.46, 0.12]]);
          for (const side of [-1, 1]) b.beam('pale', [x, 1.49, 0.09], [x + side * 0.58, 1.25, 0.09], 0.18, 0.05);
        });
      } else {
        windowAt(b, style, x, from + height * 0.52, { w: 0.32, h: 0.6 });
        b.box('paleStone', [0.09, 0.14, 0.12], x, from + height * 0.52 + 0.36, 0.04);
      }
    }));
  },
  spanish(b, style, { w, d, from, height, level, hasDoor, door }) {
    b.box(style.wall, [w, height, d], 0, from + height / 2, 0);
    // Soubassement ocre au pied des murs blancs.
    band(b, 'ochrePlaster', w, d, level ? from : from + 0.12, level ? 0.035 : 0.02, level ? 0.07 : 0.26);
    onWalls(b, w, d, (length, name) => bays(length, 1.05).forEach((x, i, all) => {
      const isMiddle = i === all.length >> 1;
      if (hasDoor && name === 'front' && isMiddle) {
        b.at(0, from - PLINTH, 0, 0, () => door(b, style, x, { w: 0.66, h: 0.9, isArched: true }));
        return;
      }
      const isBalcony = level > 0 && name === 'front' && isMiddle;
      const y = from + (isBalcony ? 0.44 : 0.52);
      windowAt(b, style, x, y, { w: 0.34, h: isBalcony ? 0.74 : 0.44, hasShutters: level > 0 });
      archOver(b, 'paleStone', x, y + (isBalcony ? 0.37 : 0.22), 0.17, 'glass');
      if (isBalcony) balcony(b, x, from + 0.02);
      else if (!level) {
        // Grille de fer forgé.
        for (const bar of [-0.1, 0, 0.1]) b.box('iron', [0.018, 0.5, 0.018], x + bar, y, 0.13);
        for (const height_ of [-0.18, 0.16]) b.box('iron', [0.34, 0.018, 0.018], x, y + height_, 0.13);
      }
    }));
  },
  pirate(b, style, { w, d, from, height, level, hasDoor, door, base }) {
    const { range } = random(Math.round(w * 100 + d * 10 + level));
    onWalls(b, w, d, (length, name) => {
      const isStone = base && !level;
      b.sheet(isStone ? base : style.wall, [[-length / 2, from, 0], [length / 2, from, 0], [length / 2, from + height, 0], [-length / 2, from + height, 0]], !isStone);
      b.box('darkPlanks', [length + 0.2, 0.11, 0.09], 0, from + height - 0.05, 0.03, 0, 0, range(-0.012, 0.012));
      if (level) b.box('darkPlanks', [length + 0.26, 0.11, 0.1], 0, from + 0.03, 0.03, 0, 0, range(-0.012, 0.012));
      bays(length, 1.05).forEach((x, i, all) => {
        if (hasDoor && name === 'front' && i === all.length >> 1) {
          b.at(0, from - PLINTH, 0, 0, () => door(b, style, x));
          return;
        }
        if (range(0, 1) < 0.72) {
          const y = from + height * 0.55;
          windowAt(b, style, x, y, { w: 0.34, h: 0.4, hasShutters: range(0, 1) < 0.5 });
          if (range(0, 1) < 0.35) b.box('planks', [0.62, 0.1, 0.03], x, y, 0.08, 0, 0, range(-0.5, 0.5));
        }
        // Planches clouées par-dessus les trous.
        for (let k = isStone ? 2 : 0; k < 2; k++) {
          b.box(k ? 'planks' : 'darkPlanks', [range(0.3, 0.6), 0.12, 0.03], x + range(-0.35, 0.35), from + range(0.12, height * 0.28), 0.02, 0, 0, range(-0.14, 0.14));
        }
      });
    });
    for (const x of [-1, 1]) {
      for (const z of [-1, 1]) {
        b.cylinder('darkPlanks', [0.075, 0.09, height + 0.16, 6], (x * w) / 2, from + height / 2, (z * d) / 2, range(-0.02, 0.02), 0, range(-0.02, 0.02));
      }
    }
  },
};

/** Balcon de bois devant une porte-fenêtre. */
function balcony(b, x, y, width = 1) {
  b.box('darkPlanks', [width, 0.07, 0.46], x, y, 0.24);
  for (const side of [-1, 1]) {
    b.beam('darkPlanks', [x + side * width * 0.36, y - 0.3, 0.02], [x + side * width * 0.36, y - 0.03, 0.36], 0.06);
    b.box('darkPlanks', [0.05, 0.4, 0.05], x + side * (width / 2 - 0.03), y + 0.22, 0.44);
    b.box('darkPlanks', [0.05, 0.05, 0.44], x + side * (width / 2 - 0.03), y + 0.4, 0.24);
  }
  b.box('darkPlanks', [width, 0.05, 0.06], x, y + 0.4, 0.44);
  for (let i = 0; i < 7; i++) b.box('darkPlanks', [0.03, 0.36, 0.03], x + (i / 6 - 0.5) * (width - 0.1), y + 0.2, 0.44);
  b.box('redCloth', [0.34, 0.3, 0.02], x + 0.2, y + 0.24, 0.475);
}

/** Chacun renvoie la hauteur de son faîte. */
const ROOFS = {
  english(b, style, { w, d, y, options }) {
    const roof = gableRoof(b, style, w, d, y, { pitch: 0.58 });
    onWalls(b, w, d, (length, name) => {
      if (name !== 'left' && name !== 'right') return;
      const [top, half] = [y + roof.rise, length / 2];
      b.box('darkPlanks', [0.08, roof.rise - 0.06, 0.06], 0, y + roof.rise / 2, 0.015);
      b.box('darkPlanks', [length * 0.52, 0.07, 0.06], 0, y + roof.rise * 0.48, 0.015);
      for (const side of [-1, 1]) {
        b.beam('darkPlanks', [side * half * 0.62, y + 0.04, 0.012], [side * half * 0.2, y + roof.rise * 0.46, 0.012], 0.055, 0.05);
      }
      if (roof.rise > 0.9) windowAt(b, style, 0, y + roof.rise * 0.24, { w: 0.24, h: 0.26, hasShutters: false });
      b.box('darkPlanks', [0.07, 0.4, 0.07], 0, top + 0.12, 0.26);
    });
    if (options.chimney) chimney(b, 'stone', -w * 0.27, y + 0.2, -d * 0.16, roof.ridge + 0.22);
    if (options.dormers) {
      for (const x of options.dormers) dormer(b, style, 'english', x, y + 0.14, d / 2 - 0.06);
    }
    return roof.ridge;
  },
  french(b, style, { w, d, y, options }) {
    if (options.isFine) return frenchRoof(b, { w, d, y, options, onWalls, bays });
    for (const [reach, height, up] of [[0.08, 0.08, 0.03], [0.15, 0.07, 0.1]]) band(b, 'paleStone', w, d, y + up, reach, height);
    if (options.isPlain) {
      return hipRoof(b, style, w, d, y + 0.12, { pitch: 0.44, over: 0.24 }).ridge;
    }
    const roof = mansardRoof(b, style, w, d, y + 0.16);
    onWalls(b, w, d, (length, name) => {
      const places = bays(length).filter((_, i, all) => name === 'front' || name === 'back' || all.length % 2 === 0 || i === all.length >> 1);
      for (const x of places) dormer(b, style, 'french', x, y + 0.3, 0.02);
    });
    if (options.chimney) {
      for (const side of [-1, 1]) chimney(b, 'paleStone', side * (w / 2 - 0.5), y + 0.7, -d * 0.1, roof.ridge + 0.22, 0.32);
    }
    return roof.ridge;
  },
  spanish(b, style, { w, d, y, options }) {
    onWalls(b, w, d, (length) => {
      const count = Math.round(length / 0.4);
      for (let i = 0; i < count; i++) {
        b.cylinder('darkPlanks', [0.045, 0.045, 0.36, 5], ((i + 0.5) / count - 0.5) * length, y - 0.08, 0.12, Math.PI / 2);
      }
    });
    const roof = hipRoof(b, style, w, d, y + 0.05, { pitch: 0.36, over: 0.34 });
    if (options.chimney) chimney(b, 'whitePlaster', -w * 0.24, y + 0.1, -d * 0.14, roof.ridge + 0.26, 0.32);
    return roof.ridge;
  },
  pirate(b, style, { w, d, y, options }) {
    const { range } = random(Math.round(w * 170 + d * 31));
    const roof = gableRoof(b, style, w, d, y, { pitch: 0.56, over: 0.34 });
    const lean = Math.atan2(roof.rise, d / 2);
    // Morceaux de voile rouge et de planches cloués sur les bardeaux.
    for (const side of [-1, 1]) {
      for (let i = 0; i < 3; i++) {
        const z = range(0.2, 0.75) * (d / 2);
        const [a, c] = [range(0.45, 0.85), range(0.4, 0.62)];
        b.box(i ? 'greyPlanks' : 'wine', [a, 0.03, c],
          range(-0.36, 0.36) * w, roof.heightAt(z) + 0.05 + i * 0.02, side * z, side * lean, range(-0.12, 0.12), 0);
      }
    }
    // Perches croisées au bout du faîte.
    for (const end of [-1, 1]) {
      const x = end * (w / 2 + 0.34);
      for (const side of [-1, 1]) {
        b.beam('darkPlanks', [x, y + 0.1, side * (d / 2 + 0.2)], [x, roof.ridge + 0.34, -side * 0.2], 0.055);
      }
    }
    if (options.chimney) chimney(b, 'stone', -w * 0.25, y + 0.2, -d * 0.16, roof.ridge + 0.2, 0.34);
    return roof.ridge;
  },
};

/** Toits que toutes les civilisations peuvent poser, au lieu du leur. */
const SHAPES = {
  steep(b, style, { w, d, y, options }) {
    const roof = gableRoof(b, style, w, d, y, { pitch: 0.95, over: 0.2 });
    if (options.chimney) chimney(b, style.wall, -w * 0.3, y + 0.4, -d * 0.12, roof.ridge + 0.3);
    return roof.ridge;
  },
  /** Toit bas à deux pans d'une église. */
  nave: (b, style, { w, d, y }) => gableRoof(b, style, w, d, y, { pitch: 0.42, over: 0.05 }).ridge,
  flat: (b, style, { w, d, y }) => flatRoof(b, style, w, d, y),
  hull: (b, style, { w, d, y }) => hullRoof(b, w, d, y),
  thatch: (b, style, { w, d, y }) => gableRoof(b, { ...style, roof: 'thatch' }, w, d, y, { pitch: 0.72, over: 0.42 }).ridge,
  canvas(b, style, { w, d, y }) {
    const roof = gableRoof(b, { ...style, roof: 'linen' }, w, d, y, { pitch: 0.42, over: 0.3 });
    const lean = Math.atan2(roof.rise, d / 2);
    // Pièces cousues sur la vieille voile.
    for (const [x, side, tile] of [[-0.28, 1, 'wine'], [0.2, 1, 'sack'], [-0.05, -1, 'sack'], [0.3, -1, 'wine']]) {
      b.box(tile, [0.62, 0.03, 0.5], x * w, roof.heightAt(d * 0.26) + 0.04, side * d * 0.26, side * lean, side * 0.1, 0);
    }
    return roof.ridge;
  },
};

/** Galerie d'arcades le long de +Z, son mur au point 0. */
export function arcade(b, style, length, height, count) {
  const outline = new THREE.Shape([[-length / 2, 0], [length / 2, 0], [length / 2, height], [-length / 2, height]]
    .map((point) => new THREE.Vector2(...point)));
  const gap = length / count;
  const radius = gap / 2 - 0.13;
  const spring = height - radius - 0.24;
  for (let i = 0; i < count; i++) {
    const x = -length / 2 + (i + 0.5) * gap;
    const hole = new THREE.Path();
    hole.moveTo(x - radius, 0.001);
    hole.lineTo(x + radius, 0.001);
    hole.lineTo(x + radius, spring);
    hole.absarc(x, spring, radius, 0, Math.PI, false);
    outline.holes.push(hole);
    archOver(b, 'paleStone', x, spring, radius);
  }
  b.add(style.wall, new THREE.ExtrudeGeometry(outline, { depth: 0.16, bevelEnabled: false, curveSegments: 6 }), 0, 0, -0.14);
  for (let i = 0; i <= count; i++) {
    const x = -length / 2 + i * gap;
    b.box('paleStone', [0.32, 0.16, 0.24], x, 0.08, -0.05);
    b.box('paleStone', [0.32, 0.07, 0.24], x, spring - 0.02, -0.05);
  }
}

/** Galerie couverte de tuiles devant une façade tournée vers +Z, au point 0. */
export function porch(b, style, length, { height = 1.02, depth = 0.6, count = 3 } = {}) {
  b.box('paving', [length + 0.1, 0.12, depth + 0.1], 0, 0.04, depth / 2);
  b.at(0, 0.06, depth, 0, () => arcade(b, style, length, height, count));
  const [low, high, half, out] = [height + 0.08, height + 0.34, length / 2 + 0.14, depth + 0.18];
  if (style.faction === 'french') slates(b, [[-half, low, out], [half, low, out]], [[-half, high, 0], [half, high, 0]]);
  else b.sheet(style.roof, [[-half, low, out], [half, low, out], [half, high, 0], [-half, high, 0]]);
  b.sheet('darkPlanks', [[half, low - 0.05, out], [-half, low - 0.05, out], [-half, high - 0.05, 0], [half, high - 0.05, 0]]);
  for (const side of [-1, 1]) {
    const x = side * (length / 2);
    b.at(x, 0.06, depth / 2, side * (Math.PI / 2), () => arcade(b, style, depth, height, 1));
  }
}

/** Les maisons des pirates penchent un peu. */
export function leaning(b, { faction }, draw) {
  const tilt = faction === 'pirate' ? 0.022 : 0;
  b.tilted([0, 0, 0], [tilt * 0.6, 0, tilt], draw);
}

/** Étages d'une maison, du bas vers le haut. */
export function levelsOf(style, { w, d, storeys = 2, tall }) {
  let from = PLINTH;
  return Array.from({ length: storeys }, (_, level) => {
    const [reach, height] = [style.grow * 2 * level, tall ?? storeyHeight(level)];
    from += height;
    return { w: w + reach, d: d + reach, from: from - height, height, level };
  });
}

/** Hangar sans murs : des troncs, des traverses et un garde-corps à l'arrière. */
function openWalls(b, { w, d, from, height }) {
  const { range } = random(61);
  for (const x of [-0.5, 0, 0.5]) {
    for (const z of [-0.5, 0.5]) {
      b.cylinder('darkPlanks', [0.09, 0.12, height + 0.12, 7], x * w, from + height / 2, z * d, range(-0.04, 0.04), 0, range(-0.04, 0.04));
    }
  }
  for (const z of [-0.5, 0.5]) b.box('darkPlanks', [w + 0.3, 0.12, 0.12], 0, from + height - 0.04, z * d);
  for (const y of [0.35, 0.7]) b.box('greyPlanks', [w, 0.14, 0.05], 0, from + y, -d / 2, 0, 0, range(-0.03, 0.03));
}

/** Soubassement et murs, sans le toit. */
export function walls(b, style, plan) {
  const { w, d, hasDoor = true, isBarn = false, isOpen = false, base, isFine } = plan;
  b.box(style.isBoarded ? 'darkPlanks' : style.ground, [w + 0.12, 0.7, d + 0.12], 0, PLINTH - 0.35, 0);
  if (isOpen) {
    openWalls(b, levelsOf(style, plan)[0]);
    return;
  }
  for (const floor of levelsOf(style, plan)) {
    FLOORS[style.faction](b, style, {
      ...floor, hasDoor: hasDoor && !floor.level, door: isBarn ? barnDoorAt : doorAt, base, isFine,
    });
  }
}

/** Toit posé sur le dernier étage : `plan.roof` ou celui du camp. Renvoie la hauteur de son faîte. */
export function roof(b, style, plan) {
  const { w, d, from, height } = levelsOf(style, plan).at(-1);
  return (SHAPES[plan.roof] ?? ROOFS[style.faction])(b, style, { w, d, y: from + height, options: plan });
}

/**
 * Maison posée au niveau 0, sa porte vers +Z. `storeys` : nombre d'étages.
 * `dress` ajoute auvent, pots et bannière devant la porte.
 */
export function house(b, style, plan) {
  const { w, d, hasSign = false, dress = 0 } = plan;
  const { faction } = style;
  leaning(b, style, () => {
    walls(b, style, plan);
    roof(b, style, plan);
    if (!dress) return;
    const { from, height } = levelsOf(style, plan).at(-1);
    const y = from + height;
    const door = bays(w, faction === 'spanish' || faction === 'pirate' ? 1.05 : 0.95);
    const x = door[door.length >> 1];
    const front = d / 2;
    if (faction === 'english' || faction === 'pirate') awning(b, faction, x, 1.36, front + 0.02, 1.15, 0.62, 0.26);
    if (faction !== 'pirate') {
      for (const side of [-1, 1]) pot(b, x + side * 0.55, 0, front + 0.28, dress + side + 2);
    }
    if (hasSign) b.at(0, 0, front + style.grow, 0, () => sign(b, x + 0.95, 1.95, 0));
    if (dress > 1) b.at(0, 0, front + style.grow, 0, () => banner(b, faction, door[0] + 0.48, y - 0.12, 0.03, 0.4, 0.95));
  });
}

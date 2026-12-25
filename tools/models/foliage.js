import { random } from './shared.js';
import { paintWilds } from './wilds.js';

/** Place de chaque feuillage dans l'image commune : [x, y, largeur, hauteur] en pixels. */
export const FOLIAGE = {
  palmFrond: [0, 0, 1024, 256],
  fernFrond: [1024, 0, 1024, 256],
  broadLeaves: [0, 256, 512, 512],
  largeLeaves: [512, 256, 512, 512],
  smallLeaves: [1024, 256, 512, 512],
  flowers: [1536, 256, 512, 512],
  bananaLeaf: [0, 768, 1024, 256],
  liana: [1024, 768, 1024, 256],
  grass: [0, 1024, 512, 512],
  dryGrass: [512, 1024, 512, 512],
  bark: [1024, 1024, 256, 512],
  palmBark: [1280, 1024, 256, 512],
  needles: [1536, 1024, 512, 512],
  rock: [0, 1536, 512, 512],
  mossyRock: [512, 1536, 512, 512],
  dryLeaves: [1024, 1536, 512, 512],
  succulent: [1536, 1536, 512, 512],
  // Modèles libres, voir wilds.js.
  cliff: [0, 2048, 1024, 1024],
  coastRock: [1024, 2048, 512, 512],
  driftwood: [1536, 2048, 512, 512],
  islandClump: [1024, 2560, 512, 512],
  islandBark: [1536, 2560, 512, 512],
  fernLeaf: [0, 3072, 512, 512],
  anthurium: [512, 3072, 512, 512],
  calathea: [0, 3584, 512, 512],
  pachira: [512, 3584, 512, 512],
  mossStones: [1024, 3072, 768, 768],
  pachiraBark: [1792, 3072, 256, 256],
  corn: [1792, 3328, 256, 256],
  spiceBush: [1792, 3584, 256, 256],
  fanLeaf: [1536, 3840, 512, 256],
  royalFrond: [1024, 3840, 512, 256],
};
export const [FOLIAGE_WIDTH, FOLIAGE_HEIGHT] = [2048, 4096];

const { next, range } = random(31);
const pick = (list) => list[Math.floor(next() * list.length)];

/** Couleur [teinte, saturation, clarté] éclaircie de `light` points. */
const tint = ([h, s, l], light = 0) => `hsl(${h},${s}%,${Math.max(2, l + light)}%)`;

/** Une feuille pointue, une moitié dans l'ombre, avec sa nervure. */
function leaf(context, x, y, angle, length, width, color, light = 0) {
  context.save();
  context.translate(x, y);
  context.rotate(angle);
  const half = (side) => {
    context.beginPath();
    context.moveTo(0, 0);
    context.bezierCurveTo(length * 0.25, side * width, length * 0.7, side * width * 0.8, length, 0);
    context.closePath();
    context.fill();
  };
  const near = context.createLinearGradient(0, 0, length, 0);
  near.addColorStop(0, tint(color, light - 9));
  near.addColorStop(0.6, tint(color, light + 3));
  near.addColorStop(1, tint(color, light + 7));
  context.fillStyle = near;
  half(-0.5);
  context.fillStyle = tint(color, light - 6);
  half(0.5);
  context.strokeStyle = tint(color, light + 14);
  context.lineWidth = Math.max(1, width * 0.05);
  context.beginPath();
  context.moveTo(0, 0);
  context.lineTo(length * 0.92, 0);
  context.stroke();
  context.restore();
}

function twig(context, points, width, color) {
  context.strokeStyle = color;
  context.lineCap = 'round';
  context.lineWidth = width;
  context.beginPath();
  context.moveTo(...points[0]);
  context.quadraticCurveTo(...points[1], ...points[2]);
  context.stroke();
}

/** Bouquet de feuilles vu de face : les plus sombres au fond, les plus claires devant. */
function cluster(colors, { count, length, width, layers = 5, flowers = 0 }) {
  return (context, w) => {
    const middle = w / 2;
    for (let i = 0; i < 7; i++) {
      const angle = (i / 7) * Math.PI * 2 + range(-0.3, 0.3);
      const reach = w * range(0.25, 0.36);
      twig(context, [
        [middle, middle],
        [middle + Math.cos(angle) * reach * 0.5, middle + Math.sin(angle + 0.4) * reach * 0.5],
        [middle + Math.cos(angle) * reach, middle + Math.sin(angle) * reach],
      ], w * 0.012, '#3c2d1b');
    }
    for (let layer = 0; layer < layers; layer++) {
      const depth = layer / (layers - 1);
      for (let i = 0; i < count / layers; i++) {
        const around = next() * Math.PI * 2;
        const lobe = 0.8 + 0.2 * Math.sin(around * 5 + 1);
        const away = Math.sqrt(next()) * w * (0.4 - 0.1 * depth) * lobe;
        const x = middle + Math.cos(around) * away;
        const y = middle + Math.sin(around) * away - depth * w * 0.03;
        const size = range(0.75, 1.2);
        // Le haut du bouquet reçoit la lumière.
        const sky = (0.5 - y / w) * 14;
        leaf(
          context, x, y, around + range(-0.8, 0.8),
          Math.min(length * w * size, w * 0.49 - Math.hypot(x - middle, y - middle)), width * w * size,
          pick(colors), -13 + depth * 17 + sky + range(-3, 3),
        );
      }
    }
    for (let i = 0; i < flowers; i++) {
      const around = next() * Math.PI * 2;
      const away = Math.sqrt(next()) * w * 0.36;
      flower(context, middle + Math.cos(around) * away, middle + Math.sin(around) * away, w * range(0.026, 0.042));
    }
  };
}

function flower(context, x, y, size) {
  const color = pick([[348, 78, 52], [330, 72, 62], [18, 88, 56]]);
  for (let i = 0; i < 5; i++) {
    const angle = (i / 5) * Math.PI * 2 + 0.3;
    leaf(context, x, y, angle, size * 1.5, size * 1.6, color, range(-3, 5));
  }
  context.fillStyle = '#f3cf57';
  context.beginPath();
  context.arc(x, y, size * 0.32, 0, 7);
  context.fill();
}

/** Palme couchée : le pied à gauche, une nervure et ses folioles des deux côtés. */
function frond(color, { pairs, spread, sweep, thickness, shape }) {
  return (context, w, h) => {
    const middle = h / 2;
    for (const pass of [0, 1]) {
      for (let i = 0; i < pairs; i++) {
        const along = (i + (pass ? 0.5 : 0)) / pairs;
        const x = w * (0.05 + along * 0.88);
        const reach = h * 0.48 * shape(along) * range(0.88, 1.04);
        for (const side of [-1, 1]) {
          const angle = side * (sweep + (1 - along) * spread) + range(-0.06, 0.06);
          const length = Math.min(reach / Math.sin(Math.abs(angle)), w * 0.985 - x);
          if (length > 4) {
            leaf(context, x, middle, angle, length, thickness * h, color,
              (pass ? 3 : -9) + (side < 0 ? 4 : -3) + along * 5 + range(-4, 4));
          }
        }
      }
    }
    twig(context, [[0, middle], [w * 0.4, middle], [w * 0.95, middle]], h * 0.026, tint(color, 16));
  };
}

function bananaLeaf(context, w, h) {
  const color = [88, 52, 33];
  const middle = h / 2;
  const edge = (along) => h * 0.45 * Math.min(1, Math.sin(Math.PI * (0.06 + along * 0.94)) ** 0.55);
  const strips = 46;
  for (const side of [-1, 1]) {
    for (let i = 0; i < strips; i++) {
      const from = i / strips;
      const x = w * (0.07 + from * 0.91);
      const width = (w * 0.91) / strips + 1.5;
      const reach = edge(from) * (next() < 0.1 ? range(0.55, 0.8) : range(0.95, 1));
      const gradient = context.createLinearGradient(0, middle, 0, middle + side * reach);
      const light = range(-3, 3) + (side < 0 ? 4 : -4);
      gradient.addColorStop(0, tint(color, light + 7));
      gradient.addColorStop(1, tint(color, light - 5));
      context.fillStyle = gradient;
      context.beginPath();
      context.moveTo(x, middle);
      context.lineTo(x + width, middle);
      context.lineTo(Math.min(x + width + h * 0.12, w), middle + side * reach);
      context.lineTo(Math.min(x + h * 0.12, w), middle + side * reach);
      context.fill();
    }
  }
  twig(context, [[0, middle], [w * 0.5, middle], [w * 0.97, middle]], h * 0.05, tint(color, 22));
}

/** Liane pendante, couchée dans l'image : l'attache à gauche. */
function liana(context, w, h) {
  for (let strand = 0; strand < 3; strand++) {
    const base = h * (0.25 + strand * 0.25);
    const end = w * range(0.72, 0.97);
    const wave = (x) => base + Math.sin(x * 0.012 + strand * 2) * h * 0.06;
    context.strokeStyle = tint([84, 28, 20]);
    context.lineWidth = 7;
    context.beginPath();
    for (let x = 0; x <= end; x += 16) context.lineTo(x, wave(x));
    context.stroke();
    for (let x = 6; x < end; x += range(9, 19)) {
      const side = next() < 0.5 ? -1 : 1;
      leaf(context, x, wave(x), side * range(0.5, 1.2), range(30, 56), range(20, 30),
        [94, 46, 28], range(-8, 9));
    }
  }
}

/** Touffe d'herbe : des brins qui partent du bas de l'image. */
function tuft(color, count) {
  return (context, w, h) => {
    for (let i = 0; i < count; i++) {
      const depth = i / count;
      const foot = w * (0.5 + range(-0.2, 0.2));
      const lean = range(-0.42, 0.42) * w;
      const height = h * range(0.45, 0.96) * (1 - Math.abs(lean / w) * 0.6);
      const width = w * range(0.012, 0.022);
      const tip = [Math.min(Math.max(foot + lean, 4), w - 4), h - height];
      const bend = [foot + lean * 0.25, h - height * 0.65];
      const gradient = context.createLinearGradient(0, h, 0, h - height);
      gradient.addColorStop(0, tint(color, -16 + depth * 6));
      gradient.addColorStop(1, tint(color, -2 + depth * 14 + range(-4, 4)));
      context.fillStyle = gradient;
      context.beginPath();
      context.moveTo(foot - width, h);
      context.quadraticCurveTo(bend[0] - width, bend[1], ...tip);
      context.quadraticCurveTo(bend[0] + width, bend[1], foot + width, h);
      context.fill();
    }
  };
}

function bark(color, rings) {
  return (context, w, h) => {
    context.fillStyle = tint(color);
    context.fillRect(0, 0, w, h);
    for (let i = 0; i < 900; i++) {
      context.fillStyle = tint(color, range(-13, 11));
      const x = next() * w;
      const y = next() * h;
      if (rings) context.fillRect(x, y, range(20, 90), range(2, 5));
      else context.fillRect(x, y, range(2, 6), range(20, 120));
    }
    for (let y = 0; rings && y < h; y += h / 9) {
      const shadow = context.createLinearGradient(0, y, 0, y + h / 9);
      shadow.addColorStop(0, 'rgba(20,12,5,.75)');
      shadow.addColorStop(0.25, 'rgba(20,12,5,.1)');
      shadow.addColorStop(1, 'rgba(255,235,200,.22)');
      context.fillStyle = shadow;
      context.fillRect(0, y, w, h / 9);
    }
  };
}

function stone(color, moss) {
  return (context, w, h) => {
    context.fillStyle = tint(color);
    context.fillRect(0, 0, w, h);
    for (let i = 0; i < 2600; i++) {
      context.fillStyle = tint(color, range(-12, 12)).replace(')', ',.35)').replace('hsl', 'hsla');
      context.beginPath();
      context.ellipse(next() * w, next() * h, range(3, 26), range(2, 12), range(-0.5, 0.5), 0, 7);
      context.fill();
    }
    for (let i = 0; i < 16; i++) {
      context.strokeStyle = 'rgba(25,20,15,.5)';
      context.lineWidth = range(1, 4);
      context.beginPath();
      let x = next() * w;
      let y = next() * h;
      context.moveTo(x, y);
      for (let k = 0; k < 6; k++) context.lineTo((x += range(-50, 50)), (y += range(8, 40)));
      context.stroke();
    }
    for (let i = 0; i < moss; i++) {
      context.fillStyle = tint([86, 42, 26], range(-7, 9));
      context.beginPath();
      context.arc(next() * w, next() ** 1.7 * h, range(2, 6), 0, 7);
      context.fill();
    }
  };
}

function succulent(context, w, h) {
  const color = [128, 24, 42];
  for (let i = 0; i < 22; i++) {
    const depth = i / 22;
    const angle = -Math.PI / 2 + (i % 2 ? 1 : -1) * (1 - depth) * 1.35 + range(-0.08, 0.08);
    leaf(context, w / 2, h * 0.97, angle, h * range(0.45, 0.9) * (0.62 + 0.38 * Math.abs(Math.sin(angle))),
      w * 0.12, color, -14 + depth * 18);
  }
}

/** Feuille en éventail d'un latanier : la tige à gauche, les pointes en rayons. */
function fanLeaf(context, w, h) {
  const color = [96, 34, 33];
  const [x, y] = [w * 0.2, h / 2];
  const blades = 31;
  for (const pass of [0, 1]) {
    for (let i = 0; i < blades; i++) {
      const angle = ((i + pass * 0.5) / (blades - 1) - 0.5) * 3.9;
      const across = Math.abs(Math.sin(angle)) * 1.02;
      const ahead = Math.cos(angle) > 0 ? Math.cos(angle) / 3.2 : -Math.cos(angle) / 0.7;
      const reach = (h * 0.48) / Math.hypot(across, ahead) * range(0.9, 1);
      leaf(context, x, y, angle, reach, h * 0.09, color, (pass ? 6 : -10) + (angle < 0 ? 4 : -4) + range(-3, 3));
    }
  }
  twig(context, [[0, y], [w * 0.1, y], [x + w * 0.05, y]], h * 0.035, tint([84, 36, 44]));
}

/** Pied de maïs vu de côté : la tige part du bas de l'image, le panache touche le haut. */
function corn(context, w, h) {
  const color = [92, 58, 34];
  const middle = w / 2;
  const blade = (y, side, reach, rise, light) => {
    const [tip, top] = [[middle + side * reach, y + h * 0.1], [middle + side * reach * 0.45, y - rise]];
    const thick = w * 0.034;
    const gradient = context.createLinearGradient(middle, 0, tip[0], 0);
    gradient.addColorStop(0, tint(color, light - 8));
    gradient.addColorStop(1, tint(color, light + 8));
    context.fillStyle = gradient;
    context.beginPath();
    context.moveTo(middle, y + thick);
    context.quadraticCurveTo(top[0], top[1] + thick * 2.6, ...tip);
    context.quadraticCurveTo(top[0], top[1] - thick, middle, y - thick);
    context.fill();
    context.strokeStyle = tint(color, light + 18);
    context.lineWidth = 1.6;
    context.beginPath();
    context.moveTo(middle, y);
    context.quadraticCurveTo(top[0], top[1] + thick, ...tip);
    context.stroke();
  };
  twig(context, [[middle, h], [middle + 3, h * 0.5], [middle, h * 0.12]], w * 0.034, tint([72, 44, 34]));
  for (let i = 0; i < 9; i++) {
    const y = h * (0.86 - i * 0.082);
    blade(y, i % 2 ? 1 : -1, w * range(0.33, 0.46) * (1 - i * 0.045), h * range(0.12, 0.2), range(-4, 5) + i * 1.4 - 5);
  }
  for (const [y, side] of [[0.5, 1], [0.6, -1]]) {
    context.save();
    context.translate(middle + side * w * 0.045, h * y);
    context.rotate(side * 0.35);
    leaf(context, 0, h * 0.06, -Math.PI / 2 - 0.22, h * 0.2, w * 0.1, color, 8);
    leaf(context, 0, h * 0.06, -Math.PI / 2 + 0.22, h * 0.2, w * 0.1, color, 2);
    context.fillStyle = '#e9b93a';
    context.beginPath();
    context.ellipse(0, -h * 0.055, w * 0.034, h * 0.082, 0, 0, 7);
    context.fill();
    context.fillStyle = '#f8dc77';
    for (let k = 0; k < 12; k++) context.fillRect(-w * 0.018 + (k % 3) * w * 0.013, -h * 0.115 + Math.floor(k / 3) * h * 0.028, 2.4, 3);
    context.restore();
  }
  for (let i = 0; i < 9; i++) {
    const lean = (i / 8 - 0.5) * w * 0.2;
    twig(context, [[middle, h * 0.15], [middle + lean * 0.4, h * 0.07], [middle + lean, h * (0.03 + Math.abs(lean / w) * 0.25)]], 3.4, tint([44, 62, 56], range(-6, 8)));
  }
}

/** Buisson à épices : dôme de feuilles posé au sol, piments rouges et fleurs blanches. */
function spiceBush(context, w, h) {
  const spot = (reach) => {
    const angle = Math.PI * (1 + next());
    const away = Math.sqrt(next()) * reach;
    return [w / 2 + Math.cos(angle) * away * w * 0.44, h * 0.96 + Math.sin(angle) * away * h * 0.84];
  };
  for (let i = 0; i < 6; i++) {
    twig(context, [[w / 2, h], [w * (0.5 + (i - 2.5) * 0.05), h * 0.7], [w * (0.5 + (i - 2.5) * 0.13), h * 0.4]], 4, '#4a3820');
  }
  for (let i = 0; i < 420; i++) {
    const [x, y] = spot(1 - (i / 420) * 0.12);
    const outward = Math.atan2(y - h * 0.75, x - w / 2) + range(-0.7, 0.7);
    leaf(context, x, y, outward, w * range(0.09, 0.13), w * 0.062, pick([[112, 44, 25], [98, 46, 27], [122, 38, 24]]),
      -10 + (i / 420) * 18 + (0.5 - y / h) * 12);
  }
  for (let i = 0; i < 30; i++) {
    const [x, y] = spot(0.85);
    leaf(context, x, y - 5, Math.PI / 2 + range(-0.3, 0.3), h * range(0.08, 0.11), w * 0.042, pick([[4, 84, 46], [12, 88, 50], [358, 80, 42]]), range(-3, 6));
  }
}

const PAINTERS = {
  palmFrond: frond([80, 48, 32], {
    pairs: 44, spread: 0.55, sweep: 0.62, thickness: 0.085,
    shape: (t) => Math.min(1, 0.4 + t * 2.4) * Math.min(1, (1.04 - t) * 2.2),
  }),
  fernFrond: frond([98, 45, 29], {
    pairs: 34, spread: 0.35, sweep: 1.05, thickness: 0.12, shape: (t) => (1.02 - t) ** 0.8,
  }),
  broadLeaves: cluster([[92, 46, 25], [84, 44, 28], [102, 40, 23]], { count: 230, length: 0.15, width: 0.075 }),
  largeLeaves: cluster([[108, 42, 22], [96, 48, 25], [120, 36, 21]], { count: 100, length: 0.26, width: 0.15 }),
  smallLeaves: cluster([[74, 40, 30], [82, 36, 27], [66, 40, 33]], { count: 620, length: 0.075, width: 0.038 }),
  flowers: cluster([[96, 42, 26], [88, 44, 29]], { count: 210, length: 0.14, width: 0.07, flowers: 26 }),
  bananaLeaf,
  liana,
  grass: tuft([82, 46, 34], 60),
  dryGrass: tuft([46, 48, 48], 64),
  bark: bark([28, 22, 32], false),
  palmBark: bark([31, 24, 42], true),
  needles: cluster([[138, 26, 25], [124, 28, 28], [146, 24, 22]], { count: 1500, length: 0.13, width: 0.014 }),
  rock: stone([34, 12, 48], 0),
  mossyRock: stone([40, 10, 40], 3600),
  dryLeaves: cluster([[56, 38, 36], [48, 40, 38], [66, 34, 33]], { count: 420, length: 0.095, width: 0.04 }),
  succulent,
  corn,
  spiceBush,
  fanLeaf,
  royalFrond: frond([104, 44, 29], {
    pairs: 30, spread: 0.3, sweep: 0.8, thickness: 0.1,
    shape: (t) => Math.min(1, 0.55 + t * 1.6) * Math.min(1, (1.03 - t) * 3.2),
  }),
};

export async function foliage() {
  const image = document.createElement('canvas');
  image.width = FOLIAGE_WIDTH;
  image.height = FOLIAGE_HEIGHT;
  const context = image.getContext('2d');
  for (const [name, paint] of Object.entries(PAINTERS)) {
    const [x, y, w, h] = FOLIAGE[name];
    context.save();
    context.beginPath();
    context.rect(x, y, w, h);
    context.clip();
    context.translate(x, y);
    paint(context, w, h);
    context.restore();
  }
  await paintWilds(context, FOLIAGE);
  return image;
}

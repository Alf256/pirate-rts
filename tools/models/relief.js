import * as THREE from 'three';
import { random } from './shared.js';

export function canvas(width, height) {
  const element = document.createElement('canvas');
  element.width = width;
  element.height = height;
  return element;
}

const { next } = random(19);
const LATTICE = Array.from({ length: 65536 }, () => next());

/** Bruit lissé, de 0 à 1. */
function noise(x, y) {
  const [i, j] = [Math.floor(x), Math.floor(y)];
  const [u, v] = [x - i, y - j].map((t) => t * t * (3 - 2 * t));
  const at = (a, b) => LATTICE[((a & 255) << 8) | (b & 255)];
  const top = at(i, j) + (at(i + 1, j) - at(i, j)) * u;
  const low = at(i, j + 1) + (at(i + 1, j + 1) - at(i, j + 1)) * u;
  return top + (low - top) * v;
}

export function fractal(x, y, octaves = 4) {
  let [sum, share, total] = [0, 1, 0];
  for (let i = 0; i < octaves; i++) {
    sum += noise(x * 2 ** i + i * 17, y * 2 ** i + i * 31) * share;
    total += share;
    share *= 0.55;
  }
  return sum / total;
}

const grey = (height) => `rgb(${Array(3).fill(Math.round(height * 255)).join()})`;

export const shade = (color, amount, turn = 0) => {
  const tint = new THREE.Color(color).multiplyScalar(amount);
  return (turn ? tint.offsetHSL(turn, 0, 0) : tint).getStyle();
};

/** Une matière : sa couleur, et sa hauteur de 0 (creux) à 1 (bosse). */
export class Relief {
  constructor(width, height) {
    this.width = width;
    this.height = height;
    [this.color, this.depth] = [0, 1].map(
      () => canvas(width, height).getContext('2d', { willReadFrequently: true }),
    );
  }

  /** Remplit la même forme dans la couleur et dans la hauteur. */
  fill(color, height, draw) {
    for (const [context, style] of [[this.color, color], [this.depth, grey(height)]]) {
      context.fillStyle = style;
      context.beginPath();
      draw(context);
      context.fill();
    }
  }

  clip(draw) {
    for (const context of [this.color, this.depth]) {
      context.save();
      context.beginPath();
      draw(context);
      context.clip();
    }
  }

  unclip() {
    for (const context of [this.color, this.depth]) context.restore();
  }

  rect(color, height, x, y, w, h, radius = 0) {
    this.fill(color, height, (context) => context.roundRect(x, y, w, h, radius));
  }

  /** Pierre ou planche aux bords adoucis. */
  slab(color, height, x, y, w, h, radius, edge) {
    for (const [inset, share] of [[0, 0.72], [edge / 2, 0.9], [edge, 1]]) {
      this.rect(color, height * share, x + inset, y + inset, w - inset * 2, h - inset * 2, radius);
    }
  }

  #blurred(radius) {
    const copy = canvas(this.width, this.height).getContext('2d');
    copy.filter = `blur(${radius}px)`;
    copy.drawImage(this.depth.canvas, 0, 0);
    const { data } = copy.getImageData(0, 0, this.width, this.height);
    return Float32Array.from({ length: this.width * this.height }, (_, i) => data[i * 4] / 255);
  }

  /**
   * Ajoute le grain, l'usure et l'ombre des creux, puis déduit le relief.
   * `grain` : longueur et largeur du grain, en pixels. `dark` : force de l'ombre des creux.
   */
  finish({
    grain = [6, 6], tone = 0.3, rough = 0.1, stain = 0.25, dirt = '#4a3a26', bump = 5, dark = 1.6, shape = null,
  } = {}) {
    const { width: w, height: h } = this;
    const near = this.#blurred(0.8);
    const wide = this.#blurred(9);
    const image = this.color.getImageData(0, 0, w, h);
    const depth = new Float32Array(w * h);
    const soil = new THREE.Color(dirt).getRGB({}, THREE.SRGBColorSpace);
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const i = y * w + x;
        const formed = shape ? shape(x, y) : null;
        const height = formed ? formed.height : near[i];
        // Le grain ondule un peu, comme les veines du bois.
        const wave = noise(x / 70, y / 26) * 9;
        const fine = fractal(x / grain[0], (y + wave) / grain[1], 4) - 0.5;
        const hollow = formed ? formed.hollow : Math.max(0, wide[i] - height) * dark;
        const ridge = formed ? 0 : Math.max(0, height - wide[i]) * 0.5;
        const dirty = THREE.MathUtils.smoothstep(fractal(x / 95, y / 95, 4), 0.48, 0.8) * stain;
        const light = (1 + fine * 2 * tone + ridge) * (1 - Math.min(0.75, hollow))
          * (formed ? formed.light : 1);
        ['r', 'g', 'b'].forEach((channel, k) => {
          const value = image.data[i * 4 + k] / 255;
          image.data[i * 4 + k] = 255 * light * (value + (soil[channel] - value) * dirty);
        });
        depth[i] = height + fine * rough;
      }
    }
    this.color.putImageData(image, 0, 0);
    const bumps = this.depth.createImageData(w, h);
    const at = (x, y) => depth[Math.min(h - 1, Math.max(0, y)) * w + Math.min(w - 1, Math.max(0, x))];
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const [right, down] = [at(x - 1, y) - at(x + 1, y), at(x, y + 1) - at(x, y - 1)]
          .map((slope) => slope * bump);
        const length = Math.hypot(right, down, 1);
        bumps.data.set(
          [right, down, 1].map((v) => (v / length) * 127.5 + 127.5).concat(255), (y * w + x) * 4,
        );
      }
    }
    this.depth.putImageData(bumps, 0, 0);
    return this;
  }
}

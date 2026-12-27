import { canvas, fractal } from './relief.js';
import { random } from './shared.js';

/**
 * Pavillon de chaque civilisation : un vrai drapeau de `flags/`, sur la toile de lin de
 * Poly Haven, avec son ourlet, sa gaine, son cordage et son usure.
 */

/** Couleurs du dessin ramenées à celles du jeu, et part de la toile rongée par le vent au bord libre. */
const CLOTHS = {
  english: { dyes: { '#FFF': '#f3ead6', '#C8102E': '#b3261f' }, wear: 0.035 },
  french: { dyes: { '#009': '#2551a8', '#ffd700': '#f0c24f' }, wear: 0.03 },
  // La croix de Bourgogne sur l'or des Espagnols : sur blanc, de loin, elle passerait pour l'anglaise.
  spanish: { dyes: { '#fff': '#eeb62f', '#d9171a': '#b3261f' }, wear: 0.035 },
  pirate: { dyes: { '#000000': '#15130f', '#ffffff': '#efe6d2' }, wear: 0.08 },
};
const LINEN = '/sources/rough_linen/rough_linen_diff_1k.jpg';

async function picture(url) {
  const image = new Image();
  image.src = url;
  await image.decode();
  return image;
}

/** Trame de la toile autour de 1, `tile` points par motif. */
async function weave(w, h, tile = 200) {
  const cloth = canvas(w, h);
  const context = cloth.getContext('2d');
  const image = await picture(LINEN);
  for (let x = 0; x < w; x += tile) for (let y = 0; y < h; y += tile) context.drawImage(image, x, y, tile, tile);
  const { data } = context.getImageData(0, 0, w, h);
  const light = Float32Array.from({ length: w * h }, (_, i) => data[i * 4] + data[i * 4 + 1] + data[i * 4 + 2]);
  const mean = light.reduce((sum, value) => sum + value, 0) / light.length;
  return light.map((value) => value / mean);
}

/** Le dessin d'un pavillon, ses couleurs remplacées par celles de `dyes`. */
export async function flagDrawing(faction, dyes) {
  let drawing = await (await fetch(`/flags/${faction}.svg`)).text();
  for (const [from, to] of Object.entries(dyes)) drawing = drawing.replaceAll(new RegExp(`${from}\\b`, 'gi'), to);
  return picture(`data:image/svg+xml,${encodeURIComponent(drawing)}`);
}

/** Dessine le pavillon dans ce contexte, du guindant à gauche au battant à droite. */
export async function paintFlag(context, faction, w, h) {
  const { dyes, wear } = CLOTHS[faction];
  context.drawImage(await flagDrawing(faction, dyes), 0, 0, w, h);
  // Ourlet piqué, puis la gaine de toile où passe le cordage.
  const hem = h * 0.035;
  context.fillStyle = 'rgba(20,12,6,.22)';
  for (const edge of [[0, 0, w, hem], [0, h - hem, w, hem], [w - hem, 0, hem, h]]) context.fillRect(...edge);
  context.strokeStyle = 'rgba(245,230,200,.5)';
  context.lineWidth = 1.5;
  context.setLineDash([5, 4]);
  context.strokeRect(hem, hem, w - 2 * hem, h - 2 * hem);
  context.setLineDash([]);
  context.fillStyle = '#c9b58c';
  context.fillRect(0, 0, w * 0.045, h);
  context.fillStyle = '#5d4526';
  context.fillRect(w * 0.012, 0, w * 0.017, h);
  context.fillStyle = '#a98a55';
  for (let y = 0; y < h; y += 9) context.fillRect(w * 0.012, y, w * 0.017, 4);
  const [image, light, { next }] = [context.getImageData(0, 0, w, h), await weave(w, h), random(31)];
  const threads = Array.from({ length: Math.ceil(h / 3) }, () => next());
  for (let y = 0; y < h; y++) {
    const torn = wear * w * (0.15 + 1.3 * Math.max(0, fractal(3, y / 26, 3) - 0.3) + 0.35 * threads[Math.floor(y / 3)]);
    for (let x = 0; x < w; x++) {
      const i = y * w + x;
      // Délavé et sali par plaques, plus près du bord libre.
      const dirt = Math.max(0, fractal(x / 70 + 9, y / 60, 4) - 0.5) * (0.5 + x / w);
      for (let k = 0; k < 3; k++) {
        const value = image.data[i * 4 + k] * (1 + (light[i] - 1) * 0.9);
        image.data[i * 4 + k] = value + (118 - k * 18 - value) * dirt * 0.55;
      }
      if (x > w - torn) image.data[i * 4 + 3] = 0;
    }
  }
  context.putImageData(image, 0, 0);
}

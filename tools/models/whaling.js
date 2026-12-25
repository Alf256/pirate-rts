import { barrel } from './props.js';
import { grid } from './builder.js';
import { spar } from './rigs.js';

/** Ce qui fait un baleinier : ses chaloupes, ses fourneaux et son harpon. Cotes en mètres. */

/** Chaloupe à deux pointes, l'avant vers +X ; `y` : le haut de sa quille. */
function whaleboat(b, x, y, z, length = 6.4) {
  b.at(x, y, z, 0, () => {
    const half = length / 2;
    const width = (u) => 0.95 * Math.sqrt(Math.max(0, 1 - Math.abs(u) ** 2.2)) + 0.03;
    const rim = (u) => 0.72 + 0.5 * Math.abs(u) ** 2.4;
    for (const side of [-1, 1]) {
      const flank = (inset, tile) => {
        const shape = grid(12, 4, (s, t) => {
          const u = (s * 2 - 1) * side * (inset ? -1 : 1);
          const low = 0.45 * Math.abs(u) ** 4 + inset;
          return [[u * half * (0.9 + 0.1 * t), low + (rim(u) - low) * t, side * (width(u) - inset) * t ** 0.45], [s, 1 - t]];
        });
        b.add(tile, shape);
      };
      flank(0, 'pale');
      flank(0.05, 'planks');
      for (let i = 0; i < 10; i++) {
        const [u, v] = [i / 5 - 1, (i + 1) / 5 - 1];
        b.beam('wine', [u * half, rim(u), side * width(u)], [v * half, rim(v), side * width(v)], 0.11, 0.12);
      }
    }
    for (const seat of [-0.55, -0.2, 0.15, 0.5]) b.box('planks', [0.26, 0.06, width(seat) * 1.95], seat * half, 0.52, 0);
    for (const side of [-1, 1]) spar(b, [-half * 0.8, 0.74, side * 0.3], [half * 0.75, 0.78, side * 0.36], 0.05, 0.05, 'planks');
    // Harpons prêts à l'avant.
    for (const gap of [-0.14, 0.14]) harpoon(b, [half * 0.1, 0.86, gap], [half * 1.12, 1.24, gap], 0.035);
  });
}

/** Harpon : une hampe de bois et son fer barbelé. */
function harpoon(b, from, to, thick) {
  const at = (share) => from.map((value, k) => value + (to[k] - value) * share);
  spar(b, from, at(0.72), thick, thick, 'planks');
  spar(b, at(0.7), at(0.94), thick * 0.75, thick * 0.6, 'steel');
  spar(b, at(0.9), to, thick * 3.4, 0.004, 'steel');
}

/** Chaloupes pendues à leurs bossoirs, hors du bord. `rail` donne le haut du bord : [z, y]. */
export function addWhaleboats(b, rail, places) {
  for (const side of [-1, 1]) {
    for (const x of places) {
      const [z, y] = [-2.4, 0, 2.4].map((gap) => rail(x + gap, side))
        .reduce(([a, c], [e, f]) => [Math.abs(e) > Math.abs(a) ? e : a, Math.max(c, f)]);
      const hang = z + side * 1.25;
      whaleboat(b, x, y - 0.75, hang);
      for (const end of [-2.45, 2.45]) {
        b.beam('darkPlanks', [x + end, y - 0.7, z - side * 0.1], [x + end, y + 1.5, z + side * 0.15], 0.17);
        b.beam('darkPlanks', [x + end, y + 1.45, z + side * 0.1], [x + end, y + 1.75, hang + side * 0.1], 0.15);
        b.line([x + end, y + 1.7, hang], [x + end, y + 0.15, hang], 0.04);
      }
    }
  }
}

/** Fourneaux de briques où fond la graisse : deux chaudrons, leur feu et leurs cheminées. Rend leur encombrement. */
export function addTryworks(b, [x, y, z]) {
  const [length, height, width] = [2.3, 1.25, 2.7];
  b.box('greyPlanks', [length + 0.5, 0.14, width + 0.5], x, y + 0.07, z);
  b.box('terracotta', [length, height, width], x, y + 0.14 + height / 2, z);
  // Rangs de briques.
  for (let i = 1; i < 5; i++) b.box('redRoof', [length + 0.03, 0.05, width + 0.03], x, y + 0.14 + (height * i) / 5, z);
  b.box('stone', [length + 0.16, 0.14, width + 0.16], x, y + 0.2 + height, z);
  for (const side of [-1, 1]) {
    const middle = z + side * width * 0.24;
    b.cylinder('iron', [0.58, 0.46, 0.4, 14], x + 0.2, y + height + 0.42, middle);
    b.cylinder('coal', [0.5, 0.5, 0.04, 14], x + 0.2, y + height + 0.61, middle);
    b.cylinder('iron', [0.21, 0.24, 1.5, 8], x - 0.85, y + height + 0.95, middle);
    b.cylinder('iron', [0.3, 0.3, 0.1, 8], x - 0.85, y + height + 1.7, middle);
    b.box('shadow', [0.05, 0.62, 0.78], x + length / 2 + 0.01, y + 0.6, middle);
    b.box('glow', [0.06, 0.3, 0.55], x + length / 2 + 0.02, y + 0.47, middle);
  }
  b.mark('smoke', x - 0.85, y + height + 1.8, z);
  return [x, z, 1.75];
}

/** Grand harpon sur son pivot, à la proue, au-dessus du beaupré. Rend son encombrement. */
export function addHarpoonGun(b, [x, y, z]) {
  b.box('darkPlanks', [1.3, 0.6, 1.5], x, y - 0.3, z);
  b.cylinder('darkPlanks', [0.26, 0.4, 1.5, 8], x, y + 0.75, z);
  b.cylinder('iron', [0.32, 0.32, 0.16, 8], x, y + 1.55, z);
  spar(b, [x - 1, y + 1.7, z], [x + 1.3, y + 2.15, z], 0.27, 0.2, 'iron');
  harpoon(b, [x + 0.9, y + 2.07, z], [x + 5.2, y + 2.9, z], 0.11);
  return [x, z, 0.9];
}

/** Barils d'huile rangés debout. Rend leur encombrement. */
export function addCasks(b, places) {
  return places.map(([x, y, z]) => {
    for (const [a, c] of [[-0.42, -0.4], [0.42, -0.36], [-0.38, 0.42], [0.44, 0.4]]) barrel(b, x + a, y, z + c, 1.55);
    barrel(b, x, y + 1.05, z, 1.55);
    return [x, z, 0.95];
  });
}

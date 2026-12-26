import { random } from './shared.js';

/** Sol des bâtiments : ils sont posés sur celui de l'île, que le jeu aplanit dessous. */
export const GROUND = 0.04;
/** Points du contour d'une cour. */
const EDGES = 28;

/** Dalles, planches ou terre battue, selon ce que chaque camp met devant sa porte. */
const FLOORS = {
  stone: { tile: 'paving', stones: ['paleStone', 'stone'] },
  paleStone: { tile: 'paving', stones: ['paleStone', 'pale'] },
  wood: { tile: 'sand', stones: ['greyPlanks', 'planks'] },
};

/**
 * Cour de plain-pied, au contour irrégulier : quelques pierres ou planches s'en détachent.
 * `floor` : une clé de `FLOORS`.
 */
export function court(b, floor, x, z, width, depth) {
  const { tile, stones } = FLOORS[floor];
  const { range } = random(Math.round(width * 100 + depth * 10 + Math.abs(x + z) * 7) + 3);
  const [half, side] = [width / 2, depth / 2];
  // Un rectangle aux coins ronds, dont chaque point avance ou recule un peu.
  const outline = Array.from({ length: EDGES }, (_, i) => {
    const angle = -(i / EDGES) * Math.PI * 2;
    const [c, s] = [Math.cos(angle), Math.sin(angle)];
    const reach = (1 / (Math.abs(c) ** 5 + Math.abs(s) ** 5) ** 0.2) * range(0.98, 1.02);
    return [x + c * reach * half, z + s * reach * side];
  });
  b.sheet(tile, outline.map(([px, pz]) => [px, GROUND, pz]));
  outline.forEach(([px, pz], i) => {
    if (i % 2) return;
    const out = range(0.98, 1.09);
    const [sx, sz] = [x + (px - x) * out, z + (pz - z) * out];
    const long = floor === 'wood' ? range(0.4, 0.75) : range(0.2, 0.36);
    b.box(stones[i % 4 ? 0 : 1], [long, 0.12, range(0.14, 0.22)], sx, GROUND - 0.03, sz, 0, range(0, Math.PI));
  });
}

/** Cour principale d'un bâtiment, sous lui et devant sa porte. */
export function platform(b, style, width, depth) {
  court(b, style.faction === 'pirate' ? 'wood' : style.ground, 0, 0, width, depth);
}

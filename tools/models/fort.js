import { Builder, PAVERS } from './builder.js';
import { GROUND } from './courts.js';
import { arcade, doorAt, house, onWalls, STYLES, windowAt } from './houses.js';
import { SCALE } from './ports.js';
import {
  banner, barrel, cannonballs, crate, flagpole, lantern, sacks, shrub, tent,
} from './props.js';
import { pikeRack, stackedArms } from './racks.js';
import { block, STONES } from './rampart.js';
import { coneRoof, hipRoof } from './roofs.js';
import { random } from './shared.js';
import { sentryBox } from './towers.js';
import { cone, pennant, shed } from './upgrade_parts.js';
import { footings, layered, scaffold, stakes, supplies } from './worksite_parts.js';

/**
 * Fort d'un port, derrière lui : une étoile à quatre bastions autour d'une cour d'exercice,
 * la même pour tous les camps, en pierre, en murs blancs ou en pieux. +X vers la mer. Un
 * canon de plus se montre à chaque niveau, comme dans `Balance.fort_cannons`.
 */
const TOWARDS_SEA = Math.PI / 2;
/** La cour est plus haute que la ville : des murs pleins la portent. */
const LIFT = 1.5;
const Y = GROUND + LIFT + 0.02;
/** Chemin de ronde, d'où les boulets passent au-dessus du port, et pied des murs. */
const WALK = 4.2;
const FOOT = -1.4;
/** Dessus de la porte des terres. */
const HIGH = WALK + 0.8;
/** Demi-côté des courtines, de la cour, saillant des bastions et demi-largeur d'une courtine. */
const [SIDE, YARD, POINT, FLANK] = [4.3, 3.1, 6.2, 1.8];
/** Un quart de l'étoile, du flanc droit d'une courtine au flanc de la suivante. */
const CORNER = [[SIDE, FLANK], [SIDE + 1, FLANK + 0.2], [POINT, POINT], [FLANK + 0.2, SIDE + 1], [FLANK, SIDE]];
/** Les murs penchent de cette part de leur éloignement. */
const BATTER = 0.07;
/** Canons, du niveau 1 au niveau 5 : [x, z, direction]. */
const GUNS = [[SIDE - 0.55, 0, 0], [5, 4.75, -0.7], [5, -4.75, 0.7], [-4.85, -4.95, 2.36], [-4.85, 4.95, -2.36]];

const quarters = [0, 1, 2, 3].map((turn) => turn * TOWARDS_SEA);
/** Tout le tour, dans le sens des aiguilles d'une montre vu du ciel. */
const outline = quarters.flatMap((turn) => CORNER.map(([x, z]) => [
  Math.round((x * Math.cos(turn) - z * Math.sin(turn)) * 1e4) / 1e4,
  Math.round((x * Math.sin(turn) + z * Math.cos(turn)) * 1e4) / 1e4,
]));
const edges = outline.map((from, i) => [from, outline[(i + 1) % outline.length]]);

const spread = ([x, z], y) => {
  const share = 1 + BATTER * (1 - (y - FOOT) / (WALK - FOOT));
  return [x * share, y, z * share];
};

const wallOf = ({ faction, wall }) => ({ english: 'stone', pirate: 'darkPlanks' }[faction] ?? wall);
const trimOf = ({ faction }) => ({ spanish: 'ochrePlaster', pirate: 'greyPlanks' }[faction] ?? 'paleStone');

/** Pan de mur d'un bout à l'autre, entre deux hauteurs. */
function face(b, tile, [from, to], low, high) {
  b.sheet(tile, [spread(to, low), spread(from, low), spread(from, high), spread(to, high)], false, STONES);
}

/** Murs penchés, cordon et parapet, ouvert devant chaque canon. */
function stoneWalls(b, style, top = WALK) {
  for (const edge of edges) {
    face(b, wallOf(style), edge, FOOT, top);
    if (top < WALK) continue;
    const [[x0, z0], [x1, z1]] = edge;
    const length = Math.hypot(x1 - x0, z1 - z0);
    const turn = Math.atan2(-(z1 - z0), x1 - x0);
    b.at((x0 + x1) / 2, 0, (z0 + z1) / 2, turn, () => {
      b.box(trimOf(style), [length + 0.16, 0.12, 0.2], 0, WALK - 0.06, 0);
      const count = Math.max(1, Math.round(length / 1.15));
      const step = length / count;
      for (let i = 0; i < count; i++) {
        b.box(wallOf(style), [step - (count > 1 ? 0.3 : 0.1), 0.5, 0.34], (i + 0.5 - count / 2) * step, WALK + 0.25, 0.14);
        b.box(trimOf(style), [step - (count > 1 ? 0.22 : 0.02), 0.07, 0.42], (i + 0.5 - count / 2) * step, WALK + 0.52, 0.14);
      }
    });
  }
}

/** Rang de pierres au pied des murs, là où ils touchent les pavés : la cour, et le port en bas. */
function hems(b) {
  b.paving = GROUND;
  for (const [from, to] of edges) {
    const [x0, , z0] = spread(from, GROUND);
    const [x1, , z1] = spread(to, GROUND);
    // Côté terres, le Fort sort du dallage ; la porte du port coupe la courtine en deux.
    if (Math.min(x0, x1) < 0) continue;
    if (z0 * z1 < 0) {
      const gate = Math.sign(z0) * 1.05;
      b.hem([[x0, z0], [x0, gate]], GROUND);
      b.hem([[x1, -gate], [x1, z1]], GROUND);
    } else b.hem([[x0, z0], [x1, z1]], GROUND);
  }
  // La cour ensuite : le logis posé dessus a aussi son rang.
  b.paving = GROUND + LIFT;
  b.hem([[YARD, YARD], [-YARD, YARD], [-YARD, -YARD], [YARD, -YARD], [YARD, YARD]], b.paving);
}

/** Palissade : des pieux inégaux, liés par deux lisses. */
function logWalls(b, top = WALK) {
  const { range } = random(23);
  for (const [[x0, z0], [x1, z1]] of edges) {
    const length = Math.hypot(x1 - x0, z1 - z0);
    const count = Math.round(length / 0.33);
    for (let i = 0; i < count; i++) {
      const [x, z] = [x0 + ((x1 - x0) * i) / count, z0 + ((z1 - z0) * i) / count];
      const height = Math.min(top, WALK + range(0.35, 0.85)) - FOOT;
      b.cylinder(i % 5 === 2 ? 'darkPlanks' : 'greyPlanks', [0.16, 0.19, height, 7], x, FOOT + height / 2, z, range(-0.03, 0.03), 0, range(-0.03, 0.03));
      if (top >= WALK) b.cylinder('greyPlanks', [0, 0.16, 0.34, 7], x, FOOT + height + 0.17, z);
    }
    if (top < WALK) continue;
    for (const y of [0.9, 2.1, 3.3]) b.beam('darkPlanks', [x0 * 0.965, y, z0 * 0.965], [x1 * 0.965, y, z1 * 0.965], 0.09);
  }
}

/** Dessus des bastions et des courtines, murs de la cour et rampe. */
function terraces(b, style) {
  const isWooden = style.faction === 'pirate';
  const [floor, wall] = isWooden ? ['greyPlanks', 'darkPlanks'] : ['paving', wallOf(style)];
  const top = (points) => b.sheet(floor, points.map(([x, z]) => [x, WALK, z]).reverse(), false, isWooden ? undefined : PAVERS);
  for (const turn of quarters) {
    b.at(0, 0, 0, -turn, () => {
      const [p1, p2, p3, p4, p5] = CORNER;
      const [near, inner, far] = [[YARD, FLANK], [YARD, YARD], [FLANK, YARD]];
      top([inner, near, p1, p2]);
      top([inner, p2, p3, p4]);
      top([inner, p4, p5, far]);
      top([[YARD, -FLANK], [SIDE, -FLANK], [SIDE, FLANK], [YARD, FLANK]]);
      b.sheet(wall, [[YARD, 0, -YARD], [YARD, 0, YARD], [YARD, WALK, YARD], [YARD, WALK, -YARD]], false, isWooden ? undefined : STONES);
      b.box(trimOf(style), [0.22, 0.1, YARD * 2], YARD + 0.05, WALK + 0.02, 0);
    });
  }
  const yard = [[YARD * 2, 0.06, YARD * 2], 0, GROUND + LIFT - 0.02, 0];
  if (isWooden) b.box('sand', ...yard);
  else b.paved(...yard);
  // Un escalier monte de la cour au bastion.
  const step = (WALK - LIFT) / 9;
  for (let i = 0; i < 9; i++) b.box(isWooden ? 'planks' : 'paleStone', [0.3, (i + 1) * step, 0.8], 0.1 + i * 0.3, LIFT + ((i + 1) * step) / 2, -YARD + 0.4);
}

/** Porte fortifiée au milieu d'une courtine : celle des terres, haute, ou celle du port. */
function gate(b, style, side, height) {
  b.at(side * (SIDE - 0.12), 0, 0, side * TOWARDS_SEA, () => {
    if (style.faction === 'pirate') {
      for (const x of [-1, 1]) {
        b.cylinder('darkPlanks', [0.17, 0.21, height + 1.5, 8], x * 0.95, (height + 1.5) / 2 - 0.4, 0.3);
        // Côté port, un canon et son servant occupent déjà le dessus de la porte.
        if (side < 0) b.cylinder('darkPlanks', [0.13, 0.16, height + 1, 8], x * 0.95, (height + 1) / 2 - 0.4, -0.7);
      }
      if (side < 0) b.box('greyPlanks', [2.3, 0.12, 1.5], 0, height + 0.3, -0.2);
      b.box('darkPlanks', [2.5, 0.2, 0.2], 0, height + 0.16, 0.42);
      b.box('greyPlanks', [2.3, 0.5, 0.08], 0, height + 0.6, 0.5);
      b.at(0, 0, 0.4, 0, () => doorAt(b, style, 0, { w: 1.35, h: 2.1, hasLantern: false }));
      return;
    }
    block(b, wallOf(style), [-1.05, 1.05], [-0.475, 0.475], [-1.4, height]);
    b.box(trimOf(style), [2.26, 0.14, 1.1], 0, height, 0);
    for (const x of [-1, 1]) b.box(trimOf(style), [0.24, height + 1.2, 0.14], x * 0.93, (height + 1.2) / 2 - 1.2, 0.48);
    b.at(0, 0, 0.48, 0, () => doorAt(b, style, 0, { w: 1.2, h: 2, isArched: true, hasLantern: false }));
    for (const x of [-1, 1]) lantern(b, x * 0.78, 1.7, 0.6);
  });
}

/** Chaussées devant la porte du port, puis devant celle des terres. */
function causeways(b, style) {
  for (const side of [-1, 1]) {
    const slab = [[1.7, 0.06, 2.1], side * (SIDE + 1), GROUND, 0];
    if (style.faction === 'pirate') b.box('greyPlanks', ...slab);
    else b.paved(...slab);
  }
}

/** Logis de la troupe, au fond de la cour. */
const BACK = 2.1;
const barracks = (style) => ({
  w: 5.2, d: 1.8, storeys: 2, isPlain: true, chimney: true,
  ...(style.faction === 'pirate' && { storeys: 1, tall: 2, roof: 'canvas' }),
});

/** Tout ce qui monte pendant le chantier. */
function shell(b, style, top = WALK) {
  if (style.faction === 'pirate') logWalls(b, top);
  else stoneWalls(b, style, top);
}

const gunAt = (b, level) => {
  const [x, z, turn] = GUNS[level - 1];
  // Le jeu y pose le canon : `PortCannon`. Mêmes places que `PortGun.MOUNTS`.
  b.mark('gun', x, WALK, z, turn);
  b.at(x, WALK, z, turn, () => {
    cannonballs(b, -0.4, 0, 0.8);
  });
};

function fort(style) {
  const b = new Builder();
  const isPirate = style.faction === 'pirate';
  shell(b, style);
  if (!isPirate) hems(b);
  terraces(b, style);
  gate(b, style, -1, HIGH);
  gate(b, style, 1, WALK);
  causeways(b, style);
  b.at(-BACK, GROUND + LIFT, 0, TOWARDS_SEA, () => house(b, style, barracks(style)));
  gunAt(b, 1);
  flagpole(b, style.faction, 3.6, WALK, 2.5, 4.6);
  for (const z of [-0.78, 0.78]) b.at(-SIDE - 0.42, 0, z, -TOWARDS_SEA, () => banner(b, style.faction, 0, HIGH - 0.15, 0, 0.5, 1.7));
  if (isPirate) tent(b, 'pirate', 1.8, Y, 2.2, -0.9, 0.85);
  else if (style.faction === 'french') for (const z of [1.3, 2.2]) stackedArms(b, 2.3, Y, z, z);
  else pikeRack(b, 2.75, Y, 1.6, -TOWARDS_SEA);
  barrel(b, 2.75, Y, -1.4);
  barrel(b, 2.75, Y, -1);
  // Exercice dans la cour, et ronde sur la courtine du port.
  const recruit = { french: 'stand_musketeer', spanish: 'stand_pikeman' }[style.faction] ?? 'stand_guard';
  for (const z of [-0.8, 0, 0.8]) b.mark(recruit, 0.9, Y, z, 0);
  b.route('guard', [[SIDE - 0.5, WALK, 1.4], [SIDE - 0.5, WALK, 2.6], [4.7, WALK, 3.8]]);
  if (!isPirate) for (const [x, z, size] of [[-6.1, 2.2, 0.6], [-5.8, -2.4, 0.5], [6, 1.8, 0.55]]) shrub(b, x, GROUND, z, size, 3, false);
  return b.build(SCALE);
}

// --- Niveaux ----------------------------------------------------------------------------

/** Guérite au saillant d'un bastion, au toit du camp. */
function sentry(b, style, x, z) {
  const [i, k] = [x * (POINT - 0.12), z * (POINT - 0.12)];
  if (style.faction === 'spanish') {
    sentryBox(b, style, i, WALK + 0.35, k, 1.45);
    return;
  }
  if (style.faction === 'pirate') {
    for (const [p, q] of [[-1, -1], [-1, 1], [1, -1], [1, 1]]) b.cylinder('darkPlanks', [0.07, 0.09, 1.9, 6], i - x * 0.45 + p * 0.42, WALK + 0.9, k - z * 0.45 + q * 0.42);
    b.at(i - x * 0.45, WALK + 1.8, k - z * 0.45, 0, () => cone(b, 'thatch', 0, 0, 0, 0.95, 0.8, 8));
    return;
  }
  const tile = wallOf(style);
  b.cylinder(tile, [0.46, 0.16, 0.6, 12], i, WALK - 0.1, k);
  b.cylinder(tile, [0.46, 0.46, 1.05, 12], i, WALK + 0.72, k);
  b.cylinder('paleStone', [0.54, 0.54, 0.1, 12], i, WALK + 1.26, k);
  for (let n = 0; n < 4; n++) b.box('shadow', [0.05, 0.42, 0.14], i + Math.cos(n * TOWARDS_SEA) * 0.45, WALK + 0.85, k + Math.sin(n * TOWARDS_SEA) * 0.45, 0, -n * TOWARDS_SEA);
  b.at(i, WALK + 1.3, k, 0, () => coneRoof(b, style.roof, 0, 0.62, 0.95));
  b.cylinder('gold', [0.03, 0.06, 0.3, 6], i, WALK + 2.35, k);
}

/** Poudrière et munitions contre le mur de la cour. */
function second(b, style) {
  gunAt(b, 2);
  shed(b, 1.2, Y, YARD - 0.55, 2.4, 1, 1.55);
  for (const x of [0.4, 0.8, 1.6]) barrel(b, x, Y, YARD - 0.5);
  crate(b, 1.2, Y, YARD - 0.5, 0.5, 0.3);
  if (style.faction !== 'pirate') sacks(b, 0.1, Y, YARD - 0.8, 0.4);
}

function third(b, style) {
  gunAt(b, 3);
  for (const z of [-1, 1]) sentry(b, style, 1, z);
}

/** Tour du fort, dans l'angle de la cour : elle domine le port. */
const KEEP = { x: -3.95, z: -3.95, side: 2.3 };
function fourth(b, style) {
  gunAt(b, 4);
  b.at(KEEP.x, WALK, KEEP.z, 0, () => {
    if (style.faction === 'pirate') {
      for (const x of [-1, 1]) for (const z of [-1, 1]) b.beam('darkPlanks', [x * 0.9, 0, z * 0.9], [x * 0.55, 3.9, z * 0.55], 0.12);
      for (const [y, half] of [[1.5, 0.95], [3.4, 0.95]]) b.box('greyPlanks', [half * 2, 0.12, half * 2], 0, y, 0);
      onWalls(b, 1.9, 1.9, () => b.box('greyPlanks', [1.9, 0.42, 0.07], 0, 3.72, 0));
      b.at(0, 0, 0, 0.1, () => cone(b, 'thatch', 0, 4.75, 0, 1.35, 1, 8));
      for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.06, 0.07, 1.4, 6], x * 0.8, 4.1, z * 0.8);
      b.mark('stand_guard', 0, 3.46, 0.3, 0);
      return;
    }
    house(b, style, { w: KEEP.side, d: KEEP.side, storeys: 3, tall: 1.25, hasDoor: false, isPlain: true });
  });
}

/** Le logis gagne son belvédère, les bastions des terres leurs guérites. */
function fifth(b, style) {
  gunAt(b, 5);
  for (const z of [-1, 1]) sentry(b, style, -1, z);
  const tile = { french: 'blueCloth', spanish: 'yellowCloth' }[style.faction] ?? 'redCloth';
  for (const z of [-0.8, 0.8]) {
    b.cylinder('darkPlanks', [0.04, 0.06, 2.6, 6], -SIDE + 0.2, HIGH + 1.1, z);
    pennant(b, -SIDE + 0.2, HIGH + 2.1, z, tile, 1.2);
  }
  if (style.faction === 'pirate') return;
  b.at(-SIDE + 0.12, HIGH + 0.05, 0, TOWARDS_SEA, () => {
    onWalls(b, 1.7, 0.95, (length) => arcade(b, style, length, 0.95, length > 1.2 ? 2 : 1));
    hipRoof(b, style, 1.8, 1.05, 0.98, { pitch: 0.55, over: 0.2 });
  });
}

/** Grand fort : une batterie haute sur chaque courtine de côté, au-dessus de la cour. */
const BATTERY = { z: SIDE - 0.25, half: 1.45, rise: 1.75 };
function grand(b, style) {
  const isWooden = style.faction === 'pirate';
  const top = WALK + BATTERY.rise;
  const wide = BATTERY.half * 2;
  for (const side of [-1, 1]) {
    b.at(0, 0, side * BATTERY.z, side > 0 ? 0 : Math.PI, () => {
      if (isWooden) {
        for (const x of [-1, 1]) for (const z of [-1, 1]) b.cylinder('darkPlanks', [0.14, 0.18, top + 0.7, 7], x * (BATTERY.half - 0.1), top / 2 + 0.35, z * (BATTERY.half - 0.1));
        for (let i = 0; i < 9; i++) for (const z of [-1, 1]) b.cylinder('greyPlanks', [0.14, 0.16, BATTERY.rise, 7], (i - 4) * 0.32, WALK + BATTERY.rise / 2, z * (BATTERY.half - 0.15));
        for (let i = 0; i < 8; i++) for (const x of [-1, 1]) b.cylinder('greyPlanks', [0.14, 0.16, BATTERY.rise, 7], x * (BATTERY.half - 0.15), WALK + BATTERY.rise / 2, (i - 3.5) * 0.32);
      } else {
        block(b, wallOf(style), [-BATTERY.half, BATTERY.half], [-BATTERY.half, BATTERY.half], [WALK, top]);
        b.box(trimOf(style), [wide + 0.16, 0.12, wide + 0.16], 0, top - 0.06, 0);
        for (const x of [-0.75, 0.75]) b.box('shadow', [0.12, 0.6, 0.06], x, WALK + 0.95, -BATTERY.half);
      }
      if (isWooden) b.box('greyPlanks', [wide, 0.1, wide], 0, top + 0.02, 0);
      else b.paved([wide, 0.1, wide], 0, top + 0.02, 0);
      for (const turn of quarters) {
        b.at(0, top, 0, turn, () => {
          for (const x of [-1.1, -0.55, 0, 0.55, 1.1]) {
            // L'embrasure du canon.
            if (turn === 0 && x === 0) continue;
            b.box(isWooden ? 'darkPlanks' : wallOf(style), [0.36, 0.46, 0.24], x, 0.25, BATTERY.half - 0.14);
            if (!isWooden) b.box(trimOf(style), [0.42, 0.07, 0.3], x, 0.5, BATTERY.half - 0.14);
          }
        });
      }
      b.mark('gun', 0, top + 0.07, 0.5, -TOWARDS_SEA);
      b.cylinder('darkPlanks', [0.04, 0.07, 3, 6], -1.05, top + 1.5, -1.05);
      pennant(b, -1.05, top + 2.75, -1.05, { french: 'blueCloth', spanish: 'yellowCloth' }[style.faction] ?? 'redCloth', 1.4);
    });
  }
}

const detail = (draw, style) => {
  const b = new Builder();
  b.routes = 40;
  draw(b, style);
  return b.build(SCALE);
};

/** Chantier : le tracé, le pied des murs, puis les murs et le logis. */
function site(style) {
  const plan = barracks(style);
  const onSoil = (b, draw) => b.at(-BACK, GROUND, 0, TOWARDS_SEA, draw);
  const inYard = (b, draw) => b.at(-BACK, GROUND + LIFT, 0, TOWARDS_SEA, draw);
  const cut = (height) => (b) => {
    shell(b, style, height);
    b.below(height, () => inYard(b, () => house(b, style, plan)));
  };
  return layered({
    '1_1': (b) => { stakes(b, POINT * 1.7, POINT * 1.7); onSoil(b, () => stakes(b, plan.w, plan.d)); },
    '1_2': (b) => onSoil(b, () => footings(b, plan.w, plan.d)),
    '1_3': (b) => supplies(b, 1.4, GROUND, 1.4, 0.4),
    '1_4': (b) => causeways(b, style),
    '2_2': cut(1.1),
    '3_3': cut(2.8),
    '4_4': (b) => { shell(b, style); terraces(b, style); gate(b, style, 1, WALK); supplies(b, 1.4, Y, 1.4, 0.4); b.below(4.9, () => inYard(b, () => house(b, style, plan))); },
    '2_4': (b) => onSoil(b, () => b.at(0, 0, plan.d / 2, 0, () => scaffold(b, plan.w - 0.4, 3.8))),
  }, SCALE);
}

export const forts = Object.fromEntries(Object.entries(STYLES).flatMap(([faction, style]) => [
  [`building_fort_${faction}`, () => fort(style)],
  [`site_fort_${faction}`, () => site(style)],
  [`grand_fort_${faction}`, () => detail(grand, style)],
  ...[second, third, fourth, fifth].map((draw, i) => [`upgrade_fort_${i + 2}_${faction}`, () => detail(draw, style)]),
]));

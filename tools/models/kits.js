import * as THREE from 'three';
import { Builder } from './builder.js';
import { random } from './shared.js';
import { surface, tube } from './tubes.js';
import { cutlass, grenade, gun, sword } from './weapons.js';

/**
 * Armes, outils et charges des personnages d'un mètre de haut, tournés vers +X. Chaque pièce porte
 * le numéro du membre qui la tient. `free_people.py` les pose sur les corps, faits de modèles
 * libres ; les shaders des personnages ne montrent que l'objet du moment.
 */
const LIMB = { body: 0, leftArm: 3, rightArm: 4, load: 5, gun: 6, blade: 7, grenade: 8, pike: 11 };
const HIP = 0.45;
const SHOULDER = 0.755;
/** Hauteur d'un personnage dans son modèle, avant l'échelle commune du jeu. */
const HEIGHT = 2.9;

const at = (b, limb, draw) => {
  b.limb = limb;
  draw();
  b.limb = LIMB.body;
};

/* Ouvriers et fermiers */

/** Leurs outils, dans l'ordre de `people.gdshader`. */
const FIRST_TOOL = 6;
/** Charges, dans l'ordre de `Goods` : or, épices, fourrures, rhum, bois, nourriture, pierre. */
const FIRST_LOAD = 12;
/** Main droite, bras au repos. */
const HAND = [0.125, SHOULDER - 0.28, 0.165];

/** Outil tenu en main : le manche part vers +Y, penché de `turn` bras au repos. */
const held = (b, turn, draw) => b.tilted(HAND, [0, 0, turn], draw);

const LABOURER_TOOLS = [
  // Hache : le tranchant vers la gauche, pour frapper le tronc de côté.
  (b) => held(b, -2.4, () => {
    b.box('planks', [0.032, 0.54, 0.032], 0, 0.15, 0);
    b.box('iron', [0.045, 0.085, 0.07], 0, 0.38, 0);
    b.box('steel', [0.024, 0.13, 0.12], 0, 0.38, -0.085);
    b.box('pale', [0.012, 0.17, 0.02], 0, 0.38, -0.15);
  }),
  (b) => held(b, -2.4, () => {
    b.box('planks', [0.034, 0.56, 0.034], 0, 0.15, 0);
    b.box('iron', [0.07, 0.06, 0.05], 0, 0.42, 0);
    for (const side of [-1, 1]) {
      b.box('steel', [0.17, 0.042, 0.036], side * 0.095, 0.405, 0, 0, 0, side * -0.25);
      b.box('steel', [0.09, 0.026, 0.026], side * 0.2, 0.37, 0, 0, 0, side * -0.5);
    }
  }),
  // Faux : la lame à plat, au ras du sol une fois le bras avancé.
  (b) => held(b, -2.9, () => {
    b.beam('planks', [0, -0.36, 0], [0, 0.6, 0], 0.032);
    b.beam('planks', [0, 0.02, 0], [0.09, 0.02, 0], 0.028);
    const point = (share) => [0.02, 0.6 - 0.12 * share * share, -0.56 * share];
    for (let i = 0; i < 5; i++) b.beam('steel', point(i / 5), point((i + 1.1) / 5), 0.014, 0.085 - i * 0.014);
  }),
  // Panier au bras gauche.
  (b) => {
    b.cylinder('straw', [0.13, 0.095, 0.13, 10], 0.24, 0.5, -0.12);
    b.add('strawBand', new THREE.TorusGeometry(0.115, 0.012, 5, 10, Math.PI), 0.24, 0.565, -0.12);
    b.add('strawBand', new THREE.TorusGeometry(0.128, 0.012, 4, 10), 0.24, 0.565, -0.12, Math.PI / 2);
    [['redCloth', 0.03, 0.03], ['terracotta', -0.05, 0.02], ['gold', 0.0, -0.055], ['leaf', 0.055, -0.04], ['redCloth', -0.03, -0.03]]
      .forEach(([tile, x, z]) => b.add(tile, new THREE.IcosahedronGeometry(0.045, 0), 0.24 + x, 0.565, -0.12 + z));
  },
  // Fusil de chasse, déjà en joue.
  (b) => {
    b.beam('darkPlanks', [0.03, 0.72, 0.09], [0.2, 0.775, 0.09], 0.036, 0.075);
    b.beam('planks', [0.18, 0.775, 0.09], [0.85, 0.785, 0.09], 0.036, 0.042);
    b.beam('iron', [0.24, 0.81, 0.09], [1.05, 0.81, 0.09], 0.028);
    b.box('gold', [0.02, 0.055, 0.045], 0.6, 0.795, 0.09);
    b.box('steel', [0.03, 0.06, 0.014], 0.25, 0.835, 0.112, 0, 0, 0.5);
  },
  (b) => held(b, -2.1, () => {
    b.box('planks', [0.03, 0.36, 0.03], 0, 0.08, 0);
    b.box('iron', [0.15, 0.08, 0.075], 0, 0.27, 0);
  }),
];

const straps = (b) => {
  for (const side of [-1, 1]) b.beam('leather', [-0.1, 0.8, side * 0.08], [0.085, 0.72, side * 0.075], 0.022, 0.012);
};

/** Ce qu'ils portent sur le dos, par numéro de `Goods`. */
const LOADS = {
  0: (b) => {
    b.box('darkPlanks', [0.2, 0.22, 0.32], -0.21, 0.62, 0);
    for (const z of [-0.11, 0.11]) b.box('iron', [0.21, 0.23, 0.026], -0.21, 0.62, z);
    [[0, 0, 0.075], [0.03, 0.1, 0.06], [-0.03, -0.1, 0.06], [0.04, -0.04, 0.055], [-0.05, 0.05, 0.05]]
      .forEach(([x, z, size]) => b.add('gold', new THREE.IcosahedronGeometry(size, 0), -0.21 + x, 0.755, z));
  },
  1: (b) => {
    b.cylinder('straw', [0.16, 0.11, 0.34, 10], -0.24, 0.66, 0);
    for (const y of [0.56, 0.7, 0.82]) b.add('strawBand', new THREE.TorusGeometry(0.128 + (y - 0.56) * 0.12, 0.012, 4, 10), -0.24, y, 0, Math.PI / 2);
    ['redCloth', 'terracotta', 'gold', 'redCloth', 'leaf', 'terracotta', 'redCloth'].forEach((tile, i) => {
      const reach = i ? 0.095 : 0;
      b.add(tile, new THREE.IcosahedronGeometry(0.06, 0), -0.24 + Math.cos(i * 1.047) * reach, i ? 0.85 : 0.88, Math.sin(i * 1.047) * reach);
    });
  },
  2: (b) => {
    // Pile de peaux souples, d'où pendent pattes et queues.
    [['brownCloth', 0.56, 0.24], ['terracotta', 0.66, 0.22], ['bone', 0.755, 0.2], ['leather', 0.84, 0.17]].forEach(([tile, y, size], i) => {
      b.add(tile, new THREE.IcosahedronGeometry(size, 1).scale(0.62, 0.3, 1), -0.23, y, 0, 0, i % 2 ? 0.25 : -0.2);
      const side = i % 2 ? 1 : -1;
      b.add(tile, new THREE.IcosahedronGeometry(0.045, 1).scale(0.8, 2.6, 0.9), -0.33, y - 0.09, side * 0.1);
      b.add(tile, new THREE.IcosahedronGeometry(0.036, 0).scale(0.8, 2.2, 0.9), -0.25, y - 0.07, side * -size * 0.95);
    });
    b.add('bone', new THREE.IcosahedronGeometry(0.036, 0), -0.335, 0.45, 0.1);
    for (const z of [-0.08, 0.08]) b.box('rope', [0.3, 0.38, 0.016], -0.23, 0.7, z);
  },
  4: (b) => {
    [[-0.17, 0.6], [-0.29, 0.6], [-0.17, 0.72], [-0.29, 0.72], [-0.23, 0.82]].forEach(([x, y], i) => {
      const length = 0.62 + (i % 3) * 0.05;
      b.cylinder('brownCloth', [0.063, 0.063, length, 8], x, y, 0, Math.PI / 2);
      b.cylinder('straw', [0.05, 0.05, length + 0.008, 8], x, y, 0, Math.PI / 2);
    });
    for (const z of [-0.16, 0.16]) b.box('rope', [0.27, 0.3, 0.02], -0.23, 0.69, z);
  },
  5: (b) => {
    // Gerbe de blé, épis en haut.
    b.cylinder('straw', [0.07, 0.12, 0.36, 9], -0.22, 0.58, 0);
    b.cylinder('straw', [0.17, 0.07, 0.2, 9], -0.22, 0.85, 0);
    b.cylinder('strawBand', [0.082, 0.085, 0.045, 9], -0.22, 0.755, 0);
    for (let i = 0; i < 9; i++) {
      const [x, z] = [Math.cos(i * 0.698) * 0.13, Math.sin(i * 0.698) * 0.13];
      b.add('gold', new THREE.IcosahedronGeometry(0.036, 0).scale(0.8, 2, 0.8), -0.22 + x, 0.98, z, z * 2, 0, -x * 2);
    }
  },
  6: (b) => {
    b.box('planks', [0.24, 0.03, 0.4], -0.23, 0.5, 0);
    for (const z of [-0.15, 0.15]) b.box('planks', [0.03, 0.42, 0.035], -0.115, 0.69, z);
    b.box('stone', [0.2, 0.17, 0.2], -0.23, 0.6, -0.1, 0, 0.1);
    b.box('paleStone', [0.19, 0.15, 0.17], -0.23, 0.59, 0.1, 0, -0.15);
    b.box('paleStone', [0.18, 0.15, 0.24], -0.22, 0.755, 0, 0, 0.25);
  },
};

function labourer(b) {
  LABOURER_TOOLS.forEach((draw, index) => at(b, FIRST_TOOL + index, () => draw(b)));
  Object.entries(LOADS).forEach(([goods, draw]) => at(b, FIRST_LOAD + Number(goods), () => {
    draw(b);
    straps(b);
  }));
}

/* Marins */

/** Main droite d'un marin, bras au repos. */
const DECK_HAND = [0.05, SHOULDER - 0.32, 0.165];
/** Tolet, vu du banc : `OARLOCK` dans `sailors.gdshader`. */
const OARLOCK = [0.34, 0.64, 0.56];

/** Longue-vue, déjà dans l'axe du regard une fois le bras levé. */
const spyglass = (b) => b.tilted([DECK_HAND[0], DECK_HAND[1], DECK_HAND[2] - 0.06], [0, 0, -2.0], () => {
  b.cylinder('leather', [0.026, 0.026, 0.13, 8], 0.02, 0, 0, 0, 0, -Math.PI / 2);
  b.cylinder('gold', [0.021, 0.021, 0.13, 8], 0.14, 0, 0, 0, 0, -Math.PI / 2);
  b.cylinder('gold', [0.03, 0.03, 0.02, 8], -0.05, 0, 0, 0, 0, -Math.PI / 2);
});

/** Dans l'ordre des outils de `sailors.gdshader`. */
const SAILOR_TOOLS = [
  // Balai à pont, la brosse au ras des planches une fois le bras avancé.
  (b) => b.tilted(DECK_HAND, [0, 0, -2.55], () => {
    b.beam('planks', [0, -0.3, 0], [0, 0.56, 0], 0.026);
    b.box('darkPlanks', [0.07, 0.05, 0.2], 0, 0.57, 0);
    b.box('straw', [0.06, 0.09, 0.19], 0, 0.63, 0);
  }),
  spyglass,
  // Écouvillon, tenu à l'horizontale devant soi.
  (b) => b.tilted(DECK_HAND, [0, 0, -1.2], () => {
    b.beam('planks', [-0.35, 0, 0], [0.7, 0, 0], 0.026);
    b.cylinder('sack', [0.045, 0.045, 0.14, 8], 0.74, 0, 0, 0, 0, Math.PI / 2);
  }),
  (b) => b.at(DECK_HAND[0], DECK_HAND[1] - 0.2, DECK_HAND[2], 0, () => {
    b.cylinder('planks', [0.085, 0.065, 0.14, 9], 0, 0, 0);
    b.cylinder('iron', [0.087, 0.084, 0.018, 9], 0, 0.04, 0);
    b.cylinder('blueShutter', [0.072, 0.072, 0.01, 9], 0, 0.068, 0);
    b.add('rope', new THREE.TorusGeometry(0.08, 0.008, 4, 9, Math.PI), 0, 0.07, 0);
  }),
  // Sac sur l'épaule droite.
  (b) => {
    b.add('sack', new THREE.IcosahedronGeometry(0.125, 1).scale(1.5, 0.75, 0.9), -0.03, 0.9, 0.17, 0, 0.1, 0.12);
    b.box('sack', [0.06, 0.06, 0.06], 0.17, 0.93, 0.17);
  },
  // Manœuvre qui descend du gréement.
  (b) => {
    b.beam('rope', [0.26, 0.02, 0], [0.3, 2.3, 0], 0.024);
    b.add('rope', new THREE.TorusGeometry(0.1, 0.02, 4, 9), 0.27, 0.03, 0.04, Math.PI / 2);
  },
  // Aviron d'un rameur assis, à plat vers la droite : le shader le fait tourner sur son tolet.
  (b) => {
    const [x, y, z] = OARLOCK;
    b.beam('planks', [x, y, z - 0.52], [x, y, z + 1.5], 0.036);
    b.box('planks', [0.1, 0.022, 0.5], x, y, z + 1.72);
  },
  // Harpon brandi, déjà pointé vers l'avant une fois le bras levé.
  (b) => b.tilted(DECK_HAND, [0, 0, -2.75], () => {
    b.beam('planks', [-0.75, 0, 0], [0.45, 0, 0], 0.028);
    b.beam('iron', [0.45, 0, 0], [0.86, 0, 0], 0.016);
    b.add('iron', new THREE.ConeGeometry(0.036, 0.12, 4), 0.9, 0, 0, 0, 0, -Math.PI / 2);
  }),
];

/** Un amiral n'a que sa longue-vue, sous le même numéro que celle des marins. */
const admiral = (b) => at(b, FIRST_TOOL + SAILOR_TOOLS.indexOf(spyglass), () => spyglass(b));

const sailor = (b) => SAILOR_TOOLS.forEach((draw, tool) => at(b, FIRST_TOOL + tool, () => draw(b)));

/* Habitants */

/** Charge portée sur le dos, visible seulement quand le groupe transporte. */
function load(b, kind) {
  if (kind) {
    b.box('planks', [0.15, 0.24, 0.24], -0.17, 0.68, 0);
    for (const y of [0.58, 0.78]) b.box('darkPlanks', [0.165, 0.035, 0.255], -0.17, y, 0);
  } else {
    b.add('sack', new THREE.IcosahedronGeometry(0.13, 1).scale(0.8, 1.15, 1), -0.17, 0.7, 0);
    b.box('sack', [0.05, 0.07, 0.05], -0.16, 0.87, 0);
  }
  for (const side of [-1, 1]) b.beam('leather', [-0.1, 0.8, side * 0.08], [0.085, 0.72, side * 0.075], 0.022, 0.012);
}

/** Fusil sur l'épaule. */
function musket(b) {
  b.beam('planks', [0.13, 0.5, 0.15], [-0.05, 0.86, 0.15], 0.026, 0.045);
  b.beam('iron', [-0.02, 0.81, 0.15], [-0.24, 1.25, 0.15], 0.018);
  b.beam('steel', [-0.24, 1.25, 0.15], [-0.29, 1.35, 0.15], 0.008);
}

/** Canne, fil jusqu'à l'eau et bouchon ; l'eau est à `depth` sous le pêcheur. */
function fishingRod(b, depth) {
  b.beam('planks', [0.14, 0.56, 0.15], [1.25, 1.18, 0.1], 0.016);
  b.line([1.25, 1.18, 0.1], [1.32, HIP - depth, 0.1], 0.004, 'pale');
  b.add('redCloth', new THREE.IcosahedronGeometry(0.025, 0), 1.32, HIP - depth, 0.1);
}

/** Poule tournée vers +X, à l'échelle des personnages. */
function hen(b) {
  b.add('terracotta', new THREE.IcosahedronGeometry(0.1, 1).scale(1.25, 0.95, 0.8), 0, 0.17, 0);
  b.add('brownCloth', new THREE.IcosahedronGeometry(0.075, 1).scale(1.2, 0.8, 1.35), -0.01, 0.18, 0);
  for (let i = -1; i <= 1; i++) b.box('darkCloth', [0.1, 0.11, 0.012], -0.13, 0.25, i * 0.016, 0, i * 0.2, 0.6);
  b.cylinder('terracotta', [0.03, 0.055, 0.12, 6], 0.095, 0.26, 0, 0, 0, -0.3);
  b.add('terracotta', new THREE.IcosahedronGeometry(0.038, 1), 0.12, 0.33, 0);
  b.add('gold', new THREE.ConeGeometry(0.014, 0.04, 4), 0.165, 0.325, 0, 0, 0, -Math.PI / 2);
  b.box('redCloth', [0.045, 0.032, 0.01], 0.118, 0.374, 0);
  b.box('redCloth', [0.012, 0.03, 0.01], 0.146, 0.296, 0);
  for (const side of [-1, 1]) {
    b.box('shadow', [0.01, 0.01, 0.004], 0.134, 0.338, side * 0.035);
    b.cylinder('gold', [0.008, 0.008, 0.09, 4], 0.01, 0.045, side * 0.035);
    b.box('gold', [0.05, 0.008, 0.035], 0.022, 0.004, side * 0.035);
  }
}

/** Ce que chacun tient, par rôle ; les autres ont les mains vides. */
const RESIDENTS = {
  docker: (b) => at(b, LIMB.load, () => load(b, true)),
  woman: (b) => at(b, LIMB.rightArm, () => held(b, 0, () => {
    b.cylinder('straw', [0.1, 0.07, 0.1, 8], 0.03, -0.12, 0.03);
    b.add('strawBand', new THREE.TorusGeometry(0.085, 0.009, 4, 8, Math.PI), 0.03, -0.075, 0.03);
    for (const x of [-0.02, 0.05]) b.add('terracotta', new THREE.IcosahedronGeometry(0.038, 0), x + 0.02, -0.06, 0.03);
  })),
  gardener: (b) => at(b, LIMB.rightArm, () => held(b, 0.5, () => {
    b.box('planks', [0.028, 0.44, 0.028], 0, 0.1, 0);
    for (const side of [-1, 1]) b.box('iron', [0.15, 0.032, 0.03], side * 0.07, 0.295, 0, 0, 0, side * -0.32);
  })),
  carpenter: (b) => at(b, LIMB.rightArm, () => held(b, 0.5, () => {
    b.box('planks', [0.026, 0.3, 0.026], 0, 0.05, 0);
    b.box('iron', [0.11, 0.06, 0.055], 0, 0.2, 0);
  })),
  guard: musket,
  // Assis : les hanches au niveau du ponton.
  fisher: (b) => b.at(0, -HIP + 0.06, 0, 0, () => fishingRod(b, 1.02)),
  hen,
};

/* Figurants des bâtiments */

/** Main gauche, bras au repos. */
const LEFT_HAND = [HAND[0], HAND[1], -HAND[2]];
/** Ce que `people.gdshader` fait suivre aux mains sans le pencher. */
const upright = (b, draw) => at(b, LIMB.load, draw);

/** Petit fût couché en travers : le shader le fait rouler autour de `BARREL`. */
const BARREL = { x: 0.43, radius: 0.17 };

function rollingBarrel(b) {
  b.tilted([BARREL.x, BARREL.radius, 0], [Math.PI / 2, 0, 0], () => {
    const staves = 14;
    b.add('planks', surface(staves, 6, (u, v) => {
      const radius = BARREL.radius * (0.8 + 0.2 * Math.sin(v * Math.PI));
      return [new THREE.Vector3(Math.cos(u * Math.PI * 2) * radius, 0.22 - v * 0.44, Math.sin(u * Math.PI * 2) * radius), 0.8 + 0.3 * (Math.round(u * staves) % 3) / 2];
    }, { isClosed: true }));
    for (const end of [-1, 1]) {
      b.cylinder('darkPlanks', [0.13, 0.13, 0.012, staves], 0, end * 0.205, 0);
      b.box('planks', [0.22, 0.012, 0.03], 0, end * 0.214, 0);
      for (const y of [0.09, 0.19]) b.cylinder('iron', [0.172 - y * 0.12, 0.172 - y * 0.12, 0.022, staves], 0, end * y, 0);
    }
  });
}

/** Violon calé sous le menton, son archet dans la main droite. */
function fiddle(b) {
  b.tilted([0.1, 0.79, -0.05], [0, 0.42, 0.08], () => {
    b.add('terracotta', new THREE.IcosahedronGeometry(0.06, 1).scale(1.1, 0.35, 1), 0.02, 0, 0);
    b.add('terracotta', new THREE.IcosahedronGeometry(0.05, 1).scale(1.1, 0.4, 1), 0.095, 0, 0);
    b.box('darkPlanks', [0.2, 0.014, 0.02], 0.2, 0.012, 0);
    b.add('darkPlanks', new THREE.IcosahedronGeometry(0.018, 0), 0.305, 0.012, 0);
  });
  at(b, LIMB.rightArm, () => {
    const [x, y, z] = HAND;
    b.beam('darkPlanks', [x, y, z + 0.03], [x, y, z - 0.4], 0.01);
    b.beam('pale', [x + 0.018, y, z + 0.01], [x + 0.018, y, z - 0.39], 0.005);
  });
}

/** Ce que tient chaque figurant de `free_townsfolk.py` ; les autres ont les mains vides. */
const WORKERS = {
  // Scie à main, la lame vers l'avant une fois le bras levé.
  sawyer: (b) => at(b, LIMB.rightArm, () => held(b, -2.25, () => {
    b.box('planks', [0.1, 0.09, 0.03], 0, 0.02, 0);
    b.box('steel', [0.1, 0.24, 0.008], -0.01, 0.18, 0);
    b.box('steel', [0.07, 0.2, 0.008], -0.024, 0.38, 0);
  })),
  // Pilon à deux mains.
  pounder: (b) => upright(b, () => {
    b.beam('planks', [0.2, 0.12, 0], [0.2, 0.86, 0], 0.036);
    b.cylinder('darkPlanks', [0.05, 0.042, 0.2, 8], 0.2, 0.06, 0);
  }),
  // Longue palette de brasseur.
  stirrer: (b) => upright(b, () => {
    b.beam('planks', [0.2, -0.06, 0], [0.2, 0.92, 0], 0.03);
    b.box('planks', [0.03, 0.16, 0.12], 0.2, -0.08, 0);
  }),
  stacker: (b) => upright(b, () => {
    b.box('planks', [0.26, 0.24, 0.27], 0.25, 0.47, 0);
    for (const y of [0.365, 0.575]) b.box('darkPlanks', [0.275, 0.035, 0.285], 0.25, y, 0);
  }),
  // Registre ouvert sur l'avant-bras gauche, plume dans la main droite.
  clerk: (b) => {
    at(b, LIMB.leftArm, () => b.tilted(LEFT_HAND, [0, 0, -0.6], () => {
      b.box('leather', [0.2, 0.014, 0.27], 0.04, 0.025, 0.05);
      for (const side of [-1, 1]) b.box('linen', [0.18, 0.018, 0.122], 0.04, 0.038, 0.05 + side * 0.063, side * 0.08);
    }));
    at(b, LIMB.rightArm, () => b.tilted(HAND, [0, 0, -0.5], () => b.beam('pale', [0, -0.02, 0], [-0.05, 0.17, 0.02], 0.008, 0.03)));
  },
  cooper: (b) => upright(b, () => rollingBarrel(b)),
  sweeper: (b) => at(b, LIMB.rightArm, () => held(b, -3.4, () => {
    b.beam('planks', [0, -0.4, 0], [0, 0.42, 0], 0.026);
    b.cylinder('straw', [0.075, 0.03, 0.2, 8], 0, 0.5, 0);
    b.cylinder('strawBand', [0.04, 0.034, 0.03, 8], 0, 0.42, 0);
  })),
  drinker: (b) => upright(b, () => {
    const [x, y, z] = [HAND[0] + 0.05, HAND[1] + 0.02, HAND[2]];
    b.cylinder('darkPlanks', [0.042, 0.046, 0.105, 9], x, y, z);
    for (const up of [-0.03, 0.03]) b.cylinder('iron', [0.047, 0.047, 0.012, 9], x, y + up, z);
    b.cylinder('pale', [0.038, 0.038, 0.014, 9], x, y + 0.056, z);
  }),
  fiddler: fiddle,
};

/* Soldats */

/** Talon du fusil porté sur l'épaule, dans la main droite, et sa pente. */
const BUTT = [0.172, 0.522, 0.128];
const SLOPE = 2.0;
/** Creux de la main droite d'un soldat. */
const PALM = [0.188, 0.553, 0.08];

const shoulderGun = (b, length, look) => at(b, LIMB.gun, () => b.tilted(BUTT, [0, 0, SLOPE], () => gun(b, length, look)));

/** Dessine dans la main droite ; l'arme part vers l'avant, inclinée de `turn`. */
const inHand = (b, limb, turn, draw) => at(b, limb, () => b.tilted(PALM, [0, 0, turn], draw));

function musketeer(b) {
  shoulderGun(b, 0.94, { bayonet: true });
  inHand(b, LIMB.grenade, 0.2, () => grenade(b));
}

function conquistador(b) {
  shoulderGun(b, 0.86, { butt: 'arquebus', wood: 'darkPlanks', isFlared: true, isHeavy: true });
  inHand(b, LIMB.blade, 0.55, () => sword(b, 0.56));
}

function buccaneer(b) {
  shoulderGun(b, 1.04, { butt: 'buccaneer', wood: 'darkPlanks', metal: 'bronze' });
  inHand(b, LIMB.blade, 0.6, () => cutlass(b, 0.42, 0.1));
}

/** Écouvillon : la longue hampe et sa brosse de mouton. */
function rammer(b) {
  b.beam('planks', [-0.3, 0, 0], [0.72, 0, 0], 0.017);
  b.cylinder('whiteCloth', [0.034, 0.034, 0.13, 9], 0.76, 0, 0, 0, 0, Math.PI / 2);
  for (const x of [0.69, 0.83]) b.cylinder('gold', [0.03, 0.03, 0.012, 9], x, 0, 0, 0, 0, Math.PI / 2);
  b.cylinder('darkPlanks', [0.03, 0.03, 0.06, 9], -0.31, 0, 0, 0, 0, Math.PI / 2);
}

/** Boutefeu : la mèche allumée s'enroule autour de sa hampe fourchue. */
function linstock(b) {
  b.beam('darkPlanks', [-0.16, 0, 0], [0.5, 0, 0], 0.015);
  b.beam('steel', [0.5, 0, 0], [0.57, 0.022, 0], 0.008);
  b.beam('steel', [0.5, 0, 0], [0.57, -0.022, 0], 0.008);
  b.add('rope', tube(Array.from({ length: 15 }, (_, i) => [0.24 + i * 0.022, Math.cos(i * 1.4) * 0.014, Math.sin(i * 1.4) * 0.014, 0.005]), 4));
  b.add('glow', new THREE.IcosahedronGeometry(0.016, 1), 0.585, 0.024, 0);
}

/** Où la main droite tient la pique : le même point que dans `soldiers.gdshader`. */
const PIKE_GRIP = [0.152, 0.566, 0.128];

/** Longue pique debout, son talon près du sol, son fer en feuille et sa flamme. */
function pike(b, hasPennant) {
  const [x, , z] = PIKE_GRIP;
  at(b, LIMB.pike, () => {
    b.add('planks', tube([[x, 0.02, z, 0.0095], [x, 0.6, z, 0.0105], [x, 1.3, z, 0.0095], [x, 1.92, z, 0.0075]], 6));
    b.cylinder('steel', [0.011, 0.007, 0.07, 6], x, 0.03, z);
    b.beam('leather', [x, 0.5, z], [x, 0.64, z], 0.024);
    b.cylinder('steel', [0.013, 0.011, 0.09, 6], x, 1.95, z);
    b.add('pale', tube([[x, 1.98, z, 0.006], [x, 2.03, z, 0.006, 0.026], [x, 2.09, z, 0.005, 0.021], [x, 2.2, z, 0.0008]], 4));
    b.beam('steel', [x, 1.985, z - 0.03], [x, 1.985, z + 0.03], 0.009);
    b.add('redCloth', new THREE.ConeGeometry(0.03, 0.075, 8), x, 1.9, z, Math.PI);
    if (!hasPennant) return;
    // Flamme aux couleurs de l'Espagne, qui flotte vers l'arrière.
    for (const [tile, low, high] of [['redCloth', 0, 0.36], ['yellowCloth', 0.36, 0.64], ['redCloth', 0.64, 1]]) {
      const cloth = (turn) => surface(1, 7, (u, v) => {
        const share = low + (high - low) * (turn ? 1 - u : u);
        const wide = 0.17 * (1 - v * 0.75);
        return [new THREE.Vector3(x - 0.012 - v * 0.42, 1.84 - (share - 0.5) * wide - 0.03 * v, z + Math.sin(v * 7) * 0.022 * v), 1 + 0.16 * Math.sin(v * 7)];
      });
      b.add(tile, cloth(false));
      b.add(tile, cloth(true));
    }
  });
}

/** Baril porté à `x` derrière le dos : ses cercles et sa mèche. `free_people.py` tend ses bretelles. */
function backBarrel(b, x) {
  const { range } = random(17);
  b.tilted([x, 0.7, 0], [0, 0, 0.09], () => {
    const staves = 12;
    b.add('planks', surface(staves, 8, (u, v) => {
      const radius = 0.082 + 0.02 * Math.sin(v * Math.PI);
      return [new THREE.Vector3(Math.cos(u * Math.PI * 2) * radius, 0.13 - v * 0.26, Math.sin(u * Math.PI * 2) * radius), 0.86 + 0.24 * range(0, 1)];
    }, { isClosed: true }));
    for (const end of [-1, 1]) b.cylinder('darkPlanks', [0.08, 0.08, 0.01, staves], 0, end * 0.122, 0);
    for (const at of [-0.105, -0.055, 0.055, 0.105]) b.cylinder('iron', [0.1035 - Math.abs(at) * 0.15, 0.1035 - Math.abs(at) * 0.15, 0.016, staves], 0, at, 0);
    b.cylinder('redCloth', [0.1035, 0.1035, 0.062, staves], 0, 0, 0);
    // Tête de mort peinte.
    b.add('bone', new THREE.SphereGeometry(0.021, 8, 6).scale(0.5, 1, 1), -0.102, 0.008, 0);
    for (const side of [-1, 1]) b.beam('bone', [-0.105, -0.022, -0.03 * side], [-0.105, 0.0, 0.03 * side], 0.007);
    b.add('rope', tube([[0.02, 0.127, 0, 0.005], [0.022, 0.16, 0.012, 0.005], [-0.012, 0.18, 0.03, 0.0045], [-0.03, 0.165, 0.048, 0.004]], 5));
    b.add('glow', new THREE.IcosahedronGeometry(0.011, 0), -0.032, 0.162, 0.052);
  });
}

/** Angles de la torche, tenue haute et sur le côté : la flamme laisse voir le visage. */
const TORCH = { up: 0.85, out: 0.75 };

/** Torche de poix. */
function torch(b) {
  b.tilted([0, 0, 0], [0, -TORCH.out, 0], () => {
    b.add('darkPlanks', tube([[-0.07, 0, 0, 0.011], [0.2, 0, 0, 0.013], [0.27, 0, 0, 0.022]], 6));
    b.cylinder('sack', [0.03, 0.022, 0.08, 8], 0.29, 0, 0, 0, 0, -Math.PI / 2);
    b.cylinder('coal', [0.024, 0.03, 0.02, 8], 0.335, 0, 0, 0, 0, -Math.PI / 2);
    // La flamme monte droit quand le bras est au repos.
    b.tilted([0.33, 0, 0], [0, TORCH.out, 0], () => b.tilted([0, 0, 0], [0, 0, -TORCH.up], () => {
      for (const [i, k, wide, high] of [[0, 0, 0.04, 0.17], [0.022, 0.016, 0.024, 0.1], [-0.02, -0.014, 0.025, 0.12]]) {
        for (const [tile, profile] of [['glow', [[0.4, 0], [1, 0.22], [0.96, 0.34]]], ['gold', [[0.96, 0.34], [0.72, 0.56]]], ['terracotta', [[0.72, 0.56], [0.3, 0.8], [0, 1]]]]) {
          b.add(tile, new THREE.LatheGeometry(profile.map(([r, h]) => new THREE.Vector2(r * wide, h * high)), 7), i, 0, k);
        }
      }
    }));
  });
}

function bomber(b, reach) {
  backBarrel(b, reach);
  inHand(b, LIMB.blade, TORCH.up, () => torch(b));
}

/** Un dessin par tenue, dans l'ordre des tenues de `free_soldiers.py`, `free_townsfolk.py` et `free_captains.py`. */
const KITS = {
  soldiers: { musketeer, conquistador, buccaneer },
  labourers: { labourer },
  sailors: { sailor },
  captains: { admiral },
  residents: RESIDENTS,
  workers: WORKERS,
  gunners: {
    chief: (b) => inHand(b, LIMB.blade, 0.5, () => linstock(b)),
    servant: (b) => inHand(b, LIMB.blade, 1.2, () => rammer(b)),
  },
  pikemen: { pikeman: (b) => pike(b, false), ensign: (b) => pike(b, true) },
  // Le boucanier a le dos plus loin que les autres.
  bombers: { brute: (b) => bomber(b, -0.27), bomber: (b) => bomber(b, -0.185) },
};

function kit(tools) {
  const group = new THREE.Group();
  Object.entries(tools).forEach(([name, draw], index) => {
    const b = new Builder(11 + index);
    // Des pièces ont des couleurs de sommets : toutes en ont donc.
    b.tint = [1, 1, 1];
    draw(b);
    // Sous un autre nom que celui des bâtiments, le numéro du membre reste tel quel.
    b.parts = { tools: b.parts.atlas };
    const [mesh] = b.build(HEIGHT).children;
    mesh.name = name;
    group.add(mesh);
  });
  return group;
}

export const kits = Object.fromEntries(Object.entries(KITS).map(([name, tools]) => [`kit_${name}`, () => kit(tools)]));

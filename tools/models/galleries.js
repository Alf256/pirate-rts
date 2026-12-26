/** Hauteur de chaque étage de la poupe, du bas vers le haut : aux bords, puis à l'arrière [y, x, largeur]. */
const SIDES = [6.1, 8.05, 9.95];
const STERN = [[6.3, -17.1, 7.4], [8.1, -17.35, 6.9], [9.9, -17.75, 5.6]];
const TALL = 1.6;
/** Demi-largeur et milieu de la coque sous les galeries des bords. */
const [EDGE, MIDDLE] = [4.05, -15.95];

/** Trois rangs de fenêtres et leurs balcons dorés, aux deux bords et derrière la haute poupe. */
export function sternGalleries(b) {
  const row = (count, width, draw) => {
    for (let i = 0; i < count; i++) draw(((i + 0.5) / count - 0.5) * width * 0.94, width / count);
  };
  for (const side of [-1, 1]) {
    SIDES.forEach((floor, k) => {
      const [long, z] = [2.7 - k * 0.3, side * (EDGE + 0.15 - k * 0.1)];
      b.box('gold', [long + 0.3, 0.18, 1], MIDDLE, floor, z);
      b.box('darkPlanks', [long, TALL, 0.7], MIDDLE, floor + TALL / 2 + 0.09, z);
      row(3, long, (x, w) => {
        b.box('gold', [w * 0.8, 1.05, 0.1], MIDDLE + x, floor + 0.95, z + side * 0.35);
        b.box('glass', [w * 0.56, 0.82, 0.12], MIDDLE + x, floor + 0.95, z + side * 0.37);
      });
    });
    // Un petit dôme coiffe chaque galerie.
    b.cylinder('gold', [0.14, 0.95, 0.9, 10], MIDDLE, SIDES.at(-1) + TALL + 0.5, side * (EDGE - 0.05));
  }
  for (const [floor, x, wide] of STERN) {
    b.box('gold', [1, 0.18, wide + 0.3], x - 0.1, floor, 0);
    b.box('darkPlanks', [0.7, TALL, wide], x, floor + TALL / 2 + 0.09, 0);
    row(6, wide, (z, w) => {
      b.box('gold', [0.1, 1.05, w * 0.8], x - 0.36, floor + 0.95, z);
      b.box('glass', [0.12, 0.82, w * 0.56], x - 0.38, floor + 0.95, z);
    });
  }
}

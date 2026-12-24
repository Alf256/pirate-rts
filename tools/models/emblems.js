/** Croix, fleur de lys, tête de mort et pavillons de chaque civilisation. */
export function cross(context, w, h, color, thickness) {
  context.fillStyle = color;
  context.fillRect(w / 2 - thickness / 2, 0, thickness, h);
  context.fillRect(0, h / 2 - thickness / 2, w, thickness);
}

export function lily(context, x, y, size, color) {
  context.save();
  context.translate(x, y);
  context.scale(size, size);
  context.fillStyle = color;
  context.beginPath();
  context.moveTo(0, -1);
  context.quadraticCurveTo(0.5, -0.3, 0, 0.45);
  context.quadraticCurveTo(-0.5, -0.3, 0, -1);
  context.fill();
  for (const side of [-1, 1]) {
    context.beginPath();
    context.moveTo(side * 0.08, 0.35);
    context.quadraticCurveTo(side * 0.3, -0.75, side * 0.75, -0.35);
    context.quadraticCurveTo(side * 0.95, 0, side * 0.6, 0.12);
    context.quadraticCurveTo(side * 0.62, -0.25, side * 0.42, -0.1);
    context.quadraticCurveTo(side * 0.22, 0.1, side * 0.25, 0.45);
    context.fill();
  }
  context.fillRect(-0.5, 0.25, 1, 0.16);
  context.beginPath();
  context.moveTo(-0.1, 0.4);
  context.lineTo(0, 1);
  context.lineTo(0.1, 0.4);
  context.fill();
  context.restore();
}

export function skull(context, x, y, size, color) {
  context.save();
  context.translate(x, y);
  context.scale(size, size);
  context.strokeStyle = color;
  context.fillStyle = color;
  context.lineWidth = 0.2;
  context.lineCap = 'round';
  context.beginPath();
  context.moveTo(-0.85, 0.15);
  context.lineTo(0.85, 0.95);
  context.moveTo(0.85, 0.15);
  context.lineTo(-0.85, 0.95);
  context.stroke();
  context.beginPath();
  context.arc(0, -0.35, 0.52, 0, 7);
  context.fill();
  context.fillRect(-0.28, 0, 0.56, 0.38);
  context.fillStyle = '#15130f';
  for (const side of [-1, 1]) {
    context.beginPath();
    context.arc(side * 0.2, -0.3, 0.14, 0, 7);
    context.fill();
  }
  context.restore();
}

export const FLAGS = {
  english(context, w, h) {
    context.fillStyle = '#f3ead6';
    context.fillRect(0, 0, w, h);
    cross(context, w, h, '#b3261f', h * 0.22);
  },
  french(context, w, h) {
    context.fillStyle = '#2551a8';
    context.fillRect(0, 0, w, h);
    lily(context, w / 2, h / 2, h * 0.36, '#f0c24f');
  },
  spanish(context, w, h) {
    context.fillStyle = '#b3261f';
    context.fillRect(0, 0, w, h);
    context.fillStyle = '#eeb62f';
    context.fillRect(0, h * 0.27, w, h * 0.46);
  },
  pirate(context, w, h) {
    context.fillStyle = '#15130f';
    context.fillRect(0, 0, w, h);
    skull(context, w / 2, h / 2, h * 0.36, '#efe6d2');
  },
};

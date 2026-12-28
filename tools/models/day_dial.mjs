// Images du cadran du jour et de la nuit, dessinées à l'encre comme sur une carte ancienne :
// soleil, lunes, ciels et mers. `DayDial` les assemble.
// `node tools/models/day_dial.mjs assets/hud/minimap` ; avec des noms à la suite, ne refait
// que ces images-là.
import fs from 'node:fs';
import { chromium } from 'playwright';

const INK = '#2b1a12';
const rnd = (s => () => (s = (s * 16807) % 2147483647) / 2147483647)(77);
// Trait à la plume : un contour un peu tremblé, plus épais d'un côté.
const wob = (pts, close = true) => {
  let d = `M${pts[0]}`;
  for (let i = 0; i < pts.length - (close ? 0 : 1); i++) {
    const [a, b] = [pts[i], pts[(i + 1) % pts.length]];
    const p = pts[(i - 1 + pts.length) % pts.length], n = pts[(i + 2) % pts.length];
    const c1 = [a[0] + (b[0] - p[0]) / 6, a[1] + (b[1] - p[1]) / 6], c2 = [b[0] - (n[0] - a[0]) / 6, b[1] - (n[1] - a[1]) / 6];
    d += `C${c1} ${c2} ${b}`;
  }
  return d + (close ? 'Z' : '');
};
const P = (d, fill = 'none', w = 6, extra = '') => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
const face = (x, y, s, sleepy = false) => `<g transform="translate(${x} ${y}) scale(${s})">
  ${sleepy ? P('M-46 -8Q-30 6 -14 -8', 'none', 6) + P('M14 -8Q30 6 46 -8', 'none', 6)
    : P('M-46 -8Q-30 -26 -14 -8Q-30 2 -46 -8Z', '#fff3d0', 5) + P('M14 -8Q30 -26 46 -8Q30 2 14 -8Z', '#fff3d0', 5)
      + `<circle cx="-29" cy="-10" r="7" fill="${INK}"/><circle cx="31" cy="-10" r="7" fill="${INK}"/>`}
  ${P('M-50 -30Q-32 -46 -12 -32', 'none', 6)}${P('M12 -32Q32 -46 50 -30', 'none', 6)}
  ${P('M-4 -14Q-10 14 -12 20Q0 30 12 20', 'none', 5)}
  ${P('M-26 40Q0 58 26 40Q0 48 -26 40Z', '#a8432c', 5)}
  <circle cx="-48" cy="24" r="13" fill="#c8502e" opacity=".35"/><circle cx="48" cy="24" r="13" fill="#c8502e" opacity=".35"/></g>`;
const rays = () => {
  let s = '';
  for (let i = 0; i < 16; i++) {
    const a = i * 22.5;
    s += i % 2
      ? `<g transform="rotate(${a})">${P('M-17 -128C-34 -160 -2 -176 -14 -214C16 -190 0 -168 18 -128Z', '#e8782a', 7)}</g>`
      : `<g transform="rotate(${a})">${P('M-24 -126L0 -240L24 -126Z', '#f6b62c', 7)}${P('M0 -140L0 -214', 'none', 4)}</g>`;
  }
  return s;
};
const hatch = (r, from, to, n, w = 3.4) => Array.from({ length: n }, (_, i) => {
  const a = (from + (to - from) * i / (n - 1)) * Math.PI / 180, l = 14 + rnd() * 20;
  return P(`M${Math.cos(a) * (r - 6)} ${Math.sin(a) * (r - 6)}L${Math.cos(a) * (r - 6 - l)} ${Math.sin(a) * (r - 6 - l)}`, 'none', w);
}).join('');
const ring = (r, n = 26, j = 2) => wob(Array.from({ length: n }, (_, i) => { const a = i / n * 2 * Math.PI, q = r + (rnd() - .5) * j * 2; return [Math.cos(a) * q, Math.sin(a) * q]; }));
const sun = `<g transform="translate(256 256)">${rays()}${P(ring(126), '#ffd24a', 8)}<path d="${ring(108)}" fill="#ffe27a" opacity=".6"/>${hatch(126, -10, 100, 20)}${face(0, 0, 1.2)}</g>`;
const craters = (l) => l.map(([x, y, r]) => P(`M${x - r} ${y}a${r} ${r * .9} 0 1 1 ${r * 2} 0a${r} ${r * .9} 0 1 1 ${-r * 2} 0`, '#cdbd95', 4)).join('');
const R = 190;
const full = `<g transform="translate(256 256)">${P(ring(R), '#f3e6be', 9)}${hatch(R, -25, 95, 30, 4)}${craters([[-104, -84, 26], [112, -66, 20], [-120, 66, 17], [84, 118, 24], [6, -140, 16]])}${face(0, 4, 1.65, true)}</g>`;
// La lune dans l'ombre se devine : un disque bleu nuit cerné d'un trait fin.
const shade = `<path d="${ring(R - 3)}" fill="#24355f" stroke="#8fa0c4" stroke-width="4" stroke-dasharray="10 12"/>`;
const half = `<g transform="translate(256 256)">${shade}${P(`M0 ${-R}A${R} ${R} 0 0 1 0 ${R}C-6 150 12 140 4 118C-2 104 -22 104 -18 90C-14 80 -26 74 -20 62C-16 52 -38 52 -50 38C-40 20 -14 -8 -12 -34C-12 -60 8 -70 4 -100C2 -130 4 -160 0 ${-R}Z`, '#f3e6be', 9)}${hatch(R, -60, 80, 30, 4)}${P('M22 -30Q42 -14 66 -30', 'none', 8)}${P('M14 -56Q42 -78 74 -56', 'none', 8)}${P('M-14 78Q10 86 30 74', 'none', 7)}${craters([[104, -100, 20], [122, 60, 22], [70, 122, 17]])}<circle cx="62" cy="34" r="20" fill="#c8502e" opacity=".3"/></g>`;
const crescent = `<g transform="translate(256 256)">${shade}${P(`M20 ${-R + 1}A${R} ${R} 0 0 1 20 ${R - 1}C70 160 100 130 100 104C100 92 82 92 84 78C86 70 74 66 80 54C82 44 62 46 50 32C64 16 90 -4 92 -30C94 -54 104 -66 98 -92C90 -130 70 -160 20 ${-R + 1}Z`, '#f3e6be', 9)}${hatch(R, -50, 65, 26, 4)}${P('M116 -26Q130 -14 146 -26', 'none', 8)}${P('M110 -50Q130 -66 152 -48', 'none', 7)}${P('M88 66Q106 74 122 62', 'none', 7)}</g>`;
const waves = (y, col, seed) => {
  let d = `M-20 ${y}`;
  for (let x = -20; x < 540; x += 74) d += `q18 -34 46 -22q-22 6 -10 22q18 6 38 0`;
  return P(d + 'L540 540L-20 540Z', col, 7);
};
const lines = (col, y0) => [0, 1, 2, 3, 4, 5].map((i) => P(`M${40 + (i * 83) % 380} ${y0 + (i % 3) * 32}q22 -12 44 0t44 0`, 'none', 4, `opacity=".7"`)).join('');
const cloud = (x, y, s, fill) => `<g transform="translate(${x} ${y}) scale(${s})">${P('M-70 24C-104 20 -96 -20 -62 -18C-60 -54 -10 -60 2 -32C26 -50 62 -30 54 -4C88 -6 88 26 62 26Z', fill, 7)}${P('M-40 2C-34 -16 -12 -16 -8 -2C-6 8 -20 12 -24 4', 'none', 4.5)}${P('M22 6C28 -8 44 -4 42 8', 'none', 4.5)}</g>`;
const paper = (a, b) => `<defs><radialGradient id="g" cx=".5" cy=".42" r=".72"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>
<filter id="wash" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".014" numOctaves="4" seed="4"/><feColorMatrix values="0 0 0 0 1  0 0 0 0 .95  0 0 0 0 .8  1.4 0 0 0 -.55"/><feComposite in2="SourceGraphic" operator="in"/></filter></defs><rect width="512" height="512" fill="url(#g)"/><rect width="512" height="512" fill="#fff" filter="url(#wash)" opacity=".5"/>`;
const sweep = (col) => Array.from({ length: 11 }, (_, i) => `<path d="M${-10 + (i % 2) * 40} ${30 + i * 32}q130 ${-14 + (i % 3) * 8} 260 0t270 0" stroke="${col}" stroke-width="3" fill="none" opacity=".3"/>`).join('');
const day = `${paper('#dff0dc', '#6fb8c4')}${sweep('#2c6f80')}${cloud(96, 92, .95, '#fdf3d8')}${cloud(430, 150, .8, '#fdf3d8')}`;
const star = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})">${P('M0 -30L7 -7L30 0L7 7L0 30L-7 7L-30 0L-7 -7Z', '#ffe08a', 5)}</g>`;
const night = `${paper('#44639c', '#15224a')}${sweep('#b9c9ea')}${star(96, 178, 1.1)}${star(428, 150, 1.25)}${star(150, 72, .8)}${star(352, 62, .7)}${star(452, 268, .75)}${star(60, 290, .7)}`;
const seaDay = waves(376, '#3f9fa8') + waves(424, '#2c7f90') + lines(0, 452);
const seaNight = waves(376, '#2a4a80') + waves(424, '#1d3564') + lines(0, 452);
const all = { sun, moon_full: full, moon_half: half, moon_crescent: crescent, sky_day: day, sky_night: night, sea_day: seaDay, sea_night: seaNight };

const [out, ...only] = process.argv.slice(2);
const browser = await chromium.launch();
const page = await browser.newPage();
for (const [name, body] of Object.entries(all)) {
  if (only.length && !only.includes(name)) continue;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="256" height="256">${body}</svg>`;
  const webp = await page.evaluate(async (source) => {
    const image = new Image();
    image.src = `data:image/svg+xml;utf8,${encodeURIComponent(source)}`;
    await image.decode();
    const canvas = Object.assign(document.createElement('canvas'), { width: 256, height: 256 });
    canvas.getContext('2d').drawImage(image, 0, 0);
    return canvas.toDataURL('image/webp', 0.92).split(',')[1];
  }, svg);
  fs.writeFileSync(`${out}/${name}.webp`, Buffer.from(webp, 'base64'));
}
await browser.close();

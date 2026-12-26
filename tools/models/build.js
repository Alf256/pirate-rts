// Fabrique les modèles de assets/models. Usage : node build.js [nom...]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fetchModels } from './sources.js';

const { chromium } = createRequire(import.meta.url)('playwright');
const root = import.meta.dirname;
const output = path.join(root, '../../assets/models');
const page_html = `<script type="importmap">{"imports":{
  "three":"/node_modules/three/build/three.module.js",
  "three/addons/":"/node_modules/three/examples/jsm/",
  "meshoptimizer":"/node_modules/meshoptimizer/index.js"}}</script>
  <script type="module" src="/export.js"></script>`;

const wanted = process.argv.slice(2);

const server = http.createServer((request, response) => {
  if (request.url === '/') {
    response.writeHead(200, { 'content-type': 'text/html' });
    return response.end(page_html);
  }
  const file = path.join(root, path.normalize(request.url));
  if (!fs.existsSync(file)) {
    response.writeHead(404);
    return response.end();
  }
  const type = { js: 'text/javascript', mjs: 'text/javascript', svg: 'image/svg+xml' }[file.split('.').pop()];
  response.writeHead(200, { 'content-type': type ?? 'application/octet-stream' });
  fs.createReadStream(file).pipe(response);
}).listen(0);

/** Les outils des personnages n'entrent pas dans le jeu tels quels : `free_people.py` les reprend. */
const folderOf = (name) => (name.startsWith('kit_') ? path.join(root, 'kits') : output);
for (const folder of [output, folderOf('kit_')]) fs.mkdirSync(folder, { recursive: true });
await fetchModels(path.join(root, 'sources'));
const browser = await chromium.launch();
const page = await browser.newPage();
page.on('pageerror', (error) => console.error(error.message));
page.on('console', (message) => message.type() === 'error' && console.error(message.text()));
await page.goto(`http://localhost:${server.address().port}/`);
await page.waitForFunction(() => window.models, null, { timeout: 110000 });
// Les voiles, les feuillages et la boussole ont besoin de transparence.
for (const [name, extension] of [
  ['atlas', 'jpg'], ['atlas_normal', 'jpg'], ['cloth', 'png'], ['foliage', 'webp'], ['compass', 'webp'],
  ['fort', 'jpg'], ['fort_normal', 'jpg'], ['goods', 'jpg'], ['goods_normal', 'jpg'],
  ...(wanted.length && !wanted.some((name) => name.startsWith('ship_')) ? [] : [
    ['galleon', 'jpg'], ['galleon_normal', 'jpg'], ['galleon_rigging', 'jpg'],
    ['pinnace', 'jpg'], ['pinnace_normal', 'jpg'], ['pinnace_rigging', 'jpg'],
  ]),
]) {
  const type = { jpg: 'image/jpeg', png: 'image/png', webp: 'image/webp' }[extension];
  const data = await page.evaluate(([n, t]) => window.exportTexture(n, t), [name, type]);
  fs.writeFileSync(path.join(output, `${name}.${extension}`), Buffer.from(data, 'base64'));
}
const names = await page.evaluate(() => Object.keys(window.models));
for (const name of names.filter((n) => !wanted.length || wanted.includes(n))) {
  const { data, triangles } = await page.evaluate((n) => window.exportModel(n), name);
  const bytes = Buffer.from(data, 'base64');
  fs.writeFileSync(path.join(folderOf(name), `${name}.glb`), bytes);
  console.log(`${name}.glb : ${triangles} triangles, ${Math.round(bytes.length / 1024)} Ko`);
}
await browser.close();
server.close();

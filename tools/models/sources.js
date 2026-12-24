// Télécharge les navires de Poly Haven dans sources/, sans les versionner.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

/** Navires libres de droits (CC0) : https://polyhaven.com/license */
export const HISTORIC_SHIPS = ['dutch_ship_large_01', 'dutch_ship_large_02', 'dutch_ship_medium', 'ship_pinnace'];
const RESOLUTION = '2k';
/** Leurs voiles sont remplacées par celles des civilisations. */
const isUseful = (file) => !file.includes('_sails_');

const md5 = (data) => crypto.createHash('md5').update(data).digest('hex');

async function get(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} : ${response.status}`);
  return Buffer.from(await response.arrayBuffer());
}

export async function fetchShips(folder) {
  for (const name of HISTORIC_SHIPS) {
    const target = path.join(folder, name);
    if (fs.existsSync(path.join(target, `${name}.gltf`))) continue;
    console.log(`Téléchargement de ${name}`);
    const files = JSON.parse(await get(`https://api.polyhaven.com/files/${name}`));
    const { gltf } = files.gltf[RESOLUTION];
    const wanted = Object.entries(gltf.include).filter(([file]) => isUseful(file));
    // Le fichier principal en dernier : sa présence prouve que tout est là.
    for (const [file, { url, md5: expected }] of [...wanted, [`${name}.gltf`, gltf]]) {
      const data = await get(url);
      if (md5(data) !== expected) throw new Error(`${file} : fichier abîmé`);
      const place = path.join(target, file);
      if (!place.startsWith(target + path.sep)) throw new Error(`${file} : chemin refusé`);
      fs.mkdirSync(path.dirname(place), { recursive: true });
      fs.writeFileSync(place, data);
    }
  }
}

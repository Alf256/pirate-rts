// Télécharge les modèles de Poly Haven dans sources/, sans les versionner.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

/** Navires libres de droits (CC0) : https://polyhaven.com/license */
export const HISTORIC_SHIPS = ['dutch_ship_large_01', 'dutch_ship_large_02', 'dutch_ship_medium', 'ship_pinnace'];
/** Fort, ponton et marchandises, sous la même licence. Plus petits à l'écran : images réduites. */
export const SCANS = [
  'modular_fort_01', 'modular_wooden_pier', 'large_castle_door', 'large_iron_gate', 'cannon_01', 'treasure_chest',
  'wine_barrel_01', 'wooden_crate_01', 'wooden_crate_02', 'wooden_lantern_01', 'wooden_bucket_01', 'wicker_basket_01',
];
/** Falaises, rochers et plantes, sous la même licence. */
export const WILDS = [
  'coastal_cliff_02', 'coast_rocks_05', 'rock_moss_set_01', 'dead_tree_trunk_02', 'fern_02',
  'anthurium_botany_01', 'calathea_orbifolia_01', 'pachira_aquatica_01', 'island_tree_02',
];
/** Boussole de l'écran d'accueil. */
const COMPASS = 'seadogs_compass';
/** Toile des drapeaux, une image seule (CC0). */
const LINEN = 'rough_linen';
/** Découpe des feuilles, absente des fichiers principaux. */
const CUTOUTS = ['Alpha', 'leaves_alpha'];
export const resolutionOf = (name) => (HISTORIC_SHIPS.includes(name) ? '2k' : '1k');
/** Leurs voiles sont remplacées par celles des civilisations. */
const isUseful = (file) => !file.includes('_sails_');

const md5 = (data) => crypto.createHash('md5').update(data).digest('hex');

async function get(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} : ${response.status}`);
  return Buffer.from(await response.arrayBuffer());
}

export async function fetchModels(folder) {
  for (const name of [...HISTORIC_SHIPS, ...SCANS, ...WILDS, COMPASS]) {
    const target = path.join(folder, name);
    if (fs.existsSync(path.join(target, `${name}.gltf`))) continue;
    console.log(`Téléchargement de ${name}`);
    const files = JSON.parse(await get(`https://api.polyhaven.com/files/${name}`));
    const { gltf } = files.gltf[resolutionOf(name)];
    const wanted = Object.entries(gltf.include).filter(([file]) => isUseful(file));
    for (const map of CUTOUTS.filter((key) => files[key])) {
      wanted.push([`textures/${name}_${map.toLowerCase()}_1k.jpg`, files[map]['1k'].jpg]);
    }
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
  const linen = path.join(folder, LINEN, `${LINEN}_diff_1k.jpg`);
  if (fs.existsSync(linen)) return;
  const { Diffuse } = JSON.parse(await get(`https://api.polyhaven.com/files/${LINEN}`));
  const { url, md5: expected } = Diffuse['1k'].jpg;
  const data = await get(url);
  if (md5(data) !== expected) throw new Error(`${LINEN} : fichier abîmé`);
  fs.mkdirSync(path.dirname(linen), { recursive: true });
  fs.writeFileSync(linen, data);
}

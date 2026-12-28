import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { animals } from './animals.js';
import { artillery } from './artillery.js';
import { buildings } from './buildings.js';
import { camps } from './camps.js';
import { cartDresses } from './cart_dress.js';
import { cartLoads } from './cart_loads.js';
import { compass } from './compass.js';
import { farmhouses } from './farmhouses.js';
import { frenchFarms } from './french_farm.js';
import { derelicts } from './derelict.js';
import { bakeries } from './bakeries.js';
import { extensionSites } from './extension_sites.js';
import { farmMills } from './farm_mills.js';
import { indigoWorks } from './indigo_works.js';
import { boats } from './fishing_boat.js';
import { farms } from './farms.js';
import { forts } from './fort.js';
import { towerLevels } from './tower_levels.js';
import { nature } from './nature.js';
import { kits } from './kits.js';
import { portUpgrades } from './port_upgrades.js';
import { wings } from './port_wings.js';
import { ports } from './ports.js';
import { ramparts } from './rampart.js';
import { relics } from './relic.js';
import { reserves } from './reserves.js';
import { sawmillExtensions } from './sawmill_extensions.js';
import { scanTextures } from './scans.js';
import { carpentries } from './carpentries.js';
import { runners } from './runners.js';
import { schools } from './schools.js';
import { shipTextures, ships } from './ships.js';
import { slips } from './slips.js';
import { textures } from './textures.js';
import { trades } from './trades.js';
import { upgradeWorks } from './upgrade_works.js';
import { upgrades } from './upgrades.js';
import { worksites } from './worksites.js';

window.exportModel = async (name) => {
  const model = await window.models[name]();
  let triangles = 0;
  model.traverse((node) => {
    if (node.isMesh) {
      const geometry = node.geometry;
      triangles += (geometry.index ?? geometry.attributes.position).count / 3;
    }
  });
  const buffer = await new GLTFExporter().parseAsync(model, { binary: true });
  const bytes = new Uint8Array(buffer);
  let text = '';
  for (let i = 0; i < bytes.length; i += 32768) {
    text += String.fromCharCode(...bytes.subarray(i, i + 32768));
  }
  return { data: btoa(text), triangles };
};
const images = { compass, ...textures, ...scanTextures, ...shipTextures };
window.exportTexture = async (name, type) => (await images[name]()).toDataURL(type, 0.9).split(',')[1];
window.models = { ...animals, ...artillery, ...bakeries, ...boats, ...buildings, ...camps, ...cartDresses, ...carpentries, ...cartLoads, ...derelicts, ...extensionSites, ...farmhouses, ...farmMills, ...farms, ...forts, ...frenchFarms, ...indigoWorks, ...kits, ...nature, ...ports, ...portUpgrades, ...ramparts, ...relics, ...reserves, ...runners, ...sawmillExtensions, ...schools, ...ships, ...slips, ...towerLevels, ...trades, ...upgrades, ...upgradeWorks, ...wings, ...worksites };

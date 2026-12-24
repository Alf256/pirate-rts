import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { nature } from './nature.js';

window.exportModel = async (name) => {
  const model = window.models[name]();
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
window.models = { ...nature };

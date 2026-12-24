import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';

/** Boussole de l'écran d'accueil, photographiée sur fond transparent. */
export async function compass(size = 1024) {
  const { scene: model } = await new GLTFLoader().loadAsync('/sources/seadogs_compass/seadogs_compass.gltf');
  const canvas = Object.assign(document.createElement('canvas'), { width: size, height: size });
  const renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true, preserveDrawingBuffer: true });
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  const scene = new THREE.Scene();
  scene.environment = new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture;
  scene.environmentIntensity = 0.7;
  // Une lampe chaude à gauche, comme dans une cabine.
  const lamp = new THREE.DirectionalLight(0xffc98a, 3.2);
  lamp.position.set(-2, 3, 2);
  scene.add(model, lamp);

  const { center, radius } = new THREE.Box3().setFromObject(model).getBoundingSphere(new THREE.Sphere());
  const reach = radius * 0.94;
  const camera = new THREE.OrthographicCamera(-reach, reach, reach, -reach, 0, radius * 8);
  camera.position.copy(center).add(new THREE.Vector3(0.75, 2.6, 2).setLength(radius * 4));
  camera.lookAt(center);
  renderer.render(scene, camera);
  return canvas;
}

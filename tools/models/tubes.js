import * as THREE from 'three';

/** Surfaces tendues entre des rangs de points : tubes, étoffes, bois et lames. */
const TURN = Math.PI * 2;

/**
 * Surface tendue entre des rangs de points. `place(u, v)` rend [point, teinte] ; u fait le
 * tour, v va d'un bord à l'autre. `isClosed` : le tour se referme sans couture. L'endroit
 * regarde loin du milieu de chaque rang, ou de l'axe du corps si `isOnBody`.
 */
export function surface(columns, rows, place, { isClosed = false, isOnBody = false } = {}) {
  const [position, color, index] = [[], [], []];
  const width = isClosed ? columns : columns + 1;
  for (let j = 0; j <= rows; j++) {
    for (let i = 0; i < width; i++) {
      const [point, shade = 1] = place(i / columns, j / rows);
      position.push(point.x, point.y, point.z);
      color.push(...(Array.isArray(shade) ? shade : [shade, shade, shade]));
      if (j === rows || i === columns) continue;
      const next = isClosed ? (i + 1) % columns : i + 1;
      const [a, b, c, d] = [j * width + i, j * width + next, (j + 1) * width + i, (j + 1) * width + next];
      index.push(a, b, c, b, d, c);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(color, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((position.length / 3) * 2), 2));
  geometry.setIndex(index);
  geometry.computeVertexNormals();
  return isOutward(geometry, width, isOnBody) ? geometry : flipped(geometry);
}

function isOutward(geometry, width, isOnBody) {
  const { position, normal } = geometry.attributes;
  const [point, out, middle] = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  let sum = 0;
  for (let start = 0; start < position.count; start += width) {
    middle.set(0, 0, 0);
    for (let i = start; i < start + width; i++) middle.add(point.fromBufferAttribute(position, i));
    middle.divideScalar(width);
    for (let i = start; i < start + width; i++) {
      point.fromBufferAttribute(position, i);
      if (isOnBody) middle.set(0, point.y, 0);
      sum += out.fromBufferAttribute(normal, i).dot(point.sub(middle));
    }
  }
  return sum >= 0;
}

/** Retourne une surface. */
function flipped(geometry) {
  const { index } = geometry;
  for (let i = 0; i < index.count; i += 3) {
    const [a, b] = [index.getX(i), index.getX(i + 1)];
    index.setX(i, b);
    index.setX(i + 1, a);
  }
  geometry.computeVertexNormals();
  return geometry;
}

/** Tige ronde ou plate qui suit des points [x, y, z, largeur, épaisseur]. */
export function tube(points, sides = 6, shade = () => 1) {
  const stops = points.map(([x, y, z, wide, thick = wide]) => ({ at: new THREE.Vector3(x, y, z), wide, thick }));
  const last = stops.length - 1;
  return surface(sides, last, (u, v) => {
    const i = Math.round(v * last);
    const { at, wide, thick } = stops[i];
    const along = stops[Math.min(i + 1, last)].at.clone().sub(stops[Math.max(i - 1, 0)].at).normalize();
    const side = Math.abs(along.y) > 0.95 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(0, 1, 0).cross(along).normalize();
    const up = along.clone().cross(side);
    const angle = u * TURN;
    return [at.clone().addScaledVector(side, Math.cos(angle) * wide).addScaledVector(up, Math.sin(angle) * thick), shade(u, v)];
  }, { isClosed: true });
}

/** Tour de potier : profil [rayon, hauteur] autour de Y. */

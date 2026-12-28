// Une bande de lard s'enlève en spirale, de la tête à la queue. Sous la peau, la chair est plus
// étroite et se creuse à mesure.

// Part déjà découpée, de 0 à 1.
uniform float cut = 0.0;

const float NOSE = 5.5;
const float LENGTH = 12.9;
// Avance de la spirale à chaque tour, en part du corps.
const float PITCH = 0.10;
const float FAT = 0.14;
// Demi-largeur du corps, puis du bout de la queue.
const float FLANK = 2.1;
const float STUMP = 0.45;

varying vec3 body;

// Négatif là où la peau est encore en place.
float bared(vec3 place) {
	float turn = atan(place.z, place.y) / TAU + 0.5;
	return cut * (1.0 + PITCH) - (NOSE - place.x) / LENGTH - turn * PITCH;
}

void strip(inout vec3 spot) {
	float bare = smoothstep(-0.004, 0.004, bared(spot));
	// Les nageoires et la queue sont coupées dès l'amarrage : dressées, on les prendrait
	// pour des cônes.
	float trunk = mix(FLANK, STUMP, smoothstep(-3.2, -4.8, spot.x));
	spot.z = clamp(spot.z, -trunk, trunk);
	float width = min(abs(spot.z), 1.5);
	spot.z = mix(spot.z, sign(spot.z) * width, bare);
	spot.yz *= 1.0 - bare * (FAT + 0.2 * cut);
}

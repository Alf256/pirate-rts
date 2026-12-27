shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Baleine morte qu'on dépèce : une bande de lard s'enlève en spirale, de la tête à la
// queue. Sous la peau, la chair est plus étroite et se creuse à mesure.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
// Part déjà découpée, de 0 à 1.
uniform float cut = 0.0;

const float NOSE = 5.5;
const float LENGTH = 12.9;
// Avance de la spirale à chaque tour, en part du corps.
const float PITCH = 0.10;
// Bordure droite de l'image, réservée aux vieux harpons (free_whales.py).
const float RELICS = 0.965;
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

void vertex() {
	body = VERTEX;
	float bare = smoothstep(-0.004, 0.004, bared(VERTEX));
	// Les nageoires et la queue sont coupées dès l'amarrage : dressées, on les prendrait
	// pour des cônes.
	float trunk = mix(FLANK, STUMP, smoothstep(-3.2, -4.8, VERTEX.x));
	VERTEX.z = clamp(VERTEX.z, -trunk, trunk);
	float width = min(abs(VERTEX.z), 1.5);
	VERTEX.z = mix(VERTEX.z, sign(VERTEX.z) * width, bare);
	VERTEX.yz *= 1.0 - bare * (FAT + 0.2 * cut);
	if (UV.x > RELICS) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 detail = surface_sample(vec2(body.x + body.z * 0.73, body.y + body.z * 0.37) * 2.5, 8.0);
	float edge = bared(body);
	vec3 skin = texture(paint, UV).rgb;
	// Fibres en long, rosées, sous un reste de graisse claire.
	float fiber = 0.5 + 0.5 * sin(atan(body.z, body.y) * 33.0 + sin(body.x * 2.3) * 2.6);
	vec3 flesh = mix(vec3(0.42, 0.13, 0.10), vec3(0.72, 0.40, 0.30), 0.12 + fiber * 0.26 + detail.a * 0.45);
	vec3 color = mix(skin, flesh, smoothstep(-0.001, 0.001, edge));
	// Tranche de lard au bord de la bande.
	color = mix(color, vec3(0.86, 0.74, 0.56), 1.0 - smoothstep(0.010, 0.018, abs(edge)));
	ALBEDO = color * (1.0 + (detail.a - 0.5) * 0.12);
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}

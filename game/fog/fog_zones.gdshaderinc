// Ce que le joueur voit et ce qu'il a déjà vu, pour le brouillard et la minimap.

const int MAX_SOURCES = 64;

// Position sur la carte et portée de vue de chaque navire, port et soldat du joueur.
uniform vec3 sources[MAX_SOURCES];
uniform int source_count = 0;
// Écrits par exploration.gd.
uniform sampler2D known : filter_linear, repeat_disable, hint_default_black;
uniform vec4 known_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float known_reach = 32.0;

const vec3 PAPER = vec3(0.918, 0.835, 0.647);
const vec3 INK = vec3(0.29, 0.173, 0.09);

// Distance au bord de la zone à portée de vue, négative dedans.
float out_of_sight(vec2 point) {
	float outside = 100000.0;
	for (int i = 0; i < source_count; i++) {
		outside = min(outside, distance(point, sources[i].xy) - sources[i].z);
	}
	return outside;
}

// Distance au bord de la zone déjà vue, négative dedans.
float out_of_memory(vec2 point) {
	return -(textureLod(known, (point - known_area.xy) / known_area.zw, 0.0).r * 2.0 - 1.0) * known_reach;
}

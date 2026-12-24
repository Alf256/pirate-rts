shader_type canvas_item;

// Voile du brouillard de guerre sur la minimap. Les UV donnent le point de la carte.

const int MAX_SOURCES = 64;

uniform vec4 fog_color : source_color = vec4(0.02, 0.05, 0.1, 0.4);
uniform float edge = 5.0;
// Position sur la carte et portée de vue de chaque navire et port du joueur.
uniform vec3 sources[MAX_SOURCES];
uniform int source_count = 0;

void fragment() {
	float hidden = 1.0;
	for (int i = 0; i < source_count; i++) {
		float outside = distance(UV, sources[i].xy) - sources[i].z;
		hidden = min(hidden, smoothstep(-edge, 0.0, outside));
	}
	COLOR.rgb = mix(COLOR.rgb, fog_color.rgb, fog_color.a * hidden);
}

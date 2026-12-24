shader_type spatial;

uniform vec3 deep_color : source_color = vec3(0.03, 0.16, 0.24);
uniform vec3 crest_color : source_color = vec3(0.10, 0.36, 0.42);

varying vec2 map_position;

void vertex() {
	map_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float swell = sin(map_position.x * 0.16 + TIME * 0.7) * sin(map_position.y * 0.21 - TIME * 0.5);
	float ripple = sin(map_position.x * 0.9 + map_position.y * 0.6 + TIME * 1.6);
	ALBEDO = mix(deep_color, crest_color, clamp(0.35 + swell * 0.25 + ripple * 0.08, 0.0, 1.0));
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}

shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/storms/wind.gdshaderinc"
// Flammes d'un grand feu, debout et face à la caméra. Elles se couchent dans le vent.

uniform vec3 ember : source_color = vec3(0.86, 0.16, 0.03);
uniform vec3 flame : source_color = vec3(1.0, 0.5, 0.08);
uniform vec3 heart : source_color = vec3(1.0, 0.93, 0.6);

varying float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), at.x), at.y
	);
}

void vertex() {
	seed = NODE_POSITION_WORLD.x * 0.37 + NODE_POSITION_WORLD.z * 0.61;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 gale = gale_at(NODE_POSITION_WORLD.xz);
	vec2 lean = breeze_of(gale) * mix(0.1, 0.45, gale.z) * (1.0 - UV.y) * size;
	vec3 place = MODEL_MATRIX[3].xyz + side * VERTEX.x * size + vec3(lean.x, VERTEX.y * size, lean.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float time = TIME + seed;
	float rough = noise(vec2(UV.x * 5.0 + seed, up * 3.2 - time * 2.6)) * 0.62
		+ noise(vec2(UV.x * 11.0, up * 7.0 - time * 4.4)) * 0.38;
	float sway = (noise(vec2(up * 2.2 - time * 1.7, seed)) - 0.5) * 0.34 * up;
	float across = abs(UV.x - 0.5 + sway) * 2.0;
	// Large au-dessus des braises, en langues vers le haut.
	float width = 0.78 * sqrt(clamp(up * 6.0, 0.0, 1.0)) * (1.0 - pow(up, 1.35));
	float heat = (width - across) * 1.9 + (rough - 0.52) * (0.35 + up * 1.15);
	ALBEDO = mix(mix(ember, flame, smoothstep(0.04, 0.3, heat)), heart, smoothstep(0.32, 0.85, heat)) * 1.35;
	ALPHA = smoothstep(0.02, 0.16, heat);
}

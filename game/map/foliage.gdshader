shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
#include "res://assets/models/surface_detail.gdshaderinc"
// Plantes et rochers : feuilles découpées, qui se balancent au vent.
// UV2 porte la part du balancement, puis la lumière reçue sous le feuillage.

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.07;

varying float shade;
varying vec3 tint;
varying float softness;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float phase = dot(root, vec2(0.11, 0.07));
	float gust = sin(TIME * 0.9 + phase) + 0.45 * sin(TIME * 2.3 + phase * 3.1 + VERTEX.x * 1.7);
	VERTEX.xz += vec2(0.8, 0.5) * gust * sway * UV2.x;
	softness = smoothstep(0.25, 0.5, UV2.x);
	shade = UV2.y;
	// Deux arbres voisins n'ont pas tout à fait la même couleur.
	vec2 dice = fract(sin(vec2(dot(root, vec2(12.99, 78.23)), dot(root, vec2(39.35, 11.14)))) * 4375.85);
	tint = mix(vec3(0.86, 0.94, 0.86), vec3(1.16, 1.06, 0.9), dice.x) * mix(0.88, 1.1, dice.y);
}

// UV rectangles from tools/models/foliage.js (2048 x 4096).
float foliage_detail_layer(vec2 coords) {
	vec2 pixel = coords * vec2(2048.0, 4096.0);
	if ((pixel.y >= 1024.0 && pixel.y < 1536.0 && pixel.x >= 1024.0 && pixel.x < 1536.0)
		|| (pixel.y >= 2048.0 && pixel.y < 3072.0 && pixel.x >= 1536.0)
		|| (pixel.y >= 3072.0 && pixel.y < 3328.0 && pixel.x >= 1792.0)) {
		return DETAIL_WOOD;
	}
	if ((pixel.y >= 1536.0 && pixel.y < 2048.0 && pixel.x < 1024.0)
		|| (pixel.y >= 2048.0 && pixel.y < 3072.0 && pixel.x < 1024.0)
		|| (pixel.y >= 2048.0 && pixel.y < 2560.0 && pixel.x >= 1024.0 && pixel.x < 1536.0)
		|| (pixel.y >= 3072.0 && pixel.x >= 1024.0)) {
		return DETAIL_STONE;
	}
	return DETAIL_LEAF;
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	// Une saturation légèrement réduite garde le feuillage cohérent avec les sols.
	float value = dot(leaf.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 pigment = mix(leaf.rgb, vec3(value), 0.11);
	float layer = foliage_detail_layer(UV);
	vec4 detail = surface_sample(UV * vec2(9.0, 18.0), layer);
	float strength = layer == DETAIL_LEAF ? 0.28 : 0.55;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * strength) * tint * mix(0.65, 1.27, shade);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaves, 0));
	// Les feuilles sont éclairées comme une masse, sans envers.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = pigment * 0.44 * softness;
	ROUGHNESS = mix(mix(0.9, 0.76, softness), detail.b, 0.42);
	SPECULAR = 0.15;
}

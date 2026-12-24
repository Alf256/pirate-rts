shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;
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

void fragment() {
	vec4 leaf = texture(leaves, UV);
	// Une saturation légèrement réduite garde le feuillage cohérent avec les sols.
	float value = dot(leaf.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 pigment = mix(leaf.rgb, vec3(value), 0.11);
	ALBEDO = pigment * tint * mix(0.65, 1.27, shade);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaves, 0));
	// Les feuilles sont éclairées comme une masse, sans envers.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = pigment * 0.44 * softness;
	ROUGHNESS = mix(0.9, 0.76, softness);
	SPECULAR = 0.15;
}

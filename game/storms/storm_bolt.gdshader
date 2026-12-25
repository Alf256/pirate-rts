shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_add;
// Éclair du nuage à la mer, tiré parmi quatre tracés : un par canal de l'image.

uniform sampler2D bolts : filter_linear_mipmap, repeat_disable;
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 point = center + INV_VIEW_MATRIX[0].xyz * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
}

float chosen(vec4 data) {
	int index = int(floor(seed * 3.99));
	return data[index];
}

void fragment() {
	float line = chosen(texture(bolts, UV));
	float halo = chosen(textureLod(bolts, UV, 4.0));
	float bolt = clamp(line * 1.6 + halo * 1.2, 0.0, 1.0);
	ALBEDO = vec3(0.8, 0.9, 1.0) * bolt * 1.6;
	ALPHA = bolt * flash * strength;
}

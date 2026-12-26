shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/storms/wind.gdshaderinc"
// Halo d'une lanterne : il s'allume la nuit ou quand une tempête passe, et vacille.
global uniform float night;

// Avancée vers la caméra, en unités de carte.
instance uniform float lift = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.68, 0.26);

varying float light;

void vertex() {
	light = max(smoothstep(0.1, 0.6, gale_at(NODE_POSITION_WORLD.xz).z), night);
	light *= 0.82 + 0.12 * sin(TIME * 9.0 + NODE_POSITION_WORLD.x * 5.0) + 0.06 * sin(TIME * 23.0 + NODE_POSITION_WORLD.z * 7.0);
	// Toujours face à la caméra, à la taille du nœud.
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * MODEL_MATRIX[3] + vec4(0.0, 0.0, lift, 0.0);
}

void fragment() {
	float far = clamp(length(UV - 0.5) * 2.0, 0.0, 1.0);
	float halo = pow(1.0 - far, 2.2) + smoothstep(0.22, 0.0, far) * 0.9;
	ALBEDO = color * halo * light;
}

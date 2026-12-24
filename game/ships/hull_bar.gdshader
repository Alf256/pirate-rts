shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;

instance uniform float ratio = 1.0;

// La barre fait toujours face à la caméra.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]
	);
}

void fragment() {
	vec3 filled = mix(vec3(0.75, 0.08, 0.05), vec3(0.15, 0.6, 0.15), ratio);
	ALBEDO = UV.x < ratio ? filled : vec3(0.03);
}

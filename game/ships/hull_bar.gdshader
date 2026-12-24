shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;

instance uniform float ratio = 1.0;
uniform vec3 empty_color : source_color = vec3(0.88, 0.31, 0.25);
uniform vec3 full_color : source_color = vec3(0.42, 0.8, 0.42);

// La barre fait toujours face à la caméra.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]
	);
}

void fragment() {
	vec3 filled = mix(empty_color, full_color, ratio);
	ALBEDO = UV.x < ratio ? filled : vec3(0.03);
}

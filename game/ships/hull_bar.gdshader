shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;

instance uniform float ratio = 1.0;
uniform vec3 empty_color : source_color = vec3(0.88, 0.31, 0.25);
uniform vec3 full_color : source_color = vec3(0.42, 0.8, 0.42);

// La barre fait toujours face à la caméra, à la taille que lui donne le zoom.
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size,
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec3 filled = mix(empty_color, full_color, ratio);
	ALBEDO = UV.x < ratio ? filled : vec3(0.03);
	// Se dessine après le décor opaque, sinon le terrain la recouvre.
	ALPHA = 1.0;
}

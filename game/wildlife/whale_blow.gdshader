shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Une bouffée de vapeur, face à la caméra : pleine en sortant de l'évent, puis de plus en
// plus légère et trouée.

uniform sampler2D foam_map : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.93);

// Âge, de 0 à 1, et tirage.
varying flat vec2 puff;

void vertex() {
	puff = INSTANCE_CUSTOM.xy;
	float size = length(MODEL_MATRIX[0].xyz);
	float turn = puff.y * TAU;
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	vec3 point = MODEL_MATRIX[3].xyz
		+ (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float body = 1.0 - smoothstep(0.1, 1.0, far);
	vec2 at = UV * 0.22 + vec2(puff.y * 7.3, puff.y * 3.1);
	float wisps = texture(foam_map, at).r * 0.6 + texture(foam_map, at * 1.9).g * 0.6;
	float left = 1.0 - puff.x;
	ALBEDO = color;
	ALPHA = body * mix(1.0, smoothstep(0.1, 0.75, wisps), 0.35 + 0.5 * puff.x) * 0.3 * left * sqrt(left);
}

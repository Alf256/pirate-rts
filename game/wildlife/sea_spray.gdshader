shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Rond d'écume qui s'élargit à plat sur l'eau, et gerbe debout face à la caméra.

uniform sampler2D foam_map : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.93);

// Âge, rayon, hauteur, tirage.
varying flat vec4 burst;
varying flat float is_upright;
varying vec2 world;

void vertex() {
	burst = INSTANCE_CUSTOM;
	is_upright = UV2.x;
	vec3 center = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 point = center + vec3(VERTEX.x, 0.0, VERTEX.z) * burst.y * scale + vec3(0.0, 0.06, 0.0);
	if (is_upright > 0.5) {
		float width = burst.y * 0.55 + burst.z * 0.3;
		point = center + INV_VIEW_MATRIX[0].xyz * VERTEX.x * width * scale;
		// Le repère de la gerbe porte son penchant.
		point += MODEL_MATRIX[1].xyz * UV.y * burst.z;
	}
	world = point.xz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
}

void fragment() {
	float age = burst.x;
	float left = 1.0 - age;
	float shown;
	if (is_upright > 0.5) {
		float side = abs(UV.x * 2.0 - 1.0);
		float rise = min(age * 1.5, 1.0);
		float top = 4.0 * rise * (1.0 - rise) * 0.95 + 0.05;
		// Étroite à la base, évasée en retombant.
		float width = mix(0.22, 0.8, UV.y) * (0.6 + 0.6 * age);
		float body = (1.0 - smoothstep(width * 0.35, width, side)) * (1.0 - smoothstep(top * 0.55, top, UV.y));
		vec2 at = vec2((UV.x - 0.5) * 0.35 + burst.w, UV.y * 0.3 + age * 0.35);
		float drops = texture(foam_map, at).g * 0.7 + texture(foam_map, at * 0.45).r * 0.5;
		shown = smoothstep(0.25 + rise * 0.3, 0.62 + rise * 0.3, drops * 0.75 + body * 0.35) * body;
		shown *= (1.0 - smoothstep(0.8, 1.0, rise)) * 1.3;
	} else {
		float far = length(UV * 2.0 - 1.0);
		float front = 0.2 + 0.78 * sqrt(age);
		float lace = texture(foam_map, world * 0.16 + burst.w).r * 0.7 + texture(foam_map, world * 0.3).g * 0.5;
		float ring = smoothstep(front - 0.16 - 0.2 * left, front - 0.05, far) * (1.0 - smoothstep(front - 0.05, front, far));
		float inner = smoothstep(front * 0.5 - 0.12, front * 0.5, far) * (1.0 - smoothstep(front * 0.5, front * 0.5 + 0.08, far));
		float froth = (1.0 - smoothstep(front * 0.5, front, far)) * (1.0 - smoothstep(0.15, 0.7, age));
		shown = max(max(ring, inner * 0.6), froth);
		// L'écume se troue, puis se dissout.
		shown *= smoothstep(0.3 + age * 0.35, 0.62 + age * 0.35, lace * 0.75 + shown * 0.3) * smoothstep(0.0, 0.5, left);
	}
	ALBEDO = color;
	ALPHA = clamp(shown, 0.0, 1.0) * 0.9;
}

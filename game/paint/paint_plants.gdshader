shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 4;
#include "res://game/paint/paint.gdshaderinc"
// Les plantes et les rochers restent nets, à peine repris au pinceau, et chaque arbre est
// cerné d'encre. Ils se signalent par leur pochoir (4).

uniform vec3 ink : source_color = vec3(0.09, 0.12, 0.05);
// Écart, en unités de carte, entre un arbre et ce qu'il cache. Deux feuilles du même
// arbre sont plus proches.
uniform float gap_start = 0.7;
uniform float gap_full = 1.7;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	return -view_position(uv, texture(depth_texture, uv).r, inverse_projection).z;
}

void fragment() {
	vec2 texel = vec2(VIEWPORT_SIZE.y / SCREEN_HEIGHT) / VIEWPORT_SIZE;
	vec3 view = view_position(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
	float pixel = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * SCREEN_HEIGHT);
	pixel *= PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -view.z;

	float gap = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 way = k < 2 ? vec2(float(k * 2 - 1), 0.0) : vec2(0.0, float(k * 2 - 5));
		gap = max(gap, distance_at(SCREEN_UV + way * texel * 1.2, INV_PROJECTION_MATRIX) + view.z);
	}
	// De loin, un arbre fait quelques pixels : le trait s'allège pour ne pas le noircir.
	float line = smoothstep(gap_start, gap_full, gap) * mix(0.75, 0.3, smoothstep(0.05, 0.25, pixel));

	vec3 sharp = screen_color(SCREEN_UV, 0.0);
	vec3 color = mix(sharp, dab(SCREEN_UV, texel, vec2(0.6, 0.8), 2.4), 0.4);
	color += (sharp - screen_color(SCREEN_UV, 1.5)) * 0.35;
	float green = smoothstep(0.0, 0.05, min(color.g - color.r * 1.01, color.g - color.b * 1.03));
	color = pow(max(color, 0.0), vec3(mix(0.95, 0.84, green)));
	vec3 stroke = stroke_at(world, pixel, 2.0);
	color *= 1.0 + clamp(stroke.r, -1.0, 1.0) * 0.08 + stroke.b * vec3(0.06, 0.03, -0.03);
	color *= vec3(1.08, 1.02, 0.84);
	color = mix(color, sqrt(ink), line);
	ALBEDO = color * color;
}

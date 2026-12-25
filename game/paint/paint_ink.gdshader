shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 0;
#include "res://game/paint/paint.gdshaderinc"
// Navires et bâtiments restent nets, cernés d'un trait d'encre. Ce sont tous ceux qui
// n'ont pas de pochoir. Le trait noircirait les colons et les soldats : leur pochoir,
// 3, les en préserve.

global uniform float night;
uniform vec3 ink : source_color = vec3(0.17, 0.13, 0.095);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	return -view_position(uv, texture(depth_texture, uv).r, inverse_projection).z;
}

void fragment() {
	vec2 texel = vec2(VIEWPORT_SIZE.y / SCREEN_HEIGHT) / VIEWPORT_SIZE;
	float depth = texture(depth_texture, SCREEN_UV).r;
	if (depth <= 0.0) {
		discard;
	}
	float here = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float pixel = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * SCREEN_HEIGHT);
	pixel *= PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : here;
	float left = distance_at(SCREEN_UV - vec2(texel.x, 0.0), INV_PROJECTION_MATRIX) - here;
	float right = distance_at(SCREEN_UV + vec2(texel.x, 0.0), INV_PROJECTION_MATRIX) - here;
	float above = distance_at(SCREEN_UV - vec2(0.0, texel.y), INV_PROJECTION_MATRIX) - here;
	float below = distance_at(SCREEN_UV + vec2(0.0, texel.y), INV_PROJECTION_MATRIX) - here;
	// Contour : le voisin est loin derrière. Arête : la pente change d'un coup.
	float outline = max(max(left, right), max(above, below)) / pixel;
	float crease = max(abs(left + right), abs(above + below)) / pixel;
	float line = max(smoothstep(7.0, 16.0, outline), smoothstep(2.5, 9.0, crease) * 0.5);

	vec3 color = screen_color(SCREEN_UV, 0.0);
	color += (color - screen_color(SCREEN_UV, 1.0)) * 0.6;
	color = mix(vec3(brightness(color)), color, 1.08) * vec3(1.04, 1.02, 0.98);
	// La nuit, ils restent plus clairs que le décor.
	color *= 1.0 + 0.22 * night;
	color = mix(color, sqrt(ink) * 0.6, line * 0.8);
	color = max(color, 0.0);
	ALBEDO = color * color;
}

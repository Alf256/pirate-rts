shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 2;
#include "res://game/paint/paint.gdshaderinc"
// La mer garde ses couleurs et ses vagues ; de longues touches ondulent dessus. Elle se
// signale par son pochoir (2).

global uniform float night;
uniform float relief = 0.26;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 texel = vec2(VIEWPORT_SIZE.y / SCREEN_HEIGHT) / VIEWPORT_SIZE;
	vec3 view = view_position(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
	float pixel = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * SCREEN_HEIGHT);
	pixel *= PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -view.z;

	vec3 sharp = screen_color(SCREEN_UV, 0.0);
	vec3 color = mix(sharp, dab(SCREEN_UV, texel, vec2(1.0, 0.0), 6.0), 0.65);
	// Les touches suivent la houle.
	vec2 sway = vec2(sin(TIME * 0.7 + world.z * 0.09), sin(TIME * 0.9 + world.x * 0.11));
	world.xz += sway * pixel * 5.0 + vec2(brightness(color) * pixel * 16.0);
	vec3 stroke = stroke_at(world, pixel, -1.0);
	color *= 1.0 + clamp(stroke.r, -1.0, 1.0) * relief + stroke.g * 0.03;
	// Clair de lune sur les crêtes, dans une bande de l'image, et touches qui luisent.
	float moon = exp(-pow((SCREEN_UV.x - 0.7) / 0.2, 2.0)) * smoothstep(0.1, 0.34, brightness(sharp));
	color += night * (vec3(0.42, 0.55, 0.62) * moon * 0.75 + vec3(0.0, 0.3, 0.33) * smoothstep(1.1, 2.0, stroke.r) * 0.35);
	ALBEDO = color * color;
}

shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 2;
#include "res://game/paint/paint.gdshaderinc"
// La mer garde ses couleurs et ses vagues ; de longues touches ondulent dessus. Elle se
// signale par son pochoir (2).

global uniform float night;
// Éclat du reflet, selon la phase de la lune.
global uniform float moon_light;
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
	// De près, les touches s'effacent et laissent la place aux vraies vagues.
	float far = smoothstep(0.03, 0.17, pixel);
	float alone;
	vec3 touch = dab(
		SCREEN_UV, texel, vec2(1.0, 0.0), mix(2.0, 6.0, far), -view.z, pixel, INV_PROJECTION_MATRIX, alone
	);
	vec3 color = mix(sharp, touch, mix(0.3, 0.65, far));
	// Les touches dérivent d'un bloc : la houle passe dessous sans les tordre.
	world.xz += vec2(0.5, -0.3) * TIME * 0.4;
	vec3 stroke = stroke_at(world, pixel, -1.0) * far;
	color *= 1.0 + clamp(stroke.r, -1.0, 1.0) * relief + stroke.g * 0.03;
	// Le chemin de la lune : une bande de l'image où les crêtes s'argentent et où des touches
	// scintillent, plus large au loin. L'eau déjà claire en reçoit moins, sinon elle blanchirait.
	float road = exp(-pow((SCREEN_UV.x - 0.7) / mix(0.2, 0.09, SCREEN_UV.y), 2.0));
	float sheen = road * smoothstep(0.1, 0.34, brightness(sharp)) * (1.0 - smoothstep(0.3, 0.65, brightness(color)));
	float glitter = road * smoothstep(0.25, 0.9, stroke.r) * (0.6 + 0.4 * sin(TIME * 1.7 + world.x * 0.9 + world.z * 0.6));
	color += night * moon_light * (vec3(0.3, 0.42, 0.5) * sheen + vec3(0.62, 0.7, 0.72) * glitter);
	color += night * vec3(0.0, 0.3, 0.33) * smoothstep(1.1, 2.0, stroke.r) * 0.35;
	ALBEDO = color * color;
}

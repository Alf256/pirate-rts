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

// Place de la lune dans l'eau, en parts de l'image, et son rayon en part de la hauteur. Elle suit
// la vue, comme un vrai reflet.
const vec2 MOON_PLACE = vec2(0.34, 0.2);
const float MOON_RADIUS = 0.05;

// La lune dans l'eau, que les vagues déchirent, et son chemin de lumière qui descend vers le
// joueur. x : les éclats, y : la lueur autour. `wave` : relief de la touche à cet endroit.
vec2 moon_on_water(vec2 uv, float ratio, float wave) {
	vec2 from = (uv - MOON_PLACE) * vec2(ratio, 1.0);
	float sway = sin(uv.y * 190.0 + TIME * 1.3) * 0.003 + sin(uv.y * 71.0 - TIME * 0.9) * 0.004;
	vec2 disc = (from + vec2(sway + wave * 0.004, 0.0)) / MOON_RADIUS;
	// Bord de l'ombre : 0,5 pour un croissant, 0 pour une demi-lune, -1 pour une pleine lune.
	float shade = moon_light < 0.5 ? (0.5 - moon_light) / 0.6 : 1.0 - 2.0 * moon_light;
	float lit = disc.x - shade * sqrt(max(1.0 - disc.y * disc.y, 0.0));
	float moon = smoothstep(1.12, 0.86, length(disc)) * smoothstep(-0.1, 0.14, lit);
	// Des rides d'eau sombre la coupent, de plus en plus vers le bas.
	float ripples = 0.5 + 0.5 * sin(uv.y * 330.0 + from.x * 26.0 + wave * 2.2 - TIME * 1.1);
	moon *= 1.0 - smoothstep(0.45, 0.95, ripples) * mix(0.25, 0.8, smoothstep(-0.7, 1.0, disc.y));
	// Le chemin : des touches claires, serrées au milieu, plus rares en s'éloignant.
	float down = clamp(from.y / (1.0 - MOON_PLACE.y), 0.0, 1.0);
	float wide = mix(0.055, 0.17, down);
	float road = exp(-pow((from.x + sway * 2.0) / wide, 2.0)) * smoothstep(0.02, 0.1, from.y);
	float need = 1.1 - road;
	float glints = smoothstep(need, need + 0.9, wave + 0.35 * ripples) * smoothstep(0.02, 0.4, road);
	float glow = exp(-pow(length(from) / 0.13, 2.0)) * 0.8 + road * 0.75;
	return vec2(max(moon * 0.88, glints * mix(0.8, 0.45, down)), glow) * mix(0.55, 1.0, moon_light);
}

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
	vec2 shine = moon_on_water(SCREEN_UV, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, stroke.r);
	float crests = smoothstep(0.1, 0.34, brightness(sharp)) * (1.0 - smoothstep(0.3, 0.65, brightness(color)));
	color += night * shine.y * (0.35 + 0.65 * crests) * vec3(0.13, 0.22, 0.27);
	color = mix(color, vec3(0.88, 0.94, 0.92), night * shine.x);
	color += night * vec3(0.0, 0.3, 0.33) * smoothstep(1.1, 2.0, stroke.r) * 0.35;
	ALBEDO = color * color;
}

shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 2;
#include "res://game/paint/paint.gdshaderinc"
// La mer garde ses couleurs et ses vagues ; de longues touches ondulent dessus. Elle se
// signale par son pochoir (2).

global uniform float night;
// Éclat du reflet, selon la phase de la lune.
global uniform float moon_light;
uniform float relief = 0.07;

// La lune se reflète à des endroits fixes de la mer, un par case de la carte : la vue passe
// dessus sans l'emmener. Côté d'une case, en unités de la carte, et part laissée au hasard.
const float MOON_SPACING = 130.0;
const float MOON_STRAY = 0.2;
// Hauteur d'eau, en unités de la vue, sur laquelle le reflet est dessiné, et rayon de la lune.
const float MOON_SPAN = 62.0;
const float MOON_RADIUS = 0.05;
const float ROAD_LENGTH = 0.68;

float ripple_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	vec4 dice = fract(sin(
		vec4(0.0, 1.0, 57.0, 58.0) + dot(cell, vec2(1.0, 57.0))
	) * 43758.5);
	return mix(mix(dice.x, dice.y, part.x), mix(dice.z, dice.w, part.x), part.y);
}

// Une lune dans l'eau, aux bords mangés par les vagues, et son chemin de lumière qui descend vers
// le joueur. `from` : depuis son milieu, vers la droite et le bas de l'écran. x : les éclats,
// y : la lueur autour. `wave` : relief de la touche à cet endroit.
vec2 moon_on_water(vec2 from, float wave) {
	if (abs(from.x) > 0.45 || from.y < -0.35 || from.y > ROAD_LENGTH) {
		return vec2(0.0);
	}
	// Des vaguelettes couchées, de deux tailles, qui avancent sans jamais s'aligner.
	float small = ripple_noise(from * vec2(38.0, 150.0) + vec2(TIME * 0.5, -TIME * 1.1));
	float large = ripple_noise(from * vec2(15.0, 58.0) + vec2(-TIME * 0.3, -TIME * 0.6) + 31.0);
	float ripples = small * 0.55 + large * 0.45;
	vec2 disc = (from + vec2((ripples - 0.5) * 0.026 + wave * 0.002, 0.0)) / MOON_RADIUS;
	// Bord de l'ombre : 0,5 pour un croissant, 0 pour une demi-lune, -1 pour une pleine lune.
	float shade = moon_light < 0.5 ? (0.5 - moon_light) / 0.6 : 1.0 - 2.0 * moon_light;
	float lit = disc.x - shade * sqrt(max(1.0 - disc.y * disc.y, 0.0));
	float moon = smoothstep(1.15, 0.8, length(disc)) * smoothstep(-0.1, 0.2, lit);
	// Pleine en haut, elle se défait vers le bas.
	moon *= mix(1.0, smoothstep(0.3, 0.6, ripples), smoothstep(-0.5, 1.2, disc.y) * 0.75);
	// Le chemin : des éclats serrés au milieu, plus rares en s'éloignant.
	float down = clamp(from.y / ROAD_LENGTH, 0.0, 1.0);
	float wide = mix(0.05, 0.13, down);
	float road = exp(-pow(from.x / wide, 2.0)) * smoothstep(0.0, 0.06, from.y) * smoothstep(1.0, 0.35, down);
	float sparks = ripple_noise(from * vec2(62.0, 300.0) + vec2(TIME * 0.8, -TIME * 1.7) + 77.0);
	float need = mix(0.95, 0.5, road);
	float glints = smoothstep(need, need + 0.3, sparks * 0.5 + ripples * 0.5 + wave * 0.12);
	glints *= smoothstep(0.03, 0.4, road);
	float glow = exp(-pow(length(from) / 0.13, 2.0)) * 0.8 + road * 0.75;
	return vec2(max(moon * 0.88, glints * mix(0.9, 0.6, down)), glow);
}

// Les reflets des quatre cases les plus proches de ce point de la mer.
vec2 moons_on_water(vec2 place, mat4 view, float wave) {
	vec2 shine = vec2(0.0);
	vec2 corner = floor(place / MOON_SPACING);
	for (int index = 0; index < 4; index++) {
		vec2 cell = corner + vec2(float(index & 1), float(index >> 1));
		vec2 dice = fract(sin(vec2(dot(cell, vec2(12.9, 78.2)), dot(cell, vec2(39.3, 11.1)))) * 43758.5);
		vec2 away = place - (cell + (dice - 0.5) * MOON_STRAY) * MOON_SPACING;
		vec2 from = (view * vec4(away.x, 0.0, away.y, 0.0)).xy * vec2(1.0, -1.0) / MOON_SPAN;
		shine = max(shine, moon_on_water(from, wave));
	}
	return shine * mix(0.55, 1.0, moon_light);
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
		SCREEN_UV, texel, vec2(1.0, 0.0), mix(1.6, 3.0, far), -view.z, pixel, INV_PROJECTION_MATRIX, alone
	);
	vec3 color = mix(sharp, touch, mix(0.2, 0.45, far));
	vec2 place = world.xz;
	// Les touches dérivent d'un bloc : la houle passe dessous sans les tordre.
	world.xz += vec2(0.5, -0.3) * TIME * 0.4;
	vec3 stroke = stroke_at(world, pixel, -1.0) * far;
	color *= 1.0 + clamp(stroke.r, -1.0, 1.0) * relief + stroke.g * 0.03;
	// De très haut, on verrait plusieurs lunes : elles s'effacent.
	vec2 shine = vec2(0.0);
	if (night > 0.0) {
		shine = moons_on_water(place, VIEW_MATRIX, stroke.r) * smoothstep(0.32, 0.16, pixel);
	}
	float crests = smoothstep(0.1, 0.34, brightness(sharp)) * (1.0 - smoothstep(0.3, 0.65, brightness(color)));
	color += night * shine.y * (0.35 + 0.65 * crests) * vec3(0.13, 0.22, 0.27);
	color = mix(color, vec3(0.88, 0.94, 0.92), night * shine.x);
	color += night * vec3(0.0, 0.3, 0.33) * smoothstep(1.1, 2.0, stroke.r) * 0.35;
	color = finished(color, vec3(place.x, 0.0, place.y), night);
	ALBEDO = color * color;
}

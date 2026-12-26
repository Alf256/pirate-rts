shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/fog/fog_zones.gdshaderinc"
// Brouillard de guerre en carte au trésor. Ce qui n'a jamais été vu est du parchemin vierge ;
// ce qui l'a été est dessiné à l'encre ; ce qui est à portée de vue garde ses couleurs. Le
// point de la carte se retrouve derrière chaque pixel, ce qui couvre aussi le relief.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D fog_detail : filter_linear_mipmap, repeat_enable;
// Rouge : vagues. Vert : vaguelettes. Bleu : papier (tools/models/chart_textures.py).
uniform sampler2D chart : filter_linear_mipmap, repeat_enable;
// L'emblème, « Terre inconnue », un serpent de mer, une rose des vents.
uniform sampler2D marks : filter_linear_mipmap, repeat_disable;
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_white;
uniform vec4 shore_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float shore_reach = 45.0;

global uniform float night;
// Droite de l'écran sur la carte, puis décalage des motifs. Voir MatchCamera.
global uniform vec4 view_turn;

const vec3 STAIN = vec3(0.3, 0.17, 0.07);
const vec3 RED_INK = vec3(0.553, 0.231, 0.133);
const vec3 SEA_TINT = vec3(0.86, 0.92, 0.82);
// Avancée du bas de l'écran par unité de hauteur, pour la caméra de la partie.
const float LEAN = 1.4142136;
// Côté d'un motif de vagues à ce zoom, et côté des cases qui reçoivent chacune un dessin.
const float CHART_SIZE = 180.0;
const float CHART_ZOOM = 0.082;
const float MARK_SPACING = 330.0;
const float FOLD_SPACING = 240.0;
// Réglages de l'image dans match_scene.tscn.
const float FILM_EXPOSURE = 1.15;
const float FILM_WHITE = 6.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 world_at(vec2 uv, mat4 inverse_projection, mat4 inverse_view) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL, utilisé sans Vulkan, attend une profondeur de -1 à 1.
	depth = depth * 2.0 - 1.0;
#endif
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return (inverse_view * vec4(view.xyz / view.w, 1.0)).xyz;
}

vec3 film(vec3 light) {
	return (light * (light + 0.0245786) - 0.000090537) / (light * (0.983729 * light + 0.432951) + 0.238081);
}

// Lumière qui donnera cette couleur à l'écran : l'inverse du rendu ACES de Godot.
vec3 light_for(vec3 color) {
	vec3 seen = mix(pow((color + 0.055) / 1.055, vec3(2.4)), color / 12.92, lessThan(color, vec3(0.04045)));
	seen *= film(vec3(FILM_WHITE * 1.8)).r;
	seen = mat3(
		vec3(0.64304, 0.05927, 0.00596), vec3(0.31119, 0.93144, 0.06393), vec3(0.04578, 0.00929, 0.93012)
	) * seen;
	vec3 a = 1.0 - 0.983729 * seen;
	vec3 b = 0.0245786 - 0.432951 * seen;
	vec3 c = -0.000090537 - 0.238081 * seen;
	seen = (sqrt(max(b * b - 4.0 * a * c, 0.0)) - b) / (2.0 * a);
	return max(mat3(
		vec3(1.76474, -0.14703, -0.03634), vec3(-0.67578, 1.16025, -0.16244), vec3(-0.08896, -0.01322, 1.19877)
	) * seen / (1.8 * FILM_EXPOSURE), 0.0);
}

// Vagues, vaguelettes et grain du papier, à peu près de la même taille à tous les zooms.
vec3 chart_at(vec2 place, float pixel) {
	float zoom = log2(pixel / CHART_ZOOM) * 0.62;
	float size = CHART_SIZE * exp2(floor(zoom));
	vec2 uv = place / size * vec2(1.0, 0.84);
	float blur = log2(2048.0 * pixel / size);
	vec3 near = textureLod(chart, uv, blur).rgb;
	vec3 far = textureLod(chart, uv * 0.5, blur - 1.0).rgb;
	return mix(near, far, smoothstep(0.35, 0.65, fract(zoom)));
}

// Un dessin par case, tiré au sort et un peu décalé.
float mark_at(vec2 place, float pixel) {
	vec2 cell = floor(place / MARK_SPACING);
	vec3 dice = fract(sin(vec3(
		dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9))
	)) * 43758.5453);
	float kind = mod(cell.x + cell.y * 2.0 + floor(dice.z * 1.6), 4.0);
	float size = kind < 0.5 ? 150.0 : 130.0;
	vec2 middle = (cell + 0.5 + (dice.xy - 0.5) * 0.4) * MARK_SPACING;
	// Dessiné debout sur l'écran, sans s'aplatir avec la mer.
	vec2 at = (place - middle) / vec2(size, size * LEAN * 1.2247449) + 0.5;
	if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) {
		return 0.0;
	}
	vec2 corner = vec2(mod(kind, 2.0), floor(kind / 2.0));
	return textureLod(marks, (corner + clamp(at, 0.01, 0.99)) * 0.5, log2(768.0 * pixel / size)).r;
}

float fold(float along) {
	float away = (fract(along / FOLD_SPACING) - 0.5) * FOLD_SPACING;
	return 0.06 * exp(-pow((away - 1.0) / 0.8, 2.0)) - 0.13 * exp(-pow(away / 0.6, 2.0));
}

vec3 blank_chart(vec2 place, float pixel, vec3 pattern) {
	float mark = mark_at(place, pixel);
	vec3 color = PAPER;
	// Lignes de vent, tirées depuis deux points de la carte.
	for (int i = 0; i < 2; i++) {
		vec2 away = place - (i == 0 ? vec2(420.0, -310.0) : vec2(-760.0, 540.0));
		float gap = abs(sin(atan(away.y, away.x) * 8.0)) * length(away) / 8.0;
		color = mix(color, RED_INK, clamp(1.3 - gap / pixel, 0.0, 1.0) * 0.3);
	}
	color = mix(color, INK, max(min(pattern.g * 1.3, 0.55), pattern.r * 0.42) * (1.0 - smoothstep(0.02, 0.2, mark)));
	color = mix(color, INK, mark * 0.66);
	return color * (1.0 + fold(place.x) + fold(place.y));
}

vec3 drawn_chart(vec2 uv, vec2 texel, vec3 world, float pixel, vec3 pattern, mat4 inverse_projection, mat4 inverse_view) {
	float away = textureLod(shore, (world.xz - shore_area.xy) / shore_area.zw, 0.0).r * shore_reach;
	vec3 seen = sqrt(max(textureLod(screen, uv, 0.7).rgb, 0.0)) * (1.0 + 1.6 * night);
	float light = dot(seen, vec3(0.3, 0.59, 0.11));
	// Traits d'encre là où le relief se casse.
	vec3 left = world_at(uv - vec2(texel.x, 0.0), inverse_projection, inverse_view);
	vec3 right = world_at(uv + vec2(texel.x, 0.0), inverse_projection, inverse_view);
	vec3 above = world_at(uv - vec2(0.0, texel.y), inverse_projection, inverse_view);
	vec3 below = world_at(uv + vec2(0.0, texel.y), inverse_projection, inverse_view);
	float crease = max(length(left + right - 2.0 * world), length(above + below - 2.0 * world)) / pixel;
	float line = smoothstep(3.0, 12.0, crease);
	float dry = smoothstep(0.12, 0.3, max(world.y, max(max(left.y, right.y), max(above.y, below.y))));
	dry = max(dry, step(away, 0.5));

	vec3 land = PAPER * mix(vec3(1.0), clamp(seen * 1.15 + 0.2, 0.0, 1.0), 0.72);
	land *= 0.68 + 0.44 * smoothstep(0.1, 0.7, light);
	vec3 sea = PAPER * mix(vec3(1.0), SEA_TINT, clamp(0.35 + 0.65 * exp(-away / 14.0), 0.0, 1.0));
	// Hachures le long des côtes.
	float hatch = smoothstep(0.1, 0.5, sin(uv.y / texel.y * 0.97 + pattern.b * 5.0));
	sea = mix(sea, INK, hatch * exp(-away / 5.0) * 0.55);
	sea = mix(sea, INK, max(min(pattern.g * 1.5, 0.7), pattern.r * 0.5));
	return mix(mix(sea, land, dry), INK, line * 0.85);
}

void fragment() {
	vec2 texel = vec2(VIEWPORT_SIZE.y / 900.0) / VIEWPORT_SIZE;
	vec3 world = world_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float pixel = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * 900.0);
	vec2 point = world.xz;

	// Bords irréguliers, plus fins quand on zoome.
	float rough = clamp(pixel / 0.21, 0.3, 1.3);
	float wobble = (textureLod(fog_detail, point * 0.011 / rough, 3.5).r - 0.5) * 13.0;
	wobble = (wobble + (textureLod(fog_detail, point * 0.0033 / rough, 3.0).g - 0.5) * 17.0) * rough;
	float edge = out_of_sight(point);
	float memory_edge = min(out_of_memory(point), edge - 14.0 * rough) + wobble;
	edge += wobble;
	float unseen = smoothstep(-5.0 * rough, 5.0 * rough, edge);
	float trace = exp(-pow((edge + 1.0) / (2.4 * rough), 2.0));

	if (unseen + trace < 0.004) {
		ALPHA = 0.0;
	} else {
		// Le papier est à plat : il ne suit pas le relief.
		vec2 place = view_turn.zw + vec2(
			dot(point, view_turn.xy), dot(point, vec2(-view_turn.y, view_turn.x)) - world.y * LEAN
		);
		vec3 pattern = chart_at(place, pixel);
		float blank = smoothstep(-5.0 * rough, 4.0 * rough, memory_edge);
		vec3 color = vec3(0.0);
		if (blank < 1.0) {
			color = drawn_chart(SCREEN_UV, texel, world, pixel, pattern, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
		}
		if (blank > 0.0) {
			color = mix(color, blank_chart(place, pixel, pattern), blank);
		}
		color = mix(color, INK * 1.2, exp(-pow((memory_edge + 1.0) / (2.4 * rough), 2.0)) * 0.4);
		color *= 0.55 + pattern.b;
		vec2 corner = SCREEN_UV * 2.0 - 1.0;
		color = mix(color, STAIN, smoothstep(0.7, 2.0, dot(corner, corner)) * 0.42);
		color = mix(color, INK, trace * 0.5);
		// La nuit, la carte se lit à la lanterne : plus claire près de ce qu'on voit.
		vec3 candle = vec3(0.72, 0.48, 0.21) * exp(-max(edge, 0.0) / (26.0 * rough));
		color *= mix(vec3(1.0), vec3(0.5, 0.47, 0.5) * (1.0 + candle), night);
		ALBEDO = light_for(clamp(color, 0.0, 1.0));
		ALPHA = max(unseen, trace * 0.4);
	}
}

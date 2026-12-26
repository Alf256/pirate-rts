shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Deux bancs de nuages d'orage qui glissent l'un sur l'autre, au-dessus des navires.
// Ils s'ouvrent devant chaque navire visible et quand on regarde de près.

#include "res://game/storms/storm_shape.gdshaderinc"

const int MOST_SHIPS = 32;

// Rouge et bleu : opacité des deux bancs ; vert et alpha : lumière qu'ils reçoivent.
// Droite de l'écran sur la carte. Voir MatchCamera.
global uniform vec4 view_turn;
// Avancée vers la caméra par unité de hauteur.
const float LEAN = 1.4142136;

uniform sampler2D banks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shade : source_color = vec3(0.075, 0.105, 0.15);
uniform vec3 light : source_color = vec3(0.84, 0.87, 0.9);
// Position sur la carte, puis part de l'ouverture déjà faite.
uniform vec3 ships[MOST_SHIPS];
uniform int ship_count = 0;
uniform float ship_height = 11.0;
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;
instance uniform float seed = 0.0;
// Où tombe l'éclair, en part du rayon.
instance uniform vec2 strike = vec2(0.0);

varying vec2 place;
varying vec2 below;
varying float distance_view;

vec2 towards_camera() {
	return vec2(-view_turn.y, view_turn.x) * LEAN;
}

void vertex() {
	place = VERTEX.xz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Point de la mer que ce nuage cache.
	below = world.xz - towards_camera() * world.y;
	// La caméra est orthographique : l'échelle de projection donne le zoom.
	distance_view = smoothstep(32.0, 100.0, 2.0 / abs(PROJECTION_MATRIX[1][1]));
}

// Distance à la coque et à ses mâts, qui montent à l'écran.
float gap_to(vec2 ship) {
	vec2 masts = -towards_camera() * ship_height;
	float along = clamp(dot(below - ship, masts) / dot(masts, masts), 0.0, 1.0);
	return length(below - ship - masts * along);
}

void fragment() {
	float angle = sin(seed * 2.4) * 0.42;
	vec2 at = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * unbent(place);
	vec2 wind = vec2(0.78, -0.62);
	// Un souffle large seulement : un bruit fin déchirerait les contours.
	vec2 flow = textureLod(noise, at * 0.35 + seed + wind * TIME * 0.011, 4.0).rg - 0.5;
	vec2 drift = wind * sin(TIME * 0.18 + seed) * 0.075;
	vec4 high = texture(banks, (at - drift + flow * 0.05) * 0.5 + 0.5);
	vec4 low = texture(banks, (at + drift * 1.35 - flow.yx * 0.07) * 0.5 + 0.5);

	float upper = high.r * 0.93;
	float lower = low.b * 0.76;
	float cover = upper + lower * (1.0 - upper);
	vec3 upper_color = mix(shade, light, smoothstep(0.3, 0.86, high.g));
	vec3 lower_color = mix(shade * 0.73, light * 0.6, smoothstep(0.38, 0.87, low.a));
	vec3 color = (upper_color * upper + lower_color * lower * (1.0 - upper)) / max(cover, 0.001);
	color += vec3(0.32, 0.43, 0.65) * flash * smoothstep(0.55, 0.0, length(place - strike)) * 0.9;

	for (int i = 0; i < ship_count; i++) {
		cover *= mix(1.0, smoothstep(3.5, 12.0, gap_to(ships[i].xy)), ships[i].z * 0.92);
	}
	// Le bord du plan reste invisible même quand le vent pousse une volute.
	float edge = 1.0 - smoothstep(0.9, 1.0, max(abs(place.x), abs(place.y)));
	ALBEDO = color;
	ALPHA = cover * edge * distance_view * strength;
}

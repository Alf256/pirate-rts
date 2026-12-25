shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Écume au ras de l'eau : un liseré autour de la coque, et un sillage en V qui
// suit la courbe du navire.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.97, 0.9);
// Le navire est à l'origine et avance vers +X.
uniform float bow = 4.4;
uniform float stern = -4.5;
uniform float half_width = 1.4;
uniform float reach = 26.0;
// 0 à l'arrêt, 1 à pleine vitesse.
instance uniform float speed = 0.0;
// Courbure du chemin parcouru : positive quand le navire tourne à droite.
instance uniform float bend = 0.0;

varying vec2 place;
varying vec2 world;

void vertex() {
	place = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float grain = texture(noise, world * 0.045 + vec2(TIME * 0.01, 0.0)).r;
	float detail = texture(noise, world * 0.02 - vec2(0.0, TIME * 0.012)).b;
	// Même dentelle d'écume et mêmes bulles que les vagues et les gerbes marines.
	vec3 foam_grain = texture(foam_map, world * 0.19 + vec2(TIME * 0.027, -TIME * 0.019)).rgb;
	float foam_lace = texture(foam_map, world.yx * 0.42 - vec2(TIME * 0.013, TIME * 0.028)).r;
	float foam_web = max(foam_grain.r, foam_lace * 0.72) * 0.76 + foam_grain.g * 0.31;

	// Liseré : distance à une coque pointue à l'avant.
	float along = clamp((place.x - stern) / (bow - stern), 0.0, 1.0);
	float width = half_width * (1.0 - pow(max(along - 0.45, 0.0) / 0.55, 2.4));
	float beside = length(vec2(
		max(max(stern - place.x, place.x - bow), 0.0), max(abs(place.y) - width, 0.0)
	));
	float lapping = texture(noise, place * 0.11 + vec2(TIME * 0.018, TIME * 0.011)).r
		+ texture(noise, place * 0.27 - vec2(TIME * 0.022, 0.0)).b;
	float near = 1.0 - smoothstep(0.0, 0.45 + 0.35 * speed, beside);
	float rim = smoothstep(0.55, 1.15, near * (0.95 + 0.25 * speed) + (lapping - 1.0) * 0.9) * step(0.001, near);

	// Sillage : deux bras qui s'écartent et un fond d'écume entre eux.
	float behind = max(bow - place.x, 0.0);
	float past_stern = max(stern - place.x, 0.0);
	float side = abs(place.y - bend * past_stern * past_stern * 0.5);
	float fade = (1.0 - smoothstep(0.25, 1.0, behind / (reach * max(speed, 0.05))));
	float spread = 0.55 + behind * 0.17;
	float thickness = 0.2 + behind * 0.018;
	float arms = 1.0 - smoothstep(thickness * 0.4, thickness, abs(side - spread) + (grain - 0.5) * 0.8);
	float trail = (1.0 - smoothstep(0.3, 1.2 + past_stern * 0.05, side)) * step(0.01, past_stern);
	// L'écume se déchire en s'éloignant : la mer se voit au travers.
	float wash = max(arms, trail * 0.5) * fade * smoothstep(0.42, 0.62, detail + fade * 0.25);
	wash *= smoothstep(0.02, 0.2, speed) * smoothstep(0.0, 0.8, behind);

	// La dentelle se forme derrière la coque, puis se dissout. Les valeurs
	// speed/bend/reach et le liseré des navires à l'arrêt restent inchangés.
	float foam_mask = smoothstep(0.3, 0.75, foam_web + wash * 0.26);
	float fading_foam = mix(0.12, 1.0, foam_mask);
	ALBEDO = color * (0.88 + 0.12 * foam_grain.g);
	ALPHA = clamp(max(rim * (0.5 + 0.25 * speed) * mix(0.70, 1.0, foam_mask), wash * 0.62 * fading_foam), 0.0, 1.0);
}

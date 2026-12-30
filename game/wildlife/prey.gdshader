shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
// Une bête abattue : elle tombe, on la dépèce, on l'emporte. La peau se retire de la croupe à la
// tête, qui la garde comme les pieds. Même chair que la baleine dépecée, sans une goutte de sang.

uniform sampler2D skin : source_color, filter_nearest;
// Un animal sculpté n'a pas d'image : chaque sommet porte sa couleur.
uniform bool is_tinted = false;
// Du modèle aux mesures du cerf, sur lequel ces motifs sont réglés.
uniform vec3 fit_scale = vec3(1.0);
uniform vec3 fit_shift = vec3(0.0);
// Où commence la tête, dans ces mesures. Celle du cerf est plus haut que son dos.
uniform float head = 9.0;
// Part dépecée, de 0 à 1.
instance uniform float flay : hint_range(0.0, 1.0) = 0.0;
// Les pattes se rapprochent quand on l'emporte.
instance uniform float slack : hint_range(0.0, 1.0) = 0.0;
varying vec3 spot;

// Au-dessus de 0, la peau est partie.
float bared(vec3 p) {
	float wave = 0.10 * sin(p.y * 7.0 + p.z * 4.0) + 0.05 * sin(p.y * 17.0 - p.z * 9.0);
	float along = (p.x + 0.45 * max(p.y - 1.9, 0.0) + 1.25) / 2.75;
	float within = min(2.42 + wave * 0.6 - p.y, p.y - 0.42 - wave * 0.4);
	within = min(within, head + wave * 0.6 - p.x);
	return min(flay * 1.12 - 0.05 - along - wave * 0.35, within) * step(0.001, flay);
}

void vertex() {
	spot = VERTEX * fit_scale + fit_shift;
	// Sous la peau, la bête est un peu plus maigre.
	VERTEX -= NORMAL * 0.045 / fit_scale * smoothstep(0.0, 0.05, bared(spot));
	float leg = max(1.2 - spot.y, 0.0);
	VERTEX.x -= sign(spot.x) * leg * 0.28 * slack / fit_scale.x;
	// La tête pend.
	VERTEX.y -= slack * 0.8 * max(spot.x - 0.9, 0.0) * smoothstep(0.8, 1.2, spot.y) / fit_scale.y;
}

void fragment() {
	ALBEDO = is_tinted ? COLOR.rgb : texture(skin, UV).rgb;
	if (flay > 0.0) {
		float edge = bared(spot);
		float ribs = smoothstep(-0.55, -0.2, spot.x) * (1.0 - smoothstep(0.45, 0.75, spot.x))
				* smoothstep(1.0, 1.15, spot.y) * (1.0 - smoothstep(1.72, 1.85, spot.y));
		float fiber = 0.5 + 0.5 * sin(spot.y * 24.0 + sin(spot.x * 4.0) * 2.2 + spot.z * 9.0);
		vec3 flesh = mix(vec3(0.42, 0.13, 0.10), vec3(0.72, 0.40, 0.30), 0.02 + fiber * 0.36);
		float rib = smoothstep(0.45, 0.8, sin(spot.x * 34.0 + (spot.y - 1.4) * 5.0));
		flesh = mix(flesh, vec3(0.86, 0.72, 0.58), ribs * rib * 0.75);
		float fat = smoothstep(0.35, 0.75, sin(spot.x * 5.3 + 1.0) * sin(spot.y * 6.1 + spot.z * 5.0));
		flesh = mix(flesh, vec3(0.84, 0.70, 0.56), fat * 0.45);
		ALBEDO = mix(ALBEDO, flesh, smoothstep(-0.004, 0.004, edge));
		ALBEDO = mix(ALBEDO, vec3(0.88, 0.78, 0.62), 1.0 - smoothstep(0.018, 0.034, abs(edge)));
	}
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
}

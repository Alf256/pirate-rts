shader_type spatial;
stencil_mode write, compare_always, 3;
// Une bête sculptée, peinte sommet par sommet. +X est l'avant.
uniform sampler2D skin : source_color, filter_nearest;
uniform bool has_skin = false;
instance uniform float pace = 0.0;
instance uniform float stride = 0.0;
instance uniform float graze = 0.0;
instance uniform float leg_height = 0.5;
instance uniform float neck = 0.35;
// Part dépecée, de la croupe à la tête. La tête et les pieds gardent leur peau.
instance uniform float flay = 0.0;
varying vec3 spot;
float bared(vec3 p) {
	float wave = 0.10 * sin(p.y * 7.0 + p.z * 4.0) + 0.05 * sin(p.y * 17.0 - p.z * 9.0);
	float along = (p.x + 0.45 * max(p.y - 1.9, 0.0) + 1.25) / 2.75;
	return min(flay * 1.12 - 0.05 - along - wave * 0.35, min(2.42 + wave * 0.6 - p.y, p.y - 0.42 - wave * 0.4)) * step(0.001, flay);
}
void vertex() {
	spot = VERTEX;
	// Sous la peau, la bête est un peu plus maigre.
	VERTEX -= NORMAL * 0.045 * smoothstep(0.0, 0.05, bared(spot));
	float leg = max(leg_height - VERTEX.y, 0.0);
	float diagonal = sign(VERTEX.x) * sign(VERTEX.z);
	VERTEX.x += sin(stride) * diagonal * 0.55 * pace * leg;
	VERTEX.y += max(cos(stride) * diagonal, 0.0) * 0.18 * pace * leg * step(0.02, leg);
	VERTEX.y += abs(sin(stride)) * 0.03 * pace;
	// La tête descend brouter.
	float ahead = max(VERTEX.x - neck, 0.0);
	float dip = graze * smoothstep(leg_height * 0.7, leg_height, VERTEX.y);
	VERTEX.y -= dip * ahead * 1.6;
	VERTEX.x -= dip * ahead * 0.25;
	COLOR.rgb = COLOR.rgb;
}
void fragment() {
	ALBEDO = has_skin ? texture(skin, UV).rgb : COLOR.rgb;
	if (has_skin && flay > 0.0) {
		float edge = bared(spot);
		// Le même rendu que la baleine dépecée : chair rosée, fibres, reste de graisse claire.
		float ribs = smoothstep(-0.55, -0.2, spot.x) * (1.0 - smoothstep(0.45, 0.75, spot.x)) * smoothstep(1.0, 1.15, spot.y) * (1.0 - smoothstep(1.72, 1.85, spot.y));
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

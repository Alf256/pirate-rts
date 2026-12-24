shader_type spatial;
// Eau turquoise près des côtes, sombre au large, écume qui avance sur les plages.

uniform sampler2D shore : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D waves : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Origine et taille, sur la carte, de l'image des côtes.
uniform vec4 shore_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float shore_reach = 45.0;
uniform float shore_cell = 4.0;
uniform vec3 deep : source_color;
uniform vec3 middle : source_color;
uniform vec3 shallow : source_color;
uniform vec3 foam : source_color;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 broad = texture(noise, place * 0.0035 + TIME * 0.0006).rgb;
	vec3 fine = texture(noise, place * 0.03 + vec2(TIME * 0.006, -TIME * 0.004)).rgb;
	// Les points de la grille sont au centre des pixels.
	vec2 at = (place - shore_area.xy + shore_cell * 0.5) / shore_area.zw;
	float away = texture(shore, at).r * shore_reach;

	float depth = away + (broad.g - 0.5) * 9.0 * smoothstep(3.0, 14.0, away);
	vec3 color = mix(shallow, middle, smoothstep(2.0, 13.0, depth));
	color = mix(color, deep, smoothstep(10.0, 30.0, depth));
	// Variation douce de l'eau au large et bancs de sable sous les hauts-fonds.
	float shelf = 1.0 - smoothstep(2.0, 11.0, depth);
	color *= (0.87 + 0.26 * broad.r) * mix(1.0, 0.92 + 0.15 * fine.g, shelf);

	// Deux lignes d'écume : une au bord, une vague qui s'approche et s'efface.
	float edge = away + (fine.r - 0.5) * 2.6;
	float cycle = fract(TIME * 0.09 + broad.b * 2.0);
	float coming = mix(7.5, 0.8, cycle);
	// Le ressac lui-même est dessiné sur la plage, par le sol.
	float line = (1.0 - smoothstep(0.2, 1.6, edge)) * smoothstep(0.35, 0.65, fine.b) * 0.8;
	line = max(line, (1.0 - smoothstep(0.1, 0.65, abs(edge - coming))) * sin(cycle * PI) * 0.75);
	line = clamp(line * (0.55 + 0.9 * fine.b), 0.0, 1.0);
	// Vue de près, l'écume se déchire en dentelle ; de loin, ce grain s'efface.
	float lace = texture(noise, place * 0.13 + vec2(TIME * 0.011, TIME * 0.008)).r * 0.55
		+ texture(noise, place * 0.37 - vec2(TIME * 0.013, TIME * 0.009)).g * 0.45;
	line = smoothstep(0.12, 1.15, line * 1.3 + (lace - 0.5) * 2.4 * smoothstep(0.0, 0.35, line));

	// Terre au-delà de la carte, sans relief : une forêt sombre.
	bool is_outside = any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)));
	if (is_outside && away <= 0.0) {
		color = vec3(0.13, 0.17, 0.06) * (0.6 + 0.8 * fine.g);
		line = 0.0;
	}

	ALBEDO = mix(color, foam, line);
	ROUGHNESS = mix(0.29 + 0.12 * broad.b + 0.07 * shelf, 0.88, line);
	SPECULAR = 0.5;
	vec2 far_wave = texture(waves, place * 0.011 + vec2(TIME * 0.008, TIME * 0.003)).xy;
	vec2 near_wave = texture(waves, place.yx * 0.027 - vec2(TIME * 0.011, TIME * 0.006)).xy;
	vec2 ripple = texture(waves, place * 0.12 + vec2(-TIME * 0.02, TIME * 0.026)).xy - 0.5;
	vec2 tilt = (far_wave + near_wave - 1.0) * 0.40 + ripple * 0.20;
	tilt *= mix(1.0, 0.65, shelf);
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
}

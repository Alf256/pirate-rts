shader_type spatial;
stencil_mode write, compare_always, 2;
// Mer des Caraïbes : lagons turquoise, large bleu clair, houle douce. Les vagues sont une
// boucle d'images calculées d'avance, relue à trois tailles pour qu'on ne la voie pas se répéter.

// Mêmes valeurs que tools/models/sea_textures.py.
const float FRAMES = 32.0;
const float LOOP = 8.0;
const float TILE = 72.0;
const float SLOPE = 3.125;
const float STILL = 0.455;

uniform sampler2D shore : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Rouge et vert : pente. Bleu : hauteur. Transparence : écume des crêtes.
uniform sampler2DArray waves : filter_linear_mipmap_anisotropic, repeat_enable;
// Rouge : dentelle d'écume. Vert : bulles. Bleu : lumière au fond de l'eau.
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Origine et taille, sur la carte, de l'image des côtes.
uniform vec4 shore_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float shore_reach = 45.0;
uniform float shore_cell = 4.0;
uniform vec3 deep : source_color;
uniform vec3 middle : source_color;
uniform vec3 shallow : source_color;
uniform vec3 crest : source_color;
uniform vec3 foam : source_color;

global uniform float night;
// Éclat de la lune, selon sa phase.
global uniform float moon_light;
// Droite de l'écran sur la carte. Voir MatchCamera.
global uniform vec4 view_turn;
// Vers le soleil ou la lune. Voir DayLight.
global uniform vec3 sun_way;

varying vec2 place;

// Face au soleil, toute la mer lui servirait de miroir et blanchirait. La vue du nord garde
// son éclat.
float glare_kept(vec3 viewer) {
	float mirror = smoothstep(0.8, 0.95, normalize(viewer + sun_way).y);
	float turned = smoothstep(0.02, 0.3, 1.0 - dot(view_turn.xy, vec2(0.70710678, -0.70710678)));
	return 1.0 - 0.9 * mirror * turned;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Pente, hauteur et écume d'une houle `size` fois plus grande que l'image, tournée de `turn`.
vec4 swell(vec2 point, float size, float turn, float time) {
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 at = spin * point / (TILE * size);
	float frame = fract(time / LOOP) * FRAMES;
	vec4 wave = mix(
		texture(waves, vec3(at, floor(frame))),
		texture(waves, vec3(at, mod(floor(frame) + 1.0, FRAMES))),
		fract(frame)
	);
	return vec4((wave.xy - 0.5) * SLOPE * spin, (wave.z - STILL) * 7.0, wave.w);
}

void fragment() {
	vec3 broad = texture(noise, place * 0.0035 + TIME * 0.0006).rgb;
	vec3 fine = texture(noise, place * 0.03 + vec2(TIME * 0.006, -TIME * 0.004)).rgb;
	// Les points de la grille sont au centre des pixels.
	vec2 at = (place - shore_area.xy + shore_cell * 0.5) / shore_area.zw;
	float away = texture(shore, at).r * shore_reach;

	// La houle s'apaise sur les hauts-fonds, et varie d'un coin de mer à l'autre.
	float open = mix(0.2, 0.62, smoothstep(5.0, 38.0, away)) * mix(0.75, 1.2, broad.r);
	vec4 main_swell = swell(place, 1.0, 0.0, TIME);
	vec4 cross_swell = swell(place + 31.0, 0.43, 0.9, TIME * 1.5);
	vec4 ground_swell = swell(place - 17.0, 2.7, -0.45, TIME * 0.62);
	float height = (main_swell.z * 0.6 + cross_swell.z * 0.22 + ground_swell.z * 0.42) * open;
	vec2 slope = (main_swell.xy * 0.6 + cross_swell.xy * 0.42 + ground_swell.xy * 0.25) * open;

	// Le fond se voit : sable clair, rides, puis récifs de corail, et l'eau l'absorbe peu à peu.
	vec3 mid = texture(noise, place * 0.0125).rgb;
	float depth = max(away + (broad.g - 0.5) * 16.0 * smoothstep(3.0, 16.0, away) + (mid.g - 0.5) * 5.0 * smoothstep(3.0, 14.0, away), 0.0);
	vec2 bent = place + slope * 0.8;
	vec3 bed_grain = texture(noise, bent * 0.05).rgb;
	vec3 bed_fine = texture(noise, bent * 0.17).rgb;
	vec3 bed = vec3(0.50, 0.44, 0.25) * (0.88 + 0.24 * bed_grain.r);
	float reef = texture(noise, bent * 0.0075 + 0.21).g * 0.62 + bed_grain.g * 0.28 + bed_fine.b * 0.10;
	reef = smoothstep(0.50, 0.56, reef) * smoothstep(4.0, 9.0, depth) * (1.0 - smoothstep(30.0, 42.0, depth));
	vec3 coral = mix(vec3(0.05, 0.13, 0.09), vec3(0.26, 0.17, 0.10), smoothstep(0.35, 0.7, bed_fine.r));
	coral = mix(coral, vec3(0.34, 0.16, 0.24), smoothstep(0.62, 0.78, bed_fine.g) * 0.7);
	bed = mix(bed, coral, reef * 0.85);
	float fathoms = 0.04 + pow(depth / 45.0, 0.8) * 3.0;
	vec3 kept = exp(-fathoms * vec3(5.2, 0.95, 0.85));
	vec3 water = mix(vec3(0.012, 0.36, 0.34), vec3(0.003, 0.23, 0.36), smoothstep(6.0, 26.0, depth));
	water = mix(water, vec3(0.002, 0.095, 0.24), smoothstep(22.0, 45.0, depth));
	vec3 color = bed * kept + water * (1.0 - exp(-fathoms * 2.6));
	color *= mix(vec3(1.0), vec3(0.42, 0.62, 0.66), reef * exp(-depth / 30.0));
	color *= 0.95 + 0.1 * broad.r;
	color *= 1.0 + clamp(height, -1.2, 1.0) * 0.11;
	color = mix(color, color * vec3(1.5, 1.22, 1.15) + vec3(0.0, 0.03, 0.03), smoothstep(0.15, 1.3, height + slope.x * 0.35) * 0.45);
	// Reflets mouvants sur les fonds clairs.
	float shine = min(
		texture(foam_map, place * 0.043 + slope * 0.05 + vec2(TIME * 0.011, TIME * 0.006)).b,
		texture(foam_map, place * 0.057 - slope * 0.05 - vec2(TIME * 0.008, TIME * 0.012)).b
	);
	color += vec3(0.75, 0.85, 0.6) * smoothstep(0.2, 0.9, shine) * mix(0.24, 0.0, smoothstep(3.0, 24.0, depth));

	// Moutons : l'écume naît sur la crête qui casse, puis se déchire derrière elle.
	vec2 torn = place + slope * 0.7;
	float lace = texture(foam_map, torn * 0.07 + vec2(TIME * 0.004, 0.0)).r;
	float lace_near = texture(foam_map, torn.yx * 0.19 - vec2(0.0, TIME * 0.006)).r;
	float bubbles = texture(foam_map, torn * 0.16).g;
	float web = max(lace, lace_near * 0.8) * 0.75 + bubbles * 0.35;
	float breaking = max(main_swell.w * smoothstep(-0.1, 0.9, height), cross_swell.w * 0.55 * smoothstep(0.1, 1.0, height));
	// Rares : la mer est belle.
	breaking *= open * 1.05 * smoothstep(0.42, 0.7, broad.b * 0.6 + broad.g * 0.4 + 0.08);
	float line = smoothstep(0.5, 0.8, breaking + (web - 0.5) * 0.7);
	line = max(line, smoothstep(0.75, 1.25, breaking * 1.1 + web * 0.75) * 0.45);

	// Vaguelettes qui roulent vers la plage : un fin liseré, une traîne de dentelle derrière.
	// Chaque rouleau ne couvre qu'un morceau de côte.
	float bend = texture(noise, place * 0.009).r - 0.5;
	float edge = away + bend * 5.0 + (fine.r - 0.5) * 0.9 + height * 0.25;
	float surf = 0.0;
	for (int i = 0; i < 2; i++) {
		float cycle = fract(TIME * 0.11 + broad.r * 1.5 + float(i) * 0.5);
		float coming = mix(12.0, 0.6, cycle);
		float behind = edge - coming;
		float patches = texture(noise, place * 0.0065 + float(i) * 0.37 + floor(TIME * 0.11 + broad.r * 1.5 + float(i) * 0.5) * 0.21).g;
		float strength = smoothstep(0.05, 0.5, cycle) * (1.0 - smoothstep(0.86, 1.0, cycle));
		strength *= smoothstep(0.42, 0.56, patches);
		float front = smoothstep(-0.2, 0.05, behind) * (1.0 - smoothstep(0.08, 0.28 + 0.3 * cycle, behind));
		float trail = step(0.0, behind) * exp(-behind / (0.6 + 1.6 * cycle)) * smoothstep(0.5, 0.9, web);
		surf = max(surf, max(front * smoothstep(0.35, 0.75, web + cycle * 0.25) * 0.85, trail * 0.6) * strength);
		// Le flanc de la vague, juste devant l'écume, prend l'ombre.
		color *= 1.0 - 0.1 * strength * smoothstep(-1.6, -0.3, behind) * (1.0 - smoothstep(-0.3, 0.1, behind));
	}
	// La houle du large casse sur le bord du récif.
	float rim = depth - 27.0 + (fine.g - 0.5) * 5.0;
	float roller = exp(-rim * rim * 0.35) * smoothstep(0.5, 0.62, mid.r) * smoothstep(0.38, 0.75, web + height * 0.25);
	surf = max(surf, roller * 0.15);
	// Le ressac lui-même est dessiné sur la plage, par le sol.
	surf = max(surf, (1.0 - smoothstep(0.2, 1.7, away + (fine.r - 0.5) * 2.4)) * smoothstep(0.4, 0.85, web + fine.b * 0.3));
	line = clamp(max(line, surf), 0.0, 1.0);

	// Terre au-delà de la carte, sans relief : une forêt sombre.
	bool is_outside = any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)));
	if (is_outside && away <= 0.0) {
		color = vec3(0.13, 0.17, 0.06) * (0.6 + 0.8 * fine.g);
		line = 0.0;
		slope = vec2(0.0);
	}

	ALBEDO = mix(color, foam * (0.86 + 0.2 * bubbles), line * 0.94);
	// La nuit, l'écume luit, comme le plancton des mers chaudes.
	EMISSION = vec3(0.02, 0.5, 0.52) * line * night * 0.5;
	// Paillettes de soleil, par bancs.
	float spark = texture(ripples, place * 0.37 + vec2(TIME * 0.05, -TIME * 0.03)).x * texture(ripples, place.yx * 0.29 - vec2(TIME * 0.04, TIME * 0.02)).y;
	float bank = smoothstep(0.5, 0.75, texture(noise, place * 0.008 + 0.3).r);
	EMISSION += vec3(1.0, 0.93, 0.76) * smoothstep(0.40, 0.45, spark) * mix(0.12, 1.0, bank) * (1.0 - night) * 0.8;
	// Plus la lune est claire, plus l'eau reste sombre autour de son reflet : c'est encore la nuit.
	ALBEDO *= mix(vec3(1.0), vec3(0.9, 0.8, 0.55) * (1.0 - 0.55 * moon_light), night);
	ROUGHNESS = mix(0.24, 0.9, line);
	SPECULAR = 0.5 * glare_kept(INV_VIEW_MATRIX[2].xyz);
	vec2 ripple = texture(ripples, place * 0.12 + vec2(-TIME * 0.02, TIME * 0.026)).xy - 0.5;
	ripple += texture(ripples, place.yx * 0.31 + vec2(TIME * 0.05, -TIME * 0.041)).xy - 0.5;
	vec2 tilt = slope * 0.55 + vec2(-ripple.x, ripple.y) * 0.34;
	NORMAL = normalize((VIEW_MATRIX * vec4(-tilt.x, 1.0, -tilt.y, 0.0)).xyz);
}

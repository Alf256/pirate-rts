shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
// Le blé vivant. COLOR : la teinte mûre ; alpha 0,75 pour un épi. UV.x : la distance que les
// faucheurs parcourent avant de couper ce pied. UV2.x : la hauteur dans le plant.
uniform float clock = 0.0;
uniform float growth = 1.0;    // de la pousse au plant entier
uniform float ripeness = 1.0;  // du vert à l'or
uniform float mown = -1.0;     // distance fauchée
uniform vec2 mow_way = vec2(1.0, 0.0);
uniform vec4 walkers[8];       // place sur la carte, et portée
varying vec3 paint;
varying float glow;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float noise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	float foot = MODEL_MATRIX[3].y;
	// Chaque pied sort de terre à son heure et grandit depuis sa place ; l'épi vient en dernier.
	vec3 root = (MODEL_MATRIX * vec4(UV.y, 0.0, UV2.y, 1.0)).xyz;
	float hour = hash(floor(root.xz * 9.0)) * 0.12 + noise2(root.xz * 0.6) * 0.14;
	float age = clamp((growth - hour) / 0.74, 0.0, 1.0);
	bool is_ear = COLOR.a > 0.5 && COLOR.a < 0.9;
	float ear = is_ear ? smoothstep(0.62, 0.95, age) : 1.0;
	float size = age * 0.55 + smoothstep(0.0, 1.0, age) * 0.45;
	VERTEX.xz = mix(root.xz, VERTEX.xz, pow(size, 0.6) * mix(0.55, 1.0, ear));
	vec2 place = VERTEX.xz;
	float tall = UV2.x;
	// Une petite brise : chaque plant se balance sur place, à son rythme, à droite puis à gauche.
	// Les voisins ne vont pas ensemble, donc rien ne traverse le champ comme une vague.
	vec2 way = normalize(vec2(0.7, -0.7));
	float self = hash(vec2(floor(UV.x * 40.0) * 0.37, floor(UV.x * 40.0) * 0.11 + 3.0));
	float rhythm = mix(1.5, 2.1, self);
	float swing = sin(clock * rhythm + self * TAU + noise2(place * 0.5) * 3.0);
	// Le souffle va et vient par endroits, lentement : un coin s'anime, un autre se repose.
	float breath = mix(0.4, 1.0, smoothstep(0.35, 0.7, noise2(place * 0.22 + vec2(0.0, clock * 0.10))));
	float lean = swing * 0.14 * breath + 0.02 * sin(clock * 3.4 + self * 40.0) * breath;
	float reach = tall * tall * 1.9;
	float height = VERTEX.y - foot;
	vec2 push = way * lean * reach * 0.62;
	// Les paysans écartent les épis en passant.
	for (int i = 0; i < 8; i++) {
		vec2 away = place - walkers[i].xy;
		float d = length(away);
		push += away / max(d, 0.05) * (1.0 - smoothstep(0.0, max(walkers[i].z, 0.001), d)) * tall * 0.75;
	}
	height *= size * mix(0.8, 1.0, ear);
	tall *= mix(0.45, 1.0, size);
	// Un épi couché descend un peu : la tige garde sa longueur.
	float bent = length(push);
	height -= bent * bent * 0.55;
	VERTEX.xz += push * size;
	// La faux passe : la tige bascule, puis ne laisse que le chaume.
	float cut = smoothstep(0.0, 0.42, mown - UV.x);
	bool is_head = COLOR.a > 0.5 && COLOR.a < 0.9;
	if (cut > 0.0) {
		float turn = cut * 1.45;
		float stray = (hash(vec2(UV.x * 7.0, floor(UV.x * 31.0))) - 0.5) * 1.5;
		vec2 fall = vec2(-mow_way.y, mow_way.x) * cos(stray) + mow_way * sin(stray);
		VERTEX.xz += fall * height * sin(turn);
		height *= cos(turn);
		float gone = smoothstep(0.42, 1.15, mown - UV.x);
		height -= gone * (is_head ? 0.5 : 0.0);
		if (!is_head) { VERTEX.xz = mix(VERTEX.xz, place, gone); height = mix(height, min(tall, 0.13), gone); }
	}
	VERTEX.y = foot + height;
	// Le champ ne dore pas d'un coup : cela gagne par plaques, l'épi avant la tige.
	float patchy = noise2(place * 0.55 + 3.0) * 0.55 + (1.0 - clamp(tall * 1.5, 0.0, 1.0)) * 0.2;
	float gold = smoothstep(patchy * 0.5, patchy * 0.5 + 0.66, ripeness * 1.06);
	vec3 green = mix(vec3(0.035, 0.12, 0.012), vec3(0.17, 0.36, 0.045), clamp(tall * 1.6, 0.0, 1.0)) * mix(0.85, 1.15, hash(floor(place * 5.0)));
	vec3 lime = vec3(0.42, 0.46, 0.08) * mix(0.5, 1.0, clamp(tall * 1.6, 0.0, 1.0));
	paint = gold < 0.5 ? mix(green, lime, gold * 2.0) : mix(lime, COLOR.rgb, gold * 2.0 - 1.0);
	paint *= 1.0 - 0.28 * cut;
	glow = mix(0.6, 1.08, smoothstep(0.0, 0.55, tall)) ;
}
void fragment() {
	ALBEDO = paint * glow;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	BACKLIGHT = paint * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

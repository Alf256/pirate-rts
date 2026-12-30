shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
#include "res://game/storms/wind.gdshaderinc"
// Le maïs et le blé, en vraie géométrie (`FieldPlants`). COLOR : la teinte mûre ; alpha 0,75 pour
// un épi. UV2.x : la hauteur dans le plant. INSTANCE_CUSTOM : le moment où l'on coupe ce pied,
// son hasard, puis son éclat.
uniform bool is_wheat = false;
uniform bool is_sheaf = false;
uniform float growth = 0.0;  // de la terre nue au plant entier ; ce qui reste d'une gerbe
uniform float gold = 0.0;    // du vert à l'or
uniform float reaped = 0.0;  // part récoltée
uniform vec4 walkers[8];     // place sur la carte, et portée
varying vec3 paint;
varying float glow;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y
	);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 grown = VERTEX - root;
	float self = INSTANCE_CUSTOM.y;
	float tall = UV2.x;
	bool is_ear = COLOR.a > 0.5 && COLOR.a < 0.9;
	if (is_sheaf) {
		grown *= smoothstep(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x + 0.04, reaped) * growth;
		VERTEX = root + grown;
		paint = COLOR.rgb;
		glow = 1.0;
	} else {
		// Chaque pied sort de terre à son heure et grandit depuis sa place ; l'épi vient en dernier.
		float age = clamp((growth - self * 0.14 - noise2(root.xz * 0.6) * 0.1) / 0.76, 0.0, 1.0);
		float size = age * 0.5 + smoothstep(0.0, 1.0, age) * 0.5;
		float ear = is_ear ? smoothstep(is_wheat ? 0.62 : 0.72, 0.95, age) : 1.0;
		grown.xz *= pow(size, 0.7) * mix(is_wheat ? 0.55 : 0.0, 1.0, ear);
		grown.y *= size * mix(is_wheat ? 0.8 : 1.0, 1.0, ear);
		tall *= size;
		// Une petite brise : chaque plant se balance sur place, à son rythme. Les voisins ne vont
		// pas ensemble, donc rien ne traverse le champ comme une vague.
		float swing = sin(TIME * mix(1.5, 2.1, self) + self * TAU + noise2(root.xz * 0.5) * 3.0);
		float breath = mix(0.4, 1.0, smoothstep(0.35, 0.7, noise2(root.xz * 0.22 + vec2(0.0, TIME * 0.1))));
		float lean = (swing * 0.14 + 0.02 * sin(TIME * 3.4 + self * 40.0)) * breath;
		vec2 push = vec2(0.7071, -0.7071) * lean * tall * tall * (is_wheat ? 1.18 : 0.6);
		// Une tempête les couche dans le sens où elle avance.
		vec3 gale = gale_at(root.xz);
		push += gale.xy * gale.z * tall * (0.5 + 0.12 * sin(TIME * 5.0 + self * TAU));
		// Les paysans les écartent en passant.
		for (int i = 0; i < 8; i++) {
			vec2 away = root.xz - walkers[i].xy;
			float far = length(away);
			push += away / max(far, 0.05) * (1.0 - smoothstep(0.0, max(walkers[i].z, 0.001), far)) * tall * 0.6;
		}
		grown.xz += push;
		grown.y -= dot(push, push) * 0.55;
		// La récolte passe : le plant bascule, puis il ne reste qu'un chaume, puis la terre nue.
		float since = (reaped - INSTANCE_CUSTOM.x) * 60.0;
		float cut = reaped > 0.0 ? smoothstep(0.0, 1.0, since) : 0.0;
		if (cut > 0.0) {
			float turn = cut * 1.45;
			float height = grown.y;
			float gone = smoothstep(1.0, 3.0, since);
			grown.xz += vec2(cos(self * TAU), sin(self * TAU)) * height * sin(turn) * (is_wheat ? 1.0 : 0.7);
			grown.y = height * cos(turn);
			grown = mix(grown, vec3(0.0, is_ear ? -0.3 : min(UV2.x, 0.11), 0.0), gone);
			grown.y -= 0.14 * max(smoothstep(6.0, 22.0, since), smoothstep(0.94, 1.0, reaped));
		}
		VERTEX = root + grown;
		if (is_wheat) {
			// Il ne dore pas d'un coup : cela gagne par plaques, l'épi avant la tige.
			float shade = clamp(UV2.x * 1.6, 0.0, 1.0);
			float patchy = (noise2(root.xz * 0.55 + 3.0) * 0.55 + (1.0 - clamp(UV2.x * 1.5, 0.0, 1.0)) * 0.2) * 0.5;
			float ripe = smoothstep(patchy, patchy + 0.66, gold * 1.06);
			vec3 green = mix(vec3(0.035, 0.12, 0.012), vec3(0.17, 0.36, 0.045), shade) * mix(0.85, 1.15, self);
			vec3 lime = vec3(0.42, 0.46, 0.08) * mix(0.5, 1.0, shade);
			paint = ripe < 0.5 ? mix(green, lime, ripe * 2.0) : mix(lime, COLOR.rgb, ripe * 2.0 - 1.0);
		} else {
			vec3 young = vec3(0.16, 0.42, 0.05) * mix(0.6, 1.15, clamp(UV2.x * 1.4, 0.0, 1.0));
			paint = mix(young, COLOR.rgb, is_ear ? smoothstep(0.8, 1.0, age) : smoothstep(0.35, 0.95, age));
		}
		paint *= (1.0 - 0.28 * cut) * INSTANCE_CUSTOM.z;
		glow = mix(0.6, 1.1, smoothstep(0.0, 0.55, tall + (1.0 - size) * 0.3));
	}
}

void fragment() {
	ALBEDO = paint * glow;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	BACKLIGHT = paint * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

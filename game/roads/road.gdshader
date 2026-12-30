shader_type spatial;
render_mode depth_draw_never;
// Chaussée d'un port : pavés, dalles ou terre battue selon le camp, puis un bas-côté de
// terre tassée mangé par l'herbe. UV.x est la distance au bord, négative sur la chaussée.

const int COBBLES = 0;
const int SLABS = 1;
const int EARTH = 2;
// Unités de carte couvertes par une image de chaque revêtement.
const float TILES[] = { 2.6, 3.0, 5.0 };
// Le revêtement s'arrête sous la bordure.
const float KERB = 0.1;
const vec3 BRIGHTER = vec3(1.16, 1.08, 1.0);

uniform int paving = 0;
// Un sentier : terre plus sombre au milieu, bord net et liseré de terre retournée.
uniform bool is_trail = false;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray pavings : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Rouge et vert : relief. Bleu : rugosité.
uniform sampler2DArray surfaces : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = UV.x;
	float broad = texture(noise, ground.xz * 0.043).r;
	float fine = texture(noise, ground.xz * 0.19).g;
	vec3 place = vec3(ground.xz / TILES[paving], float(paving));
	vec3 earth_place = vec3(ground.xz / TILES[EARTH], float(EARTH));
	vec3 earth = texture(pavings, earth_place).rgb * mix(0.8, 1.2, fine);
	vec3 color = texture(pavings, place).rgb;
	vec3 surface = texture(surfaces, place).rgb;
	float worn = (broad - 0.5) * 0.5 + (fine - 0.5) * 0.35;
	float paved;
	if (is_trail) {
		float ragged = edge + worn * 0.22;
		float middle = smoothstep(-0.04, -0.3, ragged);
		color *= mix(vec3(0.62, 0.52, 0.44), vec3(1.12, 0.98, 0.84), middle);
		color *= mix(0.82, 1.15, fine);
		paved = 1.0 - smoothstep(-0.02, 0.05, ragged);
	} else if (paving == EARTH) {
		// Deux ornières et un bord irrégulier.
		float rut = smoothstep(0.16, 0.0, abs(edge + 0.42 + worn * 0.15));
		color *= mix(vec3(1.18, 1.14, 1.08), vec3(0.82, 0.78, 0.74), rut * 0.8);
		paved = 1.0 - smoothstep(-0.18, 0.12, edge + worn * 0.7);
	} else {
		// La terre remonte dans les joints près du bord.
		float dust = smoothstep(-0.45, 0.0, edge + worn * 0.5);
		color = mix(color, color * earth * 2.2, dust * 0.55);
		color *= mix(0.88, 1.12, fine);
		paved = 1.0 - smoothstep(-KERB, -KERB + 0.06, edge);
	}
	// Pierre claire et chaude : la route se détache de l'herbe.
	color = pow(color, vec3(0.86)) * BRIGHTER;
	ALBEDO = mix(earth * vec3(1.1, 1.12, 1.14), color, paved);
	ROUGHNESS = clamp(mix(0.95, surface.b, paved), 0.55, 1.0);
	SPECULAR = 0.25;
	vec2 slope = (surface.rg * 2.0 - 1.0) * vec2(1.0, -1.0) * paved;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.9);
	// L'herbe grignote le bas-côté.
	float verge = is_trail ? 0.1 : 0.26;
	ALPHA = mix((1.0 - smoothstep(-0.02, verge, edge + worn * (is_trail ? 0.22 : 0.7))) * 0.6, 1.0, paved);
}

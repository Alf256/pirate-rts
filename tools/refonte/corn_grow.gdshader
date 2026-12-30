shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
// Le maïs qui pousse. COLOR : la teinte mûre ; alpha 0,75 pour un épi. UV.x : le numéro du pied.
// UV.y et UV2.y : la place du pied dans le champ, d'où il grandit. UV2.x : la hauteur dans le plant.
uniform float clock = 0.0;
uniform float growth = 1.0;    // de la terre nue au plant mûr
varying vec3 paint;
varying float glow;
void vertex() {
	vec3 foot = (MODEL_MATRIX * vec4(UV.y, 0.0, UV2.y, 1.0)).xyz;
	float self = fract(UV.x * 311.0);
	// Chaque pied sort de terre à son heure.
	float age = clamp((growth - self * 0.22) / 0.78, 0.0, 1.0);
	float tall = mix(0.0, 1.0, smoothstep(0.0, 1.0, age) * 0.6 + age * 0.4);
	float wide = pow(tall, 0.75);
	bool is_head = COLOR.a > 0.5 && COLOR.a < 0.9;
	float ear = is_head ? smoothstep(0.72, 0.95, age) : 1.0;
	vec3 grown = foot + (VERTEX - foot) * vec3(wide, tall, wide);
	// Les feuilles d'une jeune pousse se dressent encore.
	grown.xz = mix(grown.xz, foot.xz, (1.0 - tall) * 0.35);
	if (is_head) grown.xz = mix(foot.xz, grown.xz, ear);
	float swing = sin(clock * mix(1.5, 2.1, self) + self * TAU + sin(foot.x * 0.5) + sin(foot.z * 0.4));
	grown.xz += vec2(0.7, -0.7) * swing * 0.09 * UV2.x * UV2.x * tall;
	VERTEX = grown;
	vec3 young = vec3(0.16, 0.42, 0.05) * mix(0.6, 1.15, clamp(UV2.x * 1.4, 0.0, 1.0));
	paint = mix(young, COLOR.rgb, is_head ? smoothstep(0.8, 1.0, age) : smoothstep(0.35, 0.95, age));
	glow = mix(0.62, 1.12, smoothstep(0.0, 0.55, UV2.x * tall + (1.0 - tall) * 0.4));
}
void fragment() {
	ALBEDO = paint * glow;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	BACKLIGHT = paint * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

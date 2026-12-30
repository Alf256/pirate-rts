shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
// Plants d'un champ en vraie géométrie. COLOR : la teinte, et 0 pour une gerbe, qui n'est là
// qu'après la coupe. UV : le moment de la coupe et ce qui reste du plant. UV2 : le balancement.
#include "res://game/storms/wind.gdshaderinc"
instance uniform float reaped : hint_range(0.0, 1.0) = 0.0;
varying vec3 paint;
varying float glow;
void vertex() {
	float foot = MODEL_MATRIX[3].y;
	vec2 place = VERTEX.xz;
	float age = fract(reaped - UV.x + 1.0);
	float ripe = UV.x > 1.5 ? 1.0 : smoothstep(0.06, 0.62, age);
	float grown = UV.x > 1.5 ? 1.0 : mix(1.0, mix(UV.y, 1.0, ripe), smoothstep(0.0, 0.008, age));
	bool is_sheaf = COLOR.a < 0.5;
	// Les épis partent avec la faux : il ne reste que la paille.
	bool is_head = COLOR.a > 0.5 && COLOR.a < 0.9;
	if (is_head && grown < 0.45) grown = -1.0;
	if (is_sheaf) grown = smoothstep(0.008, 0.012, age) * (1.0 - smoothstep(0.24, 0.26, age));
	VERTEX.y = mix(foot, VERTEX.y, grown);
	// Le vent passe en vagues sur le champ, et éclaire les têtes qu'il couche.
	float wave = sin(dot(place, vec2(0.62, 0.41)) - TIME * 1.5 + 0.8 * sin(place.y * 0.5));
	float gust = 0.5 + 0.5 * wave;
	float flutter = sin(TIME * 3.1 + place.x * 5.0 + place.y * 3.0) * 0.25;
	VERTEX.xz += vec2(0.8, 0.5) * (gust + flutter) * 0.11 * UV2.x * UV2.x * grown;
	paint = COLOR.rgb;
	if (!is_sheaf) paint *= mix(vec3(0.72, 1.12, 0.6), vec3(1.0), ripe);
	glow = mix(0.62, 1.12, smoothstep(0.0, 0.55, UV2.x)) * (1.0 + 0.16 * gust * smoothstep(0.3, 0.6, UV2.x));
	if (is_sheaf) glow = 1.0;
}
void fragment() {
	ALBEDO = paint * glow;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	BACKLIGHT = paint * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

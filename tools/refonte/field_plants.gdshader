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
	// Une petite brise : chaque pied se balance sur place, sans vague à travers le champ.
	float self = fract(UV.x * 311.0);
	float swing = sin(TIME * mix(1.4, 2.0, self) + self * 6.28 + sin(place.x * 0.5) + sin(place.y * 0.4));
	VERTEX.xz += vec2(0.7, -0.7) * swing * 0.075 * UV2.x * UV2.x * grown;
	paint = COLOR.rgb;
	if (!is_sheaf) paint *= mix(vec3(0.72, 1.12, 0.6), vec3(1.0), ripe);
	glow = mix(0.62, 1.12, smoothstep(0.0, 0.55, UV2.x));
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

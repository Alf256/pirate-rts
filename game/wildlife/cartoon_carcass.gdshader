shader_type spatial;
render_mode cull_back;
#include "res://assets/models/toon_light.gdshaderinc"
#include "res://game/wildlife/carcass_cut.gdshaderinc"
#include "res://game/wildlife/cartoon_animal.gdshaderinc"
// La même carcasse que `carcass`, en aplats.

const vec3 FLESH = vec3(0.50, 0.12, 0.10);
const vec3 FIBER = vec3(0.66, 0.24, 0.18);
const vec3 LARD = vec3(0.86, 0.72, 0.50);

void vertex() {
	body = VERTEX;
	strip(VERTEX);
	tint = unpack_tint(UV);
	inked = ink_share(UV2.x);
	if (is_relic(UV2.x)) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float edge = bared(body);
	float fiber = step(0.55, sin(atan(body.z, body.y) * 14.0 + sin(body.x * 2.3) * 1.6));
	vec3 color = mix(tint, mix(FLESH, FIBER, fiber), step(0.0, edge));
	color = mix(color, LARD, step(abs(edge), 0.014)) * brightness * (1.0 - inked);
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
	EMISSION = tint * inked;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

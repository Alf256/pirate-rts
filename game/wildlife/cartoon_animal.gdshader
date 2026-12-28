shader_type spatial;
render_mode cull_back;
#include "res://assets/models/toon_light.gdshaderinc"
#include "res://game/wildlife/animal_motion.gdshaderinc"
#include "res://game/wildlife/cartoon_animal.gdshaderinc"
// Animaux du style cartoon : aplats et trait d'encre d'un seul maillage.

void vertex() {
	move(VERTEX, NORMAL, INSTANCE_CUSTOM, TIME, float(INSTANCE_ID));
	tint = unpack_tint(UV);
	inked = ink_share(UV2.x);
	if ((!is_old && is_relic(UV2.x)) || abs(UV2.y - INSTANCE_CUSTOM.z) > 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 color = tint * brightness * (1.0 - inked);
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
	EMISSION = tint * inked;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

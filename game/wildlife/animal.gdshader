shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Pattes qui marchent, ailes qui battent, queue qui ondule. Chaque espèce règle
// ce qui bouge ; +X est l'avant de l'animal.

uniform sampler2D palette : source_color, filter_nearest;
uniform float rate = 4.0;
// Amplitude des pattes, et hauteur où elles s'attachent au corps.
uniform float stride = 0.0;
uniform float leg_height = 1.0;
uniform float flap = 0.0;
uniform float tail = 0.0;
// Envergure des ailes au repos, par rapport à celle du vol.
uniform float fold = 1.0;

// Fourrure, sauf pour les animaux marins.
uniform float detail_layer = 9.0;
varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	float beat = TIME * rate + float(INSTANCE_ID) * 1.7;
	// L'animal qui broute garde les pattes immobiles.
	float pace = INSTANCE_CUSTOM.x;
	float diagonal = sign(VERTEX.x) * sign(VERTEX.z);
	VERTEX.x += sin(beat) * diagonal * stride * pace * max(leg_height - VERTEX.y, 0.0);
	VERTEX.y += sin(beat) * flap * pace * abs(VERTEX.z);
	// Repliées, les ailes se couchent le long du corps, vers la queue.
	float wing = max(abs(VERTEX.z) - 0.2, 0.0);
	float folded = (1.0 - fold) * (1.0 - pace);
	VERTEX.z -= sign(VERTEX.z) * wing * folded;
	VERTEX.x -= wing * folded * 0.75;
	VERTEX.y += sin(beat) * tail * max(-VERTEX.x, 0.0);
}

void fragment() {
	vec4 detail = surface_sample(detail_position * 2.5, detail_layer);
	ALBEDO = texture(palette, UV).rgb * (1.0 + (detail.a - 0.5) * 0.24);
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

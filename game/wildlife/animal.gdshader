shader_type spatial;
render_mode cull_disabled;
// Pattes qui marchent, ailes qui battent, queue qui ondule. Chaque espèce règle
// ce qui bouge ; +X est l'avant de l'animal.

uniform sampler2D palette : source_color, filter_nearest;
uniform float rate = 4.0;
// Amplitude des pattes, et hauteur où elles s'attachent au corps.
uniform float stride = 0.0;
uniform float leg_height = 1.0;
uniform float flap = 0.0;
uniform float tail = 0.0;

void vertex() {
	float beat = TIME * rate + float(INSTANCE_ID) * 1.7;
	// L'animal qui broute garde les pattes immobiles.
	float pace = INSTANCE_CUSTOM.x;
	float diagonal = sign(VERTEX.x) * sign(VERTEX.z);
	VERTEX.x += sin(beat) * diagonal * stride * pace * max(leg_height - VERTEX.y, 0.0);
	VERTEX.y += sin(beat) * flap * abs(VERTEX.z);
	VERTEX.y += sin(beat) * tail * max(-VERTEX.x, 0.0);
}

void fragment() {
	ALBEDO = texture(palette, UV).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}

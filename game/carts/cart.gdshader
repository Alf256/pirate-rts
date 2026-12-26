shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Une charrette dont les roues tournent d'après le chemin qu'elles font. Cotes de
// `tools/models/free_cart.py`, en mètres, l'essieu à l'origine, l'avant vers +X.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;

// Angle de la roue gauche et de la roue droite, vers -Z et +Z.
instance uniform vec2 roll = vec2(0.0);

const float AXLE = 0.467;
const float WHEEL = 0.5;
// Les roues sont au-delà, de chaque côté.
const float NAVE = 0.70;

varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	vec2 spoke = VERTEX.xy - vec2(0.0, AXLE);
	if (abs(VERTEX.z) > NAVE && length(spoke) < WHEEL) {
		float angle = VERTEX.z < 0.0 ? roll.x : roll.y;
		mat2 turned = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
		VERTEX.xy = turned * spoke + vec2(0.0, AXLE);
		NORMAL.xy = turned * NORMAL.xy;
	}
}

void fragment() {
	vec4 detail = surface_sample(detail_position * 2.5, 9.0);
	ALBEDO = texture(paint, UV).rgb * (1.0 + (detail.a - 0.5) * 0.12);
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

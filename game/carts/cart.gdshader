shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Une charrette dont les roues tournent d'après le chemin qu'elles font. Cotes de
// `tools/models/free_cart.py`, en mètres, l'essieu à l'origine, l'avant vers +X.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;

// Angle de la roue gauche et de la roue droite, vers -Z et +Z.
instance uniform vec2 roll = vec2(0.0);
// Couleur du camp, sur les rais et la jante.
instance uniform vec3 wheels : source_color = vec3(0.4, 0.26, 0.15);

const float AXLE = 0.467;
const float WHEEL = 0.5;
// Les roues sont au-delà, de chaque côté.
const float NAVE = 0.70;
// Cercle de fer de la roue, puis moyeu, en distance à l'essieu.
const float TYRE = 0.435;
const float HUB = 0.1;
// Les brancards partent d'ici et montent jusqu'au harnais de la mule.
const float SHAFTS = 1.05;
const float RISE = 0.36;

varying vec2 detail_position;
// Place sur la roue, avant qu'elle tourne. Vaut 9 ailleurs.
varying vec2 on_wheel;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	vec2 spoke = VERTEX.xy - vec2(0.0, AXLE);
	on_wheel = vec2(9.0);
	VERTEX.y += max(VERTEX.x - SHAFTS, 0.0) * RISE;
	if (abs(VERTEX.z) > NAVE && length(spoke) < WHEEL) {
		on_wheel = spoke;
		float angle = VERTEX.z < 0.0 ? roll.x : roll.y;
		mat2 turned = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
		VERTEX.xy = turned * spoke + vec2(0.0, AXLE);
		NORMAL.xy = turned * NORMAL.xy;
	}
}

void fragment() {
	vec4 detail = surface_sample(detail_position * 2.5, 9.0);
	vec3 wood = texture(paint, UV).rgb;
	float along = length(on_wheel);
	if (along < WHEEL) {
		float grey = dot(wood, vec3(0.3, 0.6, 0.1));
		vec3 painted = wheels * (0.25 + grey * 2.4);
		wood = mix(wood, painted, 0.55 * step(HUB, along));
		wood = mix(wood, vec3(0.045, 0.043, 0.045), step(TYRE, along) + step(along, HUB) * 0.6);
	}
	ALBEDO = wood * (1.0 + (detail.a - 0.5) * 0.12);
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

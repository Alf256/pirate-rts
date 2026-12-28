shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://game/wildlife/carcass_cut.gdshaderinc"
// Baleine morte qu'on dépèce, dans le style réaliste.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
// Bordure droite de l'image, réservée aux vieux harpons (free_whales.py).
const float RELICS = 0.965;

void vertex() {
	body = VERTEX;
	strip(VERTEX);
	if (UV.x > RELICS) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 detail = surface_sample(vec2(body.x + body.z * 0.73, body.y + body.z * 0.37) * 2.5, 8.0);
	float edge = bared(body);
	vec3 skin = texture(paint, UV).rgb;
	// Fibres en long, rosées, sous un reste de graisse claire.
	float fiber = 0.5 + 0.5 * sin(atan(body.z, body.y) * 33.0 + sin(body.x * 2.3) * 2.6);
	vec3 flesh = mix(vec3(0.42, 0.13, 0.10), vec3(0.72, 0.40, 0.30), 0.12 + fiber * 0.26 + detail.a * 0.45);
	vec3 color = mix(skin, flesh, smoothstep(-0.001, 0.001, edge));
	// Tranche de lard au bord de la bande.
	color = mix(color, vec3(0.86, 0.74, 0.56), 1.0 - smoothstep(0.010, 0.018, abs(edge)));
	ALBEDO = color * (1.0 + (detail.a - 0.5) * 0.12);
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}

#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://assets/models/people_joints.gdshaderinc"
// Matières des personnages faits avec celles des bâtiments.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
// Teinte la plus claire d'un sommet, pour les modèles qui en ont.
uniform float tint_range = 1.0;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

varying vec2 detail_position;

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec3 pigment = texture(albedo, UV).rgb;
	float layer = atlas_detail_layer(UV);
	vec4 detail = surface_sample(detail_position * 4.0, layer);
	float amount = layer == DETAIL_LEATHER ? 0.20 : 0.43;
	pigment *= COLOR.rgb * tint_range;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * amount) * mix(hollow_color, vec3(1.0), light);
	AO = light;
	ROUGHNESS = mix(mix(0.93, 0.83, smoothstep(0.15, 0.6, dot(pigment, vec3(0.2126, 0.7152, 0.0722)))), detail.b, 0.42);
	SPECULAR = 0.2;
}

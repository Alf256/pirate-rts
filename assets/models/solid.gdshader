shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Bois, pierres et tuiles. Les recoins sont assombris d'avance : la lumière
// reçue par chaque sommet est dans UV2.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
}

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec3 pigment = texture(albedo, UV).rgb;
	float layer = atlas_detail_layer(UV);
	vec2 cell = floor(UV * vec2(4.0, 5.0));
	bool swatch = cell.x == 0.0 && cell.y == 3.0;
	vec4 detail = surface_sample(swatch ? detail_position * 1.6 : UV * vec2(8.0, 10.0), layer);
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * 0.52) * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = surface_normal(texture(relief, UV).rgb, detail, 0.40);
	NORMAL_MAP_DEPTH = 0.9;
	AO = light;
	// Historique : bois sec, plâtre et pierre mate, avec une légère variation locale.
	float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
	ROUGHNESS = mix(mix(0.9, 0.76, smoothstep(0.12, 0.6, value)), detail.b, 0.62);
	SPECULAR = 0.3;
}

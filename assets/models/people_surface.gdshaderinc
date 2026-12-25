#include "res://assets/models/surface_detail.gdshaderinc"
// Commun aux colons et aux soldats : articulations et matières des personnages.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

const float HEIGHT = 2.9;
const float HIP = 0.45 * HEIGHT;
const float KNEE = 0.23 * HEIGHT;
const float SHOULDER = 0.745 * HEIGHT;

varying vec2 detail_position;

vec2 turned(vec2 point, vec2 pivot, float angle) {
	vec2 arm = point - pivot;
	return pivot + vec2(arm.x * cos(angle) - arm.y * sin(angle), arm.x * sin(angle) + arm.y * cos(angle));
}

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec3 pigment = texture(albedo, UV).rgb;
	float layer = atlas_detail_layer(UV);
	vec4 detail = surface_sample(detail_position * 4.0, layer);
	float amount = layer == DETAIL_LEATHER ? 0.20 : 0.43;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * amount) * mix(hollow_color, vec3(1.0), light);
	AO = light;
	ROUGHNESS = mix(mix(0.93, 0.83, smoothstep(0.15, 0.6, dot(pigment, vec3(0.2126, 0.7152, 0.0722)))), detail.b, 0.42);
	SPECULAR = 0.2;
}

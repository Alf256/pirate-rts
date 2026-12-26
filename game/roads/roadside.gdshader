shader_type spatial;
// Pièces posées au bord d'une route : pierre, bois et fer.

// Un peu plus que `road.gdshader` : la chaussée ne recouvre pas sa bordure.
const float LIFT = 0.45;

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Verre d'une lanterne : il garde un peu de sa flamme en plein jour.
uniform bool is_glass = false;
const vec3 FLAME = vec3(1.0, 0.55, 0.18);

varying float shade;

void vertex() {
	// Deux pierres voisines n'ont pas la même teinte.
	shade = mix(0.8, 1.12, fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 43758.5));
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, LIFT, 0.0));
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * shade;
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	if (is_glass) {
		ALBEDO = FLAME;
		EMISSION = FLAME * 0.7;
		ROUGHNESS = 0.3;
	}
}

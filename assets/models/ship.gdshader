shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Modèles libres de Poly Haven : navires historiques, fort, ponton et marchandises.
// Chaque civilisation teinte le bois ou la pierre, et repeint les boiseries rouges
// d'origine de ses navires.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);
uniform vec3 stain : source_color = vec3(1.0);
// 0 bois, 1 calcaire (fort), 6 chanvre (gréement).
uniform float detail_layer = 0.0;
uniform float detail_repeat = 3.0;
uniform float detail_strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness = 1.0;
uniform float saturation = 1.0;
uniform vec3 paint : source_color = vec3(0.6, 0.15, 0.1);
// 0 : la peinture d'origine reste.
uniform float paint_strength : hint_range(0.0, 1.0) = 0.0;
// Bande peinte le long des canons, bordages et goudron : coques seulement.
uniform vec3 band : source_color = vec3(0.6, 0.15, 0.1);
uniform float band_strength : hint_range(0.0, 1.0) = 0.0;
// Bas et haut de la bande, au milieu de la coque, puis d'une deuxième bande : un
// vaisseau de ligne en a une par pont de canons. Deux hauteurs égales n'en font pas.
uniform vec4 band_heights = vec4(0.98, 1.32, 0.0, 0.0);
// La deuxième bande peut avoir sa propre couleur : le liseré du camp sur une frégate.
uniform bool has_trim = false;
// Un vaisseau à trois ponts a une troisième bande, puis le liseré de son camp au-dessus.
uniform vec4 upper_bands = vec4(0.0);
uniform vec3 trim : source_color = vec3(1.0);
// Hauteurs du modèle, au milieu de la coque.
const float TAR_TOP = 0.42;
const float PLANK = 0.17;
// Relèvement de la coque vers la proue et la poupe.
const float SHEER = 0.022;

varying float hull_height;
varying float hull_side;

float between(float height, vec2 range) {
	return smoothstep(range.x, range.x + 0.03, height) * smoothstep(range.y, range.y - 0.03, height);
}

void vertex() {
	hull_height = VERTEX.y - SHEER * VERTEX.x * VERTEX.x;
	hull_side = abs(NORMAL.z);
}

// Le rendu OpenGL travaille en sRGB : le mélange se fait toujours en linéaire.
vec3 to_linear(vec3 color) {
	return pow(color, vec3(2.2));
}

void fragment() {
	vec3 color = texture(albedo, UV).rgb;
	if (OUTPUT_IS_SRGB) {
		color = to_linear(color);
	}
	float gray = dot(color, vec3(0.3, 0.55, 0.15));
	// Le rouge se distingue du bois par son peu de vert.
	float is_red = smoothstep(0.44, 0.58, (color.r - color.g) / max(color.r, 0.001)) * smoothstep(0.02, 0.05, color.r);
	color = max(mix(vec3(gray), color, saturation), vec3(0.0)) * stain * brightness;
	color = mix(color, paint * min(gray * 12.0, 1.4), is_red * paint_strength);
	float side = smoothstep(0.35, 0.6, hull_side) * band_strength;
	float joint = smoothstep(0.36, 0.5, abs(fract(hull_height / PLANK) - 0.5));
	float in_second = between(hull_height, band_heights.zw);
	float in_upper = between(hull_height, upper_bands.zw);
	float in_trim = max(in_second * float(has_trim), in_upper);
	float in_band = max(max(between(hull_height, band_heights.xy), in_second), max(between(hull_height, upper_bands.xy), in_upper));
	color = mix(color, mix(band, trim, in_trim) * clamp(gray * 9.0, 0.7, 1.25), in_band * side * 0.95);
	color *= mix(vec3(1.0), vec3(0.24, 0.21, 0.2), smoothstep(TAR_TOP + 0.05, TAR_TOP - 0.05, hull_height) * side);
	color *= 1.0 - joint * side * 0.6;
	float light = smoothstep(0.1, 0.92, UV2.x);
	color = clamp(color, vec3(0.0), vec3(1.0));
	if (OUTPUT_IS_SRGB) {
		color = pow(color, vec3(1.0 / 2.2));
	}
	vec4 detail = surface_sample(UV * detail_repeat, detail_layer);
	// Le masque de peinture se lit sur l'image d'origine.
	float painted = is_red * paint_strength;
	float pigment_strength = detail_strength * mix(1.5, 0.7, painted);
	ALBEDO = color * (1.0 + (detail.a - 0.5) * pigment_strength) * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = surface_normal(texture(relief, UV).rgb, detail, detail_strength * 0.8);
	NORMAL_MAP_DEPTH = 1.5;
	AO = light;
	// Les zones peintes se patinent moins que le bois brut et la pierre.
	float wear = smoothstep(0.12, 0.55, gray);
	ROUGHNESS = mix(mix(mix(0.88, 0.76, wear), 0.71, painted), detail.b, detail_strength * mix(0.75, 0.26, painted));
	SPECULAR = mix(0.26, 0.34, painted);
}

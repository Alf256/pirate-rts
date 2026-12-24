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
// 0 wood, 1 limestone (fort), 6 hemp (rigging).
uniform float detail_layer = 0.0;
uniform float detail_repeat = 7.0;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.60;
uniform float brightness = 1.0;
uniform float saturation = 1.0;
uniform vec3 paint : source_color = vec3(0.6, 0.15, 0.1);
// 0 : la peinture d'origine reste.
uniform float paint_strength : hint_range(0.0, 1.0) = 0.0;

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
	float light = smoothstep(0.1, 0.92, UV2.x);
	color = clamp(color, vec3(0.0), vec3(1.0));
	if (OUTPUT_IS_SRGB) {
		color = pow(color, vec3(1.0 / 2.2));
	}
	vec4 detail = surface_sample(UV * detail_repeat, detail_layer);
	// The paint mask remains based on the unmodified texture.
	float painted = is_red * paint_strength;
	float pigment_strength = detail_strength * mix(0.62, 0.32, painted);
	ALBEDO = color * (1.0 + (detail.a - 0.5) * pigment_strength) * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = surface_normal(texture(relief, UV).rgb, detail, detail_strength * 0.56);
	NORMAL_MAP_DEPTH = 0.92;
	AO = light;
	// Les zones peintes se patinent moins que le bois brut et la pierre.
	float wear = smoothstep(0.12, 0.55, gray);
	ROUGHNESS = mix(mix(mix(0.88, 0.76, wear), 0.71, painted), detail.b, detail_strength * mix(0.75, 0.26, painted));
	SPECULAR = mix(0.26, 0.34, painted);
}

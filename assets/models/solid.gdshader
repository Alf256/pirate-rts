shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Bois, pierres et tuiles. UV2 contient la lumière reçue par les sommets.
// Les murs, toits et planches ont leurs propres couches ; les couleurs unies et les
// images (portes, fenêtres, bannières) viennent de l'atlas.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2DArray architecture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray architecture_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
}

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec2 atlas_uv = UV * vec2(4.0, 5.0);
	vec2 cell = clamp(floor(atlas_uv), vec2(0.0), vec2(3.0, 4.0));
	int tile = int(cell.y) * 4 + int(cell.x);
	bool swatch = tile == 12;
	bool architecture = tile < 16 && !swatch;
	vec3 pigment;
	vec3 base_normal;
	float rough;
	float surface_ao = 1.0;
	if (architecture) {
		// 15 couches, dans l'ordre des cases 0..15 sauf la palette (12).
		float layer = float(tile > 12 ? tile - 1 : tile);
		vec3 sample_uv = vec3(fract(atlas_uv), layer);
		pigment = texture(architecture_albedo, sample_uv).rgb;
		vec4 material_surface = texture(architecture_surface, sample_uv);
		vec2 xy = material_surface.rg * 2.0 - 1.0;
		float nz = sqrt(max(0.01, 1.0 - dot(xy, xy)));
		base_normal = vec3(xy * 0.5 + 0.5, nz * 0.5 + 0.5);
		rough = material_surface.b;
		surface_ao = material_surface.a;
	} else {
		// La palette et les quatre cases de motifs de faction sont intactes.
		pigment = texture(albedo, UV).rgb;
		base_normal = texture(relief, UV).rgb;
		float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
		rough = mix(0.9, 0.76, smoothstep(0.12, 0.6, value));
	}
	float layer = atlas_detail_layer(UV);
	vec4 detail = surface_sample(swatch ? detail_position * 1.6 : UV * vec2(8.0, 10.0), layer);
	// Les couches de base ont déjà leur grain : ne superposer qu'une patine légère.
	float detail_strength = architecture ? 0.22 : 0.52;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * detail_strength) * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = surface_normal(base_normal, detail, architecture ? 0.18 : 0.40);
	NORMAL_MAP_DEPTH = 0.9;
	AO = light * mix(1.0, surface_ao, 0.72);
	ROUGHNESS = mix(rough, detail.b, architecture ? 0.25 : 0.62);
	SPECULAR = 0.3;
}

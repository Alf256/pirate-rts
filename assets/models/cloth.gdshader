shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Voiles qui respirent et drapeaux qui ondulent. L'image a une colonne par
// civilisation et trois lignes : voile marquée, voile unie, drapeau.

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 light_through : source_color = vec3(0.75, 0.7, 0.6);
uniform float flag_wave = 0.32;
uniform float sail_breath = 0.09;

const float COLUMNS = 4.0;
const float ROWS = 3.0;

void vertex() {
	vec2 cell = vec2(fract(UV.x * COLUMNS), fract(UV.y * ROWS));
	// Chaque navire a son propre rythme.
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(0.13, 0.21));
	if (UV.y * ROWS > 2.0) {
		// Le bord tenu par le mât ne bouge pas.
		VERTEX += NORMAL * sin(TIME * 5.5 - cell.x * 7.0 + phase) * flag_wave * cell.x;
	} else {
		float slack = sin(cell.x * PI) * sin(cell.y * PI);
		VERTEX += NORMAL * sin(TIME * 1.7 + phase + VERTEX.x * 0.4) * sail_breath * slack;
	}
}

void fragment() {
	vec4 color = texture(cloth, UV);
	// The sampled linen has real interwoven fibres and salt-like pigment variation.
	vec4 detail = surface_sample(UV * vec2(COLUMNS, ROWS) * 2.0, DETAIL_LINEN);
	ALBEDO = color.rgb * (1.0 + (detail.a - 0.5) * 0.65);
	NORMAL_MAP = surface_normal(vec3(0.5, 0.5, 1.0), detail, 0.20);
	NORMAL_MAP_DEPTH = 0.75;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = mix(0.88, detail.b, 0.6);
	SPECULAR = 0.2;
	BACKLIGHT = light_through;
}

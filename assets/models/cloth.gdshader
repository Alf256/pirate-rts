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
const float SAIL_PANELS = 7.0;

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
	// Trame du lin et traces de sel.
	vec4 detail = surface_sample(UV * vec2(COLUMNS, ROWS) * 2.0, DETAIL_LINEN);
	ALBEDO = color.rgb * (1.0 + (detail.a - 0.5) * 0.65);
	vec2 cell = fract(UV * vec2(COLUMNS, ROWS));
	if (UV.y * ROWS < 2.0) {
		// Laizes cousues, bandes de ris et toile salie vers le bas.
		float seam = smoothstep(0.42, 0.5, abs(fract(cell.x * SAIL_PANELS) - 0.5));
		float reef = smoothstep(0.44, 0.5, abs(fract(cell.y * 3.0 + 0.5) - 0.5));
		float panel = fract(sin(floor(cell.x * SAIL_PANELS) * 12.99) * 43758.5);
		float stain = surface_sample(cell * 0.8, DETAIL_METAL).a - 0.5;
		ALBEDO *= mix(vec3(1.0), vec3(0.62, 0.55, 0.45), max(seam * 0.8, reef * 0.65));
		ALBEDO *= mix(0.88, 1.06, panel) * (1.0 + stain * 0.7);
		ALBEDO *= mix(vec3(1.0), vec3(0.86, 0.78, 0.64), smoothstep(0.55, 1.0, cell.y) * 0.7);
	}
	NORMAL_MAP = surface_normal(vec3(0.5, 0.5, 1.0), detail, 0.20);
	NORMAL_MAP_DEPTH = 0.75;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = mix(0.88, detail.b, 0.6);
	SPECULAR = 0.2;
	BACKLIGHT = light_through;
}

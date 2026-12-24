shader_type spatial;
render_mode cull_disabled;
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
	// Le tissage se fond dans les mipmaps visuellement : pas de moiré de loin.
	vec2 textile = UV * vec2(400.0, 300.0);
	float visibility = 1.0 - smoothstep(0.18, 0.52, max(fwidth(textile.x), fwidth(textile.y)));
	float weave = sin(textile.x * TAU) * sin(textile.y * TAU) * visibility;
	ALBEDO = color.rgb * (1.0 + 0.025 * weave);
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.88 + 0.035 * weave;
	SPECULAR = 0.2;
	BACKLIGHT = light_through;
}

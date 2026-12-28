shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://game/storms/wind.gdshaderinc"
// Voiles qui respirent et drapeaux qui ondulent. L'image a une colonne par
// civilisation et trois lignes : voile marquée, voile unie, drapeau. UV2 : le mât (x, z)
// qui tient un drapeau, ou la hauteur de la vergue d'une voile (builder.js).

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 light_through : source_color = vec3(0.75, 0.7, 0.6);
uniform float flag_wave = 0.32;
uniform float sail_breath = 0.09;
// Colonne du camp, pour les navires : leur modèle porte la première.
uniform float faction_column = 0.0;
// Colonnes de cette image : quatre camps, ou les seuls Indigènes (islander_cloth.py).
uniform float picture_columns = 4.0;

// Lin brut des grands navires : toile plus sombre, coutures et rangées de garcettes marquées.
uniform float linen : hint_range(0.0, 1.0) = 0.0;
uniform vec3 linen_color : source_color = vec3(0.8, 0.73, 0.64);

// Voiles repliées, de 0 à 1, sur les places de `SailFurl`.
instance uniform float furl = 0.0;

const float COLUMNS = 4.0;
const float ROWS = 3.0;
const float SAIL_PANELS = 7.0;

void vertex() {
	UV.x += faction_column / COLUMNS;
	vec2 cell = vec2(fract(UV.x * COLUMNS), fract(UV.y * ROWS));
	// Chaque navire a son propre rythme.
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(0.13, 0.21));
	vec3 gale = gale_at(NODE_POSITION_WORLD.xz);
	if (UV.y * ROWS > 2.0) {
		// Le drapeau tourne autour du mât pour suivre le vent.
		vec2 breeze = breeze_of(gale);
		vec3 way = wind_in_model(breeze, MODEL_MATRIX);
		vec2 out_of_mast = VERTEX.xz - UV2;
		float reach = length(out_of_mast);
		vec2 calm_way = out_of_mast / max(reach, 0.0001);
		float turn = atan(calm_way.x * way.z - calm_way.y * way.x, dot(calm_way, way.xz));
		turn *= smoothstep(0.0, 0.5, length(breeze));
		mat2 pull = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.xz = UV2 + pull * out_of_mast;
		NORMAL.xz = pull * NORMAL.xz;
		// Le bord tenu par le mât ne bouge pas.
		// Tendu par la tempête, le drapeau ondule moins mais claque plus vite.
		float wave = flag_wave * (1.0 - 0.6 * gale.z);
		VERTEX += NORMAL * sin(TIME * 5.5 - cell.x * 7.0 + phase) * wave * cell.x;
		float snap = sin(TIME * 17.0 - cell.x * 6.0 + phase) * gale.z * cell.x;
		VERTEX += NORMAL * snap * flag_wave * 0.45;
		// Ses plis prennent la lumière : la pente de l'onde, le long du drapeau.
		float slope = -7.0 * cos(TIME * 5.5 - cell.x * 7.0 + phase) * wave * cell.x * cell.x / max(reach, 0.05);
		vec2 along = out_of_mast / max(reach, 0.0001);
		NORMAL = normalize(NORMAL - vec3((pull * along).x, 0.0, (pull * along).y) * slope * 0.8);
		VERTEX.y += (snap * 0.5 + sin(TIME * 6.0 + phase) * gale.z * cell.x) * flag_wave * 0.7;
	} else {
		float slack = sin(cell.x * PI) * sin(cell.y * PI);
		// La voile se gonfle d'abord, puis l'équipage la replie sur sa vergue.
		float swell = gale.z * (1.0 - gale.z) * 4.0;
		VERTEX += NORMAL * sin(TIME * 1.7 + phase + VERTEX.x * 0.4) * sail_breath * slack;
		VERTEX += NORMAL * sin(TIME * 9.0 + phase + cell.y * 5.0) * sail_breath * slack * gale.z * 1.5;
		if (UV2.x > 0.0) {
			// Gonflée par un vent arrière, plaquée au mât par un vent de face.
			float push = dot(sea_way, sea_way) > 0.0 ? wind_in_model(sea_way, MODEL_MATRIX).x : 0.0;
			VERTEX.x += slack * push * 0.45 * (1.0 - smoothstep(0.0, 0.5, gale.z));
			VERTEX.y = UV2.x - (UV2.x - VERTEX.y) * (1.0 - 0.62 * smoothstep(0.35, 0.85, gale.z));
			VERTEX.x += slack * swell * 0.55;
		}
		if (furl > 0.0) {
			// Le bas monte d'abord ; la toile finit en rouleau contre ce qui la tient.
			float gather = smoothstep(0.0, 1.0, clamp(furl * 1.5 - (1.0 - cell.y) * 0.5, 0.0, 1.0));
			vec3 roll = NORMAL * sin(cell.y * 9.4) * 0.16 - vec3(0.0, 0.14 + 0.1 * abs(sin(cell.x * 19.0)), 0.0) * cell.y;
			VERTEX = mix(VERTEX, CUSTOM0.xyz + roll, gather);
		}
	}
}

void fragment() {
	vec4 color = texture(cloth, vec2(UV.x * COLUMNS / picture_columns, UV.y));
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
		// Garcettes : bouts de cordage pendus aux bandes de ris.
		float row = fract(cell.y * 3.0 + 0.5) - 0.5;
		float tie = step(abs(fract(cell.x * 14.0) - 0.5), 0.13) * step(0.0, row) * step(row, 0.24) * step(cell.y, 0.75);
		ALBEDO *= mix(vec3(1.0), linen_color * mix(1.0, 0.55, max(tie, seam * 0.4)), linen);
	}
	NORMAL_MAP = surface_normal(vec3(0.5, 0.5, 1.0), detail, 0.20);
	NORMAL_MAP_DEPTH = 0.75;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = mix(0.88, detail.b, 0.6);
	SPECULAR = 0.2;
	BACKLIGHT = light_through;
}

shader_type spatial;
render_mode cull_disabled, shadows_disabled;
stencil_mode write, compare_always, 4;
#include "res://game/storms/wind.gdshaderinc"
// Plantes du style cartoon : un dessin dressé sur le sol, toujours tourné vers la caméra.

uniform sampler2D drawings : source_color, filter_linear_mipmap;
uniform float brightness = 0.8;
// Avancé vers la caméra, le pied ne disparaît pas dans une pente. Au bord de l'eau, il resterait
// visible sous la mer.
uniform float forward = 0.6;
// La lune du jeu est très bleue : un aplat clair y virerait au bleu vif.
const vec3 MOONLIT = vec3(1.5, 1.2, 0.7);
global uniform float night;
const vec2 SHEET = vec2(2048.0, 2304.0);

varying flat vec3 tint;

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / max(size, 0.0001);
	vec3 to_eye = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : normalize(INV_VIEW_MATRIX[3].xyz - place);
	vec3 side = normalize(cross(up, to_eye) + vec3(0.00001, 0.0, 0.0));
	// Vu de haut, un dessin debout paraîtrait tassé.
	float tall = 1.0 / max(length(cross(up, to_eye)), 0.7);

	// Un arbre sur deux est retourné, et chacun a sa nuance.
	float chance = fract(sin(dot(floor(place.xz * 8.0), vec2(12.9898, 78.233))) * 43758.5453);
	float flip = chance < 0.5 ? -1.0 : 1.0;
	tint = mix(vec3(0.9, 0.95, 0.92), vec3(1.1, 1.05, 0.96), fract(chance * 7.0));

	vec3 gale = gale_at(place.xz);
	float height = max(VERTEX.y, 0.0);
	float bend = 0.03 * sin(TIME * 1.3 + place.x * 0.35 + place.z * 0.2);
	bend += gale.z * dot(vec3(gale.x, 0.0, gale.y), side) * (0.45 + 0.12 * sin(TIME * 5.0 + chance * 6.0));
	vec3 at = place + (side * (VERTEX.x * flip + bend * height) + up * VERTEX.y * tall) * size;
	at += to_eye * forward * size * smoothstep(0.0, 0.4, place.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec4 drawing = texture(drawings, UV);
	// De loin, un trait mince pâlirait jusqu'à disparaître.
	vec2 step_x = dFdx(UV * SHEET);
	vec2 step_y = dFdy(UV * SHEET);
	float mip = max(0.5 * log2(max(dot(step_x, step_x), dot(step_y, step_y))), 0.0);
	ALPHA = drawing.a * (1.0 + mip * 0.2);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = drawing.rgb * tint * brightness * mix(vec3(1.0), MOONLIT, night);
	// Le même pour tous, même retournés : la lumière d'un sol plat.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

// Les ombres sont dessinées : la lumière donne seulement sa couleur, plus faible quand le soleil est bas.
void light() {
	float height = clamp(dot(NORMAL, LIGHT) / 0.588, 0.0, 1.0);
	DIFFUSE_LIGHT += height * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}

shader_type spatial;
render_mode unshaded, world_vertex_coords, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Feuilles et poussières du soir, qui tournoient dans le vent.
#include "res://game/ambience/drift.gdshaderinc"

global uniform float night;

varying vec4 tint;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec4 at = carried(dice, 0.7 + 0.6 * dice.w);
	float time = TIME * (1.0 + dice.w) + dice.x * 40.0;
	at.y += sin(time * 1.3) * 0.9 * size;
	at.xz += vec2(sin(time * 0.9), cos(time * 1.1)) * 1.2 * size;
	// Une chose sur trois est une poussière dorée, les autres des feuilles.
	bool is_dust = dice.z * 7.0 - floor(dice.z * 7.0) < 0.34;
	vec2 corner = VERTEX.xy * size * (is_dust ? 0.2 : mix(0.5, 0.85, dice.w));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float turn = time * 1.7;
	corner = vec2(corner.x * cos(turn) - corner.y * sin(turn), corner.x * sin(turn) + corner.y * cos(turn));
	corner.y *= is_dust ? 1.0 : 0.35 + 0.65 * abs(sin(time * 2.3));
	VERTEX = at.xyz + right * corner.x + up * corner.y;
	vec3 leaf = mix(vec3(0.3, 0.1, 0.012), vec3(0.16, 0.12, 0.02), step(0.5, dice.w));
	tint = vec4(is_dust ? vec3(1.0, 0.75, 0.4) : leaf, at.w * (is_dust ? 0.6 : 0.95));
	tint.rgb *= mix(1.0, 0.35, night);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	// Une feuille : deux arcs qui se rejoignent en pointe.
	float shape = 1.0 - smoothstep(0.75, 1.0, abs(at.y) / max(0.62 * (1.0 - at.x * at.x), 0.001));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * shape;
}

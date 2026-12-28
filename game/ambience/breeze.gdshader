shader_type spatial;
render_mode unshaded, world_vertex_coords, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rubans de vent du soir : un trait clair qui court, ondule et s'efface.
#include "res://game/ambience/drift.gdshaderinc"

global uniform float night;

varying float shown;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec4 at = carried(dice, 0.5);
	vec2 way = breeze_of(gale_at(at.xz));
	vec2 side = vec2(-way.y, way.x);
	float along = UV.x - 0.5;
	float wave = sin(UV.x * 7.0 + dice.w * 6.3 + TIME * 0.8) * (0.7 + dice.z);
	at.xz += (way * along * (22.0 + 16.0 * dice.w) + side * (wave + VERTEX.y * 0.22)) * size;
	VERTEX = at.xyz;
	// Le trait parcourt sa route, puis se repose.
	float head = fract(TIME * 0.16 + dice.y) * 2.6 - 0.4;
	shown = at.w * smoothstep(head - 0.55, head - 0.1, UV.x) * (1.0 - smoothstep(head - 0.1, head, UV.x));
}

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = vec3(1.0, 0.93, 0.84) * mix(1.0, 0.45, night);
	ALPHA = shown * across * 0.5;
}

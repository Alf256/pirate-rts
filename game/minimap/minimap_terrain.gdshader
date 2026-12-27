shader_type canvas_item;
#include "res://game/fog/fog_zones.gdshaderinc"
#include "res://game/storms/wind.gdshaderinc"
// Brouillard de guerre sur la minimap : parchemin vierge, dessin sur le parchemin, puis
// couleurs. Les UV donnent le point de la carte.

uniform float edge = 6.0;
const vec4 STORM = vec4(0.75, 0.8, 0.86, 0.4);
// Bords de la carte : au-delà, on sait ce que l'on sait du bord.
uniform vec2 low;
uniform vec2 high;

void fragment() {
	vec2 place = clamp(UV, low, high);
	float unseen = smoothstep(-edge, edge, out_of_sight(place));
	float blank = smoothstep(-edge, edge, out_of_memory(place));
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	vec3 drawn = PAPER * mix(vec3(1.0), COLOR.rgb + 0.25, 0.4) * (0.55 + 0.6 * light);
	// Une tempête ne se voit que là où le joueur voit.
	COLOR.rgb = mix(COLOR.rgb, STORM.rgb, STORM.a * gale_at(UV).z);
	COLOR.rgb = mix(COLOR.rgb, mix(drawn, PAPER, blank), unseen);
}

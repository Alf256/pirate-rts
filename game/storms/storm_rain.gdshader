shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rideau de pluie au-dessus des navires. Les gouttes tombent selon l'écran, poussées
// par le vent, et gardent leur taille quand on zoome.

#include "res://game/storms/storm_shape.gdshaderinc"

uniform sampler2D rain : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.76, 0.84, 0.92);
uniform float slant = 0.22;
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float away = length(unbent(place));
	vec2 screen = FRAGCOORD.xy / VIEWPORT_SIZE.y;
	screen.x += screen.y * slant;
	float near_drops = texture(rain, vec2(screen.x * 2.6, screen.y * 1.7 - TIME * 2.6)).r;
	float far_drops = texture(rain, vec2(screen.x * 3.7 + 0.4, screen.y * 2.9 - TIME * 3.1)).g;
	// Le vent pousse des voiles de pluie plus ou moins serrés.
	float veil = texture(noise, place * 0.3 + vec2(TIME * 0.03, -TIME * 0.02)).b;
	float fall = max(near_drops * 0.5, far_drops * 0.26) * mix(0.35, 1.0, veil);
	float mist = 0.04 * smoothstep(0.35, 0.8, veil);
	ALBEDO = color * (1.0 + flash * 0.6);
	ALPHA = clamp(fall + mist, 0.0, 0.8) * (1.0 - smoothstep(0.82, 0.99, away)) * strength;
}

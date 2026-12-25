shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Morceau de trace : des rides en V, pointe vers l'avant du navire, entre deux bords
// d'écume. Il se dissout avec le temps, donc la trace pâlit vers son origine.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.93, 0.98, 1.0);

varying vec2 place;
varying vec2 world;
varying flat float freshness;
varying flat vec2 size;

void vertex() {
	freshness = INSTANCE_CUSTOM.x;
	size = INSTANCE_CUSTOM.yz;
	// L'avant du navire est vers +X.
	place = VERTEX.xz * size;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float web = texture(foam_map, world * 0.13).r * 0.75 + texture(noise, world * 0.05).r * 0.35;
	// Les bords ondulent : ni ruban ni flèches dessinées à la règle.
	vec2 sway = texture(noise, world * 0.035).rg - 0.5;
	float side = abs(place.y + sway.x * size.y * 0.35) / (size.y * 0.5);
	float worn = 1.0 - freshness;
	float chevron = abs(place.x + abs(place.y) * 1.3 - size.x * 0.25 + sway.y * 2.2);
	float ripple = 1.0 - smoothstep(0.1, 1.3, chevron);
	float arms = smoothstep(0.35, 0.65, side) * 0.16;
	float ends = 1.0 - smoothstep(0.3, 0.5, abs(place.x) / size.x);
	float edge = 1.0 - smoothstep(0.55, 0.85, side);
	float torn = smoothstep(0.32 + worn * 0.3, 0.86 + worn * 0.3, web + ripple * 0.25);
	ALBEDO = color;
	// Un morceau tout neuf se fond dans l'écume du navire.
	ALPHA = (0.05 + arms + ripple * 0.42) * edge * ends * torn * smoothstep(0.0, 0.6, freshness)
		* smoothstep(1.0, 0.96, freshness) * 0.85;
}

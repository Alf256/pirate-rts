shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Sillage très léger d'une baleine en surface : un liseré d'écume contre le corps, deux rides
// qui s'écartent, et la trace lisse de la queue. +X est l'avant.

uniform sampler2D foam_map : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.93);
// De 0, sous l'eau, à 1, le dos dehors.
uniform float strength = 0.0;
// Courbure de sa route, et demi-largeur du corps.
uniform float curve = 0.0;
uniform float girth = 1.6;

const float NOSE = 6.0;
const float LENGTH = 24.0;

varying vec2 place;
varying vec2 world;

void vertex() {
	place = VERTEX.xz;
	VERTEX.z += 0.5 * curve * place.x * place.x;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line(float distance, float width) {
	return exp(-distance * distance / (width * width));
}

void fragment() {
	float behind = NOSE - place.x;
	float side = abs(place.y);
	float drops = texture(foam_map, world * 0.21).g * 0.6 + texture(foam_map, world * 0.09).r * 0.6;
	// Le corps, de la tête à la queue, plus étroit aux deux bouts.
	float along = clamp(behind / 12.5, 0.0, 1.0);
	float flank = girth * (0.25 + 0.75 * sin(PI * pow(along, 0.75)));
	float hem = line(side - flank, 0.42) * (1.0 - smoothstep(10.5, 13.0, behind));
	float ripple = line(side - girth * 0.7 - behind * 0.17, 0.22 + behind * 0.022)
		* smoothstep(1.0, 5.0, behind);
	float trace = line(side, 0.7 + behind * 0.03) * smoothstep(11.0, 14.0, behind) * 0.7;
	float left = 1.0 - smoothstep(9.0, LENGTH, behind);
	float shown = max(max(hem, ripple * 0.75), trace) * left * smoothstep(0.0, 1.5, behind);
	shown *= smoothstep(0.32, 0.8, drops * 0.7 + shown * 0.4);
	ALBEDO = color;
	ALPHA = clamp(shown * strength, 0.0, 1.0) * 0.4;
}

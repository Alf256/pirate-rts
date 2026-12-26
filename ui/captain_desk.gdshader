shader_type canvas_item;
// Table du capitaine, éclairée par la lune et par une bougie. La même table a été prise en
// photo avec la flamme à trois places : les mélanger fait bouger la lumière et les ombres.

uniform sampler2D moonlight : filter_linear;
uniform sampler2D upright : filter_linear;
uniform sampler2D leaning : filter_linear;
uniform sampler2D rising : filter_linear;
uniform float moon = 1.0;
uniform float candle = 1.0;

vec3 light_of(sampler2D photo, vec2 place) {
	return pow(texture(photo, place).rgb, vec3(2.2));
}

void fragment() {
	// Des battements sans rapport entre eux : la flamme ne se répète pas.
	float sway = sin(TIME * 1.9) * 0.55 + sin(TIME * 3.1 + 1.0) * 0.3 + sin(TIME * 7.3) * 0.15;
	float lift = sin(TIME * 1.3 + 2.0) * 0.5 + sin(TIME * 4.7) * 0.35 + sin(TIME * 9.1) * 0.15;
	float lean = clamp(sway * 0.6, 0.0, 1.0);
	float rise = clamp(lift * 0.6, 0.0, 1.0) * (1.0 - lean);
	float strength = 1.0 + 0.045 * lift + 0.03 * sway;
	vec3 flame = light_of(upright, UV) * (1.0 - lean - rise);
	flame += light_of(leaning, UV) * lean + light_of(rising, UV) * rise;
	vec3 light = light_of(moonlight, UV) * moon + flame * candle * strength;
	// Les plus fortes lumières se tassent en gardant leur teinte.
	float peak = max(light.r, max(light.g, light.b));
	light *= (1.0 + peak * 0.12) / (1.0 + peak * 0.55);
	light.g = min(light.g, light.r * 0.72 + light.b * 0.28);
	COLOR = vec4(pow(light, vec3(1.0 / 2.2)), 1.0);
}

shader_type canvas_item;
// Ciel du petit cadran : le soleil et la lune sont aux deux bouts d'une roue, comme sur une
// montre à phases de lune. L'un se couche derrière la mer quand l'autre se lève.

uniform sampler2D sun : filter_linear_mipmap;
uniform sampler2D moon : filter_linear_mipmap;
// Angle du soleil sur la roue, 0 en haut ; la lune est à l'opposé.
uniform float turn = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;

const float SEA = 0.5;
const float WHEEL = 0.95;
const float SUN_SIZE = 0.62;
const float MOON_SIZE = 0.5;

vec2 place_at(float angle) {
	return vec2(sin(angle), -cos(angle)) * WHEEL + vec2(0.0, WHEEL - 0.12);
}

vec4 body(sampler2D face, vec2 point, vec2 place, float size) {
	vec2 at = (point - place) / size * 0.5 + 0.5;
	float inside = step(max(abs(at.x - 0.5), abs(at.y - 0.5)), 0.5);
	return textureGrad(face, at, dFdx(point) / size * 0.5, dFdy(point) / size * 0.5) * vec4(1.0, 1.0, 1.0, inside);
}

float star(vec2 point, vec2 place, float size) {
	vec2 away = abs(point - place) / size;
	return smoothstep(1.0, 0.0, length(away)) + smoothstep(0.35, 0.0, sqrt(away.x) * sqrt(away.y)) * smoothstep(2.4, 0.0, length(away));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float dusk = 1.0 - abs(night * 2.0 - 1.0);
	float height = clamp((SEA - point.y) / 1.4, 0.0, 1.0);
	vec3 sky = mix(vec3(0.62, 0.87, 0.93), vec3(0.13, 0.5, 0.78), height);
	sky = mix(sky, mix(vec3(1.0, 0.6, 0.28), vec3(0.42, 0.24, 0.55), height), dusk);
	sky = mix(sky, mix(vec3(0.1, 0.19, 0.42), vec3(0.015, 0.03, 0.13), height), smoothstep(0.5, 1.0, night));

	float lights = 0.0;
	lights += star(point, vec2(-0.62, -0.3), 0.07) + star(point, vec2(0.6, -0.48), 0.08);
	lights += star(point, vec2(-0.3, -0.76), 0.055) + star(point, vec2(0.74, 0.02), 0.05);
	lights += star(point, vec2(0.28, -0.8), 0.045) + star(point, vec2(-0.76, 0.16), 0.045);
	sky += vec3(1.0, 0.9, 0.65) * lights * smoothstep(0.55, 1.0, night);

	vec2 sun_place = place_at(turn);
	vec2 moon_place = place_at(turn + PI);
	sky += vec3(1.0, 0.75, 0.35) * 0.35 * smoothstep(0.95, 0.2, length(point - sun_place)) * (1.0 - night);
	sky += vec3(0.45, 0.55, 0.75) * 0.4 * smoothstep(0.95, 0.3, length(point - moon_place)) * night;
	vec4 day_star = body(sun, point, sun_place, SUN_SIZE);
	sky = mix(sky, day_star.rgb * 1.12, day_star.a);
	vec4 night_star = body(moon, point, moon_place, MOON_SIZE);
	sky = mix(sky, night_star.rgb, night_star.a);

	// La mer cache ce qui se couche, et en garde le reflet.
	float crest = SEA + 0.03 * sin(point.x * 11.0);
	float under = smoothstep(crest - 0.02, crest + 0.02, point.y);
	vec3 water = mix(vec3(0.07, 0.55, 0.65), vec3(0.03, 0.1, 0.24), smoothstep(0.3, 1.0, night));
	water = mix(water, vec3(0.55, 0.25, 0.32), dusk * 0.5);
	water *= 1.0 - 0.35 * smoothstep(0.02, 0.0, abs(point.y - 0.7 - 0.025 * sin(point.x * 13.0 + 1.0)));
	float glint = smoothstep(0.3, 0.05, abs(point.x - mix(sun_place.x, moon_place.x, step(0.5, night)))) * smoothstep(-0.2, 0.6, sin(point.y * 55.0));
	water += mix(vec3(0.75, 0.55, 0.2), vec3(0.5, 0.55, 0.55), step(0.5, night)) * glint * (1.0 - dusk * 0.6) * 0.8;
	sky = mix(sky, water, under);

	// L'ombre de la lunette tombe sur le bord du ciel, et le verre brille.
	float out_way = length(point);
	sky *= 1.0 - 0.5 * smoothstep(0.72, 1.0, out_way + 0.08 * dot(point, vec2(-0.6, -0.8)));
	sky += 0.1 * smoothstep(0.03, -0.03, length(point - vec2(-0.35, -0.55)) - 0.62) * smoothstep(0.0, 0.03, length(point - vec2(-0.2, -0.28)) - 0.72);
	COLOR = vec4(sky, smoothstep(1.0, 0.96, out_way));
}

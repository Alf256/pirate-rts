shader_type canvas_item;
// Ciel du petit cadran, en images peintes à l'huile : le soleil et la lune sont aux deux
// bouts d'une roue. L'un se couche derrière la mer quand l'autre se lève.

uniform sampler2D sun : filter_linear_mipmap;
uniform sampler2D moon : filter_linear_mipmap;
uniform sampler2D sky_day : filter_linear_mipmap;
uniform sampler2D sky_night : filter_linear_mipmap;
uniform sampler2D sea_day : filter_linear_mipmap;
uniform sampler2D sea_night : filter_linear_mipmap;
// Angle du soleil sur la roue, 0 en haut ; la lune est à l'opposé.
uniform float turn = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;

const float WHEEL = 0.95;
const float SUN_SIZE = 0.86;
const float MOON_SIZE = 0.66;
const vec3 DUSK_LOW = vec3(1.0, 0.68, 0.32);
const vec3 DUSK_HIGH = vec3(0.72, 0.36, 0.5);

vec2 place_at(float angle) {
	return vec2(sin(angle), -cos(angle)) * WHEEL + vec2(0.0, WHEEL - 0.16);
}

vec4 body(sampler2D face, vec2 point, vec2 place, float size) {
	vec2 at = (point - place) / size * 0.5 + 0.5;
	float inside = step(max(abs(at.x - 0.5), abs(at.y - 0.5)), 0.5);
	return textureGrad(face, at, dFdx(point) / size * 0.5, dFdy(point) / size * 0.5) * vec4(1.0, 1.0, 1.0, inside);
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float dark = smoothstep(0.25, 0.85, night);
	float dusk = 1.0 - abs(night * 2.0 - 1.0);
	vec3 picture = mix(texture(sky_day, UV).rgb, texture(sky_night, UV).rgb, dark);
	// Au crépuscule, le ciel devient orangé et garde ses touches de pinceau.
	vec3 glow = mix(DUSK_HIGH, DUSK_LOW, smoothstep(0.1, 0.75, UV.y));
	picture = mix(picture, glow * (0.65 + 0.6 * dot(picture, vec3(0.3, 0.5, 0.2))), dusk * 0.8);

	vec4 day_star = body(sun, point, place_at(turn), SUN_SIZE);
	picture = mix(picture, day_star.rgb, day_star.a);
	vec4 night_star = body(moon, point, place_at(turn + PI), MOON_SIZE);
	picture = mix(picture, night_star.rgb, night_star.a);

	// La mer cache ce qui se couche.
	vec4 water = mix(texture(sea_day, UV), texture(sea_night, UV), dark);
	picture = mix(picture, mix(water.rgb, water.rgb * DUSK_LOW * 1.3, dusk * 0.5), water.a);

	// L'ombre de la lunette tombe sur le bord du tableau.
	float out_way = length(point);
	picture *= 1.0 - 0.35 * smoothstep(0.8, 1.0, out_way);
	COLOR = vec4(picture, smoothstep(1.0, 0.96, out_way));
}

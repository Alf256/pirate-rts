shader_type canvas_item;
// Redessine à l'encre une image du jeu : traits de contour et hachures là où elle est
// sombre, sur un fond transparent dont les bords se perdent dans le papier.

const vec3 INK = vec3(0.20, 0.11, 0.055);

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
/// Largeur d'une hachure, en points de l'image.
uniform float stroke = 4.5;

#define GREY(place) dot(texture(TEXTURE, place).rgb, vec3(0.3, 0.55, 0.15))

float hatch(vec2 point, float angle, float tone, float wave) {
	float line = abs(fract((point.x * cos(angle) + point.y * sin(angle)) / stroke + wave) - 0.5) * 2.0;
	return smoothstep(1.0 - tone, 1.0 - tone + 0.35, line);
}

void fragment() {
	vec2 step_ = TEXTURE_PIXEL_SIZE * 1.1;
	vec2 point = UV / TEXTURE_PIXEL_SIZE;
	// Le trait tremble un peu, comme à la plume.
	vec4 shake = texture(noise, UV * vec2(2.1, 1.2));
	vec2 place = UV + (shake.rg - 0.5) * TEXTURE_PIXEL_SIZE * 3.0;
	float left = GREY(place - vec2(step_.x, 0.0));
	float right = GREY(place + vec2(step_.x, 0.0));
	float above = GREY(place - vec2(0.0, step_.y));
	float below = GREY(place + vec2(0.0, step_.y));
	float tone = GREY(place);
	float contour = smoothstep(0.07, 0.26, length(vec2(right - left, below - above)));
	float wave = (shake.b - 0.5) * 0.7;
	float ink = contour * 0.9;
	ink = max(ink, hatch(point, 0.72, smoothstep(0.52, 0.2, tone) * 0.85, wave) * 0.72);
	ink = max(ink, hatch(point, -0.62, smoothstep(0.30, 0.06, tone) * 0.9, wave) * 0.8);
	// Un lavis léger garde les volumes.
	float wash = smoothstep(0.75, 0.1, tone) * 0.30;
	vec2 border = min(UV, 1.0 - UV) * vec2(1.0 / 0.09, 1.0 / 0.15);
	float fade = smoothstep(0.1, 1.0, min(border.x, border.y) + (shake.r - 0.5) * 0.9);
	COLOR = vec4(INK, clamp(ink + wash * (1.0 - ink), 0.0, 1.0) * fade * COLOR.a);
}

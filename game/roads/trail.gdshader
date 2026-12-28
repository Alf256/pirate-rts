shader_type spatial;
render_mode depth_draw_never;
// Sentier d'un village, comme dessiné à la main : un aplat de terre au bord tremblé, un trait d'encre
// qui s'interrompt, et quelques coups de plume. UV.x est la distance au bord, négative dessus.

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dirt : source_color = vec3(0.81, 0.62, 0.37);
uniform vec3 worn : source_color = vec3(0.90, 0.74, 0.48);
uniform vec3 ink : source_color = vec3(0.141, 0.086, 0.051);
uniform float brightness = 0.72;
// Plus étroit qu'une route : on y va à la file.
const float NARROWER = 0.24;
const float LINE = 0.05;

varying vec3 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float broad = texture(noise, ground.xz * 0.06).r - 0.5;
	float fine = texture(noise, ground.xz * 0.21).g - 0.5;
	float edge = UV.x + NARROWER + broad * 0.36 + fine * 0.2;
	float soft = max(fwidth(edge), 0.004);
	float inside = 1.0 - smoothstep(-soft, soft, edge);
	// Le trait : plus épais par endroits, absent à d'autres.
	float width = LINE * (1.0 + broad * 2.4);
	float lifted = smoothstep(-0.16, -0.06, texture(noise, ground.zx * 0.11).b - 0.5);
	float line = (1.0 - smoothstep(width - soft, width + soft, abs(edge))) * lifted;
	vec3 color = mix(dirt, worn, smoothstep(-0.2, -0.24, edge + fine * 0.3));
	// Des coups de plume courts, tous dans le même sens.
	vec2 pen = vec2(ground.x + ground.z, ground.x - ground.z) * vec2(0.9, 5.0);
	vec2 cell = floor(pen);
	vec2 place = fract(pen) - 0.5;
	float chance = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float stroke = step(0.9, chance) * step(abs(place.x), 0.3) * step(abs(place.y), 0.2) * step(edge, -0.1);
	color = mix(color, dirt * 0.62, stroke * 0.8);
	ALBEDO = mix(color, ink, line) * brightness;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = max(inside, line);
}

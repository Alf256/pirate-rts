shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Mer démontée sous la tempête : grosses vagues sombres, écume arrachée par le vent et
// impacts de pluie. Le bord d'écume marque la zone qui ralentit.

// Mêmes valeurs que tools/models/sea_textures.py.
const float FRAMES = 32.0;
const float LOOP = 8.0;
const float SLOPE = 3.125;
const float STILL = 0.455;

uniform sampler2DArray waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 trough : source_color = vec3(0.02, 0.07, 0.11);
uniform vec3 peak : source_color = vec3(0.12, 0.27, 0.32);
uniform vec3 foam : source_color = vec3(0.78, 0.84, 0.86);
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;

varying vec2 place;
varying vec2 world;

void vertex() {
	place = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec4 swell(vec2 at, float turn, float time) {
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	float frame = fract(time / LOOP) * FRAMES;
	vec4 wave = mix(
		texture(waves, vec3(spin * at, floor(frame))),
		texture(waves, vec3(spin * at, mod(floor(frame) + 1.0, FRAMES))),
		fract(frame)
	);
	return vec4((wave.xy - 0.5) * SLOPE * spin, (wave.z - STILL) * 7.0, wave.w);
}

// Ronds que font les gouttes, un par case et par instant.
float drops(vec2 at, float time) {
	vec2 cell = floor(at);
	float turn = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float beat = time + turn;
	float seed = fract(sin(dot(cell + floor(beat), vec2(39.346, 11.135))) * 24634.6345);
	vec2 middle = vec2(0.3) + 0.4 * vec2(seed, fract(seed * 17.0));
	float age = fract(beat);
	return (1.0 - smoothstep(0.0, 0.07, abs(length(fract(at) - middle) - age * 0.28))) * (1.0 - age);
}

void fragment() {
	float away = length(place);
	vec4 big = swell(world / 95.0, 0.35, TIME * 1.35);
	vec4 cross_wave = swell(world / 38.0 + 0.3, 1.5, TIME * 1.9);
	float height = big.z * 0.75 + cross_wave.z * 0.35;
	vec2 slope = big.xy * 0.9 + cross_wave.xy * 0.6;

	vec3 color = mix(trough, peak, smoothstep(-1.2, 1.7, height));
	float web = texture(foam_map, world * 0.06 + slope * 0.03).r * 0.7
		+ texture(foam_map, world.yx * 0.16).r * 0.35;
	float breaking = max(big.w, cross_wave.w * 0.7) * smoothstep(-0.4, 0.8, height);
	float white = smoothstep(0.42, 0.8, breaking + (web - 0.5) * 0.7);
	// Des plaques d'écume traînent partout où la vague est passée.
	white = max(white, smoothstep(0.95, 1.4, web + texture(noise, world * 0.011 + TIME * 0.004).r * 0.9) * 0.17);

	// De loin, les gouttes ne se distinguent plus.
	float pixel = length(fwidth(world));
	float rain = max(drops(world * 1.3, TIME * 2.2), drops(world.yx * 1.9 + 7.0, TIME * 2.7));
	white = max(white, rain * 0.3 * (1.0 - smoothstep(0.02, 0.05, pixel)));

	float turn = atan(place.y, place.x);
	// Un liseré d'écume au bord exact, et un fondu juste avant.
	float torn = textureLod(noise, vec2(turn * 1.91, away * 2.0 - TIME * 0.02), 1.0).b;
	float rim = smoothstep(0.945, 0.975, away + (torn - 0.5) * 0.03) * (1.0 - smoothstep(0.985, 1.0, away));
	white = max(white, rim * (0.55 + 0.45 * web));
	float body = 0.93 * smoothstep(1.0, 0.86, away + (torn - 0.5) * 0.08);

	ALBEDO = mix(color, foam, clamp(white, 0.0, 1.0));
	EMISSION = vec3(0.45, 0.55, 0.75) * flash * (0.04 + 0.2 * white);
	ROUGHNESS = mix(0.3, 0.95, white);
	SPECULAR = 0.4;
	ALPHA = clamp(max(body, rim * 0.95) * strength, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(-slope.x * 0.7, 1.0, -slope.y * 0.7, 0.0)).xyz);
}

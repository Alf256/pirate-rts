shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Nuages en spirale, pluie et éclairs. Le bord clair marque la zone qui ralentit.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 dark : source_color = vec4(0.09, 0.12, 0.19, 1.0);
uniform vec4 light : source_color = vec4(0.5, 0.57, 0.66, 1.0);
instance uniform float strength = 1.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float away = length(place);
	// Le centre tourne plus vite que le bord.
	float turn = TIME * 0.12 + (1.0 - away) * 2.6;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 swirl = spin * place;
	float cloud = texture(noise, swirl * 0.55 + 0.3).r * 0.65
		+ texture(noise, swirl * 1.7 - TIME * 0.01).g * 0.35;

	// Pluie penchée, en traits fins qui défilent.
	vec2 fall = vec2(place.x * 9.0 + place.y * 3.0, place.y * 1.6 - TIME * 1.4);
	float rain = smoothstep(0.62, 0.8, texture(noise, fall * vec2(1.0, 0.35)).b);

	float flash_time = floor(TIME * 3.0);
	float flash = step(0.94, fract(sin(flash_time * 12.9898) * 43758.5453))
		* (1.0 - fract(TIME * 3.0));

	vec3 color = mix(dark.rgb, light.rgb, smoothstep(0.35, 0.75, cloud));
	color = mix(color, light.rgb, rain * 0.35);
	color += vec3(0.75, 0.8, 1.0) * flash * smoothstep(0.45, 0.7, cloud) * 0.6;

	float rim = smoothstep(0.93, 0.97, away) * (1.0 - smoothstep(0.985, 1.0, away));
	color = mix(color, light.rgb * 1.3, rim * 0.6);
	float body = mix(0.55, 0.82, smoothstep(0.3, 0.7, cloud)) * (1.0 - smoothstep(0.97, 1.0, away));

	ALBEDO = color;
	ALPHA = clamp(max(body, rim * 0.7) * strength, 0.0, 1.0);
}

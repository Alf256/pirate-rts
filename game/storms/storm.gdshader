shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Nuages multicouches, pluie oblique et éclairs dans la masse nuageuse.
// Le contour reste la limite exacte de la zone de ralentissement.

uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 dark : source_color = vec4(0.065, 0.10, 0.15, 1.0);
uniform vec4 light : source_color = vec4(0.57, 0.65, 0.70, 1.0);
instance uniform float strength = 1.0;
instance uniform float weather_seed = 0.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float away = length(place);
	float turn = TIME * 0.075 + (1.0 - away) * 2.85;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 swirl = spin * place;
	vec2 seed = vec2(weather_seed * 0.23, weather_seed * 0.41);
	// Les trois échelles et la rotation différentielle donnent des bancs
	// d'orage déchirés, pas un disque de bruit uniforme.
	vec2 cloud_at = swirl * 0.62 + seed + vec2(TIME * 0.008, TIME * 0.004);
	vec4 broad = texture(weather, cloud_at);
	vec4 detail = texture(weather, swirl * 1.68 - seed * 0.7 - vec2(TIME * 0.018, TIME * 0.011));
	float cloud_ridge = texture(weather, cloud_at + vec2(0.018, -0.024)).r;
	float angle = atan(swirl.y, swirl.x + 0.0001);
	float bands = 0.5 + 0.5 * sin(angle * 3.0 + away * 11.0 + broad.g * 2.6);
	float cloud = smoothstep(0.15, 0.86, broad.r * 0.66 + detail.r * 0.24 + bands * 0.10);
	float billow = clamp(0.55 + (broad.r - cloud_ridge) * 2.7 + (detail.g - 0.5) * 0.30, 0.05, 0.97);
	float highlight = smoothstep(0.28, 0.83, cloud) * (0.50 + billow * 0.50);

	// Les gouttes proviennent d'une texture dédiée de traits effilés.
	vec2 rain_at = vec2(place.x * 2.8 + place.y * 1.2, place.y * 0.88 - TIME * 0.68) + seed;
	float rain = smoothstep(0.10, 0.58, texture(weather, rain_at).b) * smoothstep(0.18, 0.64, cloud);

	// Illuminations lentes et espacées, déphasées par tempête (pas de stroboscope).
	float flash_cycle = TIME / 5.2 + weather_seed * 0.37;
	float flash_time = fract(flash_cycle);
	float hit = step(0.52, fract(sin(floor(flash_cycle) * 12.9898 + weather_seed) * 43758.5453));
	float flash = hit * smoothstep(0.015, 0.05, flash_time) * (1.0 - smoothstep(0.06, 0.15, flash_time));
	float filament = texture(weather, swirl * 0.83 + seed).a * smoothstep(0.35, 0.78, cloud);

	vec3 color = mix(dark.rgb, light.rgb, highlight);
	color *= 0.87 + broad.g * 0.18;
	color = mix(color, light.rgb * 1.06, rain * 0.30);
	color += vec3(0.60, 0.75, 0.94) * flash * (cloud * 0.30 + filament * 0.65);

	// Toute la géométrie, l'animation et la limite de jeu restent inchangées.
	float rim = smoothstep(0.945, 0.974, away) * (1.0 - smoothstep(0.987, 1.0, away));
	float wisps = 0.91 + (detail.r - 0.5) * 0.055;
	float outer = 1.0 - smoothstep(wisps, 1.0, away);
	float body = mix(0.52, 0.84, cloud) * outer;
	color = mix(color, light.rgb * 1.13, rim * (0.36 + detail.g * 0.24));
	ALBEDO = color;
	ALPHA = clamp(max(body, rim * 0.66) * strength, 0.0, 1.0);
}

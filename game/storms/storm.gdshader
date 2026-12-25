shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Bancs d'orage semi-transparents vus de haut, sans anneau ni spirale.
// L'empreinte visuelle est découplée du rayon de simulation.

uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_banks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rain_streaks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightning_bolts : filter_linear_mipmap, repeat_disable;
uniform vec4 dark : source_color = vec4(0.075, 0.105, 0.15, 1.0);
uniform vec4 light : source_color = vec4(0.84, 0.87, 0.90, 1.0);
instance uniform float strength = 1.0;
instance uniform float weather_seed = 0.0;

varying vec2 place;

float random_value(float n) {
	return fract(sin(n * 12.9898 + 78.233) * 43758.5453);
}

float bolt_channel(vec4 data, float variant) {
	if (variant < 1.0) { return data.r; }
	if (variant < 2.0) { return data.g; }
	if (variant < 3.0) { return data.b; }
	return data.a;
}

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	// Orientation propre à chaque tempête ; les lobes se déplacent en
	// translation et se déforment légèrement, sans rotation de cyclone forcée.
	float angle = sin(weather_seed * 2.399963) * 0.42;
	mat2 orient = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	vec2 q = orient * place;
	vec2 seed = vec2(weather_seed * 0.23, weather_seed * 0.41);
	vec2 wind = vec2(0.78, -0.62);
	vec2 turbulence_at = q * 0.51 + seed + wind * TIME * 0.011;
	// Only very broad, low-frequency flow. Fine UV noise used to tear the
	// cloud silhouettes into unnatural-looking jagged shapes.
	vec2 turbulence = vec2(textureLod(weather, turbulence_at, 5.0).g,
		textureLod(weather, turbulence_at + vec2(0.39, 0.27), 5.0).g) - 0.5;
	vec2 drift = wind * sin(TIME * 0.18 + weather_seed) * 0.075;
	vec2 main_uv = (q - drift + turbulence * 0.020) * 0.5 + 0.5;
	vec2 other_uv = (q + drift * 1.35 - turbulence.yx * 0.028) * 0.5 + 0.5;
	vec4 main_bank = texture(cloud_banks, main_uv);
	vec4 other_bank = texture(cloud_banks, other_uv);

	// Les textures stockent l'opacité optique et l'éclairage d'un volume
	// précalculé, pas simplement un bruit plaqué sur un disque.
	float upper = main_bank.r * 0.93;
	float lower = other_bank.b * 0.76;
	float cover = upper + lower * (1.0 - upper);
	float upper_light = smoothstep(0.30, 0.86, main_bank.g);
	float lower_light = smoothstep(0.38, 0.87, other_bank.a);
	vec3 upper_color = mix(dark.rgb, light.rgb, upper_light);
	vec3 lower_color = mix(dark.rgb * 0.73, light.rgb * 0.60, lower_light);
	vec3 clouds = (upper_color * upper + lower_color * lower * (1.0 - upper)) / max(cover, 0.001);

	// Deux plans apparents de pluie, alignés sur le vent. La texture défile
	// continuellement, et le vent entraîne également les bancs de nuages.
	vec2 rain_uv = vec2(q.x * 0.76 + q.y * 0.47, q.y * 0.72) + seed;
	float far_rain = texture(rain_streaks, rain_uv * 1.65 - vec2(TIME * 0.30, TIME * 0.61)).g;
	float near_rain = texture(rain_streaks, rain_uv - vec2(TIME * 0.43, TIME * 0.88)).r;
	float rain_area = smoothstep(0.035, 0.46, max(cover, other_bank.b * 0.80));
	float rain = clamp(smoothstep(0.025, 0.47, near_rain) * 0.61 +
		smoothstep(0.018, 0.40, far_rain) * 0.34, 0.0, 1.0) * rain_area;
	rain *= mix(0.38, 1.0, smoothstep(0.18, 0.75, other_bank.b + main_bank.r * 0.35));
	float haze = rain_area * (0.035 + 0.075 * other_bank.b);
	vec3 rain_color = mix(dark.rgb, light.rgb, 0.50);

	// Éclairs courts et espacés, un tracé différent à chaque cycle. Halo
	// localisé dans les nuages : ni stroboscope ni flash plein écran.
	float cycle = TIME / 5.8 + weather_seed * 0.37;
	float index = floor(cycle);
	float event_seed = index + weather_seed * 41.31;
	float phase = fract(cycle);
	float flash = step(0.28, random_value(event_seed)) *
		smoothstep(0.015, 0.024, phase) * (1.0 - smoothstep(0.039, 0.083, phase));
	vec2 strike = vec2(random_value(event_seed + 19.3), random_value(event_seed + 51.7)) - 0.5;
	vec2 bolt_uv = (q - strike * 0.56) * 1.15 + 0.5;
	float variant = floor(random_value(event_seed + 91.2) * 4.0);
	float bolt = bolt_channel(texture(lightning_bolts, bolt_uv), variant) * flash;
	float glow = bolt_channel(textureLod(lightning_bolts, bolt_uv, 4.0), variant) * flash;
	bolt *= smoothstep(0.10, 0.45, cover);
	glow *= rain_area;
	clouds += vec3(0.32, 0.43, 0.65) * glow * 2.8;
	clouds = mix(clouds, vec3(0.84, 0.94, 1.0), clamp(bolt * 1.55, 0.0, 1.0));

	float rain_alpha = clamp(rain * 0.36 + haze, 0.0, 0.46);
	float alpha = cover + rain_alpha * (1.0 - cover);
	vec3 color = (clouds * cover + rain_color * rain_alpha * (1.0 - cover)) / max(alpha, 0.001);
	// Rain is mostly beneath the cloud tops, not white hatching over them.
	color = mix(color, rain_color, rain * (0.16 + 0.23 * (1.0 - upper)));
	// Les bords physiques du quad doivent rester invisibles, même lorsque
	// le vent déplace une volute. Aucun contour circulaire n'est dessiné.
	float edge = 1.0 - smoothstep(0.90, 1.0, max(abs(place.x), abs(place.y)));
	ALBEDO = color;
	ALPHA = clamp(max(alpha, bolt * 0.86) * edge * strength, 0.0, 1.0);
}

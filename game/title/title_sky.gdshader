shader_type sky;
// Ciel de l'écran de lancement : soleil bas, nuages d'alizés qui dérivent.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.05, 0.36, 0.6);
uniform vec3 middle : source_color = vec3(0.22, 0.62, 0.76);
uniform vec3 horizon : source_color = vec3(1.0, 0.82, 0.58);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.6);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.93, 0.82);
uniform vec3 cloud_shade : source_color = vec3(0.6, 0.6, 0.72);
/// Part du ciel couverte.
uniform float cover = 0.5;
uniform float drift = 0.0016;

float billow(vec2 at) {
	float broad = texture(noise, at).r;
	float puffs = texture(noise, at * 2.7 + 0.31).g;
	float edges = texture(noise, at * 7.3 + 0.17).b;
	return broad * 0.55 + puffs * 0.3 + edges * 0.15;
}

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.16, height));
	color = mix(color, zenith, smoothstep(0.1, 0.6, height));
	float toward_sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += sun_color * (pow(toward_sun, 6.0) * 0.22 + pow(toward_sun, 60.0) * 0.4);
	if (!AT_CUBEMAP_PASS) {
		color += sun_color * smoothstep(0.9992, 0.9996, toward_sun) * 4.0;
	}
	// Nuages à plat, vus en perspective : ils s'écrasent vers l'horizon.
	if (EYEDIR.y > 0.0) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.12) * 0.11 + vec2(TIME * drift, TIME * drift * 0.4);
		float mass = billow(at);
		float toward_light = billow(at + normalize(LIGHT0_DIRECTION.xz + 0.001) * 0.018);
		float edge = 1.0 - cover;
		float body = smoothstep(edge, edge + 0.2, mass) * smoothstep(0.015, 0.1, EYEDIR.y);
		float lit = clamp(0.55 + (mass - toward_light) * 6.0, 0.0, 1.0);
		vec3 cloud = mix(cloud_shade, cloud_light, lit);
		cloud += sun_color * pow(toward_sun, 8.0) * 0.35;
		color = mix(color, mix(cloud, horizon, (1.0 - smoothstep(0.02, 0.22, height)) * 0.55), body * 0.9);
	}
	COLOR = color;
}

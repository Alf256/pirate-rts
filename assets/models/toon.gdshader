shader_type spatial;
render_mode cull_back;
// Faction indigène : aplats peints par sommet, en trois tons nets comme sur les dessins.

uniform vec3 shade : source_color = vec3(0.60, 0.50, 0.62);
// Le soleil du jeu est fort : sans cela, il délave les couleurs des dessins.
uniform float brightness = 0.62;
uniform vec3 gleam : source_color = vec3(1.0, 0.95, 0.75);

void fragment() {
	vec3 color = COLOR.rgb * brightness;
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT) * ATTENUATION;
	vec3 tone = mix(shade, vec3(1.0), smoothstep(0.16, 0.2, facing));
	tone = mix(tone, gleam * 1.06, smoothstep(0.9, 0.93, facing));
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}

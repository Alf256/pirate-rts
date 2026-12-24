shader_type spatial;
render_mode cull_disabled;
// Bois, pierres et tuiles. Les recoins sont assombris d'avance : la lumière
// reçue par chaque sommet est dans UV2.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec3 pigment = texture(albedo, UV).rgb;
	ALBEDO = pigment * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	AO = light;
	// Historique : bois sec, plâtre et pierre mate, avec une légère variation locale.
	float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
	ROUGHNESS = mix(0.9, 0.76, smoothstep(0.12, 0.6, value));
	SPECULAR = 0.3;
}

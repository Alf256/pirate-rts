shader_type spatial;
render_mode cull_disabled;
// Bois, pierres, tuiles et coques. Les recoins sont assombris d'avance : la lumière
// reçue par chaque sommet est dans UV2.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	ALBEDO = texture(albedo, UV).rgb * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = texture(relief, UV).rgb;
	AO = light;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}

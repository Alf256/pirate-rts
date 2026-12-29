shader_type spatial;
stencil_mode write, compare_always, 1;
// Roche sculptée : la forme vient du modèle libre, les couleurs de la palette du jeu.
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 up;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	float light = dot(textureLod(albedo, UV, 1.5).rgb, vec3(0.3, 0.59, 0.11));
	float bank = sin(world.y * 0.55 + sin(world.x * 0.12) * 1.5 + sin(world.z * 0.09) * 1.7) * 0.5 + 0.5;
	vec3 color = mix(vec3(0.44, 0.27, 0.15), vec3(0.74, 0.55, 0.34), smoothstep(0.25, 0.75, bank));
	color *= mix(0.55, 1.35, smoothstep(0.08, 0.5, light));
	float moss = smoothstep(0.88, 0.97, normalize(up).y + (light - 0.3) * 0.3) * smoothstep(1.0, 3.0, world.y);
	color = mix(color, vec3(0.13, 0.23, 0.045) * mix(0.7, 1.3, light * 2.0), moss * 0.85);
	color *= mix(vec3(0.42, 0.42, 0.4), vec3(1.0), smoothstep(-0.2, 0.9, world.y));
	ALBEDO = color;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}

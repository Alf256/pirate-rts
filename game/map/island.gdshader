shader_type spatial;
// Sable, herbe, sous-bois et roche mélangés selon la hauteur, la pente et du bruit.

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wet_sand : source_color;
uniform vec3 sand : source_color;
uniform vec3 grass : source_color;
uniform vec3 forest : source_color;
uniform vec3 rock : source_color;

varying vec3 ground;
varying float steepness;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	steepness = 1.0 - NORMAL.y;
}

void fragment() {
	vec3 broad = texture(noise, ground.xz * 0.004).rgb;
	vec3 fine = texture(noise, ground.xz * 0.031).rgb;
	float height = ground.y + (fine.r - 0.5) * 1.6;
	vec3 color = mix(wet_sand, sand, smoothstep(-0.2, 0.7, height));
	vec3 plants = mix(grass, forest, smoothstep(0.35, 0.65, broad.g * 0.6 + fine.g * 0.4));
	color = mix(color, plants, smoothstep(1.3, 2.1, height + (broad.b - 0.5) * 1.5));
	color = mix(color, rock, smoothstep(0.12, 0.2, steepness + (fine.g - 0.5) * 0.09));
	float greenery = smoothstep(1.3, 2.1, height);
	ALBEDO = color * (1.0 + (fine.b - 0.5) * mix(0.25, 0.6, greenery));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	float bump = texture(noise, ground.xz * 0.05).b;
	NORMAL = normalize(NORMAL - mix(0.5, 1.6, greenery) * (dFdx(bump) * normalize(dFdx(VERTEX)) + dFdy(bump) * normalize(dFdy(VERTEX))));
}

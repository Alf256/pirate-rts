shader_type spatial;
stencil_mode write, compare_always, 1;
// Sol du style cartoon : les mêmes terrains que island.gdshader, en aplats aux bords nets.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// Humidité, mangrove, puis marques, comme dans island.gdshader.
uniform sampler2D moisture_map : filter_linear, repeat_disable;
uniform sampler2D swamp_map : filter_linear, repeat_disable;
uniform sampler2D marks : filter_linear, repeat_disable, hint_default_black;
// Roche dessinée par tools/models/cartoon_rock.py, et unités de carte que couvre l'image.
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float ROCK_TILE = 19.0;
uniform vec4 map_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float brightness = 0.62;

uniform vec3 sand : source_color = vec3(0.95, 0.82, 0.53);
uniform vec3 wet_sand : source_color = vec3(0.80, 0.64, 0.38);
uniform vec3 grass : source_color = vec3(0.495, 0.71, 0.13);
uniform vec3 jungle : source_color = vec3(0.33, 0.58, 0.13);
uniform vec3 straw : source_color = vec3(0.85, 0.74, 0.36);
uniform vec3 earth : source_color = vec3(0.64, 0.48, 0.31);
uniform vec3 mud : source_color = vec3(0.42, 0.42, 0.24);
uniform vec3 foam : source_color = vec3(0.95, 0.98, 0.92);
uniform vec3 shade : source_color = vec3(0.60, 0.50, 0.62);

// La lune du jeu est très bleue : un aplat clair y virerait au bleu vif.
const vec3 INK = vec3(0.05, 0.03, 0.02);
const vec3 MOONLIT = vec3(1.5, 1.2, 0.7);
global uniform float night;

varying vec3 ground;
varying vec3 up;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// Bord net, large d'un pixel.
float cut(float edge, float value) {
	float soft = max(fwidth(value), 0.0001);
	return smoothstep(edge - soft, edge + soft, value);
}

// Aplat à deux tons, avec des taches plus claires.
vec3 flat_tone(vec3 color, float spots) {
	color = mix(color, color * vec3(0.84, 0.88, 0.86), cut(0.56, spots));
	return mix(color, color * vec3(1.13, 1.08, 1.12), cut(0.6, 1.0 - spots));
}

// Vue de côté sur les parois, par-dessus sur les replats : le dessin ne s'étire pas. Une seule face
// à la fois, pour que ses traits restent nets.
vec3 rock_at(vec3 broad) {
	vec3 facing = abs(normalize(up)) * vec3(1.0, 0.8, 1.0);
	vec3 spot = ground / ROCK_TILE;
	vec3 across = dFdx(spot);
	vec3 along = dFdy(spot);
	vec3 color;
	if (facing.y > max(facing.x, facing.z)) {
		color = textureGrad(rock, spot.xz, across.xz, along.xz).rgb;
	} else if (facing.x > facing.z) {
		color = textureGrad(rock, -spot.zy, -across.zy, -along.zy).rgb;
	} else {
		color = textureGrad(rock, vec2(spot.x, -spot.y), vec2(across.x, -across.y), vec2(along.x, -along.y)).rgb;
	}
	// De grands pans plus clairs ou plus sombres cachent la répétition.
	float bank = texture(noise, vec2(ground.y * 0.012 + broad.g * 0.3, broad.r)).r;
	color *= mix(vec3(0.84, 0.82, 0.86), vec3(1.06, 1.04, 1.0), cut(0.5, bank));
	return color;
}

void fragment() {
	// Lu flou, le grain disparaît et les bords ondulent en grandes courbes.
	vec3 broad = texture(noise, ground.xz * 0.004).rgb;
	vec3 fine = textureLod(noise, ground.xz * 0.031, 4.0).rgb;
	float height = ground.y + (fine.r - 0.5) * 1.8;
	// Mêmes formules que landscape.gd et island.gdshader.
	vec2 at = (ground.xz - map_area.xy) / map_area.zw;
	vec2 mark = texture(marks, at).rg;
	float moisture = 0.58 + (texture(moisture_map, at).r * 2.0 - 1.0) * 1.15;
	float swamp = smoothstep(0.14, 0.26, texture(swamp_map, at).r * 2.0 - 1.0);
	swamp *= smoothstep(0.31, 0.5, moisture) * (1.0 - mark.g);
	swamp = (swamp + (fine.b - 0.5) * 0.3) * (1.0 - smoothstep(0.9, 2.2, height));
	moisture += 0.24 * smoothstep(8.0, 34.0, ground.y);
	moisture += (fine.g - 0.5) * 0.12 + (broad.b - 0.5) * 0.06;
	float steepness = 1.0 - normalize(up).y;
	float spots = mix(fine.b, broad.g, 0.35);

	vec3 color = flat_tone(sand, spots);
	float inland = height + (broad.b - 0.5) * 1.1;
	// Un liseré sombre sépare l'herbe du sable, comme un trait de pinceau.
	color = mix(color, sand * vec3(0.72, 0.66, 0.6), cut(1.24, inland));
	vec3 soil = flat_tone(grass, spots);
	soil = mix(soil, flat_tone(jungle, spots), cut(0.5, moisture) * cut(15.0, height + (fine.b - 0.5) * 10.0));
	soil = mix(soil, flat_tone(straw, spots), 1.0 - cut(0.165, moisture));
	color = mix(color, soil, cut(1.3, inland));
	color = mix(color, flat_tone(earth, spots), cut(0.38, mark.r + (fine.b - 0.5) * 0.5));
	color = mix(color, flat_tone(mud, spots), cut(0.5, swamp));
	float bare = mix(0.36, 0.12, smoothstep(44.0, 78.0, height + (broad.b - 0.5) * 24.0));
	float stone = cut(bare, steepness + (fine.g - 0.5) * 0.16);
	// L'encre du bord cerne la roche, comme un dessin posé sur l'herbe.
	// Sa largeur se mesure au sol : sur une pente régulière, elle ferait de grandes taches.
	float over = steepness + (fine.g - 0.5) * 0.16 - bare;
	float ground_per_pixel = max(length(fwidth(ground)), 0.0001);
	float outside = -over / max(fwidth(over), 0.00001) * ground_per_pixel;
	color = mix(color, INK, (1.0 - smoothstep(0.18, 0.18 + ground_per_pixel, outside)) * step(fwidth(over), 0.2));
	color = mix(color, rock_at(broad), stone);

	// La vague monte sur la plage, bordée d'un trait d'écume.
	float edge = ground.y + (texture(noise, ground.xz * 0.013).g - 0.5) * 0.16;
	float reach = 0.14 + 0.07 * sin(TIME * 0.8 + broad.b * 25.0);
	color = mix(color, wet_sand, (1.0 - cut(0.45, edge)) * (1.0 - stone));
	color = mix(foam, color, cut(reach, edge));
	ALBEDO = color * brightness * mix(vec3(1.0), MOONLIT, night);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT) * ATTENUATION;
	vec3 tone = mix(shade, vec3(1.0), smoothstep(0.16, 0.2, facing));
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}

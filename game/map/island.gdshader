shader_type spatial;
// Six sols dessinés, mélangés selon le paysage, la hauteur et la pente.

const int SAND = 0;
const int GRASS = 1;
const int JUNGLE = 2;
const int DRY_GRASS = 3;
const int ROCK = 4;
const int EARTH = 5;
// Unités de carte couvertes par une image.
const float TILE = 9.0;

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray grounds : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// Humidité, mangrove, puis marques : terre battue, prairie dégagée, grève d'un port.
uniform sampler2D moisture_map : filter_linear, repeat_disable;
uniform sampler2D swamp_map : filter_linear, repeat_disable;
uniform sampler2D marks : filter_linear, repeat_disable, hint_default_black;
// Origine et taille, sur la carte, de ces trois images.
uniform vec4 map_area = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 ground;
varying vec3 up;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// Une seconde lecture, plus large et tournée, casse la répétition vue de loin.
vec3 paint(int kind, vec2 place, vec2 dx, vec2 dy) {
	vec3 near = textureGrad(grounds, vec3(place, float(kind)), dx, dy).rgb;
	vec2 turned = vec2(place.x * 0.21 + place.y * 0.13, place.y * 0.21 - place.x * 0.13);
	vec3 far = textureGrad(grounds, vec3(turned, float(kind)), dx * 0.25, dy * 0.25).rgb;
	return mix(near, far, 0.35);
}

void add(inout vec3 color, inout float depth, float weight, vec3 layer) {
	// Le relief du dessin décide où un sol cède à l'autre.
	float height = dot(layer, vec3(0.33));
	float share = clamp((weight - 0.5) * 1.6 + 0.5 + (height - depth) * 0.9 * step(0.001, weight), 0.0, 1.0);
	share *= smoothstep(0.0, 0.12, weight);
	share = mix(share, 1.0, smoothstep(0.88, 1.0, weight));
	color = mix(color, layer, share);
	depth = mix(depth, height, share);
}

void fragment() {
	vec3 broad = texture(noise, ground.xz * 0.004).rgb;
	vec3 fine = texture(noise, ground.xz * 0.031).rgb;
	vec2 place = ground.xz / TILE;
	vec2 dx = dFdx(place);
	vec2 dy = dFdy(place);
	float height = ground.y + (fine.r - 0.5) * 1.8;
	// Mêmes formules que landscape.gd.
	vec2 at = (ground.xz - map_area.xy) / map_area.zw;
	vec2 mark = texture(marks, at).rg;
	float moisture = 0.58 + (texture(moisture_map, at).r * 2.0 - 1.0) * 1.15;
	float swamp = smoothstep(0.14, 0.26, texture(swamp_map, at).r * 2.0 - 1.0);
	swamp *= smoothstep(0.31, 0.5, moisture) * (1.0 - mark.g);
	swamp = smoothstep(0.35, 0.65, swamp + (fine.b - 0.5) * 0.3) * (1.0 - smoothstep(0.9, 2.2, height));
	moisture += (fine.g - 0.5) * 0.12 + (broad.b - 0.5) * 0.06;
	float steepness = 1.0 - normalize(up).y;

	vec3 color = paint(SAND, place, dx, dy) * vec3(0.84, 0.82, 0.8);
	float relief = dot(color, vec3(0.33));
	float inland = smoothstep(0.9, 1.75, height + (broad.b - 0.5) * 1.1);
	float dry = inland * (1.0 - smoothstep(0.27, 0.36, moisture));
	float wild = inland * smoothstep(0.45, 0.54, moisture);
	if (inland > 0.001) {
		add(color, relief, inland, paint(GRASS, place, dx, dy) * mix(vec3(0.6, 0.72, 0.6), vec3(0.88, 0.86, 0.66), broad.g));
	}
	if (dry > 0.001) {
		vec3 straw = paint(DRY_GRASS, place, dx, dy);
		straw = mix(straw, vec3(dot(straw, vec3(0.33))), 0.22);
		add(color, relief, dry, straw * mix(vec3(0.62, 0.74, 0.58), vec3(0.88, 0.84, 0.74), broad.g));
	}
	if (wild > 0.001) {
		add(color, relief, wild, paint(JUNGLE, place, dx, dy) * mix(0.95, 1.35, fine.g));
	}
	float earth = max(swamp, smoothstep(0.1, 0.6, mark.r + (fine.b - 0.5) * 0.5) * 0.9);
	if (earth > 0.001) {
		add(color, relief, earth, paint(EARTH, place, dx, dy) * mix(vec3(1.35, 1.42, 1.42), vec3(0.62, 0.74, 0.74), swamp));
	}
	float stone = smoothstep(0.17, 0.27, steepness + (fine.g - 0.5) * 0.12);
	if (stone > 0.001) {
		// Plaquée sur la pente, pour ne pas s'étirer sur les falaises.
		vec2 side = abs(up.x) > abs(up.z) ? ground.zy : ground.xy;
		side = vec2(side.x, -side.y) / TILE;
		add(color, relief, stone, paint(ROCK, side, dFdx(side), dFdy(side)) * mix(0.85, 1.12, broad.r));
	}
	// Chaque vague monte un peu sur la plage et laisse le sable plus sombre.
	float edge = ground.y + (texture(noise, ground.xz * 0.013).g - 0.5) * 0.16;
	float wet = 1.0 - smoothstep(0.1, 0.5, edge);
	color *= mix(vec3(1.0), vec3(0.62, 0.56, 0.48), wet) * (0.86 + 0.28 * broad.r);
	float reach = 0.14 + 0.07 * sin(TIME * 0.8 + broad.b * 25.0);
	color = mix(color, vec3(0.36, 0.7, 0.62), 0.75 * (1.0 - smoothstep(reach - 0.12, reach, edge)));
	float swash = smoothstep(0.05 + fine.b * 0.03, 0.0, abs(edge - reach)) * smoothstep(0.2, 0.5, fine.b);
	color = mix(color, vec3(0.9, 0.9, 0.84), swash);
	ALBEDO = color;
	ROUGHNESS = mix(1.0, 0.45, wet);
	SPECULAR = mix(0.1, 0.5, wet);

	// Relief déduit du dessin, en unités de carte.
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	float bump = relief * 0.06;
	vec3 first = cross(along, NORMAL);
	vec3 second = cross(NORMAL, across);
	float area = dot(across, first);
	vec3 tilt = sign(area) * (dFdx(bump) * first + dFdy(bump) * second);
	NORMAL = normalize(abs(area) * NORMAL - tilt);
}

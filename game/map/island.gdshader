shader_type spatial;
stencil_mode write, compare_always, 1;
// Six sols PBR : couleur et données linéaires hauteur, rugosité, occlusion.

const int SAND = 0;
const int GRASS = 1;
const int JUNGLE = 2;
const int DRY_GRASS = 3;
const int ROCK = 4;
const int EARTH = 5;
// Unités de carte couvertes par une image.
const float TILE = 12.0;
// La roche des parois se lit en plus grand.
const float CLIFF_TILE = 1.4;
// Niveau de flou où une image de sol n'est plus qu'une couleur.
const float MASS_BLUR = 7.0;

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray grounds : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surfaces : filter_linear_mipmap_anisotropic, repeat_enable;

// Humidité, mangrove, puis marques : terre battue, prairie dégagée, grève d'un port.
uniform sampler2D moisture_map : filter_linear, repeat_disable;
uniform sampler2D swamp_map : filter_linear, repeat_disable;
uniform sampler2D marks : filter_linear, repeat_disable, hint_default_black;
// Origine et taille, sur la carte, de ces trois images.
uniform vec4 map_area = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 ground;
varying vec3 up;
// Terre retournée par un boulet ou une pelle, et profondeur du trou, de 0 à 1.
varying vec2 dug;
// Ce qu'il reste à parcourir vers la nouvelle forme : l'ancienne est dans CUSTOM0 (IslandGround).
instance uniform float settling : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float whole = COLOR.r;
	float depth = 1.0 - COLOR.g;
	if (settling > 0.0) {
		VERTEX.y += CUSTOM0.x * settling;
		vec2 slope = mix(NORMAL.xz, CUSTOM0.yz, settling);
		NORMAL = normalize(vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.01)), slope.y));
		whole = mix(whole, CUSTOM0.w, settling);
		depth = clamp(depth - CUSTOM0.x * settling, 0.0, 1.0);
	}
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	dug = vec2(1.0 - whole, depth);
}

// Une seconde lecture, plus large et tournée, casse la répétition vue de loin. Une autre,
// plus serrée, garde des brins et des grains nets quand on zoome.
vec3 paint(int kind, vec2 place, vec2 dx, vec2 dy) {
	vec3 near = textureGrad(grounds, vec3(place, float(kind)), dx, dy).rgb;
	float close = 1.0 - smoothstep(0.02, 0.06, length(dx) * TILE);
	if (close > 0.0) {
		vec3 tight = textureGrad(grounds, vec3(place * 2.3 + 0.37, float(kind)), dx * 2.3, dy * 2.3).rgb;
		near = mix(near, tight, 0.4 * close) * mix(1.0, 0.45 + 1.9 * dot(tight, vec3(0.6, 0.9, 0.3)), 0.5 * close);
	}
	vec2 turned = vec2(place.x * 0.21 + place.y * 0.13, place.y * 0.21 - place.x * 0.13);
	vec2 far_dx = vec2(dx.x * 0.21 + dx.y * 0.13, dx.y * 0.21 - dx.x * 0.13);
	vec2 far_dy = vec2(dy.x * 0.21 + dy.y * 0.13, dy.y * 0.21 - dy.x * 0.13);
	vec3 far = textureGrad(grounds, vec3(turned, float(kind)), far_dx, far_dy).rgb;
	vec3 color = mix(near, far, 0.25);
	if (kind == GRASS || kind == JUNGLE) {
		// L'herbe en grandes masses de couleur, au pinceau large ; ses brins ne se voient que de près.
		vec3 mass = textureLod(grounds, vec3(place, float(kind)), MASS_BLUR).rgb;
		color = mix(color, mass, 0.55 * (1.0 - 0.6 * close));
	}
	return color;
}

vec3 surface_at(int kind, vec2 place, vec2 dx, vec2 dy) {
	return textureGrad(surfaces, vec3(place, float(kind)), dx, dy).rgb;
}

void add(inout vec3 color, inout vec3 surface, float weight, vec3 layer, vec3 layer_surface) {
	// La hauteur réelle (canal rouge) guide le mélange, pas la luminosité de l'albedo.
	float share = clamp((weight - 0.5) * 1.6 + 0.5 + (layer_surface.r - surface.r) * 0.7 * step(0.001, weight), 0.0, 1.0);
	share *= smoothstep(0.0, 0.12, weight);
	share = mix(share, 1.0, smoothstep(0.88, 1.0, weight));
	color = mix(color, layer, share);
	surface = mix(surface, layer_surface, share);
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
	moisture += 0.24 * smoothstep(8.0, 34.0, ground.y);
	moisture += (fine.g - 0.5) * 0.12 + (broad.b - 0.5) * 0.06;
	float steepness = 1.0 - normalize(up).y;

	// La roche perce sur les pentes raides, et de plus en plus vers les sommets.
	float bare = mix(0.3, 0.06, smoothstep(44.0, 78.0, height + (broad.b - 0.5) * 24.0));
	float stone = smoothstep(bare, bare + 0.12, steepness + (fine.g - 0.5) * 0.16);
	float inland = smoothstep(0.9, 1.75, height + (broad.b - 0.5) * 1.1);
	float dry = inland * (1.0 - smoothstep(0.13, 0.2, moisture));
	// La palmeraie garde un sol d'herbe claire et de sable ; le sous-bois commence plus haut.
	float wild = inland * smoothstep(0.46, 0.54, moisture) * smoothstep(11.0, 19.0, height + (fine.b - 0.5) * 10.0);
	float sandy = inland * (1.0 - smoothstep(2.0, 6.5, height + (broad.g - 0.5) * 7.0)) * smoothstep(0.52, 0.7, fine.r);
	float earth = max(swamp, smoothstep(0.1, 0.6, mark.r + (fine.b - 0.5) * 0.5) * 0.9);

	// Sous la roche pleine, aucun sol ne se voit : rien à lire.
	vec3 color = vec3(0.0);
	vec3 surface = vec3(0.0);
	bool is_soil = stone < 1.0 || dug.x > 0.0;
	if (is_soil) {
		color = paint(SAND, place, dx, dy) * mix(vec3(0.72, 0.68, 0.62), vec3(0.9, 0.87, 0.83), smoothstep(0.35, 0.65, broad.g + (fine.g - 0.5) * 0.4));
		surface = surface_at(SAND, place, dx, dy);
	}
	if (is_soil && inland > 0.001) {
		add(color, surface, inland - sandy * 0.75, paint(GRASS, place, dx, dy) * mix(vec3(0.50, 0.86, 0.60), vec3(1.05, 1.16, 0.60), smoothstep(0.3, 0.7, broad.g * 0.6 + fine.r * 0.4)), surface_at(GRASS, place, dx, dy));
	}
	// Des plaques de feuilles basses et de paille rompent la prairie, par endroits usée à nu.
	float patchy = texture(noise, ground.xz * 0.0125).b + (fine.r - 0.5) * 0.25;
	float leafy = (inland - sandy) * (1.0 - dry) * smoothstep(0.54, 0.66, patchy) * 0.85;
	float worn = (inland - sandy) * (1.0 - dry) * smoothstep(0.36, 0.26, patchy) * 0.5;
	if (is_soil && leafy > 0.001) {
		add(color, surface, leafy, paint(JUNGLE, place, dx, dy) * vec3(0.62, 1.05, 0.72), surface_at(JUNGLE, place, dx, dy));
	}
	if (is_soil && worn > 0.001) {
		add(color, surface, worn, paint(DRY_GRASS, place, dx, dy) * vec3(0.84, 0.86, 0.75), surface_at(DRY_GRASS, place, dx, dy));
	}
	if (is_soil && dry > 0.001) {
		vec3 straw = paint(DRY_GRASS, place, dx, dy);
		straw = mix(straw, vec3(dot(straw, vec3(0.33))), 0.22);
		add(color, surface, dry, straw * mix(vec3(0.85, 0.89, 0.78), vec3(1.03, 0.99, 0.9), broad.g), surface_at(DRY_GRASS, place, dx, dy));
	}
	if (is_soil && wild > 0.001) {
		add(color, surface, wild, paint(JUNGLE, place, dx, dy) * mix(0.98, 1.2, fine.g), surface_at(JUNGLE, place, dx, dy));
	}
	if (is_soil && earth > 0.001) {
		add(color, surface, earth, paint(EARTH, place, dx, dy) * mix(vec3(1.18, 1.25, 1.25), vec3(0.64, 0.75, 0.73), swamp), surface_at(EARTH, place, dx, dy));
	}
	if (dug.x > 0.001) {
		// Terre fraîche, plus sombre au fond.
		float churned = smoothstep(0.15, 0.75, dug.x + (fine.b - 0.5) * 0.7);
		vec3 soil = paint(EARTH, place * 1.7, dx * 1.7, dy * 1.7) ;
		soil = mix(vec3(dot(soil, vec3(0.33))) * vec3(1.12, 0.96, 0.78), soil, 0.45);
		soil *= mix(1.0, 0.42, clamp(dug.y * 1.8, 0.0, 1.0));
		add(color, surface, churned, soil, surface_at(EARTH, place * 1.7, dx * 1.7, dy * 1.7));
	}
	stone *= 1.0 - smoothstep(0.05, 0.4, dug.x);
	vec3 spot = ground / (TILE * CLIFF_TILE);
	vec3 spot_dx = dFdx(spot);
	vec3 spot_dy = dFdy(spot);
	if (stone > 0.001) {
		// Vue par-dessus sur les pentes douces, de côté sur les parois : jamais étirée.
		// Un côté à peine visible ne se lit pas.
		vec3 facing = max(pow(abs(normalize(up)), vec3(5.0)) - 0.004, 0.0);
		facing /= facing.x + facing.y + facing.z;
		vec3 rock = vec3(0.0);
		vec3 rock_surface = vec3(0.0);
		if (facing.x > 0.0) {
			rock += facing.x * paint(ROCK, spot.zy, spot_dx.zy, spot_dy.zy);
			rock_surface += facing.x * surface_at(ROCK, spot.zy, spot_dx.zy, spot_dy.zy);
		}
		if (facing.y > 0.0) {
			rock += facing.y * paint(ROCK, spot.xz, spot_dx.xz, spot_dy.xz);
			rock_surface += facing.y * surface_at(ROCK, spot.xz, spot_dx.xz, spot_dy.xz);
		}
		if (facing.z > 0.0) {
			rock += facing.z * paint(ROCK, spot.xy, spot_dx.xy, spot_dy.xy);
			rock_surface += facing.z * surface_at(ROCK, spot.xy, spot_dx.xy, spot_dy.xy);
		}
		// Des bancs de calcaire clair, à peine ondulés, donnent l'échelle des parois.
		float bank = texture(noise, vec2(ground.y * 0.021 + broad.g * 0.18, 0.37)).r;
		rock *= mix(vec3(0.62, 0.59, 0.56), vec3(1.02, 0.96, 0.86), smoothstep(0.35, 0.65, bank));
		// Les fentes sont sombres, et des coulures brunes descendent des corniches.
		rock *= mix(0.42, 1.12, smoothstep(0.2, 0.62, rock_surface.r)) * mix(0.75, 1.0, rock_surface.b);
		float streak = texture(noise, vec2((ground.x + ground.z) * 0.05, ground.y * 0.006)).r;
		rock = mix(rock, rock * vec3(0.78, 0.7, 0.6), smoothstep(0.5, 0.8, streak) * (1.0 - facing.y));
		// Un peu de mousse là où l'eau peut s'arrêter.
		float moss = smoothstep(0.35, 0.8, normalize(up).y + (fine.r - 0.5) * 0.8) * 0.45;
		rock = mix(rock, vec3(0.2, 0.25, 0.09) * (0.6 + rock_surface.r), moss * inland);
		add(color, surface, stone, rock * mix(0.9, 1.1, broad.r), rock_surface);
	}
	// Chaque vague monte un peu sur la plage et laisse le sable plus sombre.
	float edge = ground.y + (texture(noise, ground.xz * 0.013).g - 0.5) * 0.16;
	float wet = 1.0 - smoothstep(0.25, 0.7, edge);
	color *= mix(vec3(1.0), vec3(0.66, 0.63, 0.59), wet) * (0.86 + 0.28 * broad.r);
	float reach = 0.14 + 0.07 * sin(TIME * 0.8 + broad.b * 25.0);
	color = mix(color, vec3(0.36, 0.7, 0.62), 0.75 * (1.0 - smoothstep(reach - 0.12, reach, edge)));
	float swash = smoothstep(0.05 + fine.b * 0.03, 0.0, abs(edge - reach)) * smoothstep(0.2, 0.5, fine.b);
	color = mix(color, vec3(0.9, 0.9, 0.84), swash);
	ALBEDO = color;
	ROUGHNESS = mix(clamp(surface.g, 0.55, 1.0), 0.43, wet);
	AO = mix(clamp(surface.b, 0.0, 1.0), 1.0, wet * 0.3);
	SPECULAR = mix(0.1, 0.5, wet);

	// Relief déduit du dessin, en unités de carte.
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	float bump = surface.r * 0.17;
	vec3 first = cross(along, NORMAL);
	vec3 second = cross(NORMAL, across);
	float area = dot(across, first);
	vec3 tilt = sign(area) * (dFdx(bump) * first + dFdy(bump) * second);
	if (abs(area) > 0.000001) {
		NORMAL = normalize(abs(area) * NORMAL - tilt);
	}
}

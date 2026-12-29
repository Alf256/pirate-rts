// Outils du rendu peint : relire l'image du jeu et poser des coups de pinceau dessus.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2DArray strokes : filter_linear_mipmap_anisotropic, repeat_enable;

// Mêmes valeurs que tools/models/stroke_textures.py.
const float STROKE_SIZE = 512.0;
const float STROKE_DIRECTIONS = 8.0;
const float SEA_STROKES = 8.0;
// Les tailles en pixels valent pour un écran de cette hauteur.
const float SCREEN_HEIGHT = 900.0;
// Inclinaison de la vue : haut de l'écran sur la verticale, puis à plat sur la carte.
const float PAINT_RISE = 0.81649658;
const float PAINT_LEAN = 0.57735027;
// Droite de l'écran sur la carte, puis décalage des motifs : les touches restent collées au
// décor quand la caméra se déplace, et tournent avec elle sans glisser. Voir MatchCamera.
global uniform vec4 view_turn;

// Dépassement permis à la netteté : assez pour le grain, trop peu pour un halo.
const float OVERSHOOT = 0.02;

// Geste oblique, en angle doublé.
const vec2 IDLE_GESTURE = vec2(-0.22, 0.18);

// Couleurs adoucies : les mélanges y sont plus proches de ce que voit l'œil.
vec3 screen_color(vec2 uv, float blur) {
	return sqrt(max(textureLod(screen, uv, blur).rgb, 0.0));
}

float finish_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, at - cell);
	vec4 dice = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(cell, vec2(1.0, 57.0))) * 43758.5);
	return mix(mix(dice.x, dice.y, part.x), mix(dice.z, dice.w, part.x), part.y);
}

// Finition commune à toute l'image : ombres de nuages qui dérivent, lumières chaudes et
// ombres froides, comme sur une toile.
vec3 finished(vec3 color, vec3 world, float night_share) {
	vec2 at = world.xz * 0.011 + vec2(TIME * 0.008, TIME * 0.005);
	float cloud = finish_noise(at) * 0.55 + finish_noise(at * 2.3 + 7.0) * 0.28 + finish_noise(at * 5.1 + 3.0) * 0.17;
	cloud = smoothstep(0.5, 0.64, cloud) * (1.0 - night_share);
	color *= mix(vec3(1.0), vec3(0.74, 0.81, 0.93), cloud);
	float light = clamp(dot(color, vec3(0.3, 0.59, 0.11)), 0.0, 1.0);
	color *= mix(vec3(0.98, 0.99, 1.04), vec3(1.05, 1.005, 0.92), smoothstep(0.12, 0.62, light));
	color = mix(vec3(light), color, 1.06);
	return max(color, 0.0);
}

float brightness(vec3 color) {
	return dot(color, vec3(0.3, 0.59, 0.11));
}

vec3 view_position(vec2 uv, float depth, mat4 inverse_projection) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return view.xyz / view.w;
}

// Relief, teinte et taches d'une touche. `layer` peut tomber entre deux directions.
vec3 stroke_layer(vec2 spot, vec2 dx, vec2 dy, float layer) {
	float first = floor(layer);
	vec3 one = textureGrad(strokes, vec3(spot, mod(first, STROKE_DIRECTIONS)), dx, dy).rgb;
	vec3 two = textureGrad(strokes, vec3(spot, mod(first + 1.0, STROKE_DIRECTIONS)), dx, dy).rgb;
	return mix(one, two, smoothstep(0.3, 0.7, layer - first));
}

// Touches à la même taille sur l'écran à tous les zooms : deux tailles se relaient.
// `pixel` : taille d'un pixel dans le monde.
vec3 stroke_at(vec3 world, float pixel, float layer) {
	vec2 flat_place = vec2(
		dot(world.xz, view_turn.xy), dot(world.xz, vec2(-view_turn.y, view_turn.x))
	) + view_turn.zw;
	vec2 place = vec2(flat_place.x, flat_place.y * PAINT_LEAN - world.y * PAINT_RISE) / STROKE_SIZE;
	float zoom = log2(pixel);
	float size = exp2(floor(zoom));
	vec2 dx = dFdx(place) / size;
	vec2 dy = dFdy(place) / size;
	vec3 fine;
	vec3 broad;
	if (layer < 0.0) {
		fine = textureGrad(strokes, vec3(place / size, SEA_STROKES), dx, dy).rgb;
		broad = textureGrad(strokes, vec3(place / size * 0.5, SEA_STROKES), dx * 0.5, dy * 0.5).rgb;
	} else {
		fine = stroke_layer(place / size, dx, dy, layer);
		broad = stroke_layer(place / size * 0.5, dx * 0.5, dy * 0.5, layer);
	}
	return (mix(fine, broad, smoothstep(0.25, 0.75, fract(zoom))) - 0.5) * 5.0;
}

// Netteté : creuse l'écart avec le flou `blur`. Au bord d'un objet, le fond dépasserait en
// clair ou en sombre et dessinerait un halo : il reste dans les teintes de ses voisins.
vec3 sharpened(vec2 uv, vec2 texel, vec3 color, float blur, float strength) {
	vec3 low = color;
	vec3 high = color;
	for (int k = 0; k < 4; k++) {
		vec2 way = k < 2 ? vec2(float(k * 2 - 1), 0.0) : vec2(0.0, float(k * 2 - 5));
		vec3 near = screen_color(uv + way * texel, 0.0);
		low = min(low, near);
		high = max(high, near);
	}
	vec3 edge = (color - screen_color(uv, blur)) * strength;
	return clamp(color + edge, low - OVERSHOOT, high + OVERSHOOT);
}

// Direction des formes autour d'un pixel.
vec2 form_direction(vec2 uv, vec2 texel) {
	float lights[16];
	for (int k = 0; k < 16; k++) {
		vec2 cell = vec2(float(k % 4), float(k / 4)) - 1.5;
		lights[k] = brightness(screen_color(uv + cell * texel * 6.0, 2.0));
	}
	vec3 total = vec3(0.0);
	for (int y = 0; y < 3; y++) {
		for (int x = 0; x < 3; x++) {
			int k = y * 4 + x;
			float rise = lights[k + 5] - lights[k];
			float fall = lights[k + 1] - lights[k + 4];
			vec2 slope = vec2(rise + fall, rise - fall);
			total += vec3(slope * slope, slope.x * slope.y);
		}
	}
	// Sans forme nette, la main garde un geste oblique. Les angles doublés évitent les sauts :
	// une touche n'a ni début ni fin.
	vec2 twice = vec2(total.x - total.y, 2.0 * total.z) / (total.x + total.y + 0.004) + IDLE_GESTURE;
	float angle = 0.5 * atan(twice.y, twice.x) + 1.5707963;
	return vec2(cos(angle), sin(angle));
}

// Distance à la caméra de ce qui se voit en un point de l'écran.
float distance_at(vec2 uv, mat4 inverse_projection) {
	return -view_position(uv, texture(depth_texture, uv).r, inverse_projection).z;
}

// Écart de distance qu'une même surface peut prendre en `pixels` pixels, pente comprise.
// Au-delà, le voisin est un autre objet.
float same_surface(float pixels, float pixel) {
	return (pixels * 2.5 + 1.5) * pixel + 0.05;
}

// Touche de couleur : la moyenne du quartier le plus uni autour du pixel, étiré le long
// de `along`. Elle ne prend rien à un objet dressé à côté : sa couleur baverait autour de
// lui. `alone` : part des voisins qui sont sur la même surface.
vec3 dab(
	vec2 uv, vec2 texel, vec2 along, float radius, float here, float pixel,
	mat4 inverse_projection, out float alone
) {
	vec3 sums[4] = {vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0)};
	float squares[4] = {0.0, 0.0, 0.0, 0.0};
	float counts[4] = {0.0, 0.0, 0.0, 0.0};
	float kept = 0.0;
	vec2 step_along = along * texel * radius * 0.4;
	vec2 step_across = vec2(-along.y, along.x) * texel * radius * 0.32;
	float blur = max(log2(radius * 0.34), 0.0);
	for (int y = -3; y <= 3; y++) {
		for (int x = -3; x <= 3; x++) {
			vec2 spot = uv + float(x) * step_along + float(y) * step_across;
			float pixels = length(vec2(float(x) * 0.4, float(y) * 0.32)) * radius;
			if (abs(distance_at(spot, inverse_projection) - here) > same_surface(pixels, pixel)) {
				continue;
			}
			kept += 1.0;
			vec3 color = screen_color(spot, blur);
			float square = brightness(color);
			square *= square;
			if (x <= 0 && y <= 0) { sums[0] += color; squares[0] += square; counts[0] += 1.0; }
			if (x >= 0 && y <= 0) { sums[1] += color; squares[1] += square; counts[1] += 1.0; }
			if (x <= 0 && y >= 0) { sums[2] += color; squares[2] += square; counts[2] += 1.0; }
			if (x >= 0 && y >= 0) { sums[3] += color; squares[3] += square; counts[3] += 1.0; }
		}
	}
	vec3 mixed = vec3(0.0);
	float total = 0.0;
	for (int k = 0; k < 4; k++) {
		vec3 mean = sums[k] / max(counts[k], 1.0);
		float light = brightness(mean);
		float spread = max(squares[k] / max(counts[k], 1.0) - light * light, 0.0) + 0.002;
		float weight = counts[k] / (spread * spread);
		mixed += mean * weight;
		total += weight;
	}
	alone = kept / 49.0;
	return mixed / max(total, 1.0);
}

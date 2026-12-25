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
// Droite et haut de l'écran dans le monde, pour la caméra de la partie : les touches
// restent collées au décor quand elle se déplace.
const vec3 PAINT_RIGHT = vec3(0.70710678, 0.0, -0.70710678);
const vec3 PAINT_UP = vec3(-0.40824829, 0.81649658, -0.40824829);

// Geste oblique, en angle doublé.
const vec2 IDLE_GESTURE = vec2(-0.22, 0.18);

// Couleurs adoucies : les mélanges y sont plus proches de ce que voit l'œil.
vec3 screen_color(vec2 uv, float blur) {
	return sqrt(max(textureLod(screen, uv, blur).rgb, 0.0));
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
	vec2 place = vec2(dot(world, PAINT_RIGHT), -dot(world, PAINT_UP)) / STROKE_SIZE;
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

// Touche de couleur : la moyenne du quartier le plus uni autour du pixel, étiré le long
// de `along`.
vec3 dab(vec2 uv, vec2 texel, vec2 along, float radius) {
	vec3 sums[4] = {vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0)};
	float squares[4] = {0.0, 0.0, 0.0, 0.0};
	vec2 step_along = along * texel * radius * 0.4;
	vec2 step_across = vec2(-along.y, along.x) * texel * radius * 0.32;
	float blur = max(log2(radius * 0.34), 0.0);
	for (int y = -3; y <= 3; y++) {
		for (int x = -3; x <= 3; x++) {
			vec3 color = screen_color(uv + float(x) * step_along + float(y) * step_across, blur);
			float square = brightness(color);
			square *= square;
			if (x <= 0 && y <= 0) { sums[0] += color; squares[0] += square; }
			if (x >= 0 && y <= 0) { sums[1] += color; squares[1] += square; }
			if (x <= 0 && y >= 0) { sums[2] += color; squares[2] += square; }
			if (x >= 0 && y >= 0) { sums[3] += color; squares[3] += square; }
		}
	}
	vec3 mixed = vec3(0.0);
	float total = 0.0;
	for (int k = 0; k < 4; k++) {
		vec3 mean = sums[k] / 16.0;
		float light = brightness(mean);
		float spread = max(squares[k] / 16.0 - light * light, 0.0) + 0.002;
		float weight = 1.0 / (spread * spread);
		mixed += mean * weight;
		total += weight;
	}
	return mixed / total;
}

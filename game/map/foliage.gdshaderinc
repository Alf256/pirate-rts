#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://game/storms/wind.gdshaderinc"
// Plantes et rochers : feuilles découpées, qui se balancent au vent.
// UV2 porte la part du balancement, puis la lumière reçue sous le feuillage.

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.07;
// Vrai pour les espèces qui fleurissent.
uniform float blooms = 0.0;
// Part de sa hauteur dont une plante penche au plus fort d'une tempête.
uniform float storm_bend = 0.36;

#ifdef REAPED
// Part du champ récoltée pendant ce tour. COLOR porte le moment où un plant est coupé, puis
// ce qui reste de sa hauteur : il repousse tout le tour suivant.
instance uniform float reaped : hint_range(0.0, 1.0) = 0.0;
#endif

varying float shade;
varying vec3 tint;
varying float softness;
varying float crown;
varying flat vec4 blossom;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float phase = dot(root, vec2(0.11, 0.07));
	float gust = sin(TIME * 0.9 + phase) + 0.45 * sin(TIME * 2.3 + phase * 3.1 + VERTEX.x * 1.7);
	vec3 gale = gale_at(root);
	// Sans vent, comme sur l'écran titre, un balancement sur place.
	vec2 breeze = breeze_of(gale);
	bool is_windy = dot(sea_way, sea_way) > 0.0;
	VERTEX.xz += (is_windy ? breeze * (gust + 1.2) : vec2(0.8, 0.5) * gust) * sway * UV2.x;
	// Une tempête les plie dans le sens où elle avance, par rafales.
	float squall = 0.75 + 0.25 * sin(TIME * 1.3 + phase * 2.0) + 0.12 * sin(TIME * 7.0 + phase * 5.0 + VERTEX.y * 2.0);
	float bend = gale.z * squall * UV2.x * storm_bend * max(VERTEX.y - MODEL_MATRIX[3].y, 0.0);
	VERTEX.xz += gale.xy * bend;
	VERTEX.y -= bend * 0.3;
	softness = smoothstep(0.25, 0.5, UV2.x);
	shade = UV2.y;
	// Deux arbres voisins n'ont pas tout à fait la même couleur.
	vec2 dice = fract(sin(vec2(dot(root, vec2(12.99, 78.23)), dot(root, vec2(39.35, 11.14)))) * 4375.85);
	tint = mix(vec3(0.60, 0.98, 0.86), vec3(1.42, 1.16, 0.62), dice.x) * mix(0.84, 1.2, dice.y);
	// Quelques arbres sont en fleurs : flamboyants, jacarandas, frangipaniers.
	float third = fract(sin(dot(root, vec2(7.31, 51.7))) * 9341.7);
	blossom = third < 0.13 ? vec4(1.0, 0.16, 0.035, 1.0) : third < 0.20 ? vec4(0.95, 0.24, 0.42, 1.0)
		: third < 0.24 ? vec4(0.46, 0.25, 0.85, 1.0) : vec4(0.0);
#ifdef REAPED
	float age = fract(reaped - COLOR.r + 1.0);
	float ripe = smoothstep(0.06, 0.62, age);
	float grown = mix(1.0, mix(COLOR.g, 1.0, ripe), smoothstep(0.0, 0.008, age));
	VERTEX.y = mix(MODEL_MATRIX[3].y, VERTEX.y, grown);
	// Une jeune pousse est verte, un plant mûr tire sur l'or.
	tint = mix(vec3(0.82, 1.18, 0.72), vec3(1.14, 1.02, 0.76), ripe);
#endif
	// Le haut d'un arbre prend le soleil, son pied reste dans l'ombre : chacun se détache
	// de son voisin.
	crown = VERTEX.y - MODEL_MATRIX[3].y;
}

// Rectangles de tools/models/foliage.js (2048 x 4096).
float foliage_detail_layer(vec2 coords) {
	vec2 pixel = coords * vec2(2048.0, 4096.0);
	if ((pixel.y >= 1024.0 && pixel.y < 1536.0 && pixel.x >= 1024.0 && pixel.x < 1536.0)
		|| (pixel.y >= 2048.0 && pixel.y < 3072.0 && pixel.x >= 1536.0)
		|| (pixel.y >= 3072.0 && pixel.y < 3328.0 && pixel.x >= 1792.0)) {
		return DETAIL_WOOD;
	}
	if ((pixel.y >= 1536.0 && pixel.y < 2048.0 && pixel.x < 1024.0)
		|| (pixel.y >= 2048.0 && pixel.y < 3072.0 && pixel.x < 1024.0)
		|| (pixel.y >= 2048.0 && pixel.y < 2560.0 && pixel.x >= 1024.0 && pixel.x < 1536.0)
		|| (pixel.y >= 3072.0 && pixel.y < 3840.0 && pixel.x >= 1024.0 && pixel.x < 1792.0)) {
		return DETAIL_STONE;
	}
	return DETAIL_LEAF;
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	vec3 pigment = leaf.rgb;
	float layer = foliage_detail_layer(UV);
	vec4 detail = surface_sample(UV * vec2(9.0, 18.0), layer);
	float strength = layer == DETAIL_LEAF ? 0.28 : 0.55;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * strength) * tint * mix(0.65, 1.27, shade)
		* mix(vec3(0.50, 0.66, 0.74), vec3(1.34, 1.28, 1.06), smoothstep(0.3, 3.8, crown));
#ifndef REAPED
	if (layer == DETAIL_LEAF && crown > 1.5) {
		float light = dot(ALBEDO, vec3(0.3, 0.59, 0.11));
		ALBEDO = mix(ALBEDO, blossom.rgb * min(light * 5.0, 1.3), blooms * blossom.a * smoothstep(1.5, 2.6, crown) * smoothstep(0.35, 0.6, detail.a + 0.12));
	}
#endif
	// De loin, les brins fins se fondraient dans le vide : on les épaissit à mesure.
	vec2 texel = max(abs(dFdx(UV)), abs(dFdy(UV))) * vec2(2048.0, 4096.0);
	ALPHA = leaf.a * (1.0 + 0.3 * max(log2(max(texel.x, texel.y)), 0.0));
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	// Les feuilles sont éclairées comme une masse, sans envers.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = pigment * 0.6 * softness;
	ROUGHNESS = mix(mix(0.9, 0.76, softness), detail.b, 0.42);
	SPECULAR = 0.15;
}

// Ce que `cartoon_animals.py` range dans chaque point : la couleur dans `UV`, puis dans `UV2.x`
// 1 pour l'encre, et 2 de plus pour une marque de vieille baleine.

varying flat vec3 tint;
varying flat float inked;

vec3 unpack_tint(vec2 paint) {
	vec3 root = vec3(paint.x, floor(paint.y) / 255.0, (fract(paint.y) - 0.05) / 0.9);
	return root * root;
}

float ink_share(float kind) {
	return step(0.5, mod(kind, 2.0));
}

bool is_relic(float kind) {
	return kind > 1.5;
}

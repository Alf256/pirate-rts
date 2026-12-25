// Contour de la tempête, comme Storm.reach() : deux bosses (x, y) et trois bosses (z, w).
// Position dans la tempête ramenée à un disque : longueur 1 sur le contour.
vec2 unbent_by(vec2 at, vec4 bumps) {
	vec2 way = at / max(length(at), 0.0001);
	vec2 two = vec2(way.x * way.x - way.y * way.y, 2.0 * way.x * way.y);
	vec2 three = vec2(two.x * way.x - two.y * way.y, two.y * way.x + two.x * way.y);
	return at / (1.0 - length(bumps.xy) - length(bumps.zw) + dot(bumps.xy, two) + dot(bumps.zw, three));
}

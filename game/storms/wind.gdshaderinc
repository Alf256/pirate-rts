#include "res://game/storms/storm_outline.gdshaderinc"
// Vent de la mer et des tempêtes, réglé par StormWind : tout ce qui bouge le lit à sa
// propre place.

// Centre (x, z), rayon et force des deux plus fortes tempêtes.
global uniform vec4 storm_zone_a;
global uniform vec4 storm_zone_b;
global uniform vec4 storm_lobes_a;
global uniform vec4 storm_lobes_b;
// Sens où avance chacune : (x, z) de a, puis de b.
global uniform vec4 storm_ways;

// Sens du vent de la mer (x, z), ou zéro s'il n'y en a pas.
global uniform vec2 sea_way;

float gale_in(vec2 place, vec4 zone, vec4 bumps) {
	vec2 at = (place - zone.xy) / max(zone.z, 1.0);
	return zone.w * (1.0 - smoothstep(0.72, 1.0, length(unbent_by(at, bumps))));
}

// Sens du vent (x, z), puis sa force de 0 à 1. Nulle hors des tempêtes.
vec3 gale_at(vec2 place) {
	float a = gale_in(place, storm_zone_a, storm_lobes_a);
	float b = gale_in(place, storm_zone_b, storm_lobes_b);
	vec2 way = storm_ways.xy * a + storm_ways.zw * b;
	return vec3(way / max(length(way), 0.0001), max(a, b));
}

// Sens du vent, celui d'une tempête l'emportant sur celui de la mer. Zéro sans vent.
vec2 breeze_of(vec3 gale) {
	return mix(sea_way, gale.xy, smoothstep(0.0, 0.5, gale.z));
}

// Le même sens, dans le repère d'un modèle.
vec3 wind_in_model(vec2 way, mat4 model) {
	return normalize(vec3(
		dot(model[0].xz, way), dot(model[1].xz, way), dot(model[2].xz, way)
	) + vec3(0.00001, 0.0, 0.0));
}

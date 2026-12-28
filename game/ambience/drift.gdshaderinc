#include "res://game/storms/wind.gdshaderinc"
// Ce que le vent emporte : un carré de `tile` de côté se répète autour du point regardé. Rien
// n'apparaît d'un coup quand la vue glisse, et chaque chose reste à sa place sur la carte.

uniform float strength = 0.0;
uniform float tile = 160.0;
// Taille des choses à ce zoom.
uniform float size = 1.0;
uniform vec2 drift = vec2(0.0);
// Point regardé : (x, hauteur du sol, z).
uniform vec3 center = vec3(0.0);

// Place de cette chose, puis sa transparence près du bord du carré.
vec4 carried(vec4 dice, float pace) {
	vec2 at = dice.xy * tile + drift * pace - center.xz;
	at = mod(at + tile * 0.5, tile) - tile * 0.5;
	float away = max(abs(at.x), abs(at.y)) / (tile * 0.5);
	float calm = 1.0 - gale_at(center.xz + at).z;
	return vec4(
		center.x + at.x, center.y + (2.0 + dice.z * 11.0) * size, center.z + at.y,
		strength * calm * (1.0 - smoothstep(0.8, 1.0, away))
	);
}

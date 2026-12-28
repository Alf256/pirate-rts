#include "res://assets/models/toon_light.gdshaderinc"
// Faction indigène : aplats peints par sommet, en trois tons nets comme sur les dessins.

void fragment() {
	vec3 color = COLOR.rgb * brightness;
	ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

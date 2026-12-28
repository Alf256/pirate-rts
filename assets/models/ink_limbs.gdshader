shader_type spatial;
render_mode unshaded, cull_back;
// Le contour de `toon_limbs`, dans le même geste. Même encre que `toon_ink.tres`.
#include "res://game/labourers/marmoset_limbs.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.141, 0.086, 0.051);

void vertex() {
	vec3 spot = VERTEX;
	vec3 normal = NORMAL;
	pose_marmoset(UV, UV2, spot, normal);
	VERTEX = spot;
}

void fragment() {
	ALBEDO = ink;
}

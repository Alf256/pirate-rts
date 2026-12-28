shader_type spatial;
render_mode unshaded, cull_back;
// Le contour de `toon_sailors`, dans le même geste. Même encre que `toon_ink.tres`.
#include "res://assets/models/islander_joints.gdshaderinc"
#include "res://assets/models/sailor_limbs.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.141, 0.086, 0.051);

void fragment() {
	ALBEDO = ink;
}

shader_type spatial;
render_mode cull_back;
#include "res://assets/models/toon_paint.gdshaderinc"
#include "res://game/labourers/marmoset_limbs.gdshaderinc"

void vertex() {
	vec3 spot = VERTEX;
	vec3 normal = NORMAL;
	pose_marmoset(UV, UV2, spot, normal);
	VERTEX = spot;
	NORMAL = normalize(normal);
	if (int(UV.x + 0.5) == GOODS) {
		COLOR.rgb = load_color.rgb;
	}
}

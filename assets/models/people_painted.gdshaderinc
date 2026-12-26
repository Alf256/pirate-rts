#include "res://assets/models/people_joints.gdshaderinc"
// Matières des personnages venus de modèles libres : tout est peint dans une image.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}

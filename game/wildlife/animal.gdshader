shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://game/wildlife/animal_motion.gdshaderinc"
// Animaux du style réaliste, peints ou aux couleurs d'une petite palette.

uniform sampler2D palette : source_color, filter_nearest;
// Un animal peint a sa propre image, lissée de loin ; les autres une petite palette.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform bool is_painted = false;
// Un animal sculpté n'a pas d'image : chaque sommet porte sa couleur.
uniform bool is_tinted = false;
// À 2, le modèle a deux corps : la moitié droite de l'image peint celui qu'on voit posé,
// la moitié gauche celui qui vole.
uniform float bodies = 1.0;
// Cicatrices en creux dans la transparence de l'image, et harpons peints dans la bordure droite.
uniform bool has_scars = false;
const float RELICS = 0.965;
const vec3 SCAR = vec3(0.74, 0.70, 0.66);

// Fourrure, sauf pour les animaux marins.
uniform float detail_layer = 9.0;
varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	vec3 body = VERTEX * build;
	float pace = INSTANCE_CUSTOM.x;
	move(VERTEX, NORMAL, INSTANCE_CUSTOM, TIME, float(INSTANCE_ID));
	if (has_scars && !is_old && UV.x > RELICS) {
		VERTEX = vec3(0.0);
	}
	if (bodies > 1.5) {
		bool is_perched = UV.x > 0.5;
		if (is_perched) {
			VERTEX = body;
		}
		if (is_perched == (pace > 0.5)) {
			VERTEX = vec3(0.0);
		}
	}
}

void fragment() {
	vec4 detail = surface_sample(detail_position * 2.5, detail_layer);
	vec4 painted = texture(paint, UV);
	vec3 color = is_painted ? painted.rgb : texture(palette, UV).rgb;
	if (is_tinted) {
		color = COLOR.rgb;
	}
	if (is_old) {
		color = mix(color, SCAR, 1.0 - painted.a);
	}
	ALBEDO = color * (1.0 + (detail.a - 0.5) * (is_painted ? 0.1 : 0.24));
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

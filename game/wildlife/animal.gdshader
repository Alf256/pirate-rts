shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Pattes qui marchent, ailes qui battent, queue qui ondule. Chaque espèce règle
// ce qui bouge ; +X est l'avant de l'animal.

uniform sampler2D palette : source_color, filter_nearest;
// Un animal peint a sa propre image, lissée de loin ; les autres une petite palette.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform bool is_painted = false;
uniform float rate = 4.0;
// Amplitude des pattes, et hauteur où elles s'attachent au corps.
uniform float stride = 0.0;
uniform float leg_height = 1.0;
uniform float flap = 0.0;
uniform float tail = 0.0;
// Ondulation d'un grand corps, au lieu de `tail` : presque rien à la tête, ample à la queue.
uniform float swell = 0.0;
uniform float phase = 0.0;
// Envergure des ailes au repos, par rapport à celle du vol.
uniform float fold = 1.0;
// À 2, le modèle a deux corps : la moitié droite de l'image peint celui qu'on voit posé,
// la moitié gauche celui qui vole.
uniform float bodies = 1.0;
// Nageoires de devant : amplitude, et largeur du corps où elles s'attachent.
uniform float fin = 0.0;
uniform float fin_root = 1.2;
// Une vieille baleine montre ses cicatrices, en creux dans la transparence de l'image, et
// les harpons peints dans la bordure droite.
uniform bool has_scars = false;
uniform bool is_old = false;
const float RELICS = 0.965;
const vec3 SCAR = vec3(0.74, 0.70, 0.66);

// Fourrure, sauf pour les animaux marins.
uniform float detail_layer = 9.0;
varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	vec3 body = VERTEX;
	float beat = TIME * rate + float(INSTANCE_ID) * 1.7 + phase;
	// L'animal qui broute garde les pattes immobiles.
	float pace = INSTANCE_CUSTOM.x;
	float diagonal = sign(VERTEX.x) * sign(VERTEX.z);
	VERTEX.x += sin(beat) * diagonal * stride * pace * max(leg_height - VERTEX.y, 0.0);
	VERTEX.y += sin(beat) * flap * pace * abs(VERTEX.z);
	// Repliées, les ailes se couchent le long du corps, vers la queue.
	float wing = max(abs(VERTEX.z) - 0.2, 0.0);
	float folded = (1.0 - fold) * (1.0 - pace);
	VERTEX.z -= sign(VERTEX.z) * wing * folded;
	VERTEX.x -= wing * folded * 0.75;
	VERTEX.y += sin(beat) * tail * max(-VERTEX.x, 0.0);
	// L'onde part des épaules et arrive à la queue avec du retard.
	float back = max(2.0 - body.x, 0.0) / 8.0;
	VERTEX.y += sin(beat - back * 2.2) * swell * back * back;
	VERTEX.y += sin(beat * 0.5) * fin * max(abs(body.z) - fin_root, 0.0) * step(-2.5, body.x);
	VERTEX.y -= INSTANCE_CUSTOM.y * body.x * body.x;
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
	if (is_old) {
		color = mix(color, SCAR, 1.0 - painted.a);
	}
	ALBEDO = color * (1.0 + (detail.a - 0.5) * (is_painted ? 0.1 : 0.24));
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

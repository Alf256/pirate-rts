shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Une mule qui marche d'après le chemin vraiment parcouru : un sabot posé reste où il est.
// Cotes de `tools/models/free_cart.py`, en mètres, l'avant vers +X.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;

// Pas de la mule, en tours. Un tour lui fait parcourir `STRIDE`.
instance uniform float gait = 0.0;
instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 cloth : source_color = vec4(1.0);

const float STRIDE = 1.35;
// Part du tour où le sabot est à terre.
const float STANCE = 0.62;
const float HIP = 1.02;
const float LIFT = 0.17;
// Clarté de la couverture dans l'image, où elle est grise.
const float BLANKET = 0.6;

varying vec2 detail_position;

void step_leg(inout vec3 place) {
	// Le ventre, entre les pattes, ne suit pas.
	float is_leg = place.x > 0.0 ? smoothstep(0.02, 0.2, place.x) : smoothstep(-0.5, -0.75, place.x);
	float down = clamp((HIP - place.y) / HIP, 0.0, 1.0) * is_leg;
	// L'arrière gauche part, puis l'avant du même côté : le pas d'un cheval.
	float turn = fract(gait + (place.z > 0.0 ? 0.5 : 0.0) + (place.x > 0.0 ? 0.25 : 0.0));
	float reach = STRIDE * STANCE;
	float swing = max(turn - STANCE, 0.0) / (1.0 - STANCE);
	float foot = turn < STANCE
		? reach * (0.5 - turn / STANCE) : reach * (smoothstep(0.0, 1.0, swing) - 0.5);
	float rise = sin(swing * PI);
	place.x += foot * down * walk;
	// Le genou se plie : l'avant en avant, l'arrière en arrière du sabot.
	place.x += rise * walk * 0.16 * sin(down * PI) * (place.x > 0.0 ? 1.0 : -0.6);
	place.y += rise * walk * LIFT * smoothstep(0.2, 1.0, down);
}

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	float beat = gait * TAU;
	bool is_tail = VERTEX.x < -1.0 && abs(VERTEX.z) < 0.1 && VERTEX.y > 0.5;
	if (VERTEX.y < HIP && !is_tail) {
		step_leg(VERTEX);
	} else {
		VERTEX.y += sin(beat * 2.0) * 0.012 * walk;
	}
	// L'encolure balance à chaque pas ; à l'arrêt, la mule respire et regarde autour d'elle.
	float neck = smoothstep(0.45, 1.1, VERTEX.x) * step(HIP, VERTEX.y);
	float rest = 1.0 - walk;
	VERTEX.y += neck * (sin(beat * 2.0 + 0.8) * 0.045 * walk + sin(TIME * 0.7) * 0.02 * rest);
	VERTEX.z += neck * sin(TIME * 0.45 + float(INSTANCE_ID)) * 0.05 * rest;
	if (is_tail) {
		VERTEX.z += smoothstep(1.15, 0.5, VERTEX.y) * sin(TIME * 2.1) * 0.12;
	}
}

void fragment() {
	vec4 detail = surface_sample(detail_position * 2.5, 9.0);
	vec4 painted = texture(paint, UV);
	// La couverture est en creux dans la transparence : elle prend les couleurs du camp.
	float light = dot(painted.rgb, vec3(0.333)) / BLANKET;
	vec3 color = mix(cloth.rgb * light, painted.rgb, painted.a);
	ALBEDO = color * (1.0 + (detail.a - 0.5) * 0.12);
	ROUGHNESS = mix(0.9, detail.b, 0.35);
	SPECULAR = 0.2;
}

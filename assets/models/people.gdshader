shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
// Colons : mêmes matières que les bâtiments, avec des bras et des jambes qui
// bougent. UV2 contient la lumière reçue, puis le numéro du membre (people.js).

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

// Réglés par SettlersNode pour chaque colon.
instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
instance uniform float work : hint_range(0.0, 1.0) = 0.0;
instance uniform float carry : hint_range(0.0, 1.0) = 0.0;
instance uniform float phase = 0.0;

const float HEIGHT = 2.9;
const float HIP = 0.45 * HEIGHT;
const float KNEE = 0.23 * HEIGHT;
const float SHOULDER = 0.745 * HEIGHT;
const float STRIDE = 0.62;

vec2 turned(vec2 point, vec2 pivot, float angle) {
	vec2 arm = point - pivot;
	return pivot + vec2(arm.x * cos(angle) - arm.y * sin(angle), arm.x * sin(angle) + arm.y * cos(angle));
}

varying vec2 detail_position;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	int limb = int(round(UV2.y));
	float stride = sin(phase);
	float side = limb == 1 || limb == 4 ? 1.0 : -1.0;
	// Le coup part lentement vers le haut puis retombe vite.
	float blow = pow(0.5 + 0.5 * sin(phase * 0.55), 0.6);
	vec2 place = VERTEX.xy;
	float angle = 0.0;
	if (limb == 1 || limb == 2) {
		float bend = max(0.0, cos(phase) * side) * 0.9 * walk;
		if (place.y < KNEE) {
			place = turned(place, vec2(0.0, KNEE), -bend);
		}
		angle = stride * side * STRIDE * walk;
		place = turned(place, vec2(0.0, HIP), angle);
	} else if (limb == 3 || limb == 4) {
		angle = stride * side * 0.5 * walk * (1.0 - 0.7 * carry);
		angle += work * mix(0.35, 2.3, blow) * (limb == 4 ? 1.0 : 0.85);
		place = turned(place, vec2(0.0, SHOULDER), angle);
	} else if (limb == 5 && carry < 0.5) {
		place = vec2(0.0, SHOULDER);
		VERTEX.z = 0.0;
	}
	// Le buste se penche sur l'ouvrage, et tout le corps se balance en marchant.
	if (limb != 1 && limb != 2) {
		float lean = -work * mix(0.42, 0.02, blow) - walk * 0.06 - carry * 0.12;
		place = turned(place, vec2(0.0, HIP), lean);
		NORMAL.xy = turned(NORMAL.xy, vec2(0.0), lean);
	}
	place.y += abs(cos(phase)) * 0.11 * walk;
	NORMAL.xy = turned(NORMAL.xy, vec2(0.0), angle);
	VERTEX.xy = place;
}

void fragment() {
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec3 pigment = texture(albedo, UV).rgb;
	float layer = atlas_detail_layer(UV);
	vec4 detail = surface_sample(detail_position * 4.0, layer);
	float amount = layer == DETAIL_LEATHER ? 0.20 : 0.43;
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * amount) * mix(hollow_color, vec3(1.0), light);
	AO = light;
	ROUGHNESS = mix(mix(0.93, 0.83, smoothstep(0.15, 0.6, dot(pigment, vec3(0.2126, 0.7152, 0.0722)))), detail.b, 0.42);
	SPECULAR = 0.2;
}

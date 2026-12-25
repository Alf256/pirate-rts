shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/people_surface.gdshaderinc"
// Colons : mêmes matières que les bâtiments, avec des bras et des jambes qui
// bougent. UV2 contient la lumière reçue, puis le numéro du membre (people.js).

// Réglés par SettlersNode pour chaque colon.
instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
instance uniform float work : hint_range(0.0, 1.0) = 0.0;
instance uniform float carry : hint_range(0.0, 1.0) = 0.0;
instance uniform float phase = 0.0;

const float STRIDE = 0.62;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	int limb = int(round(UV2.y));
	float stride = sin(phase);
	float side = limb == 1 || limb == 4 ? 1.0 : -1.0;
	// Le coup part lentement vers le haut puis retombe vite.
	float blow = pow(0.5 + 0.5 * sin(phase * 0.55), 0.6);
	vec2 place = VERTEX.xy;
	float angle = 0.0;
	float gale = smoothstep(0.05, 0.6, gale_at(NODE_POSITION_WORLD.xz).z);
	float shiver = sin(TIME * 7.0 + NODE_POSITION_WORLD.x * 9.0) * gale;
	if (limb == 1 || limb == 2) {
		float bend = max(0.0, cos(phase) * side) * 0.9 * walk + KNEEL * gale;
		if (place.y < KNEE) {
			place = turned(place, vec2(0.0, KNEE), -bend);
		}
		angle = stride * side * STRIDE * walk + KNEEL * 0.5 * gale;
		place = turned(place, vec2(0.0, HIP), angle);
	} else if (limb == 3 || limb == 4) {
		angle = stride * side * 0.5 * walk * (1.0 - 0.7 * carry);
		angle += work * mix(0.35, 2.3, blow) * (limb == 4 ? 1.0 : 0.85);
		// Un bras protège la tête ; l'autre aussi, sauf s'il travaille.
		float cover = gale * (limb == 3 ? 1.0 : 1.0 - work);
		angle = mix(angle, SHELTER + shiver * 0.08, cover);
		VERTEX.z += side * cover * -SHELTER_INWARD * distance(place, vec2(0.0, SHOULDER));
		place = turned(place, vec2(0.0, SHOULDER), angle);
	} else if (limb == 5 && carry < 0.5) {
		place = vec2(0.0, SHOULDER);
		VERTEX.z = 0.0;
	}
	// Le buste se penche sur l'ouvrage, et tout le corps se balance en marchant.
	if (limb != 1 && limb != 2) {
		float lean = -work * mix(0.42, 0.02, blow) - walk * 0.06 - carry * 0.12;
		lean -= gale * (CROUCH + shiver * 0.05) * (1.0 - work * 0.6);
		place = turned(place, vec2(0.0, HIP), lean);
		NORMAL.xy = turned(NORMAL.xy, vec2(0.0), lean);
	}
	place.y += abs(cos(phase)) * 0.11 * walk - gale * 0.035 * HEIGHT;
	NORMAL.xy = turned(NORMAL.xy, vec2(0.0), angle);
	VERTEX.xy = place;
}

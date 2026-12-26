shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
#include "res://assets/models/people_painted.gdshaderinc"
// Colons et habitants : des bras et des jambes qui bougent. UV2 dit combien le point suit
// son membre, puis le numéro de ce membre (free_people.py).

// Un colon porte tous les outils et toutes les charges ; seuls ceux du moment se
// voient. Les habitants des ports n'ont que leur outil et leur charge à eux.

// Réglés par SettlersNode pour chaque colon.
instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
instance uniform float work : hint_range(0.0, 1.0) = 0.0;
instance uniform float carry : hint_range(0.0, 1.0) = 0.0;
instance uniform float phase = 0.0;
// Geste : 0 hache, 1 pioche, 2 faux, 3 cueillette, 4 chasse, 5 marteau.
// -1 : geste commun des habitants.
instance uniform int task = -1;
// Ressource portée, une valeur de `Goods`.
instance uniform int cargo = -1;

const float STRIDE = 0.62;
const int RIGHT_ARM = 4;
const int RESIDENT_LOAD = 5;
const int FIRST_TOOL = 6;
const int FIRST_LOAD = 12;
const int AXE = 0;
const int PICK = 1;
const int SCYTHE = 2;
const int BASKET = 3;
const int GUN = 4;
const int HAMMER = 5;
// Longueur d'un bras, de l'épaule à la main.
const float ARM = 0.3 * HEIGHT;

// Avancement du geste, de 0 à 1. `pace` : nombre de gestes par double pas.
float cycle(float pace) {
	return fract(phase * pace / TAU);
}

// L'outil monte lentement, puis retombe d'un coup.
float swing(float time) {
	return smoothstep(0.0, 0.6, time) - smoothstep(0.68, 0.8, time);
}

// Chaque geste : bras droit, bras gauche, buste penché, buste tourné vers la droite.
vec4 gesture(out vec2 inward) {
	// Part de chaque bras dont la main va vers le milieu du corps, droite puis gauche.
	inward = vec2(0.3, 0.6);
	if (task == AXE) {
		float up = swing(cycle(0.5));
		return vec4(1.05 + up * 0.25, 1.1 + up * 0.2, -0.12, mix(-0.3, 1.25, up));
	}
	if (task == PICK) {
		float up = swing(cycle(0.45));
		return vec4(mix(0.75, 2.7, up), mix(0.8, 2.6, up), mix(-0.5, 0.08, up), 0.0);
	}
	if (task == SCYTHE) {
		return vec4(0.7, 0.95, -0.3, sin(phase * 0.36) * 0.85);
	}
	if (task == BASKET) {
		float reach = 0.5 - 0.5 * cos(phase * 0.4);
		inward = vec2(mix(0.95, 0.1, reach), 0.1);
		return vec4(mix(0.55, 1.45, reach), 0.6, mix(-0.3, -0.6, reach), sin(phase * 0.13) * 0.35);
	}
	if (task == GUN) {
		float shot = cycle(0.16);
		float recoil = smoothstep(0.0, 0.015, shot) - smoothstep(0.03, 0.14, shot);
		inward = vec2(0.2, 0.75);
		return vec4(0.95, 1.25, -0.1 + recoil * 0.22, sin(phase * 0.05) * 0.3);
	}
	if (task == HAMMER) {
		float up = swing(cycle(0.95));
		inward = vec2(0.25, 0.5);
		return vec4(mix(0.65, 1.75, up), 0.85, mix(-0.42, -0.25, up), 0.0);
	}
	inward = vec2(0.0);
	// Le coup part lentement vers le haut puis retombe vite.
	float blow = pow(0.5 + 0.5 * sin(phase * 0.55), 0.6);
	float angle = mix(0.35, 2.3, blow);
	return vec4(angle, angle * 0.85, -mix(0.42, 0.02, blow), 0.0);
}

// Met un point du corps au repos dans le geste du moment.
void pose_limb(vec3 where, int limb, inout vec3 spot, inout vec3 normal) {
	int tool = limb >= FIRST_TOOL && limb < FIRST_LOAD ? limb - FIRST_TOOL : -1;
	float stride = sin(phase);
	float side = limb == 1 || limb == RIGHT_ARM ? 1.0 : -1.0;
	vec2 inward;
	vec4 pose = gesture(inward);
	vec2 place = spot.xy;
	float angle = 0.0;
	float gale = smoothstep(0.05, 0.6, gale_at(where.xz).z);
	float shiver = sin(TIME * 7.0 + where.x * 9.0) * gale;
	if (limb == 1 || limb == 2) {
		float bend = max(0.0, cos(phase) * side) * 0.9 * walk + KNEEL * gale;
		if (place.y < KNEE) {
			place = turned(place, vec2(0.0, KNEE), -bend);
		}
		angle = stride * side * STRIDE * walk + KNEEL * 0.5 * gale;
		place = turned(place, vec2(0.0, HIP), angle);
	} else if (limb == 3 || limb == RIGHT_ARM) {
		angle = stride * side * 0.5 * walk * (1.0 - 0.7 * carry);
		angle += work * (limb == RIGHT_ARM ? pose.x : pose.y);
		// Un bras protège la tête ; l'autre aussi, sauf s'il travaille.
		float cover = gale * (limb == 3 ? 1.0 : 1.0 - work);
		angle = mix(angle, SHELTER + shiver * 0.08, cover);
		float closing = work * (limb == RIGHT_ARM ? inward.x : inward.y);
		closing = mix(closing, SHELTER_INWARD, cover);
		spot.z -= side * closing * distance(place, vec2(0.0, SHOULDER));
		place = turned(place, vec2(0.0, SHOULDER), angle);
	} else if (tool >= 0 && tool != BASKET && tool != GUN) {
		// L'outil suit la main droite.
		angle = work * pose.x;
		spot.z -= work * inward.x * ARM;
		place = turned(place, vec2(0.0, SHOULDER), angle);
	}
	// Le buste se penche sur l'ouvrage, et tout le corps se balance en marchant.
	if (limb != 1 && limb != 2) {
		float lean = work * pose.z - walk * 0.06 - carry * 0.12;
		lean -= gale * (CROUCH + shiver * 0.05) * (1.0 - work * 0.6);
		place = turned(place, vec2(0.0, HIP), lean);
		normal.xy = turned(normal.xy, vec2(0.0), lean);
	}
	place.y += abs(cos(phase)) * 0.11 * walk - gale * 0.035 * HEIGHT;
	normal.xy = turned(normal.xy, vec2(0.0), angle);
	spot.xy = place;
	if (limb != 1 && limb != 2) {
		// Le bas du corps suit moins que les épaules.
		float twist = work * pose.w * smoothstep(HIP * 0.7, SHOULDER, limb == 0 ? place.y : SHOULDER);
		spot.xz = turned(spot.xz, vec2(0.0), twist);
		normal.xz = turned(normal.xz, vec2(0.0), twist);
	}
	// Ce qui ne sert pas maintenant se réduit à un point.
	bool is_away = (tool >= 0 && (tool != task || work < 0.5))
			|| (limb == RESIDENT_LOAD && carry < 0.5)
			|| (limb >= FIRST_LOAD && (carry < 0.5 || cargo != limb - FIRST_LOAD));
	if (is_away) {
		spot = vec3(0.0, SHOULDER, 0.0);
	}
}

void vertex() {
	vec3 spot = VERTEX;
	vec3 normal = NORMAL;
	pose_limb(NODE_POSITION_WORLD, int(floor(UV2.y + 0.001)), spot, normal);
	if (UV2.x < 0.99) {
		// Près de l'épaule et de la hanche, un point suit aussi le buste.
		vec3 trunk_spot = VERTEX;
		vec3 trunk_normal = NORMAL;
		pose_limb(NODE_POSITION_WORLD, 0, trunk_spot, trunk_normal);
		spot = mix(trunk_spot, spot, UV2.x);
		normal = mix(trunk_normal, normal, UV2.x);
	}
	VERTEX = spot;
	NORMAL = normalize(normal);
}

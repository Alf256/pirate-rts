shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
#include "res://assets/models/people_surface.gdshaderinc"
// Soldats : marche, attente, tir et chute. Chaque soldat porte toutes les armes de
// son camp, et seule celle de `stance` se voit. UV2 : voir soldiers.js.

// Réglés par SoldiersNode pour chaque soldat.
// 0 : fusil, 1 : lame, 2 : grenade.
instance uniform int stance = 0;
instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
// Arme en joue, ou bras levé pour frapper ou lancer.
instance uniform float aim : hint_range(0.0, 1.0) = 0.0;
// Recul du fusil, ou coup porté.
instance uniform float strike : hint_range(0.0, 1.0) = 0.0;
// 1 : couché sur le dos, -1 : face contre terre.
instance uniform float fall : hint_range(-1.0, 1.0) = 0.0;
instance uniform float phase = 0.0;
// Pour que deux voisins ne respirent pas ensemble.
instance uniform float rhythm = 0.0;

const int LEFT_LEG = 1;
const int RIGHT_LEG = 2;
const int LEFT_ARM = 3;
const int RIGHT_ARM = 4;
const int GUN = 6;
const int GRENADE = 8;
const int HEAD = 9;
const float STRIDE = 0.6;
// Fusil à l'épaule : sa crosse et son inclinaison, comme dans soldiers.js.
const vec2 BUTT = vec2(0.15, 0.47) * HEIGHT;
const float SLOPE = 2.0;
// De là à la joue du tireur.
const vec2 TO_CHEEK = vec2(-0.1, 0.315) * HEIGHT;
const float TO_CHEEK_SIDE = -0.06 * HEIGHT;

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	int limb = int(round(UV2.y));
	bool has_gun = stance == 0;
	// Au combat ou à terre, il oublie la tempête.
	float gale = smoothstep(0.05, 0.6, gale_at(NODE_POSITION_WORLD.xz).z) * (1.0 - aim) * (1.0 - abs(fall));
	float shiver = sin(TIME * 7.0 + rhythm * 3.0) * gale;
	float still = (1.0 - walk) * (1.0 - aim) * (1.0 - abs(fall)) * (1.0 - gale);
	float breath = sin(phase * 0.17 + rhythm);
	// Il se balance d'une jambe sur l'autre et regarde autour de lui.
	float sway = sin(phase * 0.07 + rhythm * 1.7) * still;
	vec2 place = VERTEX.xy;
	float turn = 0.0;

	if (limb == HEAD) {
		float look = sin(phase * 0.05 + rhythm * 2.3) * sin(phase * 0.031 + rhythm) * 1.1 * still;
		vec2 flat_place = turned(vec2(place.x, VERTEX.z), vec2(0.0), look);
		place.x = flat_place.x;
		VERTEX.z = flat_place.y;
		NORMAL.xz = turned(NORMAL.xz, vec2(0.0), look);
	}

	if (limb == LEFT_LEG || limb == RIGHT_LEG) {
		float side = limb == LEFT_LEG ? 1.0 : -1.0;
		float bend = max(0.0, cos(phase) * side) * 0.9 * walk + abs(fall) * (limb == LEFT_LEG ? 0.9 : 0.25);
		bend += KNEEL * gale;
		if (place.y < KNEE) {
			place = turned(place, vec2(0.0, KNEE), -bend);
			turn -= bend;
		}
		// En joue, la jambe gauche passe devant.
		float angle = sin(phase) * side * STRIDE * walk + aim * side * 0.3 + abs(fall) * (limb == LEFT_LEG ? 0.5 : 0.1);
		angle += KNEEL * 0.5 * gale;
		place = turned(place, vec2(0.0, HIP), angle);
		turn += angle;
	} else if (limb == LEFT_ARM) {
		float angle = sin(phase) * -0.55 * walk + fall * 1.3;
		angle += aim * (has_gun ? 1.25 : -0.5);
		// Sa main libre retient son chapeau.
		angle = mix(angle, SHELTER + shiver * 0.08, gale);
		place = turned(place, vec2(0.0, SHOULDER), angle);
		turn += angle;
		// La main gauche soutient le canon.
		float inward = aim * float(has_gun) * 0.75 + gale * SHELTER_INWARD;
		VERTEX.z += inward * distance(place, vec2(0.0, SHOULDER));
	} else if (limb == RIGHT_ARM || (limb > GUN && limb <= GRENADE)) {
		float angle = has_gun
				? aim * 0.95 + strike * 0.12 + sin(phase) * 0.06 * walk
				: aim * mix(2.3, 0.1, strike) + sin(phase) * 0.35 * walk;
		angle += fall * 0.8;
		place = turned(place, vec2(0.0, SHOULDER), angle);
		turn += angle;
	} else if (limb == GUN) {
		float angle = aim * (strike * 0.16 - SLOPE) + sin(phase) * 0.05 * walk - abs(fall) * 0.5;
		place = turned(place, BUTT, angle) + aim * (TO_CHEEK - vec2(strike * 0.05 * HEIGHT, 0.0));
		VERTEX.z += aim * TO_CHEEK_SIDE;
		turn += angle;
	}

	if (limb != LEFT_LEG && limb != RIGHT_LEG) {
		float lean = -walk * 0.07 + sway * 0.03 + aim * (strike * 0.1 - 0.06);
		lean -= has_gun ? 0.0 : aim * strike * 0.35;
		lean -= gale * CROUCH + shiver * 0.03;
		place = turned(place, vec2(0.0, HIP), lean);
		turn += lean;
		place.y += (0.5 + 0.5 * breath) * 0.012 * HEIGHT * still * smoothstep(HIP, SHOULDER, place.y);
	}
	VERTEX.z += sway * 0.035 * place.y;
	place.y += abs(cos(phase)) * 0.09 * walk - gale * 0.035 * HEIGHT;

	// Les genoux cèdent, puis le corps bascule.
	float tilt = fall * abs(fall) * 1.52;
	place = turned(place, vec2(0.0), tilt);
	place.y += abs(sin(tilt)) * 0.1 * HEIGHT;
	turn += tilt;

	// L'arme rangée se réduit à un point, comme la grenade déjà partie.
	bool is_away = limb >= GUN && limb <= GRENADE && limb != GUN + stance;
	if (is_away || (limb == GRENADE && strike > 0.5)) {
		place = vec2(0.0, HIP);
		VERTEX.z = 0.0;
	}
	NORMAL.xy = turned(NORMAL.xy, vec2(0.0), turn);
	VERTEX.xy = place;
}

#include "res://game/storms/wind.gdshaderinc"
// Commun aux ouvriers, aux marins et aux soldats : articulations et abri dans la tempête.

const float HEIGHT = 2.9;
const float HIP = 0.45 * HEIGHT;
const float KNEE = 0.23 * HEIGHT;
const float SHOULDER = 0.745 * HEIGHT;

// Dans une tempête : bras levé pour se protéger la tête, dos et genoux pliés.
const float SHELTER = 2.5;
// Part du bras dont la main se rapproche du milieu du corps.
const float SHELTER_INWARD = 0.5;
const float CROUCH = 0.5;
const float KNEEL = 0.55;

vec2 turned(vec2 point, vec2 pivot, float angle) {
	vec2 arm = point - pivot;
	return pivot + vec2(arm.x * cos(angle) - arm.y * sin(angle), arm.x * sin(angle) + arm.y * cos(angle));
}

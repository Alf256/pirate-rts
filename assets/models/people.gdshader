shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
#include "res://assets/models/people_painted.gdshaderinc"
// Ouvriers, habitants et figurants : des bras et des jambes qui bougent. UV2 dit combien le point suit
// son membre, puis le numéro de ce membre (free_people.py).

// Un ouvrier porte tous les outils et toutes les charges ; seuls ceux du moment se
// voient. Les habitants des ports n'ont que leur outil et leur charge à eux.

// Réglés par LabourersNode pour chaque ouvrier.
// De 0 à 1 il se met en marche, de 1 à 2 il court.
instance uniform float walk : hint_range(0.0, 2.0) = 0.0;
instance uniform float work : hint_range(0.0, 1.0) = 0.0;
instance uniform float carry : hint_range(0.0, 1.0) = 0.0;
// Avancement du geste, puis de la marche, qui suit le chemin fait (`Gait`).
instance uniform float phase = 0.0;
instance uniform float stride = 0.0;
// Geste : 0 hache, 1 pioche, 2 faux, 3 cueillette, 4 chasse, 5 marteau, puis ceux des
// figurants des bâtiments, dans l'ordre de `TownLife.Task`. -1 : geste commun des habitants.
instance uniform int task = -1;
// Ressource portée, une valeur de `Goods`.
instance uniform int cargo = -1;
// Gestes réglés par le jeu, image par image : bras droit, bras gauche, buste, torsion.
instance uniform vec4 act_pose = vec4(0.0);
// Mains vers le milieu du corps, puis coudes pliés, droite et gauche.
instance uniform vec4 act_arms = vec4(0.0);
// Un genou en terre, puis dos rond et genoux pliés du chasseur à l'approche.
instance uniform vec2 act_low = vec2(0.0);
// Outil tenu, ou -1.
instance uniform int held = -1;
// Fusil : 0 porté en travers du corps, 1 en joue, 2 en bandoulière dans le dos.
instance uniform float act_gun = 0.0;
// Hache : 0 pour frapper de côté, 1 le tranchant vers le bas.
instance uniform float act_axe = 0.0;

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
const int SAW = 6;
const int POUND = 7;
const int WEAVE = 8;
const int STIR = 9;
const int STACK = 10;
const int COUNT = 11;
const int ROLL = 12;
const int SWEEP = 13;
const int TOAST = 14;
const int FIDDLE = 15;
const int DANCE = 16;
const int PRAY = 17;
const int ACT = 30;
// Dans l'image des personnages : le rouge des baies, et l'or qui les remplace pour le maïs.
const vec2 BERRY = vec2(0.0104, 0.2285);
const vec2 CORN = vec2(0.0733, 0.2285);
// Longueur d'un bras, de l'épaule à la main.
const float ARM = 0.3 * HEIGHT;
// Main d'un bras au repos, et fût que l'on roule : `HAND` et `BARREL` dans kits.js.
const vec2 PALM = vec2(0.125, 0.475) * HEIGHT;
const vec2 BARREL = vec2(0.43, 0.17) * HEIGHT;
// Tour du fût pour une foulée de marche (`Gait`) et son rayon.
const float ROLLING = 0.752;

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
	if (task == ACT) {
		inward = act_arms.xy;
		return act_pose;
	}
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
	if (task == SAW) {
		inward = vec2(0.45, 0.3);
		return vec4(0.62 + 0.34 * sin(phase * 0.9), 0.75, -0.3 - 0.05 * sin(phase * 0.9), 0.0);
	}
	if (task == POUND) {
		float up = swing(cycle(0.7));
		inward = vec2(0.85);
		return vec4(mix(0.75, 1.6, up), mix(0.55, 1.4, up), mix(-0.22, 0.0, up), 0.0);
	}
	if (task == WEAVE) {
		float side = sin(phase * 0.5);
		inward = vec2(0.35 + 0.3 * side, 0.35 - 0.3 * side);
		return vec4(1.2 + 0.28 * side, 1.2 - 0.28 * side, -0.14, 0.16 * side);
	}
	if (task == STIR) {
		inward = vec2(0.85);
		return vec4(0.95 + 0.22 * sin(phase * 0.5), 0.75 + 0.22 * sin(phase * 0.5), -0.16, 0.34 * cos(phase * 0.5));
	}
	if (task == STACK) {
		// La caisse, prise au sol à droite, monte puis se pose sur la pile, et de même au retour.
		float time = cycle(0.12);
		float up = smoothstep(0.05, 0.28, time) - smoothstep(0.72, 0.95, time);
		float over = smoothstep(0.24, 0.42, time) - smoothstep(0.58, 0.76, time);
		inward = vec2(0.15);
		return vec4(vec2(mix(0.75, 1.55, up)), mix(-0.85, 0.04, up), mix(1.45, 0.0, over));
	}
	if (task == COUNT) {
		float nib = step(0.4, fract(phase * 0.05)) * sin(phase * 1.6);
		inward = vec2(0.75 + 0.06 * nib, 0.35);
		return vec4(1.12 + 0.05 * nib, 1.05, -0.05, 0.3 * sin(phase * 0.12));
	}
	if (task == ROLL) {
		inward = vec2(0.2);
		return vec4(vec2(0.95 + 0.12 * sin(stride)) * carry, -0.42 * carry, 0.0);
	}
	if (task == SWEEP) {
		inward = vec2(0.3, 0.75);
		return vec4(0.68, 0.95, -0.12, sin(phase * 0.42) * 0.5);
	}
	if (task == TOAST) {
		// La chope attend, se lève, puis se vide.
		float time = cycle(0.07);
		float raised = smoothstep(0.35, 0.45, time) - smoothstep(0.9, 1.0, time);
		float drunk = smoothstep(0.6, 0.68, time) - smoothstep(0.82, 0.9, time);
		inward = vec2(0.1 + 0.55 * drunk, 0.3);
		return vec4(0.95 + 0.65 * raised + 0.3 * drunk, 0.12, 0.12 * drunk, 0.12 * sin(phase * 0.2));
	}
	if (task == FIDDLE) {
		inward = vec2(0.5, 0.1);
		return vec4(1.5 + 0.1 * sin(phase * 1.1), 1.62, 0.03, 0.12 * sin(phase * 0.28));
	}
	if (task == DANCE) {
		inward = vec2(-0.35, -0.55);
		return vec4(2.5 + 0.3 * sin(phase), 1.0 + 0.4 * sin(phase * 0.5), 0.05 * sin(phase), 0.25 * sin(phase * 0.5));
	}
	if (task == PRAY) {
		inward = vec2(0.92);
		return vec4(1.0, 1.0, -0.07, 0.0);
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
	float run = clamp(walk - 1.0, 0.0, 1.0);
	float pace = min(walk, 1.0);
	float side = limb == 1 || limb == RIGHT_ARM ? 1.0 : -1.0;
	vec2 inward;
	vec4 pose = gesture(inward);
	vec2 place = spot.xy;
	float angle = 0.0;
	// À l'arrêt, il respire et passe son poids d'une jambe sur l'autre, à son rythme.
	float rhythm = where.x * 1.3 + where.z * 2.1;
	float still = (1.0 - pace) * (1.0 - work);
	float gale = smoothstep(0.05, 0.6, gale_at(where.xz).z);
	float shiver = sin(TIME * 7.0 + where.x * 9.0) * gale;
	if (limb == 1 || limb == 2) {
		vec2 leg = leg_pose(stride, side, pace, run, THIGH_SHARE);
		leg.y = mix(leg.y + act_low.y * 0.75, PI * 0.5, act_low.x);
		leg.x = mix(leg.x + act_low.y * 0.4, side > 0.0 ? PI * 0.5 : -0.08, act_low.x);
		place = folded(place, vec2(0.0, KNEE), -leg.y - KNEEL * gale);
		angle = leg.x + KNEEL * 0.5 * gale;
		place = turned(place, vec2(0.0, HIP), angle);
	} else if (limb == 3 || limb == RIGHT_ARM) {
		float free = (1.0 - carry) * (1.0 - work) * (1.0 - gale);
		float swing_out = arm_swing(stride, side, pace, run);
		// Le coude se plie quand le bras vient devant, bien plus en courant.
		place = folded(place, vec2(0.0, ELBOW), free * (pace * mix(0.22, 1.35, sqrt(run)) + 0.35 * max(swing_out, 0.0) + 0.06));
		if (task == ACT) {
			place = folded(place, vec2(0.0, ELBOW), work * (limb == RIGHT_ARM ? act_arms.z : act_arms.w));
			swing_out *= 1.0 - work;
		}
		angle = swing_out * (1.0 - 0.7 * carry);
		angle += work * (limb == RIGHT_ARM ? pose.x : pose.y);
		// Un bras protège la tête ; l'autre aussi, sauf s'il travaille.
		float cover = gale * (limb == 3 ? 1.0 : 1.0 - work);
		angle = mix(angle, SHELTER + shiver * 0.08, cover);
		float closing = work * (limb == RIGHT_ARM ? inward.x : inward.y);
		closing = mix(closing, SHELTER_INWARD, cover);
		spot.z -= side * closing * distance(place, vec2(0.0, SHOULDER));
		place = turned(place, vec2(0.0, SHOULDER), angle);
	} else if (limb == RESIDENT_LOAD && task == ROLL) {
		angle = -stride * ROLLING;
		place = turned(place, BARREL, angle);
	} else if (limb == RESIDENT_LOAD && task > HAMMER) {
		// Ce qu'on tient à deux mains, ou une chope pleine : la main le porte sans le pencher.
		place += work * (turned(PALM, vec2(0.0, SHOULDER), pose.x) - PALM);
	} else if (tool == GUN && task == ACT) {
		// Un fusil de chasse court, entre les deux mains : la droite à la détente, l'autre sous le fût.
		vec3 rel = vec3((spot.x - 0.05) * 0.56 - 0.34, (spot.y - 2.2) * 0.85, (spot.z - 0.27) * 0.85);
		float aim = clamp(act_gun, 0.0, 1.0);
		float back = clamp(act_gun - 1.0, 0.0, 1.0);
		vec3 grip = mix(mix(vec3(0.36, 1.62, 0.26), vec3(0.46, 2.17, 0.19), aim), vec3(-0.36, 1.62, 0.2), back);
		vec3 along = normalize(mix(mix(vec3(0.62, 0.42, -0.66), vec3(0.985, 0.02, -0.12), aim), vec3(0.0, 0.86, -0.5), back));
		vec3 top = mix(vec3(0.0, 1.0, 0.0), vec3(-1.0, 0.0, 0.0), back);
		vec3 aside = normalize(cross(along, top));
		top = cross(aside, along);
		spot = grip + along * rel.x + top * rel.y + aside * rel.z;
		normal = along * normal.x + top * normal.y + aside * normal.z;
		place = spot.xy;
	} else if (tool >= 0 && tool != BASKET && tool != GUN) {
		// L'outil suit la main droite.
		angle = work * pose.x;
		if (task == ACT) {
			if (tool == AXE) {
				// Le fer tourne autour du manche.
				float out_of = spot.z - 0.47;
				vec2 edge = vec2(-0.731, -0.682);
				vec2 flat_normal = vec2(dot(normal.xy, edge), normal.z);
				float roll = act_axe * PI * 0.5;
				place -= edge * out_of * sin(roll);
				spot.z = 0.47 + out_of * cos(roll);
				normal.xy += edge * (flat_normal.x * cos(roll) - flat_normal.y * sin(roll) - flat_normal.x);
				normal.z = flat_normal.x * sin(roll) + flat_normal.y * cos(roll);
			}
			place = turned(place, vec2(0.0, ELBOW), work * act_arms.z);
			angle += arm_swing(stride, 1.0, pace, run) * (1.0 - work);
		}
		spot.z -= work * inward.x * ARM;
		place = turned(place, vec2(0.0, SHOULDER), angle);
	}
	// Le buste se penche sur l'ouvrage, et tout le corps se balance en marchant.
	bool is_rolling = limb == RESIDENT_LOAD && task == ROLL;
	if (limb != 1 && limb != 2 && !is_rolling) {
		float lean = -act_low.y * 0.42 + work * pose.z - pace * mix(0.05, 0.2, run) - carry * 0.12;
		lean += still * 0.018 * sin(TIME * 1.1 + rhythm);
		lean -= gale * (CROUCH + shiver * 0.05) * (1.0 - work * 0.6);
		place = turned(place, vec2(0.0, HIP), lean);
		normal.xy = turned(normal.xy, vec2(0.0), lean);
	}
	place.y += (hip_height(stride, pace, run) - 1.0) * HIP * float(!is_rolling) - gale * 0.035 * HEIGHT
			- float(!is_rolling) * (act_low.x * 0.23 + act_low.y * (1.0 - act_low.x) * 0.028) * HEIGHT;
	normal.xy = turned(normal.xy, vec2(0.0), angle);
	spot.xy = place;
	if (limb != 1 && limb != 2) {
		// Le bas du corps suit moins que les épaules.
		float twist = (work * pose.w - sin(stride - 0.25) * 0.12 * pace * (1.0 - carry)) * smoothstep(HIP * 0.7, SHOULDER, limb == 0 ? place.y : SHOULDER);
		spot.xz = turned(spot.xz, vec2(0.0), twist);
		normal.xz = turned(normal.xz, vec2(0.0), twist);
	}
	if (!is_rolling) {
		// Le poids passe sur le pied posé.
		spot.z += (sin(TIME * 0.45 + rhythm) * 0.022 * still + cos(stride) * 0.018 * pace) * spot.y;
	}
	// Ce qui ne sert pas maintenant se réduit à un point.
	bool is_away = (tool >= 0 && (task == ACT ? tool != held : (tool != task || work < 0.5)))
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
	if (task == ACT && held == BASKET && int(floor(UV2.y + 0.001)) == FIRST_TOOL + BASKET
			&& distance(UV, BERRY) < 0.011) {
		UV = CORN;
	}
	VERTEX = spot;
	NORMAL = normalize(normal);
}

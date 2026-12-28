// Gestes des marins et des capitaines, communs à leurs deux dessins. UV2 dit combien le point suit
// son membre, puis le numéro de ce membre (free_people.py, islanders.py).
// Un dessin aux proportions différentes donne ses articulations avant d'inclure ce fichier.
#ifndef CREW_HIP
#define CREW_HIP HIP
#define CREW_KNEE KNEE
#define CREW_SHOULDER SHOULDER
#define CREW_ELBOW ELBOW
#define CREW_HAND (vec2(0.05, 0.435) * HEIGHT)
#define CREW_ARM (0.3 * HEIGHT)
// De combien il lève les bras en plus pour atteindre une barre faite pour les autres.
#define CREW_RAISE 0.0
#endif

// Réglé par ShipCrew pour chaque marin (INSTANCE_CUSTOM) : marche et travail de 0 à 1,
// avancement du pas, puis tâche, dans l'ordre de `ShipCrew.Task`.

const int RIGHT_ARM = 4;
const int FIRST_TOOL = 6;
const int BUCKET_TOOL = 3;
const int ROPE_TOOL = 5;
const int HELM = 0;
const int HAUL = 1;
const int SCRUB = 2;
const int LOOKOUT = 3;
const int RAM = 4;
const int BUCKET = 5;
const int SACK = 6;
const int FURL = 7;
const int TALK = 8;
// À bord d'une baleinière : ramer, harponner, puis nager si elle chavire.
const int ROW = 9;
const int HARPOON = 10;
const int SWIM = 11;
// Le capitaine : la main gauche sur une barre franche, ou le doigt vers l'ennemi.
const int TILLER = 12;
const int POINT = 13;
// Tâche qui sort chaque outil.
const int TOOL_TASKS[8] = { SCRUB, LOOKOUT, RAM, BUCKET, SACK, HAUL, ROW, HARPOON };
const int OAR_TOOL = 6;
const int HARPOON_TOOL = 7;
// Tolet de l'aviron, dans le dessin du marin (sailors.js).
const vec3 OARLOCK = vec3(0.34, 0.64, 0.56) * HEIGHT;
// Cuisses d'un rameur assis, presque à plat.
const float SEATED = 1.35;

// Bras droit, bras gauche, buste penché, buste tourné. `inward` : part de chaque bras
// dont la main va vers le milieu du corps.
vec4 gesture(int task, float phase, out vec2 inward) {
	inward = vec2(0.2);
	float slow = sin(phase * 0.25);
	float beat = sin(phase * 0.5);
	if (task == HELM) {
		return vec4(1.3 + slow * 0.35, 1.3 - slow * 0.35, -0.1, slow * 0.12);
	}
	if (task == HAUL) {
		// Main sur main, le corps en arrière à chaque traction.
		inward = vec2(0.5);
		return vec4(1.75 + beat * 0.7, 1.75 - beat * 0.7, 0.02 + abs(beat) * 0.12, beat * 0.1);
	}
	if (task == SCRUB) {
		inward = vec2(0.45, 0.95);
		return vec4(0.75 + beat * 0.28, 0.95 + beat * 0.28, -0.42, slow * 0.35);
	}
	if (task == LOOKOUT) {
		inward = vec2(0.45, 0.1);
		return vec4(2.0, 0.15, 0.04, 0.0);
	}
	if (task == RAM) {
		inward = vec2(0.35, 0.95);
		return vec4(1.15 + beat * 0.3, 1.3 + beat * 0.3, -0.22 - beat * 0.16, 0.12);
	}
	if (task == BUCKET) {
		inward = vec2(-0.15, 0.0);
		return vec4(0.08, 0.45, 0.02, 0.0);
	}
	if (task == SACK) {
		inward = vec2(0.0, 0.0);
		return vec4(2.75, 0.25, -0.08, 0.0);
	}
	if (task == FURL) {
		inward = vec2(0.2);
		return vec4(1.2 + beat * 0.4, 1.2 - beat * 0.4, -0.55, slow * 0.2);
	}
	if (task == ROW) {
		// Il se penche vers l'avant, puis tire en se couchant en arrière.
		inward = vec2(0.32);
		float pull = cos(phase * 0.5);
		return vec4(1.32 + pull * 0.16, 1.32 + pull * 0.16, -0.08 - pull * 0.34, 0.0);
	}
	if (task == HARPOON) {
		// `phase` va de 0, le bras armé derrière la tête, à 1, le harpon parti.
		inward = vec2(0.05, 0.1);
		float thrown = smoothstep(0.0, 1.0, phase);
		return vec4(mix(2.75, 0.9, thrown), mix(1.45, -0.5, thrown), mix(0.16, -0.42, thrown), mix(0.55, -0.35, thrown));
	}
	if (task == SWIM) {
		inward = vec2(-0.25);
		return vec4(1.75 + beat * 0.8, 1.75 - beat * 0.8, -0.3, beat * 0.12);
	}
	if (task == TILLER) {
		// `phase` : angle de la barre, longue de 1,2 fois sa taille ; la main suit la poignée.
		inward = vec2(0.0, -0.25 - 4.0 * sin(phase));
		return vec4(0.05, 0.35, 0.0, 0.0);
	}
	if (task == POINT) {
		inward = vec2(0.1, 0.0);
		return vec4(1.55 + slow * 0.05, 0.05, -0.05, 0.12);
	}
	// Bavarder.
	inward = vec2(0.15, 0.3);
	return vec4(0.75 + slow * 0.5, 0.35 + beat * 0.15, 0.03, slow * 0.15);
}

// Met un point du corps au repos dans le geste du moment. `order` : order.
void pose_limb(vec3 where, vec4 order, int limb, inout vec3 spot, inout vec3 normal) {
	float walk = order.x;
	float work = order.y;
	float phase = order.z;
	int task = int(round(order.w));
	int tool = limb - FIRST_TOOL;
	bool is_leg = limb == 1 || limb == 2;
	bool is_arm = limb == 3 || limb == RIGHT_ARM;
	bool is_rope = tool == ROPE_TOOL || tool == OAR_TOOL;
	// Un rameur dont l'aviron est à gauche donne une marche négative.
	float oar_side = walk < 0.0 ? -1.0 : 1.0;
	// De 1 à 2 il court.
	float run = clamp(walk - 1.0, 0.0, 1.0);
	walk = clamp(walk, 0.0, 1.0);
	float side = limb == 1 || limb == RIGHT_ARM ? 1.0 : -1.0;
	vec2 inward;
	vec4 pose = gesture(task, phase, inward);
	pose.x += CREW_RAISE * float(task == HELM);
	pose.y += CREW_RAISE * float(task == HELM || task == TILLER);
	vec2 place = spot.xy;
	float angle = 0.0;
	float gale = smoothstep(0.05, 0.6, gale_at(where.xz).z);
	if (is_leg) {
		vec2 leg = leg_pose(phase, side, walk, run, (CREW_HIP - CREW_KNEE) / CREW_HIP);
		place = folded(place, vec2(0.0, CREW_KNEE), -leg.y - KNEEL * 0.6 * gale);
		angle = leg.x + KNEEL * 0.3 * gale;
		if (task == ROW) {
			place = turned(spot.xy, vec2(0.0, CREW_KNEE), -SEATED * step(spot.y, CREW_KNEE));
			angle = SEATED;
		}
		place = turned(place, vec2(0.0, CREW_HIP), angle);
	} else if (is_arm) {
		float swing_out = arm_swing(phase, side, walk, run) * (1.0 - work);
		place = folded(place, vec2(0.0, CREW_ELBOW), (mix(0.22, 1.35, sqrt(run)) * walk + 0.35 * max(swing_out, 0.0)) * (1.0 - work));
		angle = swing_out + work * (limb == RIGHT_ARM ? pose.x : pose.y);
		spot.z -= side * work * (limb == RIGHT_ARM ? inward.x : inward.y) * distance(place, vec2(0.0, CREW_SHOULDER));
		place = turned(place, vec2(0.0, CREW_SHOULDER), angle);
	} else if (tool == OAR_TOOL) {
		// La pale plonge pendant la traction et sort de l'eau au retour.
		vec3 reach = spot - OARLOCK;
		float sweep = -cos(phase * 0.5) * 0.5;
		float dip = -0.27 + 0.17 * sin(phase * 0.5);
		reach.yz = turned(reach.yz, vec2(0.0), dip * -1.0);
		reach.xz = turned(reach.xz, vec2(0.0), sweep);
		spot = OARLOCK + reach;
		spot.z *= oar_side;
		normal.z *= oar_side;
		place = spot.xy;
	} else if (tool >= 0 && (tool <= BUCKET_TOOL || tool == HARPOON_TOOL)) {
		// L'outil suit la main droite ; un seau reste droit.
		angle = work * pose.x;
		spot.z -= work * inward.x * CREW_ARM;
		vec2 hand = CREW_HAND;
		vec2 held = turned(hand, vec2(0.0, CREW_SHOULDER), angle);
		place = tool == BUCKET_TOOL ? place + held - hand : turned(place, vec2(0.0, CREW_SHOULDER), angle);
	}
	if (!is_leg && !is_rope) {
		float lean = work * pose.z - walk * mix(0.05, 0.2, run) - gale * CROUCH * 0.5 * (1.0 - work * 0.6);
		place = turned(place, vec2(0.0, CREW_HIP), lean);
		normal.xy = turned(normal.xy, vec2(0.0), lean);
	}
	if (!is_rope && (task == ROW || task == FURL || task == SWIM)) {
		// Assis, nageant ou à cheval sur une vergue : c'est la hanche qui tient la hauteur.
		place.y += HIP - CREW_HIP;
	}
	if (!is_rope) {
		place.y += (hip_height(phase, walk, run) - 1.0) * CREW_HIP - gale * 0.02 * HEIGHT;
	}
	normal.xy = turned(normal.xy, vec2(0.0), angle);
	spot.xy = place;
	if (!is_leg && !is_rope) {
		// Le bas du corps suit moins que les épaules.
		float twist = (work * pose.w - sin(phase - 0.25) * 0.12 * walk * (1.0 - work)) * smoothstep(CREW_HIP * 0.7, CREW_SHOULDER, limb == 0 ? place.y : CREW_SHOULDER);
		spot.xz = turned(spot.xz, vec2(0.0), twist);
		normal.xz = turned(normal.xz, vec2(0.0), twist);
	}
	// L'outil qui ne sert pas maintenant se réduit à un point.
	bool is_thrown = tool == HARPOON_TOOL && phase > 0.55;
	if (tool >= 0 && (work < 0.5 || TOOL_TASKS[tool] != task || is_thrown)) {
		spot = vec3(0.0, CREW_SHOULDER, 0.0);
	}
}

void vertex() {
	vec3 spot = VERTEX;
	vec3 normal = NORMAL;
	pose_limb(NODE_POSITION_WORLD, INSTANCE_CUSTOM, int(floor(UV2.y + 0.001)), spot, normal);
	if (UV2.x < 0.99) {
		// Près de l'épaule et de la hanche, un point suit aussi le buste.
		vec3 trunk_spot = VERTEX;
		vec3 trunk_normal = NORMAL;
		pose_limb(NODE_POSITION_WORLD, INSTANCE_CUSTOM, 0, trunk_spot, trunk_normal);
		spot = mix(trunk_spot, spot, UV2.x);
		normal = mix(trunk_normal, normal, UV2.x);
	}
	VERTEX = spot;
	NORMAL = normalize(normal);
#ifdef CREW_TINT
	// Peinture rangée dans UV par `write_crew` (toon_mesh.py).
	vec3 tint = vec3(UV.x, floor(UV.y) / 255.0, (fract(UV.y) - 0.05) / 0.9);
	COLOR = vec4(tint * tint, 1.0);
#endif
}

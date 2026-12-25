shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
#include "res://assets/models/people_surface.gdshaderinc"
// Marins : un même dessin pour tout l'équipage d'un navire. UV2 contient la lumière
// reçue, puis le numéro du membre (sailors.js).

// Réglé par ShipCrew pour chaque marin (INSTANCE_CUSTOM) : marche et travail de 0 à 1,
// avancement du pas, puis tâche, dans l'ordre de `ShipCrew.Task`.

const float STRIDE = 0.62;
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
// Tâche qui sort chaque outil.
const int TOOL_TASKS[6] = { SCRUB, LOOKOUT, RAM, BUCKET, SACK, HAUL };
const float ARM = 0.3 * HEIGHT;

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
	// Bavarder.
	inward = vec2(0.15, 0.3);
	return vec4(0.75 + slow * 0.5, 0.35 + beat * 0.15, 0.03, slow * 0.15);
}

void vertex() {
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
	float walk = INSTANCE_CUSTOM.x;
	float work = INSTANCE_CUSTOM.y;
	float phase = INSTANCE_CUSTOM.z;
	int task = int(round(INSTANCE_CUSTOM.w));
	int limb = int(round(UV2.y));
	int tool = limb - FIRST_TOOL;
	bool is_leg = limb == 1 || limb == 2;
	bool is_arm = limb == 3 || limb == RIGHT_ARM;
	bool is_rope = tool == ROPE_TOOL;
	float stride = sin(phase);
	float side = limb == 1 || limb == RIGHT_ARM ? 1.0 : -1.0;
	vec2 inward;
	vec4 pose = gesture(task, phase, inward);
	vec2 place = VERTEX.xy;
	float angle = 0.0;
	float gale = smoothstep(0.05, 0.6, gale_at(NODE_POSITION_WORLD.xz).z);
	if (is_leg) {
		float bend = max(0.0, cos(phase) * side) * 0.9 * walk + KNEEL * 0.6 * gale;
		if (place.y < KNEE) {
			place = turned(place, vec2(0.0, KNEE), -bend);
		}
		angle = stride * side * STRIDE * walk + KNEEL * 0.3 * gale;
		place = turned(place, vec2(0.0, HIP), angle);
	} else if (is_arm) {
		angle = stride * side * 0.5 * walk * (1.0 - work) + work * (limb == RIGHT_ARM ? pose.x : pose.y);
		VERTEX.z -= side * work * (limb == RIGHT_ARM ? inward.x : inward.y) * distance(place, vec2(0.0, SHOULDER));
		place = turned(place, vec2(0.0, SHOULDER), angle);
	} else if (tool >= 0 && tool <= BUCKET_TOOL) {
		// L'outil suit la main droite ; un seau reste droit.
		angle = work * pose.x;
		VERTEX.z -= work * inward.x * ARM;
		vec2 hand = vec2(0.05, 0.435) * HEIGHT;
		vec2 held = turned(hand, vec2(0.0, SHOULDER), angle);
		place = tool == BUCKET_TOOL ? place + held - hand : turned(place, vec2(0.0, SHOULDER), angle);
	}
	if (!is_leg && !is_rope) {
		float lean = work * pose.z - walk * 0.06 - gale * CROUCH * 0.5 * (1.0 - work * 0.6);
		place = turned(place, vec2(0.0, HIP), lean);
		NORMAL.xy = turned(NORMAL.xy, vec2(0.0), lean);
	}
	if (!is_rope) {
		place.y += abs(cos(phase)) * 0.11 * walk - gale * 0.02 * HEIGHT;
	}
	NORMAL.xy = turned(NORMAL.xy, vec2(0.0), angle);
	VERTEX.xy = place;
	if (!is_leg && !is_rope) {
		// Le bas du corps suit moins que les épaules.
		float twist = work * pose.w * smoothstep(HIP * 0.7, SHOULDER, limb == 0 ? place.y : SHOULDER);
		VERTEX.xz = turned(VERTEX.xz, vec2(0.0), twist);
		NORMAL.xz = turned(NORMAL.xz, vec2(0.0), twist);
	}
	// L'outil qui ne sert pas maintenant se réduit à un point.
	if (tool >= 0 && (work < 0.5 || TOOL_TASKS[tool] != task)) {
		VERTEX = vec3(0.0, SHOULDER, 0.0);
	}
}

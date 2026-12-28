// Ouistiti ouvrier d'un seul maillage (`marmoset_worker` dans tools/models/islanders.py). UV.x est le
// numéro du membre ; UV.y, UV2.x et UV2.y, la hauteur, l'avant et le côté de son articulation. Il
// marche vers +X. Mêmes réglages que `people.gdshader` : LabourersNode ne voit pas la différence.

instance uniform float walk : hint_range(0.0, 1.0) = 0.0;
instance uniform float work : hint_range(0.0, 1.0) = 0.0;
instance uniform float carry : hint_range(0.0, 1.0) = 0.0;
instance uniform float phase = 0.0;
// 0 hache, 1 pioche, 2 faux, 3 cueillette, 4 chasse, 5 marteau.
instance uniform int task = -1;
// Couleur de ce qui dépasse du sac.
instance uniform vec4 load_color : source_color = vec4(0.91, 0.83, 0.63, 1.0);

const int LEG_LEFT = 1;
const int LEG_RIGHT = 2;
const int TAIL = 3;
const int ARM_RIGHT = 4;
const int HEAD = 5;
const int LOAD = 6;
const int GOODS = 7;
const int ARM_LEFT = 8;
const int FIRST_TOOL = 10;
const int SCYTHE = 2;
const int BASKET = 3;
const int GUN = 4;
const float HIP = 0.5;

vec2 turned_by(vec2 point, vec2 center, float angle) {
	vec2 arm = point - center;
	return center + vec2(arm.x * cos(angle) - arm.y * sin(angle), arm.x * sin(angle) + arm.y * cos(angle));
}

// Bras droit, puis buste penché en avant.
vec2 gesture() {
	float time = fract(phase * 0.5 / TAU);
	float up = smoothstep(0.0, 0.6, time) - smoothstep(0.68, 0.8, time);
	if (task == SCYTHE || task == BASKET) {
		// Il cueille : la main se tend, puis revient.
		float reach = 0.5 - 0.5 * cos(phase * 0.4);
		return vec2(mix(0.2, -1.2, reach), mix(0.05, 0.4, reach));
	}
	if (task == GUN) {
		return vec2(mix(-0.5, 0.35, up), mix(0.3, 0.0, up));
	}
	return vec2(mix(-1.75, 0.35, up), mix(0.42, -0.06, up));
}

void pose_marmoset(vec2 uv, vec2 uv2, inout vec3 spot, inout vec3 normal) {
	int limb = int(uv.x + 0.5);
	int tool = limb - FIRST_TOOL;
	vec2 joint = vec2(uv2.x, uv.y);
	float stride = sin(phase);
	vec2 pose = gesture() * work;
	float angle = 0.0;
	if (limb == LEG_LEFT || limb == LEG_RIGHT) {
		float side = limb == LEG_LEFT ? 1.0 : -1.0;
		angle = stride * side * 0.85 * walk;
		spot.y += max(cos(phase) * side, 0.0) * 0.14 * walk;
	} else if (limb == ARM_RIGHT || tool >= 0) {
		angle = pose.x - stride * 0.45 * walk;
	} else if (limb == ARM_LEFT) {
		angle = stride * 0.7 * walk * (1.0 - carry);
	} else if (limb == HEAD) {
		angle = sin(phase * 0.5) * 0.06 * (walk + work) + pose.y * 0.5;
	} else if (limb == TAIL) {
		angle = 0.12 * sin(phase * 0.5) - 0.3 * walk;
	}
	spot.xy = turned_by(spot.xy, joint, angle);
	normal.xy = turned_by(normal.xy, vec2(0.0), angle);
	if (limb != LEG_LEFT && limb != LEG_RIGHT) {
		// Tout le corps se penche, et davantage sous une charge.
		float lean = -pose.y - walk * 0.2 - carry * 0.16;
		spot.xy = turned_by(spot.xy, vec2(0.0, HIP), lean);
		normal.xy = turned_by(normal.xy, vec2(0.0), lean);
	}
	spot.y += abs(cos(phase)) * 0.16 * walk;
	bool is_tool_shown = work > 0.5 && (tool == task || (tool == SCYTHE && task == BASKET));
	if ((tool >= 0 && !is_tool_shown) || ((limb == LOAD || limb == GOODS) && carry < 0.5)) {
		spot = vec3(0.0, HIP, 0.0);
	}
}

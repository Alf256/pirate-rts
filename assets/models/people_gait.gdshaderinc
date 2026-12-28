// Marche et course de tous les personnages. Le chemin du pied est donné, et la jambe se plie
// pour le suivre : un pied posé recule exactement à la vitesse où le corps avance, donc il ne
// glisse pas. Longueurs en part de la jambe. `Gait` avance `stride` et a les mêmes chiffres.

// Marche, puis course. Part du tour où le pied est posé, et ce qu'il parcourt de part et
// d'autre de la hanche.
const vec2 PLANTED = vec2(0.6, 0.2);
const vec2 REACH = vec2(0.45, 0.46);
const vec2 LIFT = vec2(0.13, 0.46);
const vec2 HIP_HEIGHT = vec2(0.955, 0.9);
// Jambe presque tendue : au-delà, le talon se lève.
const float LONGEST = 0.988;

// Jambe gauche (`side` 1) ou droite (-1), en radians, 0 quand le pied se pose.
float leg_turn(float stride, float side) {
	return stride - side * PI * 0.5;
}

// Hauteur de la hanche. Elle passe au-dessus du pied en marchant, rebondit en courant.
float hip_height(float stride, float walk, float run) {
	float planted = mix(PLANTED.x, PLANTED.y, run);
	float wave = cos(2.0 * leg_turn(stride, 1.0) - planted * TAU);
	float height = mix(HIP_HEIGHT.x, HIP_HEIGHT.y, run) + wave * mix(0.013, -0.045, run);
	return mix(1.0, height, smoothstep(0.0, 1.0, walk));
}

// Angle de la cuisse vers l'avant, puis flexion du genou. `thigh` : part de la cuisse.
vec2 leg_pose(float stride, float side, float walk, float run, float thigh) {
	if (walk <= 0.0) {
		return vec2(0.0);
	}
	float planted = mix(PLANTED.x, PLANTED.y, run);
	float reach = mix(REACH.x, REACH.y, run) * walk;
	float turn = fract(leg_turn(stride, side) / TAU);
	float height = hip_height(stride, walk, run);
	vec2 foot;
	if (turn < planted) {
		foot = vec2(reach * (1.0 - 2.0 * turn / planted), 0.0);
	} else {
		// Le pied repart en arrière sur son élan, se lève, puis revient se poser.
		float s = (turn - planted) / (1.0 - planted);
		float slope = -min(2.0 * (1.0 - planted) / planted, 2.6);
		float ease = s * s * (3.0 - 2.0 * s);
		foot.x = reach * (2.0 * ease - 1.0 + slope * s * (1.0 - s) * (1.0 - 2.0 * s));
		float rise = sin(PI * pow(s, 0.75));
		foot.y = mix(LIFT.x, LIFT.y, run) * walk * rise * rise;
	}
	// Au bout du pas, le talon se lève peu à peu.
	float longest = mix(1.0, LONGEST, smoothstep(0.0, 1.0, walk));
	float over = height - sqrt(max(longest * longest - foot.x * foot.x, 0.0)) - foot.y;
	foot.y += 0.5 * (over + sqrt(over * over + 0.0004 * walk * walk));
	vec2 way = vec2(foot.x, height - foot.y);
	float shin = 1.0 - thigh;
	float far = clamp(length(way), 0.3, 1.0);
	float knee = acos(clamp((far * far - thigh * thigh - shin * shin) / (2.0 * thigh * shin), -1.0, 1.0));
	return vec2(atan(way.x, way.y) + asin(clamp(shin * sin(knee) / far, -1.0, 1.0)), knee);
}

// Balancement d'un bras vers l'avant, un peu en retard sur la jambe opposée.
float arm_swing(float stride, float side, float walk, float run) {
	return cos(leg_turn(stride, side) - 0.25) * mix(0.42, 0.62, run) * walk;
}

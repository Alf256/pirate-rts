shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 3;
#include "res://assets/models/people_painted.gdshaderinc"
// Soldats : marche, attente, tir et chute. Chaque soldat porte toutes les armes de
// son camp, et seule celle de `stance` se voit. UV2.x : combien le point suit son membre
// plutôt que le buste. UV2.y : numéro du membre, puis après la virgule l'avancée le long du
// membre, le coude ou le genou à mi-chemin ; voir free_people.py.

// Réglés par SoldiersNode pour chaque soldat.
// 0 : fusil, 1 : lame, torche ou outil, 2 : grenade, 3 : pique, 5 : fusil à la baïonnette,
// 6 : fusil tenu pour frapper de la crosse, 7 : pelle (ShovelMesh).
instance uniform int stance = 0;
// De 0 à 1 il se met en marche, de 1 à 2 il court.
instance uniform float walk : hint_range(0.0, 2.0) = 0.0;
// Arme en joue, ou bras levé pour frapper ou lancer.
instance uniform float aim : hint_range(0.0, 1.0) = 0.0;
// Recul du fusil, ou coup porté.
instance uniform float strike : hint_range(0.0, 1.0) = 0.0;
// Avancée de la chute, à pas régulier. Positif : sur le dos, négatif : face contre terre.
instance uniform float fall : hint_range(-1.0, 1.0) = 0.0;
// Avancement de la marche, qui suit le chemin fait (`Gait`).
instance uniform float stride = 0.0;
// Il recharge : fusil, écouvillon ou boulet en mains. `stage` : l'avancée des gestes du fusil,
// ou jusqu'où l'outil est enfoncé.
instance uniform float loading : hint_range(0.0, 1.0) = 0.0;
instance uniform float stage : hint_range(0.0, 1.0) = 0.0;
// Accroupi à l'abri d'un trou.
instance uniform float crouch : hint_range(0.0, 1.0) = 0.0;
// Pour que deux voisins ne respirent pas ensemble.
instance uniform float rhythm = 0.0;

const int LEFT_LEG = 1;
const int RIGHT_LEG = 2;
const int LEFT_ARM = 3;
const int RIGHT_ARM = 4;
const int GUN = 6;
const int BLADE = 7;
const int GRENADE = 8;
const int HEAD = 9;
const int COAT = 10;
const int PIKE = 11;
const int RAMROD = 12;
const int SHOVEL = 13;

// Articulations du corps posé par human.js, pour un homme d'un mètre ; le côté droit est
// vers +Z, le gauche est à l'opposé.
const vec3 THIGH = vec3(0.008, 0.505, 0.07);
const vec3 SHIN = vec3(0.015, 0.265, 0.081);
const vec3 RIGHT_SHOULDER = vec3(0.009, 0.777, 0.107);
const vec3 RIGHT_ELBOW = vec3(-0.005, 0.645, 0.140);
const vec3 RIGHT_WRIST = vec3(0.123, 0.592, 0.111);
const vec3 LEFT_SHOULDER = vec3(0.009, 0.777, -0.107);
const vec3 LEFT_ELBOW = vec3(0.012, 0.644, -0.137);
const vec3 LEFT_WRIST = vec3(0.055, 0.509, -0.140);
const float THIGH_PART = (THIGH.y - SHIN.y) / THIGH.y;
const float NECK = 0.814;
const float WAIST = 0.6;

// Fusil à l'épaule : sa crosse et son inclinaison, comme dans soldiers.js.
const vec3 BUTT = vec3(0.172, 0.522, 0.128);
const float SLOPE = 2.0;
// En joue : la crosse au creux de l'épaule, une main à la poignée, l'autre sous le fût.
const vec3 BUTT_AIMED = vec3(0.0, 0.812, 0.062);
const vec3 GRIP_AIMED = vec3(0.078, 0.742, 0.094);
const vec3 BARREL_AIMED = vec3(0.225, 0.748, 0.022);
// Pique : debout dans la main droite, comme dans specialists.js, puis pointée des deux
// mains au-dessus de la hanche. Le coup la pousse en avant.
const int PIKE_STANCE = 3;
const vec3 PIKE_GRIP = vec3(0.152, 0.566, 0.128);
const vec3 PIKE_LEVELLED = vec3(0.02, 0.655, 0.075);
const vec3 PIKE_FORE = vec3(0.235, 0.645, 0.035);
const float PIKE_DROP = -1.53;
const float THRUST = 0.17;
// Baïonnette : le fusil pointé à la hanche, plus bas qu'en joue.
const int BAYONET_STANCE = 5;
// Coup de crosse : la crosse part de la hanche, en arrière, et monte frapper devant.
const int BUTT_STANCE = 6;
const int SHOVEL_STANCE = 7;
const vec3 BUTT_READY = vec3(-0.04, 0.56, 0.15);
const vec3 BUTT_STRUCK = vec3(0.36, 0.72, 0.02);
const vec2 BUTT_TURN = vec2(-0.85, 0.7);
const vec3 LEVELLED = vec3(-0.05, -0.17, 0.035);
// Le buste se tourne, l'épaule gauche devant.
const float TWIST = -0.6;
// Bras levé pour frapper ou lancer, puis abattu.
const vec3 RAISED = vec3(-0.06, 0.985, 0.17);
const vec3 STRUCK = vec3(0.23, 0.69, 0.03);
// La main libre garde l'équilibre, ou retient le chapeau dans la tempête.
const vec3 BALANCED = vec3(0.07, 0.63, -0.24);
const vec3 HAT_HELD = vec3(0.06, 0.945, -0.095);

// Fusil rechargé : la crosse au sol à gauche, la bouche devant la poitrine. Sa longueur est
// rangée dans UV2.y, voir tailored_soldiers.py.
const vec3 BORE = vec3(0.23, 0.755, 0.02);
const vec3 BORE_WAY = vec3(0.25, 0.84, 0.48);
const vec3 SHOULDERED = vec3(-0.416, 0.909, 0.0);
// Le poignet se tient derrière ce que la main serre.
const vec3 WRIST_BEHIND = vec3(-0.04, -0.005, 0.03);
const vec3 POUCH = vec3(-0.03, 0.575, 0.165);
const vec3 BITE = vec3(0.1, 0.84, 0.05);
// Course de la main, et de la baguette qui glisse entre ses doigts.
const float RAM_STROKE = 0.13;
const float ROD_STROKE = 0.42;
const float RAM_START = 0.44;
const float RAM_END = 0.86;
// Écouvillon : sa hampe, où la main la tient, et sa pose à hauteur du canon.
const vec3 SPONGE_WAY = vec3(0.362, 0.932, 0.0);
const vec3 SPONGE_GRIP = vec3(0.193, 0.565, 0.081);
const vec3 SPONGE_HELD = vec3(0.02, 0.586, 0.075);
const vec3 SPONGE_FORE = vec3(0.225, 0.58, 0.05);
const float SPONGE_PUSH = 0.12;
// Boulet : contre la poitrine, puis dans la bouche du canon.
const vec3 BALL_HELD = vec3(0.12, 0.63, 0.05);
const vec3 BALL_PUSHED = vec3(0.23, 0.6, 0.03);

// Coup de pelle, dont `stage` est l'avancée : le fer planté, puis la terre soulevée et jetée.
float planted() {
	return smoothstep(0.02, 0.3, stage) * (1.0 - smoothstep(0.4, 0.64, stage));
}

float tossed() {
	return smoothstep(0.46, 0.72, stage) * (1.0 - smoothstep(0.78, 1.0, stage));
}

// Sortie de la baguette, de 0 à 1 : tirée, puis trois coups.
float rod_out() {
	float share = clamp((stage - RAM_START) / (RAM_END - RAM_START), 0.0, 1.0);
	return 0.5 - 0.5 * cos(share * 6.0 * PI);
}

vec3 rod_top() {
	return BORE + BORE_WAY * (0.05 + ROD_STROKE * rod_out());
}

// Main droite : la giberne, la cartouche mordue, la poudre versée, la baguette.
vec3 loading_hand() {
	vec3 hand = mix(POUCH, BITE, smoothstep(0.1, 0.18, stage));
	hand = mix(hand, BORE + BORE_WAY * 0.06 + WRIST_BEHIND, smoothstep(0.22, 0.3, stage));
	return mix(hand, BORE + BORE_WAY * (0.03 + RAM_STROKE * rod_out()) + WRIST_BEHIND, smoothstep(0.36, RAM_START, stage));
}

// Chute : il encaisse, ses genoux cèdent, il bascule de plus en plus vite et rebondit à peine.
// Épaisseur du corps couché, et où ses bras retombent.
const float LYING = 1.52;
const float BODY_DEPTH = 0.085;
const float SHIN_LENGTH = 0.24;
const float SOLE = 0.025;

float struck(float down) {
	return smoothstep(0.0, 0.1, down) * (1.0 - smoothstep(0.14, 0.5, down));
}

float buckled(float down) {
	return smoothstep(0.04, 0.42, down) * (1.0 - smoothstep(0.6, 0.95, down));
}

float toppled(float down) {
	float share = clamp((down - 0.22) / 0.56, 0.0, 1.0);
	float bounce = sin(clamp((down - 0.78) / 0.2, 0.0, 1.0) * PI);
	return pow(share, 2.1) - 0.045 * bounce;
}

vec3 about_side(vec3 v, float angle) {
	return vec3(turned(v.xy, vec2(0.0), angle), v.z);
}

vec3 about_up(vec3 v, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s);
}

// Tourne `v` du plus court chemin qui mène de `from` à `to`.
vec3 swung(vec3 v, vec3 from, vec3 to) {
	vec3 axis = cross(from, to);
	float c = dot(from, to);
	return v * c + cross(axis, v) + axis * dot(axis, v) / max(1.0 + c, 0.01);
}

// Plie un bras pour que son poignet arrive en `hand`, le coude du côté de `outward`.
void reach(
	inout vec3 place, inout vec3 normal, float along,
	vec3 shoulder, vec3 elbow, vec3 wrist, vec3 hand, vec3 outward
) {
	float upper = distance(shoulder, elbow);
	float fore = distance(elbow, wrist);
	vec3 way = hand - shoulder;
	float far = clamp(length(way), 0.06, (upper + fore) * 0.995);
	way = normalize(way);
	float share = clamp((upper * upper + far * far - fore * fore) / (2.0 * upper * far), -1.0, 1.0);
	vec3 side = normalize(outward - way * dot(outward, way));
	vec3 new_elbow = shoulder + upper * (way * share + side * sqrt(1.0 - share * share));
	vec3 new_wrist = shoulder + way * far;
	vec3 upper_from = normalize(elbow - shoulder);
	vec3 upper_to = normalize(new_elbow - shoulder);
	vec3 fore_from = normalize(wrist - elbow);
	vec3 fore_to = normalize(new_wrist - new_elbow);
	float bent = smoothstep(0.4, 0.6, along);
	place = mix(
		shoulder + swung(place - shoulder, upper_from, upper_to),
		new_elbow + swung(place - elbow, fore_from, fore_to),
		bent
	);
	normal = mix(swung(normal, upper_from, upper_to), swung(normal, fore_from, fore_to), bent);
}

// Met un point du corps au repos dans la pose du moment.
void pose(vec3 where, int limb, float along, inout vec3 place, inout vec3 normal) {
	bool is_digging = stance == SHOVEL_STANCE;
	bool has_bayonet = stance == BAYONET_STANCE;
	bool has_club = stance == BUTT_STANCE || is_digging;
	float plant = is_digging ? planted() * aim : 0.0;
	float toss = is_digging ? tossed() * aim : 0.0;
	float swing = is_digging ? toss : strike;
	bool has_gun = stance == 0 || has_bayonet || has_club;
	vec3 club = mix(BUTT_READY, BUTT_STRUCK, strike);
	float club_turn = mix(BUTT_TURN.x, BUTT_TURN.y, strike);
	// La pelle : presque droite devant lui, c'est le dos qui la baisse.
	club = is_digging ? vec3(-0.1 + 0.04 * plant, 0.59 - 0.03 * plant + 0.05 * toss, 0.06) : club;
	club_turn = is_digging ? mix(-0.12, -0.42, plant) + 0.5 * toss - SLOPE : club_turn;
	float right_hold = is_digging ? 0.1 : 0.17;
	float left_hold = is_digging ? 0.31 : 0.38;
	vec3 club_way = vec3(cos(SLOPE + club_turn), sin(SLOPE + club_turn), -0.12);
	vec3 gun_shift = has_bayonet ? LEVELLED + vec3(strike * THRUST * 1.4, 0.0, 0.0) : vec3(-strike * 0.03, 0.0, 0.0);
	bool has_pike = stance == PIKE_STANCE;
	// Une arme longue se tient à deux mains, le corps de profil.
	bool is_long = has_gun || has_pike;
	vec3 thrust = vec3(has_pike ? strike * THRUST : 0.0, 0.0, 0.0);
	float down = abs(fall);
	float backward = fall < 0.0 ? 0.0 : 1.0;
	float hit = struck(down);
	float knees = buckled(down);
	float lying = toppled(down);
	// Il lâche prise : ses membres suivent, un peu en retard.
	float limp = smoothstep(0.3, 1.0, down);
	// Chacun retombe à sa façon.
	float fate = fract(rhythm * 0.37 + 0.21);
	float low = max(crouch, plant * 0.3) * (1.0 - smoothstep(0.0, 0.3, down));
	float knee_bend = knees * mix(1.75, 1.35, fate) + low * mix(1.75, 1.95, fate);
	float thigh_lift = knees * mix(0.3, 0.75, backward) + low * mix(0.95, 1.15, fate);
	// Au combat ou à terre, il oublie la tempête.
	float gale = smoothstep(0.05, 0.6, gale_at(where.xz).z) * (1.0 - aim) * (1.0 - down);
	float shiver = sin(TIME * 7.0 + rhythm * 3.0) * gale;
	float run = clamp(walk - 1.0, 0.0, 1.0);
	float pace = min(walk, 1.0);
	bool is_sponging = stance == BLADE - GUN && loading > 0.0;
	float still = (1.0 - pace) * (1.0 - loading) * (1.0 - aim) * (1.0 - down) * (1.0 - gale);
	float breath = sin(TIME * 1.6 + rhythm);
	// Il se balance d'une jambe sur l'autre et regarde autour de lui.
	float sway = sin(TIME * 0.66 + rhythm * 1.7) * still;
	// Balancement du buste et des bras, un peu en retard sur les jambes.
	float step = arm_swing(stride, 1.0, pace, run) / 0.42;
	float gun_aim = stance == 0 ? aim : 0.0;
	float long_aim = is_long ? aim : 0.0;
	// Une lame qui s'abat entraîne l'épaule droite.
	float twist = long_aim * (has_club ? mix(-0.5, 0.5, swing) : TWIST) + (is_long ? 0.0 : aim * mix(-0.35, 0.45, strike)) - step * 0.1;
	twist += hit * mix(-0.7, 0.7, fate) + limp * mix(-0.35, 0.35, fate);
	twist += is_sponging ? loading * TWIST : 0.0;
	place /= HEIGHT;
	vec3 rest_place = place;

	if (limb == LEFT_LEG || limb == RIGHT_LEG) {
		float side = limb == LEFT_LEG ? 1.0 : -1.0;
		vec3 mirror = vec3(1.0, 1.0, -side);
		vec3 hip = THIGH * mirror;
		vec3 knee = SHIN * mirror;
		vec2 leg = leg_pose(stride, side, pace, run, THIGH_PART);
		float bend = leg.y + limp * ((side > 0.0) == (fate > 0.5) ? 0.35 + 0.8 * fate : 0.18) + knee_bend;
		bend += KNEEL * gale + long_aim * (side > 0.0 ? 0.3 : 0.08);
		bend *= smoothstep(0.42, 0.58, along);
		place = knee + about_side(place - knee, -bend);
		normal = about_side(normal, -bend);
		// En joue, la jambe gauche passe devant.
		float angle = leg.x + aim * (side > 0.0 ? 0.36 : -0.26);
		angle += limp * ((side > 0.0) == (fate > 0.5) ? 0.2 + 0.4 * fate : 0.04) + thigh_lift + KNEEL * 0.5 * gale;
		place = hip + about_side(place - hip, angle);
		normal = about_side(normal, angle);
	} else if (limb == COAT) {
		// Les basques suivent la jambe qui les pousse.
		float right = smoothstep(-0.05, 0.05, place.z);
		float angle = mix(
			leg_pose(stride, 1.0, pace, run, THIGH_PART).x, leg_pose(stride, -1.0, pace, run, THIGH_PART).x, right
		) + aim * mix(0.36, -0.26, right);
		angle += KNEEL * 0.6 * gale;
		// Une cuisse levée haut passe dans la fente du manteau, sans l'emporter.
		angle = 0.65 * tanh(angle / 0.65);
		float push = tan(angle) * max(0.0, WAIST - 0.05 - place.y);
		bool is_pushed = push * place.x > 0.0;
		place.x += push * (is_pushed ? 0.95 : 0.3);
		place.x -= (0.03 * pace + 0.05 * run) * smoothstep(WAIST, 0.3, place.y);
	} else {
		// Le buste se tourne au-dessus des hanches.
		bool is_whole = limb != 0;
		float turn = twist * (is_whole ? 1.0 : smoothstep(0.5, 0.74, place.y));
		if (limb == HEAD) {
			// Il garde les yeux devant lui, et penche la joue sur la crosse.
			float look = sin(TIME * 0.47 + rhythm * 2.3) * sin(TIME * 0.29 + rhythm) * 1.1 * still;
			place = about_up(place, look);
			normal = about_up(normal, look);
			vec3 cheek = place - vec3(0.0, NECK, 0.0);
			float nod = gun_aim * 0.22;
			place = vec3(0.0, NECK, 0.0) + vec3(cheek.x, cheek.y - cheek.z * nod, cheek.z + cheek.y * nod);
			place.x += gun_aim * 0.012;
			// La tête part en arrière sous le choc, traîne, puis roule de côté.
			vec3 neck = vec3(0.0, NECK, 0.0);
			place = neck + about_side(place - neck, hit * 0.35 - knees * 0.4 + sin(lying * PI) * 0.3 * (1.0 - 2.0 * backward));
			place = neck + about_up(place - neck, limp * mix(-0.9, 0.9, fate));
			// Il regarde ce que font ses mains.
			place = vec3(0.0, NECK, 0.0) + about_side(place - vec3(0.0, NECK, 0.0), -0.25 * loading);
		} else if (limb == GUN || limb == SHOVEL) {
			float angle = aim * (has_club ? club_turn : (has_bayonet ? 0.06 : strike * 0.1) - SLOPE) + step * 0.04 - hit * 0.25;
			vec3 grip = mix(BUTT, has_club ? club : BUTT_AIMED + gun_shift, aim);
			place = about_side(place - BUTT, angle);
			normal = about_side(normal, angle);
			vec3 way = about_side(SHOULDERED, angle);
			vec3 new_way = normalize(mix(way, BORE_WAY, loading));
			place = mix(grip, BORE - BORE_WAY * along * 2.0, loading) + swung(place, way, new_way);
			normal = swung(normal, way, new_way);
			// Il lui échappe et tombe à côté de lui.
			vec3 dropped = normalize(vec3(0.0, 1.0, mix(0.15, 0.6, fate)));
			vec3 loose = normalize(mix(new_way, dropped, limp));
			vec3 butt = mix(grip, vec3(mix(0.07, -0.05, backward), 0.12, 0.2 + 0.1 * fate), limp);
			place = mix(place, butt + swung(about_side(rest_place - BUTT, 0.0), SHOULDERED, loose), smoothstep(0.0, 0.25, down));
		} else if (limb == RAMROD) {
			place = rod_top() + swung(place, vec3(0.0, 1.0, 0.0), BORE_WAY);
			normal = swung(normal, vec3(0.0, 1.0, 0.0), BORE_WAY);
		} else if (limb == PIKE) {
			// Lâchée, elle se couche à terre le long du corps.
			float angle = aim * PIKE_DROP + step * 0.03 + down * (fall > 0.0 ? 0.23 : -0.05);
			place = mix(PIKE_GRIP, PIKE_LEVELLED + thrust, aim) + about_side(place - PIKE_GRIP, angle);
			place.x -= max(-fall, 0.0) * 0.06;
			normal = about_side(normal, angle);
		} else {
			place = about_up(place, turn);
			normal = about_up(normal, turn);
		}
		if (limb == LEFT_ARM) {
			vec3 shoulder = about_up(LEFT_SHOULDER, turn);
			vec3 elbow = about_up(LEFT_ELBOW, turn);
			vec3 wrist = about_up(LEFT_WRIST, turn);
			vec3 outward = elbow - mix(shoulder, wrist, 0.5) + vec3(-0.004, 0.0, 0.0);
			outward = normalize(outward);
			float angle = -step * 0.6;
			vec3 hand = shoulder + about_side(wrist - shoulder, angle) + vec3(0.03, 0.03, 0.0) * abs(step);
			outward = about_side(outward, angle);
			vec3 aimed = has_gun ? BARREL_AIMED + gun_shift + vec3(0.0, has_bayonet ? 0.0 : strike * 0.02, 0.0) : BALANCED;
			aimed = has_pike ? PIKE_FORE + thrust : aimed;
			aimed = has_club ? club + club_way * left_hold + vec3(-0.02, 0.0, -0.03) : aimed;
			hand = mix(hand, aimed, aim);
			outward = mix(outward, vec3(0.0, -1.0, -0.35), aim);
			hand = mix(hand, HAT_HELD + vec3(0.0, shiver * 0.008, 0.0), gale);
			outward = mix(outward, vec3(0.5, 0.0, -1.0), gale);
			vec3 busy = has_gun ? BORE - BORE_WAY * 0.24 + vec3(-0.03, 0.0, -0.03) : BALL_HELD + vec3(0.03, 0.0, -0.06);
			busy = is_sponging ? SPONGE_FORE + vec3(stage * SPONGE_PUSH, 0.0, 0.0) : busy;
			hand = mix(hand, busy, loading);
			outward = mix(outward, vec3(-0.2, -0.7, -0.8), loading);
			// La main se porte à la blessure, puis le bras s'ouvre.
			hand = mix(hand, vec3(0.1, 0.7, 0.0), max(hit, knees) * (1.0 - limp));
			hand = mix(hand, vec3(mix(0.06, -0.04, backward), mix(0.56, 0.92, fate), mix(-0.3, -0.24, fate)), limp);
			reach(place, normal, along, shoulder, elbow, wrist, hand, outward);
		} else if (limb == RIGHT_ARM || limb == BLADE || limb == GRENADE) {
			vec3 shoulder = about_up(RIGHT_SHOULDER, turn);
			vec3 elbow = about_up(RIGHT_ELBOW, turn);
			vec3 wrist = about_up(RIGHT_WRIST, turn);
			vec3 outward = normalize(elbow - mix(shoulder, wrist, 0.5));
			if (limb == BLADE) {
				// Le poignet accompagne le coup.
				float flick = -aim * strike * 0.9;
				place = wrist + about_side(place - wrist, flick);
				normal = about_side(normal, flick);
			}
			float angle = step * (is_long ? 0.05 : 0.35);
			vec3 hand = shoulder + about_side(wrist - shoulder, angle);
			vec3 aimed = has_gun ? GRIP_AIMED + gun_shift : mix(RAISED, STRUCK, strike);
			// Le poignet est derrière la hampe, un peu au-dessus.
			aimed = has_club ? club + club_way * right_hold + vec3(-0.03, 0.0, 0.03) : aimed;
			aimed = has_pike ? PIKE_LEVELLED + vec3(-0.035, 0.02, 0.012) + thrust : aimed;
			hand = mix(hand, aimed, aim);
			outward = mix(outward, is_long ? vec3(-0.2, -0.75, 0.6) : vec3(-0.2, -0.3, 1.0), aim);
			vec3 sponge = SPONGE_HELD + vec3(stage * SPONGE_PUSH, 0.0, 0.0);
			vec3 busy = has_gun ? loading_hand() : mix(BALL_HELD, BALL_PUSHED, stage);
			busy = is_sponging ? sponge + vec3(-0.035, 0.02, 0.012) : busy;
			hand = mix(hand, busy, loading);
			outward = mix(outward, vec3(-0.3, -0.6, 0.8), loading);
			hand = mix(hand, vec3(0.12 * (1.0 - backward) + 0.02, 0.72, 0.3), hit);
			hand = mix(hand, vec3(mix(0.07, -0.04, backward), mix(0.98, 0.58, fate), 0.27), limp);
			vec3 levelled = sponge + swung(rest_place - SPONGE_GRIP, SPONGE_WAY, vec3(1.0, 0.0, 0.0));
			reach(place, normal, limb == RIGHT_ARM ? along : 1.0, shoulder, elbow, wrist, hand, outward);
			if (limb == BLADE) {
				place = mix(place, levelled, loading);
			}
		}
	}

	place *= HEIGHT;
	float hip = THIGH.y * HEIGHT;
	// Les genoux pliés, le corps descend d'autant.
	float legs = SHIN_LENGTH * cos(thigh_lift) + max((THIGH.y - SHIN_LENGTH - SOLE) * cos(knee_bend - thigh_lift), 0.0) + SOLE;
	float turn = 0.0;
	if (limb != LEFT_LEG && limb != RIGHT_LEG) {
		float lean = -pace * mix(0.06, 0.2, run) + sway * 0.03 - gun_aim * (0.07 - strike * 0.09);
		lean += is_long ? 0.0 : aim * mix(0.14, -0.3, strike);
		lean -= has_pike || has_bayonet || has_club ? aim * (is_digging ? 0.22 + 0.62 * plant - 0.12 * toss : 0.05 + strike * 0.18) : 0.0;
		lean -= gale * CROUCH + shiver * 0.03 + low * mix(0.2, 0.34, fate);
		lean += hit * mix(-0.3, 0.32, backward) - knees * mix(0.45, 0.1, backward);
		// Les hanches restent droites : le dos se plie à la taille.
		if (limb == 0 || limb == COAT) {
			lean *= mix(0.2, 1.0, smoothstep(hip * 0.96, WAIST * HEIGHT, place.y));
		}
		place.xy = turned(place.xy, vec2(0.0, hip), lean);
		turn += lean;
		place.y += (0.5 + 0.5 * breath) * 0.01 * HEIGHT * still * smoothstep(hip, SHOULDER, place.y);
	}
	place.z += sway * 0.03 * place.y;
	place.z += cos(stride) * 0.015 * pace * place.y;
	place.y += (hip_height(stride, pace, run) - 1.0) * THIGH.y * HEIGHT - (gale * 0.035 + aim * 0.02) * HEIGHT;

	// Les genoux cèdent, puis le corps bascule.
	float tilt = (backward * 2.0 - 1.0) * lying * LYING;
	place.y -= (THIGH.y - legs) * HEIGHT * (1.0 - clamp(lying, 0.0, 1.0));
	place.xy = turned(place.xy, vec2(0.0), tilt);
	place.y += abs(sin(tilt)) * BODY_DEPTH * HEIGHT;
	turn += tilt;
	normal = about_side(normal, turn);

	// L'arme rangée se réduit à un point, comme la grenade déjà partie.
	bool is_away = limb >= GUN && limb <= GRENADE && limb != GUN + (has_gun ? 0 : stance);
	is_away = is_away || (is_digging ? limb == GUN || limb == PIKE : limb == SHOVEL);
	is_away = is_away || (limb == RAMROD && (!has_gun || loading < 0.9 || stage < 0.4 || stage > 0.88));
	if (is_away || (limb == GRENADE && (strike > 0.5 || (loading > 0.0 && stage > 0.95)))) {
		place = vec3(0.0, hip, 0.0);
	}
}

void vertex() {
	int limb = int(floor(UV2.y + 0.001));
	vec3 place = VERTEX;
	vec3 normal = NORMAL;
	pose(NODE_POSITION_WORLD, limb, UV2.y - float(limb), place, normal);
	if (UV2.x < 0.99) {
		vec3 trunk_place = VERTEX;
		vec3 trunk_normal = NORMAL;
		pose(NODE_POSITION_WORLD, 0, 0.0, trunk_place, trunk_normal);
		place = mix(trunk_place, place, UV2.x);
		normal = mix(trunk_normal, normal, UV2.x);
	}
	VERTEX = place;
	NORMAL = normalize(normal);
}

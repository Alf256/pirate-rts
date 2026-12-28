// Mouvements des animaux, dans les deux styles : pattes qui marchent, ailes qui battent, queue
// qui ondule. Chaque espèce règle ce qui bouge ; +X est l'avant de l'animal.

uniform float rate = 4.0;
// Amplitude des pattes, et hauteur où elles s'attachent au corps.
uniform float stride = 0.0;
uniform float leg_height = 1.0;
uniform float flap = 0.0;
uniform float tail = 0.0;
// Carrure, par rapport au modèle.
uniform vec3 build = vec3(1.0);
// Grand corps souple : il suit une colonne de points espacés de 2, de l'arrière vers l'avant.
// Place dans le plan du corps, puis angle.
uniform bool is_supple = false;
uniform vec4 spine[8];
const float SPINE_START = -8.0;
// Courbure de sa route : le corps s'y couche. Puis la phase de sa nage.
uniform float curve = 0.0;
uniform float stroke = 0.0;
// Envergure des ailes au repos, par rapport à celle du vol.
uniform float fold = 1.0;
// Nageoires de devant : amplitude, et largeur du corps où elles s'attachent.
uniform float fin = 0.0;
uniform float fin_root = 1.2;
// Longueur des nageoires, par rapport au modèle.
uniform float fin_length = 1.0;
// Une vieille baleine montre ses cicatrices et de vieux harpons.
uniform bool is_old = false;

void move(inout vec3 spot, inout vec3 normal, vec4 custom, float time, float number) {
	spot *= build;
	float reach = max(abs(spot.z) - fin_root, 0.0) * step(-2.5, spot.x);
	spot.z -= sign(spot.z) * reach * (1.0 - fin_length);
	vec3 body = spot;
	float beat = time * rate + number * 1.7;
	// L'animal qui broute garde les pattes immobiles.
	float pace = custom.x;
	float diagonal = sign(spot.x) * sign(spot.z);
	spot.x += sin(beat) * diagonal * stride * pace * max(leg_height - spot.y, 0.0);
	spot.y += sin(beat) * flap * pace * abs(spot.z);
	// Repliées, les ailes se couchent le long du corps, vers la queue.
	float wing = max(abs(spot.z) - 0.2, 0.0);
	float folded = (1.0 - fold) * (1.0 - pace);
	spot.z -= sign(spot.z) * wing * folded;
	spot.x -= wing * folded * 0.75;
	spot.y += sin(beat) * tail * max(-spot.x, 0.0);
	spot.y += float(!is_supple) * sin(beat * 0.5) * fin * max(abs(body.z) - fin_root, 0.0) * step(-2.5, body.x);
	spot.y -= custom.y * body.x * body.x;
	if (is_supple) {
		// Les nageoires rament : elles montent, puis balaient vers l'arrière, le bout en retard.
		float span = max(abs(body.z) - fin_root, 0.0) * step(-2.5, body.x);
		float row = stroke * 0.8 - span * 0.55 + sign(body.z) * 0.35;
		spot.y += (sin(row) * 1.5 - 0.25) * fin * span;
		spot.x += (cos(row) - 0.35) * fin * span;
		// Le bout de la queue plie sous l'eau qu'il pousse.
		float fluke = max(abs(body.z) - 0.35, 0.0) * (1.0 - smoothstep(-6.4, -5.2, body.x / build.x));
		spot.y -= cos(stroke - 2.6) * 0.22 * fluke;
		float bank = body.x;
		spot.z += 0.5 * curve * bank * bank;
		float shift = spot.x - curve * bank * body.z - body.x;
		// Au-delà de la colonne, le museau et la queue la prolongent tout droit.
		shift += body.x - clamp(body.x, SPINE_START, SPINE_START + 14.0);
		float along = clamp((body.x - SPINE_START) / 2.0, 0.0, 6.999);
		int from = int(along);
		float t = along - float(from);
		vec4 a = spine[from];
		vec4 b = spine[from + 1];
		float angle = mix(a.z, b.z, t);
		vec2 across = vec2(-sin(angle), cos(angle));
		vec2 middle = mix(a.xy, b.xy, t)
			+ t * (1.0 - t) * ((1.0 - t) * (2.0 * vec2(cos(a.z), sin(a.z)) - (b.xy - a.xy))
			- t * (2.0 * vec2(cos(b.z), sin(b.z)) - (b.xy - a.xy)));
		spot.xy = middle + across * spot.y + vec2(across.y, -across.x) * shift;
		normal.xy = normal.x * vec2(across.y, -across.x) + normal.y * across;
	}
}

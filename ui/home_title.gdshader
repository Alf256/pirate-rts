shader_type canvas_item;
// Titre doré : plus clair en haut, avec un reflet qui passe de temps en temps.

uniform float height = 150.0;
uniform float width = 460.0;
/// Secondes entre deux reflets.
uniform float pause = 7.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	// L'ombre portée est noire : elle ne prend ni dorure ni reflet.
	float gold = smoothstep(0.3, 0.7, COLOR.r);
	vec3 metal = mix(vec3(1.0, 0.93, 0.72), vec3(0.86, 0.6, 0.27), smoothstep(0.1, 0.95, fract(at.y / height * 2.0)));
	float sweep = fract(TIME / pause) * pause * 0.8;
	float glint = 1.0 - smoothstep(0.0, 0.09, abs(at.x / width + at.y / height * 0.18 - sweep));
	COLOR.rgb = mix(COLOR.rgb, metal + glint * 0.5, gold);
}

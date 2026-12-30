shader_type spatial;
stencil_mode write, compare_always, 3;
// Une bête sculptée, peinte sommet par sommet. +X est l'avant.
uniform sampler2D skin : source_color, filter_nearest;
uniform bool has_skin = false;
instance uniform float pace = 0.0;
instance uniform float stride = 0.0;
instance uniform float graze = 0.0;
instance uniform float leg_height = 0.5;
instance uniform float neck = 0.35;
void vertex() {
	float leg = max(leg_height - VERTEX.y, 0.0);
	float diagonal = sign(VERTEX.x) * sign(VERTEX.z);
	VERTEX.x += sin(stride) * diagonal * 0.55 * pace * leg;
	VERTEX.y += max(cos(stride) * diagonal, 0.0) * 0.18 * pace * leg * step(0.02, leg);
	VERTEX.y += abs(sin(stride)) * 0.03 * pace;
	// La tête descend brouter.
	float ahead = max(VERTEX.x - neck, 0.0);
	float dip = graze * smoothstep(leg_height * 0.7, leg_height, VERTEX.y);
	VERTEX.y -= dip * ahead * 1.6;
	VERTEX.x -= dip * ahead * 0.25;
	COLOR.rgb = COLOR.rgb;
}
void fragment() {
	ALBEDO = has_skin ? texture(skin, UV).rgb : COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
}

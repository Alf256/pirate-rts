shader_type spatial;
render_mode depth_draw_never;
// Terre battue posée sur le sol de l'île, avec la même image que lui : deux ornières,
// des bords mangés par l'herbe. UV.x va d'un bord à l'autre, de -1 à 1.

const int EARTH = 5;
// Comme island.gdshader.
const float TILE = 12.0;
// Vers la caméra : le sol affiché ne perce pas la route.
const float LIFT = 0.35;

uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray grounds : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surfaces : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, LIFT, 0.0));
}

void fragment() {
	vec2 place = ground.xz / TILE;
	float broad = texture(noise, ground.xz * 0.043).r;
	float fine = texture(noise, ground.xz * 0.19).g;
	vec3 surface = texture(surfaces, vec3(place * 1.7, float(EARTH))).rgb;
	vec3 color = texture(grounds, vec3(place * 1.7, float(EARTH))).rgb;
	float across = abs(UV.x);
	float rut = smoothstep(0.2, 0.0, abs(across - 0.38 - (broad - 0.5) * 0.12));
	color *= mix(vec3(1.5, 1.42, 1.3), vec3(1.0, 0.92, 0.84), rut * 0.85);
	color *= mix(0.86, 1.14, fine);
	ALBEDO = color;
	ROUGHNESS = clamp(surface.g, 0.6, 1.0);
	SPECULAR = 0.2;
	// Les cailloux du bord gardent des contours nets, l'herbe grignote le reste.
	float edge = across + (broad - 0.5) * 0.7 + (fine - 0.5) * 0.35;
	ALPHA = (1.0 - smoothstep(0.62, 0.86, edge)) * 0.95;
}

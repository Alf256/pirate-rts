shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_add;
// Éclair : une ligne brisée du nuage à la mer, avec deux branches.

uniform sampler2D noise : filter_linear, repeat_enable;
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 point = center + INV_VIEW_MATRIX[0].xyz * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
}

float path(float down, float shift) {
	return (texture(noise, vec2(down * 0.09 + shift, seed)).g - 0.5) * 0.7
		+ (texture(noise, vec2(down * 0.35 + shift, seed + 0.3)).b - 0.5) * 0.22;
}

float line(float side, float width) {
	return 1.0 - smoothstep(width * 0.3, width, abs(side));
}

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	float down = UV.y;
	float trunk = path(down, 0.0) * smoothstep(0.0, 0.2, down);
	// Jamais plus fin que quelques pixels, pour se voir de loin.
	float width = max(0.045, fwidth(UV.x) * 5.0);
	float bolt = line(side - trunk, width) + line(side - trunk, 0.3) * 0.3;
	for (int i = 0; i < 2; i++) {
		float fork = 0.25 + 0.27 * float(i);
		float along = max(down - fork, 0.0);
		float lean = (i == 0 ? 1.0 : -1.0) * along * 1.1 + path(down, 0.4 + float(i) * 0.2) * smoothstep(0.0, 0.2, along);
		float alive = step(fork, down) * (1.0 - smoothstep(0.1, 0.34, along));
		bolt += line(side - path(fork, 0.0) - lean, width * 0.6) * alive * 0.8;
	}
	ALBEDO = vec3(0.8, 0.88, 1.0) * bolt * 1.6;
	ALPHA = clamp(bolt, 0.0, 1.0) * flash * strength * (1.0 - smoothstep(0.97, 1.0, down));
}

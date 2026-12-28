shader_type spatial;
render_mode unshaded, blend_add, world_vertex_coords, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lucioles : elles errent autour de leur arbre et s'allument chacune à son rythme.

uniform float strength = 0.0;

varying float glow;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	float time = TIME * (0.5 + 0.5 * dice.w) + dice.x * 60.0;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(
		sin(time * 0.7) * 2.0 + sin(time * 1.7) * 0.6, sin(time * 0.9) * 0.9, cos(time * 0.6) * 2.0
	);
	vec2 corner = (UV * 2.0 - 1.0) * 0.6;
	VERTEX = at + INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	glow = strength * smoothstep(-0.2, 0.8, sin(time * 1.9 + dice.y * 6.3));
}

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float heart = 1.0 - smoothstep(0.08, 0.26, away);
	float halo = pow(max(1.0 - away, 0.0), 2.0) * 0.4;
	ALBEDO = mix(vec3(0.6, 0.95, 0.15), vec3(1.0, 1.0, 0.6), heart) * (heart * 1.6 + halo) * glow;
	ALPHA = 1.0;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Faisceau d'un phare, à plat au-dessus des flots. Il n'éclaire que la nuit.
global uniform float night;

uniform vec3 color : source_color = vec3(1.0, 0.8, 0.45);

void fragment() {
	// UV.x va de la lanterne au bout du faisceau, UV.y le traverse.
	float across = abs(UV.y - 0.5) * 2.0;
	// Au bord, l'interpolation dépasse un peu 1 : sans borne, `pow` ne vaut plus rien.
	float edge = pow(max(1.0 - across, 0.0), 1.6);
	float along = smoothstep(0.0, 0.02, UV.x) * pow(max(1.0 - UV.x, 0.0), 1.5);
	ALBEDO = color * edge * along * 0.85 * night;
}

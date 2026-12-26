shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Marque de baleine. Rond lisse : une eau plate et claire, cernée d'un fin liseré. Souffle :
// une tache d'écume déchirée. Ni V ni bords parallèles, contrairement à la trace d'un navire.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 foam_color : source_color = vec3(0.93, 0.98, 1.0);
uniform vec3 slick_color : source_color = vec3(0.55, 0.83, 0.88);

varying vec2 place;
varying vec2 world;
varying flat float freshness;
varying flat float is_blow;

void vertex() {
	freshness = INSTANCE_CUSTOM.x;
	is_blow = INSTANCE_CUSTOM.y;
	place = VERTEX.xz * 2.0;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float worn = 1.0 - freshness;
	float sway = texture(noise, world * 0.06).r - 0.5;
	float web = texture(foam_map, world * 0.17).r * 0.75 + texture(noise, world * 0.07).r * 0.35;
	float far = length(place) + sway * 0.22;
	// Le rond s'élargit en vieillissant.
	float radius = mix(0.55, 0.85, worn);
	float inside = 1.0 - smoothstep(radius - 0.12, radius, far);
	float rim = 1.0 - smoothstep(0.0, 0.09, abs(far - radius));
	float slick = inside * 0.3 + rim * 0.55;
	float patch_edge = 1.0 - smoothstep(0.35, 0.95, far);
	float foam = patch_edge * smoothstep(0.25 + worn * 0.4, 0.75 + worn * 0.4, web + patch_edge * 0.35);
	ALBEDO = mix(mix(slick_color, foam_color, rim), foam_color, is_blow);
	ALPHA = mix(slick, foam * 0.9, is_blow) * smoothstep(0.0, 0.5, freshness)
		* smoothstep(1.0, 0.97, freshness);
}

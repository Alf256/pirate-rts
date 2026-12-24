shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Voile sur tout l'écran. Il retrouve le point de la carte derrière chaque pixel,
// ce qui couvre aussi le relief des îles.

const int MAX_SOURCES = 64;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D fog_detail : filter_linear_mipmap, repeat_enable;
uniform vec4 fog_color : source_color = vec4(0.02, 0.05, 0.1, 0.62);
// Avec Vulkan, la lumière est mélangée avant d'être ramenée aux couleurs de
// l'écran : il faut un voile plus épais pour assombrir autant.
uniform float vulkan_opacity = 0.84;
uniform float edge = 5.0;
// Position sur la carte et portée de vue de chaque navire et port du joueur.
uniform vec3 sources[MAX_SOURCES];
uniform int source_count = 0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL, utilisé sans Vulkan, attend une profondeur de -1 à 1.
	depth = depth * 2.0 - 1.0;
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec2 point = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xz;
	float hidden = 1.0;
	for (int i = 0; i < source_count; i++) {
		float outside = distance(point, sources[i].xy) - sources[i].z;
		hidden = min(hidden, smoothstep(-edge, 0.0, outside));
	}
	// Variation discrète et ancrée à la carte ; aucune modification de l'opacité
	// ni du calcul des zones visibles.
	float haze = texture(fog_detail, point * 0.0027 + vec2(TIME * 0.0007, 0.0)).r;
	ALBEDO = fog_color.rgb * (0.90 + haze * 0.20);
	float opacity = vulkan_opacity;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	opacity = fog_color.a;
#endif
	ALPHA = opacity * hidden;
}

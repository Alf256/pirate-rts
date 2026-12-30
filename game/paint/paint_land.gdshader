shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 1;
#include "res://game/paint/paint.gdshaderinc"
// Repeint les îles à l'huile : touches de couleur couchées le long des formes, relief du
// pinceau, lumière chaude. Le sol et les plantes se signalent par leur pochoir (1).

uniform float relief = 0.27;
// Sur l'herbe, le pinceau se voit à peine.
uniform float grass_relief = 0.09;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 texel = vec2(VIEWPORT_SIZE.y / SCREEN_HEIGHT) / VIEWPORT_SIZE;
	vec3 view = view_position(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
	float pixel = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * SCREEN_HEIGHT);
	pixel *= PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -view.z;

	vec2 along = form_direction(SCREEN_UV, texel);
	float turn = atan(along.y, along.x) / 3.14159265;
	vec3 stroke = stroke_at(world, pixel, fract(turn + 1.0) * STROKE_DIRECTIONS);

	// De près, le pinceau s'allège et laisse voir le sol.
	float far = smoothstep(0.02, 0.12, pixel);
	vec3 sharp = screen_color(SCREEN_UV, 0.0);
	float alone;
	vec3 touch = dab(
		SCREEN_UV, texel, along, mix(2.4, 5.0, far), -view.z, pixel, INV_PROJECTION_MATRIX, alone
	);
	vec3 color = mix(sharp, touch, mix(0.25, 0.7, far));
	// Près d'un objet, ce contraste dessinerait un halo de sa couleur.
	color += (sharp - screen_color(SCREEN_UV, 2.0)) * mix(0.55, 0.3, far) * smoothstep(0.8, 1.0, alone);
	float green = smoothstep(0.0, 0.05, min(color.g - color.r * 1.01, color.g - color.b * 1.03));
	color = pow(max(color, 0.0), vec3(mix(0.92, 0.88, green)));
	// Bouquets de couleur, du doré au vert sombre.
	color *= 1.0 + stroke.b * vec3(0.1, 0.04, -0.04) + stroke.g * vec3(0.05, 0.05, 0.03);
	color *= mix(vec3(1.1, 1.01, 0.83), vec3(1.03, 1.005, 0.94), green);
	// Sur le sable clair, un pinceau trop marqué dessinerait de longues traînées.
	float pale = smoothstep(0.62, 0.85, brightness(touch)) * (1.0 - green);
	color *= 1.0 + clamp(stroke.r, -1.0, 1.0) * mix(relief, grass_relief, green) * mix(0.45, 0.9, far) * mix(1.0, 0.35, pale);
	ALBEDO = color * color;
}

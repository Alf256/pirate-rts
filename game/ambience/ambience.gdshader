shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/storms/wind.gdshaderinc"
// Ombre des nuages, averse et brume, en un seul passage. Le point de la carte se retrouve
// derrière chaque pixel : la brume reste au ras de l'eau, mâts et collines en dépassent.

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D rain : filter_linear_mipmap, repeat_enable;

uniform float mist = 0.0;
uniform float shower = 0.0;
uniform float clouds = 0.0;
uniform vec2 mist_place = vec2(0.0);
uniform vec2 shower_place = vec2(0.0);
// Chemin parcouru par le vent.
uniform vec2 drift = vec2(0.0);
uniform vec3 mist_color : source_color = vec3(0.9);
uniform vec3 rain_color : source_color = vec3(0.76, 0.84, 0.92);

// Côté des motifs : les coins de brume, les zones de pluie, les nuages.
const float MIST_SIZE = 1500.0;
const float SHOWER_SIZE = 2300.0;
const float CLOUD_SIZE = 1000.0;
const float MOST_MIST = 0.55;
const float MOST_SHADE = 0.46;
// La brume s'éclaircit de moitié à peu près à cette hauteur.
const float MIST_HEIGHT = 11.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 world_at(vec2 uv, mat4 inverse_projection, mat4 inverse_view) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return (inverse_view * vec4(view.xyz / view.w, 1.0)).xyz;
}

// Pose une couleur sur ce qui est déjà là, couleurs déjà multipliées par leur opacité.
vec4 over(vec4 below, vec3 color, float alpha) {
	return vec4(color * alpha, alpha) + below * (1.0 - alpha);
}

void fragment() {
	vec3 world = world_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec2 place = world.xz;
	float calm = 1.0 - gale_at(place).z;
	vec4 result = vec4(0.0);
	if (clouds > 0.0) {
		vec2 at = (place - drift * 2.2) / CLOUD_SIZE;
		float bank = textureLod(noise, at, 3.5).r + (textureLod(noise, at * 3.1, 3.0).g - 0.5) * 0.3;
		result = over(result, vec3(0.02, 0.04, 0.1), MOST_SHADE * clouds * smoothstep(0.46, 0.58, bank));
	}
	if (shower > 0.0) {
		float zone = textureLod(noise, place / SHOWER_SIZE + shower_place, 4.0).r;
		zone = shower * calm * smoothstep(0.42, 0.56, zone);
		vec2 screen = FRAGCOORD.xy / VIEWPORT_SIZE.y;
		screen.x += screen.y * 0.16;
		float near_drops = texture(rain, vec2(screen.x * 2.2, screen.y * 1.3 - TIME * 2.0)).r;
		float far_drops = texture(rain, vec2(screen.x * 3.4 + 0.4, screen.y * 2.4 - TIME * 2.4)).g;
		float fall = max(near_drops * 0.3, far_drops * 0.18);
		// Sous l'averse, tout devient plus gris et plus sombre.
		result = over(result, vec3(0.1, 0.16, 0.22), 0.3 * zone);
		result = over(result, rain_color, clamp(fall, 0.0, 0.5) * zone);
	}
	if (mist > 0.0) {
		float corner = textureLod(noise, place / MIST_SIZE + mist_place, 4.0).g;
		float wisps = textureLod(noise, (place - drift * 0.35) / 420.0, 3.5).r * 0.7
			+ textureLod(noise, (place + vec2(40.0, 90.0) - drift * 0.55) / 150.0, 3.0).g * 0.3;
		float depth = smoothstep(0.53, 0.66, corner) * smoothstep(0.28, 0.72, wisps);
		depth *= exp(-max(world.y, 0.0) / MIST_HEIGHT * 0.7);
		result = over(result, mist_color, MOST_MIST * mist * calm * depth);
	}
	ALBEDO = result.rgb / max(result.a, 0.0001);
	ALPHA = result.a;
}

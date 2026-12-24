shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Nuages d'orage face à la caméra. Denses au bord de la zone, ils s'ouvrent au milieu
// et quand on regarde de près, pour ne jamais cacher un navire.

uniform sampler2D clouds : filter_linear_mipmap, repeat_disable;
uniform vec3 shade : source_color = vec3(0.05, 0.065, 0.1);
uniform vec3 light : source_color = vec3(0.5, 0.55, 0.62);
instance uniform float strength = 1.0;
instance uniform float flash = 0.0;

varying flat vec4 puff;

void vertex() {
	// Taille, opacité, dessin, éclat reçu de l'éclair.
	puff = INSTANCE_CUSTOM;
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float side = mod(puff.z, 8.0) >= 4.0 ? -1.0 : 1.0;
	vec3 point = center + (right * VERTEX.x + up * VERTEX.y) * puff.x;
	vec2 cell = vec2(mod(puff.z, 2.0), floor(mod(puff.z, 4.0) / 2.0));
	UV = (cell + vec2(VERTEX.x * side + 0.5, 0.5 - VERTEX.y)) * 0.5;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(point, 1.0)).xyz;
	// La caméra est orthographique : l'échelle de projection donne le zoom.
	float view_height = 2.0 / abs(PROJECTION_MATRIX[1][1]);
	COLOR.a = mix(0.0, 1.0, smoothstep(32.0, 115.0, view_height));
}

void fragment() {
	vec4 drawn = texture(clouds, UV);
	vec3 color = mix(shade, light, drawn.r);
	color += vec3(0.75, 0.82, 1.0) * flash * puff.w * drawn.g * 1.4;
	ALBEDO = color;
	ALPHA = drawn.a * puff.y * COLOR.a * strength;
}

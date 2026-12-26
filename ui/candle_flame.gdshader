shader_type canvas_item;
render_mode blend_add;
// Flamme d'une bougie et son halo. Elle penche au même rythme que la lumière de
// `captain_desk.gdshader`.

void fragment() {
	float sway = sin(TIME * 1.9) * 0.55 + sin(TIME * 3.1 + 1.0) * 0.3 + sin(TIME * 7.3) * 0.15;
	float lift = sin(TIME * 1.3 + 2.0) * 0.5 + sin(TIME * 4.7) * 0.35 + sin(TIME * 9.1) * 0.15;
	// La mèche est au milieu de l'image ; `height` monte jusqu'à la pointe.
	vec2 place = (UV - 0.5) * 2.0;
	float height = -place.y / (0.40 + 0.035 * lift);
	float bend = sway * 0.045 * height * height + 0.006 * sin(height * 9.0 - TIME * 8.0) * height;
	float side = (place.x - bend) / 0.085;
	float shape = sqrt(max(height + 0.10, 0.0)) * (1.0 - height) * 1.75;
	float body = smoothstep(0.0, 0.35, shape - abs(side)) * step(-0.1, height) * step(height, 1.0);
	float heart = smoothstep(0.25, 0.9, shape - abs(side) * 1.4);
	vec3 color = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.78, 0.36), smoothstep(0.1, 0.6, body));
	color = mix(color, vec3(1.0, 0.95, 0.78), heart);
	// Bleue et transparente au ras de la mèche.
	color = mix(vec3(0.16, 0.24, 0.6), color, smoothstep(-0.08, 0.26, height));
	float far = length(place - vec2(bend, -0.2));
	float halo = pow(max(1.0 - far, 0.0), 3.0) * (0.34 + 0.03 * lift);
	COLOR = vec4(color * body + vec3(1.0, 0.5, 0.16) * halo, 1.0);
}

shader_type spatial;
render_mode cull_disabled;
#include "res://assets/models/surface_detail.gdshaderinc"
#include "res://game/storms/wind.gdshaderinc"
// Bois, pierres et tuiles. UV2 contient la lumière reçue par les sommets.
// Les murs, toits et planches ont leurs propres couches ; les couleurs unies et les
// images (portes, fenêtres, bannières) viennent de l'atlas. UV2.y : hauteur de la corde
// d'un linge qui sèche, ou -1 pour un volet ouvert (builder.js). Dans une tempête, le
// linge s'envole, les volets se ferment et les lanternes s'allument.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2DArray architecture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray architecture_surface : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float night;
uniform vec3 hollow_color : source_color = vec3(0.32, 0.25, 0.24);

// Images d'une case de l'atlas, en pixels sur 512 (pictures.js) : x, y, largeur, hauteur.
const vec4 WINDOW = vec4(416.0, 0.0, 96.0, 130.0);
const vec4 SHUTTER = vec4(416.0, 140.0, 96.0, 240.0);
// Teinte des lanternes dans la palette (textures.js).
const vec2 GLOW = vec2(0.0, 4.0);

varying vec2 detail_position;
varying float storm;
varying float closing;
// Un modèle retourné, comme l'aile gauche d'un port (`WingModel`), montre l'envers de ses faces au
// moteur : sans cela, ses murs et ses toits seraient éclairés par-dessous.
varying flat float facing;

void vertex() {
	facing = sign(determinant(mat3(MODEL_MATRIX)));
	vec3 gale = gale_at(NODE_POSITION_WORLD.xz);
	storm = gale.z;
	closing = smoothstep(0.2, 0.55, storm);
	if (UV2.y < -0.5 && closing > 0.02) {
		// Le volet ouvert laisse la place à celui qui se ferme sur la fenêtre.
		VERTEX = vec3(0.0);
	} else if (UV2.y > 0.05 && storm > 0.0) {
		float drop = UV2.y - VERTEX.y;
		float flap = sin(TIME * 8.0 + VERTEX.x * 2.0 + VERTEX.z * 3.0) * 0.28 + sin(TIME * 3.1 + VERTEX.z) * 0.15;
		float lift = storm * (1.15 + flap);
		VERTEX += wind_in_model(gale.xy, MODEL_MATRIX) * sin(lift) * drop;
		VERTEX.y += (1.0 - cos(lift)) * drop;
	}
	detail_position = vec2(VERTEX.x + VERTEX.z * 0.73, VERTEX.y + VERTEX.z * 0.37);
}

void fragment() {
	NORMAL *= facing;
	float light = smoothstep(0.1, 0.92, UV2.x);
	vec2 atlas_uv = UV * vec2(4.0, 5.0);
	vec2 cell = clamp(floor(atlas_uv), vec2(0.0), vec2(3.0, 4.0));
	int tile = int(cell.y) * 4 + int(cell.x);
	bool swatch = tile == 12;
	bool architecture = tile < 16 && !swatch;
	vec3 pigment;
	vec3 base_normal;
	float rough;
	float surface_ao = 1.0;
	bool is_lit = false;
	if (architecture) {
		// 15 couches, dans l'ordre des cases 0..15 sauf la palette (12).
		float layer = float(tile > 12 ? tile - 1 : tile);
		vec3 sample_uv = vec3(fract(atlas_uv), layer);
		pigment = texture(architecture_albedo, sample_uv).rgb;
		vec4 material_surface = texture(architecture_surface, sample_uv);
		vec2 xy = material_surface.rg * 2.0 - 1.0;
		float nz = sqrt(max(0.01, 1.0 - dot(xy, xy)));
		base_normal = vec3(xy * 0.5 + 0.5, nz * 0.5 + 0.5);
		rough = material_surface.b;
		surface_ao = material_surface.a;
	} else {
		// La palette et les quatre cases de motifs de faction sont intactes.
		vec2 picture = UV;
		vec2 pane = (fract(atlas_uv) * 512.0 - WINDOW.xy) / WINDOW.zw;
		bool is_pane = tile > 15 && all(greaterThan(pane, vec2(0.0))) && pane.y < 1.0;
		is_lit = is_pane && abs(pane.x - 0.5) < 0.34 && abs(pane.y - 0.5) < 0.36;
		if (is_pane && abs(pane.x - 0.5) > 0.5 - 0.5 * closing) {
			// Deux battants glissent des bords vers le milieu.
			float leaf = 2.0 * abs(pane.x - 0.5) - 1.0 + closing;
			picture = (cell + (SHUTTER.xy + vec2(leaf, pane.y) * SHUTTER.zw) / 512.0) / vec2(4.0, 5.0);
		}
		pigment = textureGrad(albedo, picture, dFdx(UV), dFdy(UV)).rgb;
		base_normal = textureGrad(relief, picture, dFdx(UV), dFdy(UV)).rgb;
		float value = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
		rough = mix(0.9, 0.76, smoothstep(0.12, 0.6, value));
	}
	float layer = atlas_detail_layer(UV);
	vec4 detail = surface_sample(swatch ? detail_position * 1.6 : UV * vec2(8.0, 10.0), layer);
	// Les couches de base ont déjà leur grain : ne superposer qu'une patine légère.
	float detail_strength = architecture ? 0.22 : 0.52;
	float pale = smoothstep(0.16, 0.45, dot(pigment, vec3(0.3, 0.59, 0.11)));
	pigment = mix(pigment * 1.12, pow(pigment, vec3(0.8)) * vec3(1.12, 1.04, 0.92), pale);
	ALBEDO = pigment * (1.0 + (detail.a - 0.5) * detail_strength) * mix(hollow_color, vec3(1.0), light);
	NORMAL_MAP = surface_normal(base_normal, detail, architecture ? 0.18 : 0.40);
	NORMAL_MAP_DEPTH = 0.9;
	AO = light * mix(1.0, surface_ao, 0.72);
	ROUGHNESS = mix(rough, detail.b, architecture ? 0.25 : 0.62);
	SPECULAR = 0.3;
	if (swatch && floor(fract(atlas_uv) * 6.0) == GLOW) {
		EMISSION = pigment * max(storm, night) * 2.2;
	}
	if (is_lit) {
		// La nuit, on veille derrière les carreaux.
		EMISSION = vec3(1.0, 0.5, 0.14) * (0.25 + pigment) * night * (1.0 - closing) * 1.1;
	}
}

// Original repeating micro-materials. Layers match tools/generate_model_surfaces.py.
// RG: normal XY, B: roughness, A: pigment variation (neutral at 0.5).
uniform sampler2DArray surface_detail : repeat_enable, filter_linear_mipmap_anisotropic;

const float DETAIL_WOOD = 0.0;
const float DETAIL_STONE = 1.0;
const float DETAIL_PLASTER = 2.0;
const float DETAIL_TILE = 3.0;
const float DETAIL_LINEN = 4.0;
const float DETAIL_METAL = 5.0;
const float DETAIL_ROPE = 6.0;
const float DETAIL_LEAF = 7.0;
const float DETAIL_LEATHER = 8.0;
const float DETAIL_FUR = 9.0;

vec4 surface_sample(vec2 coord, float layer) {
	return texture(surface_detail, vec3(coord, layer));
}

vec3 surface_normal(vec3 encoded, vec4 detail, float strength) {
	vec3 base = encoded * 2.0 - 1.0;
	vec2 micro = detail.rg * 2.0 - 1.0;
	vec3 combined = normalize(vec3(base.xy + micro * strength, max(base.z, 0.15)));
	return combined * 0.5 + 0.5;
}

// Atlas: 4 columns x 5 rows (tools/models/textures.js). Keep original UVs.
float atlas_detail_layer(vec2 uv) {
	vec2 cell = clamp(floor(uv * vec2(4.0, 5.0)), vec2(0.0), vec2(3.0, 4.0));
	vec2 local = fract(uv * vec2(4.0, 5.0));
	int tile = int(cell.y) * 4 + int(cell.x);
	if (tile < 3 || tile == 7 || tile == 15) {
		return DETAIL_WOOD;
	}
	if (tile == 3 || tile == 11 || tile == 13) {
		return DETAIL_STONE;
	}
	if (tile >= 4 && tile <= 6) {
		return DETAIL_TILE;
	}
	if (tile >= 8 && tile <= 10) {
		return DETAIL_PLASTER;
	}
	if (tile == 14) {
		return DETAIL_ROPE;
	}
	if (tile == 12) {
		// Swatches: metal, rope, cloth, leather, skin and plant colours.
		ivec2 swatch = ivec2(clamp(floor(local * 6.0), vec2(0.0), vec2(5.0)));
		int index = swatch.y * 6 + swatch.x;
		if (index == 0 || index == 1 || index == 25 || index == 26) {
			return DETAIL_METAL;
		}
		if (index == 3 || index == 22 || index == 23 || index == 32) {
			return DETAIL_ROPE;
		}
		if (index == 6 || index == 7 || index == 8) {
			return DETAIL_WOOD;
		}
		if (index == 19 || index == 28 || index == 30 || index == 31) {
			return DETAIL_LEAF;
		}
		if (index == 9 || index == 10 || index == 11 || index == 33 || index == 35) {
			return DETAIL_LEATHER;
		}
		return DETAIL_LINEN;
	}
	// The last row contains faction banners, doors, windows, shutters and awnings.
	if (local.x < 200.0 / 512.0 || local.y >= 392.0 / 512.0) {
		return DETAIL_LINEN;
	}
	return DETAIL_WOOD;
}

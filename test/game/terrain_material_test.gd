extends GdUnitTestSuite
## Contrat des six couches du sol : sable, herbe, jungle, savane, roche, terre.

func test_ground_material_uses_six_matching_layers() -> void:
	var colors: TextureLayered = preload("res://assets/world/ground.webp")
	var surfaces: TextureLayered = preload("res://assets/world/ground_surface.webp")
	var material: ShaderMaterial = preload("res://game/map/island.tres")
	assert_int(colors.get_layers()).is_equal(6)
	assert_int(surfaces.get_layers()).is_equal(6)
	assert_int(colors.get_width()).is_equal(1024)
	assert_int(colors.get_height()).is_equal(1024)
	assert_int(surfaces.get_width()).is_equal(512)
	assert_int(surfaces.get_height()).is_equal(512)
	assert_object(material.shader).is_not_null()


func test_water_normal_has_expected_size() -> void:
	var normal: Texture2D = preload("res://assets/world/water_normal.png")
	assert_int(normal.get_width()).is_equal(1024)
	assert_int(normal.get_height()).is_equal(1024)

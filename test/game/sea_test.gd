extends GdUnitTestSuite
## Vérifie que la mer a ses vagues, son écume et sa carte des côtes.

var _material: ShaderMaterial
var _sea: Sea


func before_test() -> void:
	_sea = auto_free((load("res://game/sea/sea.tscn") as PackedScene).instantiate())
	add_child(_sea)
	_material = _sea.mesh.surface_get_material(0)


## Une image de moins, et la boucle des vagues saute.
func test_the_waves_have_every_frame_of_their_loop() -> void:
	var waves: TextureLayered = _material.get_shader_parameter(&"waves")
	assert_int(waves.get_layers()).is_equal(32)
	assert_int(waves.get_width()).is_equal(waves.get_height())
	assert_bool(waves.has_mipmaps()).is_true()
	assert_str(_material.shader.code).contains("const float FRAMES = 32.0;")


func test_the_first_wave_follows_the_last_without_a_jump() -> void:
	# Sans écran, Godot ne garde pas les images d'une texture : on relit le fichier.
	var sheet := Image.new()
	sheet.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/world/waves.webp"))
	assert_int(sheet.get_height()).is_equal(sheet.get_width() * 32)
	var usual: float = _difference(sheet, 10, 11)
	assert_float(usual).is_greater(0.0)
	assert_float(_difference(sheet, 31, 0)).is_less(usual * 1.5)


func test_the_sea_knows_the_shores() -> void:
	var map := SeaMap.new()
	map.bounds = Rect2(-200, -200, 400, 400)
	map.islands = [PackedVector2Array([
		Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
	])]
	var shore := ShoreMap.new(map.bounds)
	shore.add_island(map.reliefs()[0])
	_sea.show_shore(shore)
	assert_object(_material.get_shader_parameter(&"shore")).is_not_null()
	assert_float(_material.get_shader_parameter(&"shore_reach")).is_equal(ShoreMap.REACH)


## Écart de hauteur entre deux images de la boucle.
func _difference(sheet: Image, first: int, second: int) -> float:
	var size: int = sheet.get_width()
	var sum: float = 0.0
	for x: int in range(0, size, 8):
		for y: int in range(0, size, 8):
			sum += absf(
				sheet.get_pixel(x, first * size + y).b - sheet.get_pixel(x, second * size + y).b
			)
	return sum

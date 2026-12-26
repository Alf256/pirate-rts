extends GdUnitTestSuite
## Le rendu peint reconnaît les îles, la mer et les plantes à leur pochoir. Navires et bâtiments
## restent nets et cernés d'encre ; ouvriers et soldats, trop petits pour le trait, intacts.

const LAND: int = 1
const SEA: int = 2
const PEOPLE: int = 3
const PLANTS: int = 4
const PAINT: PackedScene = preload("res://game/paint/paint_display.tscn")
const SCENES: Array[String] = [
	"res://game/match_scene.tscn",
	"res://game/title/title_scene.tscn",
]
const SHARP: Array[String] = [
	"res://assets/models/solid.gdshader",
	"res://assets/models/ship.gdshader",
	"res://assets/models/cloth.gdshader",
	"res://game/wildlife/animal.gdshader",
]


func test_the_match_and_the_title_are_painted() -> void:
	for path: String in SCENES:
		var scene: SceneState = (load(path) as PackedScene).get_state()
		var parts: Array = range(scene.get_node_count()).map(scene.get_node_instance)
		assert_array(parts).contains([PAINT])


func test_paint_goes_under_the_fog_and_the_signs() -> void:
	var fog: MeshInstance3D = auto_free(
		(load("res://game/fog/fog_display.tscn") as PackedScene).instantiate()
	)
	var paint: Node = auto_free(PAINT.instantiate())
	assert_int(paint.get_child_count()).is_equal(4)
	for quad: MeshInstance3D in paint.get_children():
		assert_int(quad.material_override.render_priority).is_less(fog.material_override.render_priority)


func test_land_sea_and_plants_carry_a_stencil() -> void:
	assert_str(_code("res://game/map/island.gdshader")).contains(_written(LAND))
	assert_str(_code("res://game/map/foliage.gdshader")).contains(_written(PLANTS))
	assert_str(_code("res://game/sea/sea.gdshader")).contains(_written(SEA))
	assert_str(_code("res://game/paint/paint_land.gdshader")).contains(_read(LAND))
	assert_str(_code("res://game/paint/paint_sea.gdshader")).contains(_read(SEA))
	assert_str(_code("res://game/paint/paint_plants.gdshader")).contains(_read(PLANTS))
	assert_str(_code("res://game/paint/paint_ink.gdshader")).contains(_read(0))


func test_ships_and_buildings_stay_sharp() -> void:
	for path: String in SHARP:
		assert_str(_code(path)).not_contains("stencil_mode")


func test_people_are_left_untouched() -> void:
	assert_str(_code("res://assets/models/people.gdshader")).contains(_written(PEOPLE))
	assert_str(_code("res://assets/models/soldiers.gdshader")).contains(_written(PEOPLE))
	for quad: MeshInstance3D in (auto_free(PAINT.instantiate()) as Node).get_children():
		var shader: Shader = (quad.material_override as ShaderMaterial).shader
		assert_str(shader.code).not_contains(_read(PEOPLE))


## Une plante lissée sur ses bords se dessine après la peinture, qui ne la verrait pas.
func test_plants_are_drawn_before_the_paint() -> void:
	assert_str(_code("res://game/map/foliage.gdshader")).not_contains("ALPHA_ANTIALIASING_EDGE")


func test_strokes_follow_the_match_camera() -> void:
	var camera: MatchCamera = auto_free(
		(load("res://game/camera/match_camera.tscn") as PackedScene).instantiate()
	)
	add_child(camera)
	camera.look_at_map(Vector2(120, -40))
	var code: String = FileAccess.get_file_as_string("res://game/paint/paint.gdshaderinc")
	assert_vector(_constant(code, "PAINT_RIGHT")).is_equal_approx(camera.basis.x, Vector3.ONE * 0.001)
	assert_vector(_constant(code, "PAINT_UP")).is_equal_approx(camera.basis.y, Vector3.ONE * 0.001)


func _code(path: String) -> String:
	return (load(path) as Shader).code


func _written(reference: int) -> String:
	return "stencil_mode write, compare_always, %d;" % reference


func _read(reference: int) -> String:
	return "stencil_mode read, compare_equal, %d;" % reference


func _constant(code: String, constant: String) -> Vector3:
	var numbers: String = code.get_slice("%s = vec3(" % constant, 1).get_slice(")", 0)
	var values: PackedFloat64Array = numbers.split_floats(", ")
	return Vector3(values[0], values[1], values[2])

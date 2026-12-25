extends GdUnitTestSuite
## Le rendu peint reconnaît les îles et la mer à leur pochoir : tout le reste (navires,
## bâtiments, colons, soldats) reste net et cerné d'encre.

const LAND: int = 1
const SEA: int = 2
const SCENES: Array[String] = [
	"res://game/match_scene.tscn",
	"res://game/title/title_scene.tscn",
]
const SHARP: Array[String] = [
	"res://assets/models/solid.gdshader",
	"res://assets/models/ship.gdshader",
	"res://assets/models/cloth.gdshader",
	"res://assets/models/people.gdshader",
	"res://assets/models/soldiers.gdshader",
	"res://game/wildlife/animal.gdshader",
]


func test_the_match_and_the_title_are_painted() -> void:
	for path: String in SCENES:
		var scene: Node = auto_free((load(path) as PackedScene).instantiate())
		var paint: Node = scene.get_node("PaintDisplay")
		for part: String in ["Land", "Sea", "Ink"]:
			var quad: MeshInstance3D = paint.get_node(part)
			var material: ShaderMaterial = quad.material_override
			assert_object(material.get_shader_parameter(&"strokes")).is_not_null()


func test_paint_goes_under_the_fog_and_the_signs() -> void:
	var scene: Node = auto_free((load(SCENES[0]) as PackedScene).instantiate())
	var fog: MeshInstance3D = scene.get_node("FogDisplay")
	for quad: MeshInstance3D in scene.get_node("PaintDisplay").get_children():
		assert_int(quad.material_override.render_priority).is_less(fog.material_override.render_priority)


func test_land_and_sea_carry_a_stencil() -> void:
	assert_str(_code("res://game/map/island.gdshader")).contains(_written(LAND))
	assert_str(_code("res://game/map/foliage.gdshader")).contains(_written(LAND))
	assert_str(_code("res://game/sea/sea.gdshader")).contains(_written(SEA))
	assert_str(_code("res://game/paint/paint_land.gdshader")).contains(_read(LAND))
	assert_str(_code("res://game/paint/paint_sea.gdshader")).contains(_read(SEA))
	assert_str(_code("res://game/paint/paint_ink.gdshader")).contains(_read(0))


func test_ships_buildings_and_people_stay_sharp() -> void:
	for path: String in SHARP:
		assert_str(_code(path)).not_contains("stencil_mode")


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

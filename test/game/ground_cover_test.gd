extends GdUnitTestSuite
## Les détails du sol poussent autour de la caméra, jamais en mer ni sous un bâtiment.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const SEA: Rect2 = Rect2(-200, -200, 400, 400)
const PORT: Vector2 = Vector2(80, 0)
const CLOSE: float = 30.0

var _map: SeaMap
var _cover: GroundCover
var _camera: MatchCamera


func before_test() -> void:
	_map = SeaMap.new()
	_map.bounds = SEA
	_map.islands = [LAND]
	_map.start_ports = [PORT]
	_camera = auto_free((load("res://game/camera/match_camera.tscn") as PackedScene).instantiate())
	add_child(_camera)
	_camera.make_current()
	_camera.limit_to(SEA)
	_cover = auto_free(GroundCover.new())
	add_child(_cover)
	_cover.setup(_map, LevelledGround.new())


func test_details_cover_the_ground_around_the_camera() -> void:
	_look_at(Vector2(20, 20), CLOSE)
	var places: PackedVector2Array = _places()
	assert_int(places.size()).is_greater(100)
	var reach: float = CLOSE * 4.0
	for place: Vector2 in places:
		assert_float(_map.height_at(place)).is_greater_equal(Forest.LOWEST_GROUND)
		assert_float(place.distance_to(Vector2(20, 20))).is_less(reach)


func test_details_follow_the_camera_and_grow_back_the_same() -> void:
	_look_at(Vector2(-60, -60), CLOSE)
	var first: PackedVector2Array = _places()
	_look_at(Vector2(60, 60), CLOSE)
	assert_array(_places()).is_not_equal(first)
	_look_at(Vector2(-60, -60), CLOSE)
	assert_array(_places()).is_equal(first)


func test_nothing_is_shown_from_afar() -> void:
	_look_at(Vector2.ZERO, GroundCover.ZOOM + 1.0)
	assert_bool(_cover.visible).is_false()
	assert_int(_places().size()).is_equal(0)
	_look_at(Vector2.ZERO, CLOSE)
	assert_bool(_cover.visible).is_true()


func test_nothing_grows_under_a_building_or_a_port() -> void:
	var building := Vector2(20, 20)
	_look_at(building, CLOSE)
	_cover.clear(building, 6.0)
	_look_at(building, CLOSE)
	assert_int(_places().size()).is_greater(50)
	for place: Vector2 in _places():
		assert_float(place.distance_to(building)).is_greater_equal(6.0)
	_look_at(PORT, CLOSE)
	for place: Vector2 in _places():
		assert_float(place.distance_to(PORT)).is_greater_equal(GroundCover.PORT_CLEARING)


func _look_at(point: Vector2, size: float) -> void:
	_camera.size = size
	_camera.look_at_map(point)
	_cover._process(0.0)
	while not _cover._waiting.is_empty():
		_cover._process(0.0)


func _places() -> PackedVector2Array:
	var found: Array[Vector2] = []
	for tile: Node3D in _cover.get_children():
		for plants: MultiMeshInstance3D in tile.get_children():
			for index: int in plants.multimesh.instance_count:
				var place: Vector3 = plants.multimesh.get_instance_transform(index).origin
				found.append(Vector2(place.x, place.z))
	found.sort()
	return PackedVector2Array(found)

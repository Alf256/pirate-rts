extends GdUnitTestSuite
## Un cratère creuse le sol dessiné, sans fente avec ce qui l'entoure, et se rebouche.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const PLACE := Vector2(-20, 14)
const RADIUS: float = 1.6

var _map: SeaMap
var _display: MapDisplay


func before_test() -> void:
	_map = SeaMap.new()
	_map.bounds = Rect2(-200, -200, 400, 400)
	_map.islands = [LAND]
	_map.start_ports = [Vector2(80, 0)]
	_display = auto_free((load("res://game/map/map_display.tscn") as PackedScene).instantiate())
	add_child(_display)
	_display.show_map(_map)


func test_a_crater_sinks_the_ground_with_a_rim_and_nothing_further() -> void:
	var before: float = _display.surface_height(PLACE)
	var far: Vector2 = PLACE + Vector2(RADIUS * 2.2, 0)
	var far_before: float = _display.surface_height(far)
	var edge: Vector2 = PLACE + Vector2(RADIUS * 1.1, 0)
	var edge_before: float = _display.surface_height(edge)
	_display.show_event(_crater(1, PLACE))
	assert_float(_display.surface_height(PLACE)).is_less(before - 0.4)
	assert_float(_display.surface_height(edge)).is_greater(edge_before)
	assert_float(_display.surface_height(far)).is_equal_approx(far_before, 0.0001)
	_display.show_event(MatchEvent.create(CraterSystem.FILLED, {"crater_id": 1}))
	assert_float(_display.surface_height(PLACE)).is_equal_approx(before, 0.0001)


func test_a_crater_never_looks_like_a_pool() -> void:
	for x: int in range(40, 82):
		var place := Vector2(x, 30)
		_display.dig(x, place, place, 2.0, 1.0)
		var natural: float = _map.height_at(place)
		if natural > DugGround.FLOOR:
			assert_float(_display.surface_height(place)).is_greater(0.6)


## Le bloc troué prend la place exacte du sol qu'il remplace.
func test_the_drawn_ground_has_no_gap() -> void:
	_display.show_event(_crater(1, PLACE))
	var land: IslandGround = _display._lands[0]
	for frame: int in 12:
		land._process(0.0)
	assert_dict(land._blocks).is_not_empty()
	for block: MeshInstance3D in land._blocks.values():
		assert_bool(block.visible).is_true()
	for mesh: Mesh in land._blocks.values().map(func(block: MeshInstance3D) -> Mesh: return block.mesh):
		for vertex: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			assert_float(vertex.y).is_equal_approx(
				_display.surface_height(Vector2(vertex.x, vertex.z)), 0.02
			)


func test_shelled_trees_fall_with_the_crater() -> void:
	var tree: int = _map.forest().near(Vector2.ZERO, 60.0)[0]
	_display.show_event(_crater(1, _map.forest().position_of(tree), [tree]))
	assert_bool(_display.felled.has(tree)).is_true()


func _crater(id: int, place: Vector2, trees: PackedInt32Array = []) -> MatchEvent:
	return MatchEvent.create(CraterSystem.MADE, {
		"crater_id": id, "position": place, "radius": RADIUS,
		Woodcutting.TREES: trees, "is_fresh": false,
	})

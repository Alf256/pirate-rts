extends GdUnitTestSuite
## Le sol dessiné suit la terre remuée, sans fente avec ce qui l'entoure.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const PLACE := Vector2(-20, 14)

var _map: SeaMap
var _display: MapDisplay
var _ground: ShapedGround


func before_test() -> void:
	_ground = ShapedGround.new()
	_map = SeaMap.new()
	_map.bounds = Rect2(-200, -200, 400, 400)
	_map.islands = [LAND]
	_map.start_ports = [Vector2(80, 0)]
	_display = auto_free((load("res://game/map/map_display.tscn") as PackedScene).instantiate())
	add_child(_display)
	_display.show_map(_map)


func test_a_ball_changes_the_drawn_ground_there_and_nowhere_else() -> void:
	var before: float = _display.surface_height(PLACE)
	var far: Vector2 = PLACE + Vector2(5, 0)
	var far_before: float = _display.surface_height(far)
	_strike(PLACE, 1)
	assert_float(_display.surface_height(PLACE)).is_between(before - 0.3, before - 0.1)
	assert_float(_display.surface_height(far)).is_equal_approx(far_before, 0.0001)
	_strike(PLACE, 12)
	assert_float(_display.surface_height(PLACE)).is_less(before - 0.6)


func test_a_hole_never_looks_like_a_pool() -> void:
	for x: int in range(40, 82, 2):
		_strike(Vector2(x, 30), 12)
	for x: int in range(40, 82):
		if _map.height_at(Vector2(x, 30)) > LevelledGround.LOWEST:
			assert_float(_display.surface_height(Vector2(x, 30))).is_greater(0.6)


## Le bloc remué prend la place exacte du sol qu'il remplace.
func test_the_drawn_ground_has_no_gap() -> void:
	_strike(PLACE, 6)
	var land: IslandGround = _display._lands[0]
	for frame: int in 20:
		land._process(0.0)
	assert_dict(land._blocks).is_not_empty()
	for block: MeshInstance3D in land._blocks.values():
		assert_bool(block.visible).is_true()
		var places: PackedVector3Array = block.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in places:
			assert_float(vertex.y).is_equal_approx(
				_display.surface_height(Vector2(vertex.x, vertex.z)), 0.03
			)


func test_shelled_trees_fall_with_the_ground() -> void:
	var tree: int = _map.forest().near(Vector2.ZERO, 60.0)[0]
	_strike(_map.forest().position_of(tree), 1, [tree])
	assert_bool(_display.felled.has(tree)).is_true()


func _strike(place: Vector2, count: int, trees: PackedInt32Array = []) -> void:
	var balance := Balance.new()
	for shot: int in count:
		for patch: Vector2i in _ground.strike(
			place, Vector2.RIGHT, balance.ball_hole_radius, balance.ball_hole_depth, balance.deepest_hole
		):
			_display.show_event(MatchEvent.create(GroundSystem.SHAPED, {
				"patch": patch, "heights": _ground.packed(patch), Woodcutting.TREES: trees,
				"is_fresh": false, "is_dug": false,
			}))


## À la pelle, le sol part de ce qu'on voyait et descend sans saut, même si un coup en suit un autre.
func test_a_trench_opens_smoothly() -> void:
	var balance := Balance.new()
	var land: IslandGround = _display._lands[0]
	var before: float = _display.surface_height(PLACE)
	var seen: Array[float] = []
	for stroke: int in 3:
		for patch: Vector2i in _ground.dig(
			PLACE - Vector2(2, 0), PLACE + Vector2(2, 0), Vector2.DOWN, balance.trench_radius,
			balance.trench_stroke, balance.trench_deepest
		):
			_display.show_event(MatchEvent.create(GroundSystem.SHAPED, {
				"patch": patch, "heights": _ground.packed(patch),
				Woodcutting.TREES: PackedInt32Array(), "is_fresh": true, "is_dug": true,
			}))
		while not land._late_blocks.is_empty():
			land._process(0.0)
		for frame: int in 10:
			seen.append(_drawn_height(land, PLACE))
			land._process(0.1)
	assert_float(seen[0]).is_equal_approx(before, 0.02)
	for frame: int in range(1, seen.size()):
		assert_float(seen[frame - 1] - seen[frame]).is_between(-0.005, 0.03)
	for frame: int in 12:
		land._process(0.1)
	assert_float(_drawn_height(land, PLACE)).is_equal_approx(_display.surface_height(PLACE), 0.001)
	assert_float(before - _drawn_height(land, PLACE)).is_greater(0.15)


## Hauteur du point dessiné le plus proche, comme la calcule `island.gdshader`.
func _drawn_height(land: IslandGround, place: Vector2) -> float:
	var best: float = INF
	var height: float = 0.0
	for block: Vector2i in land._arrays:
		var points: PackedVector3Array = land._arrays[block][Mesh.ARRAY_VERTEX]
		var lag: Variant = land._arrays[block][Mesh.ARRAY_CUSTOM0]
		var share: float = land._moving[block].share if land._moving.has(block) else 0.0
		for index: int in points.size():
			var gap: float = Vector2(points[index].x, points[index].z).distance_to(place)
			if gap < best:
				best = gap
				height = points[index].y
				if share > 0.0:
					height += (lag as PackedFloat32Array)[index * IslandGround.LAG_SIZE] * share
	return height

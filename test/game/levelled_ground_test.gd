extends GdUnitTestSuite
## Le terrain affiché s'aplatit en douceur sous les bâtiments, sans changer celui des règles.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const SEA: Rect2 = Rect2(-200, -200, 400, 400)
const PORT_ID: int = 1
const HOUSE: Vector2 = Vector2(-20, 14)
const NEIGHBOUR: Vector2 = Vector2(-20, 21.5)

var _map: SeaMap
var _display: MapDisplay


func before_test() -> void:
	_map = SeaMap.new()
	_map.bounds = SEA
	_map.islands = [LAND]
	_map.start_ports = [Vector2(80, 0)]
	_display = auto_free((load("res://game/map/map_display.tscn") as PackedScene).instantiate())
	add_child(_display)
	_display.show_map(_map)


func test_the_ground_is_flat_under_a_building_and_natural_away_from_it() -> void:
	assert_float(LevelledGround.FLAT).is_equal(Balance.new().building_radius)
	assert_float(_spread(HOUSE, _map.height_at)).is_greater(0.3)
	_display.level_town(PORT_ID, [HOUSE])
	assert_float(_spread(HOUSE, _display.ground_height)).is_less(0.01)
	assert_float(_display.ground_height(HOUSE)).is_equal_approx(_map.height_at(HOUSE), 0.001)
	for turn: int in 24:
		var far: Vector2 = HOUSE + Vector2.from_angle(TAU * turn / 24.0) * LevelledGround.REACH
		assert_float(_display.ground_height(far)).is_equal_approx(_map.height_at(far), 0.001)


func test_two_neighbours_keep_their_own_level() -> void:
	_display.level_town(PORT_ID, [HOUSE, NEIGHBOUR])
	for place: Vector2 in [HOUSE, NEIGHBOUR]:
		assert_float(_display.ground_height(place)).is_equal_approx(_map.height_at(place), 0.02)
		# Sous les murs, le sol voisin ne se fait presque pas sentir.
		for turn: int in 12:
			assert_float(
				_display.ground_height(place + Vector2.from_angle(TAU * turn / 12.0) * 2.0)
			).is_equal_approx(_map.height_at(place), 0.05)


func test_the_island_follows_the_levelled_ground_without_a_gap() -> void:
	var before: Dictionary[Vector2, float] = _vertices()
	_display.level_town(PORT_ID, [HOUSE, NEIGHBOUR])
	var after: Dictionary[Vector2, float] = _vertices()
	assert_int(after.size()).is_greater(before.size())
	for point: Vector2 in after:
		assert_float(after[point]).is_equal_approx(_display.surface_height(point), 0.001)
	for point: Vector2 in before:
		assert_bool(after.has(point)).is_true()


## Ce qui se pose au plus juste suit les triangles du sol, pas seulement leurs coins.
func test_the_surface_height_is_the_one_drawn() -> void:
	_display.level_town(PORT_ID, [HOUSE])
	for land: IslandGround in _display._lands:
		for tile: MeshInstance3D in land.get_children():
			var arrays: Array = tile.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for index: int in range(0, corners.size(), 3):
				var middle: Vector3 = (
					points[corners[index]] + points[corners[index + 1]] + points[corners[index + 2]]
				) / 3.0
				var gap: float = absf(_display.surface_height(MapSpace.to_map(middle)) - middle.y)
				if gap > 0.001:
					fail("Écart de %.3f en %s" % [gap, middle])
					return


## Le rivage est une courbe : aux points du relief, la pente dessinée ne casse plus net.
func test_the_shore_is_a_curve() -> void:
	var relief: Relief = _map.reliefs()[0]
	var ground := LevelledGround.new()
	var origin: Vector2 = relief.area().position
	var side := Vector2(IslandMesh.STEP / IslandMesh.FINE, 0.0)
	var straight: float = 0.0
	var curved: float = 0.0
	var count: int = 0
	for row: int in relief.grid_size().y:
		for column: int in relief.grid_size().x:
			var place: Vector2 = origin + Vector2(column, row) * IslandMesh.STEP
			if absf(relief.height_at(place)) > 0.2:
				continue
			count += 1
			var height: float = 2.0 * relief.height_at(place)
			straight += absf(relief.height_at(place + side) + relief.height_at(place - side) - height)
			curved += absf(
				IslandMesh.height_at(relief, ground, place + side)
				+ IslandMesh.height_at(relief, ground, place - side) - height
			)
	assert_int(count).is_greater(20)
	assert_float(curved).is_less(straight * 0.7)


func test_a_building_that_disappears_gives_the_ground_back() -> void:
	var before: Dictionary[Vector2, float] = _vertices()
	_display.level_town(PORT_ID, [HOUSE, NEIGHBOUR])
	assert_array(_display.level_town(PORT_ID, [NEIGHBOUR])).contains_exactly([HOUSE])
	assert_array(_display.level_town(PORT_ID, [NEIGHBOUR])).is_empty()
	_display.level_town(PORT_ID, [])
	assert_dict(_vertices()).is_equal(before)


func test_trees_stand_on_the_displayed_ground() -> void:
	var forest: Forest = _map.forest()
	var trees: PackedInt32Array = forest.near(HOUSE, LevelledGround.REACH)
	assert_int(trees.size()).is_greater(0)
	_display.level_town(PORT_ID, [HOUSE])
	for tree: int in trees:
		var standing: Vector3 = _display._place_of(tree).origin
		var natural: Vector3 = forest.place_of(tree).origin
		var point: Vector2 = MapSpace.to_map(natural)
		assert_float(standing.y - natural.y).is_equal_approx(
			_display.ground_height(point) - _map.height_at(point), 0.001
		)


## Écart de hauteur sous un bâtiment.
func _spread(center: Vector2, height_at: Callable) -> float:
	var lowest: float = INF
	var highest: float = -INF
	for turn: int in 24:
		for radius: float in [0.0, 1.5, 3.3]:
			var height: float = height_at.call(center + Vector2.from_angle(TAU * turn / 24.0) * radius)
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
	return highest - lowest


## Hauteur de chaque sommet du sol de l'île.
func _vertices() -> Dictionary[Vector2, float]:
	var heights: Dictionary[Vector2, float] = {}
	for land: IslandGround in _display._lands:
		for tile: MeshInstance3D in land.get_children():
			var arrays: Array = (tile.mesh as ArrayMesh).surface_get_arrays(0)
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				heights[Vector2(vertex.x, vertex.z).snapped(Vector2.ONE * 0.01)] = vertex.y
	return heights

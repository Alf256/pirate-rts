extends GdUnitTestSuite
## Les arbres de la carte des Caraïbes.

## De quoi construire toute une flotte.
const ENOUGH: int = 200

var _map: SeaMap
var _forest: Forest


func before() -> void:
	_map = CaribbeanMap.create()
	_forest = _map.forest()


func test_every_port_has_plenty_of_trees_within_a_walk() -> void:
	var reach: float = Balance.new().harvest_range
	for port: Vector2 in _map.all_ports():
		var trees: PackedInt32Array = _forest.reachable(port, reach)
		assert_int(trees.size()).is_greater(ENOUGH)
		for tree: int in trees:
			assert_float(_forest.position_of(tree).distance_to(port)).is_between(
				Forest.PORT_CLEARING, reach
			)


## Autour des ports, on voit surtout des palmiers.
func test_most_ports_stand_among_palms() -> void:
	var palms: Dictionary[int, bool] = {}
	for grove: Forest.Grove in _forest.groves:
		for model: StringName in grove.trees:
			if String(model).contains("palm"):
				for tree: int in grove.trees[model]:
					palms[tree] = true
	var ports: PackedVector2Array = _map.all_ports()
	var lush: int = 0
	for port: Vector2 in ports:
		var trees: PackedInt32Array = _forest.near(port, 60.0)
		var share: int = Array(trees).filter(func(tree: int) -> bool: return tree in palms).size()
		lush += int(share * 2 > trees.size())
	assert_int(lush).is_greater(ports.size() / 2)


## Une scierie n'a que les arbres de son île.
func test_the_trees_of_a_port_are_never_across_the_water() -> void:
	var port: Vector2 = _map.start_ports[0]
	for tree: int in _forest.reachable(port, Balance.new().harvest_range):
		for step: int in range(3, 10):
			assert_float(
				_map.height_at(port.lerp(_forest.position_of(tree), step / 10.0))
			).is_greater(-1.5)


func test_the_same_forest_grows_for_every_player() -> void:
	var other: Forest = Forest.new(_map)
	assert_int(other.size()).is_equal(_forest.size())
	for tree: int in range(0, _forest.size(), 500):
		assert_vector(other.position_of(tree)).is_equal(_forest.position_of(tree))


func test_near_finds_exactly_the_trees_around_a_point() -> void:
	var center: Vector2 = _map.start_ports[1] + Vector2(10, 10)
	var expected: int = 0
	for tree: int in _forest.size():
		expected += int(_forest.position_of(tree).distance_to(center) <= 20.0)
	assert_int(expected).is_greater(10)
	assert_int(_forest.near(center, 20.0).size()).is_equal(expected)


func test_no_tree_hides_a_field_from_the_camera() -> void:
	var to_camera: Vector2 = -Relief.AWAY_FROM_CAMERA
	for deposit: Deposit in _map.deposits:
		if deposit.goods not in Forest.FIELDS:
			continue
		var ground: float = _map.height_at(deposit.position)
		for tree: int in _forest.near(deposit.position, 40.0):
			var gap: Vector2 = _forest.position_of(tree) - deposit.position
			if gap.dot(to_camera) <= 0.0 or absf(gap.cross(to_camera)) > 6.0:
				continue
			var crown: float = _forest.place_of(tree).origin.y + Forest.TREE_HEIGHT
			assert_float(crown).is_less_equal(ground + gap.dot(to_camera) * Relief.SIGHT_SLOPE)

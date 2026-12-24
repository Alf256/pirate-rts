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


## Les colons ne nagent pas jusqu'à une autre île.
func test_settlers_never_swim_to_a_tree() -> void:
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

extends GdUnitTestSuite
## Feu du phare des naufrageurs : son cercle suit celui des canons et le niveau du phare.

var _balance := Balance.new()
var _node: PortNode


func before_test() -> void:
	_node = auto_free((load("res://game/ports/port_node.tscn") as PackedScene).instantiate())
	add_child(_node)
	_node.set_faction(Faction.PIRATE)
	_node.face(Vector2.RIGHT, func(_point: Vector2) -> float: return 0.0)
	_node.add_building(Building.WRECKERS_LIGHT, Vector2(20, 5), 0.0)


func test_the_circle_shows_with_the_range_of_the_cannons() -> void:
	assert_bool(_ring().visible).is_false()
	_node.show_selected(true)
	assert_bool(_ring().visible).is_true()
	_node.show_selected(false)
	assert_bool(_ring().visible).is_false()
	_node.set_enemy(true)
	assert_bool(_ring().visible).is_true()


func test_the_circle_grows_with_the_level_around_the_light() -> void:
	for level: int in [1, 2, 3]:
		_node.show_building_level(0, level)
		assert_float((_ring().mesh as TorusMesh).outer_radius).is_equal(
			_balance.wreckers_light_range[level - 1]
		)
	assert_vector(_ring().global_position).is_equal_approx(
		MapSpace.to_scene(Vector2(20, 5)) + Vector3(0, 0.5, 0), Vector3.ONE * 0.01
	)
	assert_float(_ring().global_basis.get_scale().x).is_equal_approx(1.0, 0.001)


func _ring() -> RangeRing:
	return _node.find_children("LightRing", "", true, false)[0]

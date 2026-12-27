extends GdUnitTestSuite
## Le domaine d'une scierie garde ses deux côtés libres pour la scie à eau et la pépinière.

const PLACE: Vector2 = Vector2(-40, 0)

var _balance := Balance.new()
var _map: SeaMap
var _state: Match


func before_test() -> void:
	_map = SeaMap.open_sea()
	TestMaps.plant(_map, PLACE + Vector2(0, 15), 30)
	_state = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(0, 300)], _balance.target_score, _map, [Vector2.ZERO]
	), _balance)._state


func test_nothing_is_built_on_its_sides() -> void:
	_port().add_building(Building.SAWMILL, PLACE)
	for side: Vector2 in _sides(0):
		assert_str(_refusal(Building.TOWER, side + (side - PLACE).normalized() * 3.0)).contains("autre bâtiment")
		assert_str(_refusal(Building.TOWER, side + (side - PLACE).normalized() * 7.0)).is_empty()


func test_it_does_not_put_its_sides_on_another_building() -> void:
	var beyond: Vector2 = _sides(0)[0] + (_sides(0)[0] - PLACE).normalized() * 3.0
	_port().add_building(Building.TOWER, beyond)
	assert_str(_refusal(Building.SAWMILL, PLACE)).contains("autre bâtiment")
	# Tournée d'un quart, elle tient.
	assert_str(_refusal(Building.SAWMILL, PLACE, 6)).is_empty()


func test_a_road_enters_by_the_front_and_goes_round_the_yard() -> void:
	_port().add_building(Building.SAWMILL, PLACE, 12)
	RoadSystem.new().tick(_state, 0.1)
	var road: PackedVector2Array = _port().road_to(PLACE)
	assert_array(Array(road)).is_not_empty()
	var front := Vector2.from_angle(Doorway.heading_of(_map, Building.SAWMILL, PLACE, 12))
	for wall: Vector3 in SawmillYard.walls(PLACE, front.angle()):
		for index: int in road.size() - 1:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(
				Vector2(wall.x, wall.y), road[index], road[index + 1]
			)
			assert_float(near.distance_to(Vector2(wall.x, wall.y))).is_greater(wall.z - 0.3)


func _sides(turn: int) -> PackedVector2Array:
	return SawmillYard.sides(PLACE, Doorway.heading_of(_map, Building.SAWMILL, PLACE, turn))


func _refusal(building: int, place: Vector2, turn: int = 0) -> String:
	return BuildingGround.rejection_for(
		_balance, _map, {}, _port().position, BuildingGround.taken_by(_map, _port(), []), building,
		place, turn
	)


func _port() -> Port:
	return _state.ports.values()[0]

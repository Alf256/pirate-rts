extends GdUnitTestSuite
## Des soldats creusent une tranchée et s'y abritent. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const LAND: PackedVector2Array = [
	Vector2(-200, -200), Vector2(200, -200), Vector2(200, 200), Vector2(-200, 200),
]
const FIELD := Vector2(-180, 120)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	var map := SeaMap.new()
	map.bounds = Rect2(-400, -400, 800, 800)
	map.islands = [LAND]
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-350, 0), Vector2(350, 0)],
		1000, map, [Vector2(-200, 0), Vector2(200, 0)]
	), _balance))
	_state = _simulation._state


func test_a_unit_digs_a_trench_with_the_earth_piled_ahead() -> void:
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	assert_str(_dig(unit, FIELD + Vector2(50, 0))).is_empty()
	_simulation.advance(3.0)
	assert_bool(_simulation.view_for(FRENCH_ID).soldiers[unit.id].is_digging()).is_true()
	var early: float = _state.ground.rise_at(FIELD)
	_simulation.advance(_balance.trench_time)
	assert_bool(unit.is_digging()).is_false()
	assert_float(_state.ground.rise_at(FIELD)).is_less(early)
	assert_float(_state.ground.rise_at(FIELD + Vector2(0, 1.5))).is_less(-0.4)
	assert_float(_state.ground.rise_at(FIELD + Vector2(1.5, 0))).is_greater(0.1)
	assert_float(_state.ground.rise_at(FIELD + Vector2(1.5, 0))).is_greater(
		_state.ground.rise_at(FIELD - Vector2(1.5, 0)) + 0.1
	)
	assert_float(unit.cover).is_greater(0.8)


func test_a_trench_shelters_from_bullets_but_not_from_grenades() -> void:
	for weapon: int in [SoldiersWeapon.LONG_RIFLE, SoldiersWeapon.GRENADES]:
		var wounds: Array[float] = []
		for is_sheltered: bool in [false, true]:
			_state.soldiers.clear()
			_state.ground = ShapedGround.new()
			var unit: Soldiers = _add(FRENCH_ID, FIELD)
			unit.reload = 100.0
			if is_sheltered:
				for stroke: int in 12:
					GroundSystem.dig(_state, FIELD, Vector2.RIGHT, _balance.trench_stroke)
			var foe: Soldiers = _add(PIRATE_ID, FIELD + Vector2(8, 0))
			foe.weapon = weapon
			_simulation.advance(0.1)
			wounds.append(_balance.soldiers_per_unit - unit.count + unit.wounds)
		var share: float = wounds[1] / wounds[0]
		if weapon == SoldiersWeapon.GRENADES:
			assert_float(share).is_equal_approx(1.0, 0.01)
		else:
			assert_float(share).is_between(_balance.cover_hit - 0.01, 0.55)


func test_a_ball_hole_shelters_too_and_slows_the_march() -> void:
	for shot: int in 12:
		GroundSystem.strike(_state, Vector2.ZERO, FIELD, 0.6)
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	_simulation.advance(0.1)
	assert_float(unit.cover).is_greater(0.5)
	assert_str(_simulation.submit(
		FRENCH_ID, SoldiersSystem.move_order(unit.id, FIELD + Vector2(30, 0))
	)).is_empty()
	var before: Vector2 = unit.position
	_simulation.advance(0.2)
	assert_float(unit.position.distance_to(before)).is_less(_balance.soldiers_speed * 0.2 * 0.9)


func test_neighbours_dig_one_line() -> void:
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	var other: Soldiers = _add(FRENCH_ID, FIELD + Vector2(0, 5.5))
	_dig(unit, FIELD + Vector2(200, 0))
	_dig(other, FIELD + Vector2(200, 5.5))
	_simulation.advance(_balance.trench_time + 0.5)
	for step: int in 12:
		assert_float(_state.ground.rise_at(FIELD + Vector2(0, step * 0.5))).is_less(-0.3)


func test_another_order_stops_the_digging() -> void:
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	_dig(unit)
	_simulation.advance(2.0)
	assert_str(_simulation.submit(
		FRENCH_ID, SoldiersSystem.move_order(unit.id, FIELD + Vector2(30, 0))
	)).is_empty()
	assert_bool(unit.is_digging()).is_false()


func test_without_a_point_they_face_the_nearest_enemy_in_sight() -> void:
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	_add(PIRATE_ID, FIELD + Vector2(0, 25))
	_dig(unit)
	assert_vector(unit.dig_way).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.01)


func test_no_trench_at_a_port_nor_by_someone_else() -> void:
	var unit: Soldiers = _add(FRENCH_ID, _state.ports_of(FRENCH_ID)[0].position + Vector2(12, 0))
	_state.ports_of(FRENCH_ID)[0].add_building(Building.TOWER, unit.position)
	assert_str(_dig(unit)).is_not_empty()
	var other: Soldiers = _add(PIRATE_ID, FIELD)
	assert_str(_dig(other)).is_equal("Ces soldats ne sont pas à vous")


func _add(player_id: int, place: Vector2) -> Soldiers:
	return _state.add_soldiers(player_id, place)


func _dig(unit: Soldiers, target: Vector2 = Vector2.ZERO) -> String:
	return _simulation.submit(FRENCH_ID, TrenchSystem.dig_order(unit.id, target))

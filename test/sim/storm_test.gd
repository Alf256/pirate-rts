extends GdUnitTestSuite
## Tempêtes : trajet, ralentissement des navires et visibilité.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()


func test_storm_moves_then_another_forms_elsewhere() -> void:
	var simulation: Simulation = _on_real_map()
	var first: Dictionary[int, Storm] = simulation.view_for(FRENCH_ID).storms
	assert_int(first.size()).is_equal(_balance.storm_count)
	simulation.advance(1.0)
	for storm: Storm in simulation.view_for(FRENCH_ID).storms.values():
		if first.has(storm.id):
			assert_float(storm.position.distance_to(first[storm.id].position)).is_equal_approx(
				_balance.storm_speed, 0.01
			)
	var known: Dictionary[int, Storm] = simulation.view_for(FRENCH_ID).storms
	var replaced: int = 0
	for _second: int in ceili(_balance.storm_duration) + 1:
		simulation.advance(1.0)
		var now: Dictionary[int, Storm] = simulation.view_for(FRENCH_ID).storms
		assert_int(now.size()).is_equal(_balance.storm_count)
		for old_id: int in known:
			if now.has(old_id):
				continue
			replaced += 1
			for new_id: int in now:
				if not known.has(new_id):
					assert_float(now[new_id].position.distance_to(known[old_id].position)).is_greater(
						_balance.storm_radius
					)
		known = now
	assert_int(replaced).is_greater_equal(_balance.storm_count)
	for storm_id: int in first:
		assert_bool(known.has(storm_id)).is_false()


func test_storms_never_form_on_a_port_or_on_land() -> void:
	# Des tempêtes très courtes, pour en voir se former beaucoup.
	_balance.storm_duration = 0.01
	var simulation: Simulation = _on_real_map()
	var map: SeaMap = CaribbeanMap.create()
	for _step: int in 300:
		simulation.advance(Simulation.STEP)
		var view: PlayerView = simulation.view_for(FRENCH_ID)
		for storm: Storm in view.storms.values():
			assert_bool(map.is_land(storm.position)).is_false()
			for port: Port in view.ports.values():
				assert_bool(storm.covers(port.position)).is_false()


func test_storm_slows_every_ship_inside_whoever_owns_it() -> void:
	var calm: Simulation = _on_open_sea()
	var rough: Simulation = _on_open_sea()
	_add_storm(rough, Vector2(0, 0))
	for simulation: Simulation in [calm, rough]:
		simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(40, 0)))
		simulation.submit(PIRATE_ID, MovementSystem.move_order([2], Vector2(40, 30)))
		simulation.advance(2.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var expected: float = _x(calm, player_id) * _balance.storm_speed_factor
		assert_float(_x(rough, player_id)).is_equal_approx(expected, 0.01)


func test_ship_outside_or_leaving_the_storm_sails_normally() -> void:
	var calm: Simulation = _on_open_sea()
	var near: Simulation = _on_open_sea()
	_add_storm(near, Vector2(-_balance.storm_radius - 1.0, 0))
	for simulation: Simulation in [calm, near]:
		simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(40, 0)))
		simulation.advance(2.0)
	assert_float(_x(near, FRENCH_ID)).is_equal_approx(_x(calm, FRENCH_ID), 0.01)


func test_overlapping_storms_do_not_slow_twice() -> void:
	var one: Simulation = _on_open_sea()
	var two: Simulation = _on_open_sea()
	_add_storm(one, Vector2.ZERO)
	_add_storm(two, Vector2.ZERO)
	_add_storm(two, Vector2(5, 0))
	for simulation: Simulation in [one, two]:
		simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(40, 0)))
		simulation.advance(2.0)
	assert_float(_x(two, FRENCH_ID)).is_equal_approx(_x(one, FRENCH_ID), 0.01)


func test_everyone_receives_the_same_storms_and_no_hidden_ship() -> void:
	_balance.ship_vision = 5.0
	_balance.port_vision = 5.0
	var simulation: Simulation = _on_open_sea()
	_add_storm(simulation, Vector2(0, 30))
	var french: Dictionary = simulation.view_for(FRENCH_ID).to_dict()
	var pirate: Dictionary = simulation.view_for(PIRATE_ID).to_dict()
	assert_array(french["storms"] as Array).has_size(1).is_equal(pirate["storms"])
	assert_array(french["ships"] as Array).has_size(1)
	var received: Storm = PlayerView.from_dict(french).storms.values()[0]
	assert_vector(received.position).is_equal(Vector2(0, 30))
	assert_float(received.radius).is_equal(_balance.storm_radius)


func test_storm_numbers_do_not_count_the_ships_built() -> void:
	_balance.storm_duration = 0.01
	var simulation: Simulation = _on_real_map()
	var before: int = simulation.view_for(FRENCH_ID).storms.keys().max()
	for _index: int in 5:
		simulation._state.add_ship(PIRATE_ID, Vector2.ZERO)
	simulation.advance(Simulation.STEP)
	var after: int = simulation.view_for(FRENCH_ID).storms.keys().max()
	assert_int(after).is_equal(before + _balance.storm_count)


func _on_real_map() -> Simulation:
	var map: SeaMap = CaribbeanMap.create()
	return Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE],
		[map.start_positions[0], map.start_positions[1]],
		_balance.target_score, map,
		[map.start_ports[0], map.start_ports[1]]
	), _balance)


func _on_open_sea() -> Simulation:
	return Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE],
		[Vector2.ZERO, Vector2(0, 30)],
		_balance.target_score, SeaMap.open_sea(),
		[Vector2(-900, 0), Vector2(900, 0)]
	), _balance)


func _add_storm(simulation: Simulation, place: Vector2) -> void:
	var storm := Storm.new()
	storm.id = simulation._state.storms.size() + 1
	storm.position = place
	storm.radius = _balance.storm_radius
	storm.time_left = _balance.storm_duration
	simulation._state.storms[storm.id] = storm


func _x(simulation: Simulation, player_id: int) -> float:
	return simulation.view_for(player_id).own_ships()[0].position.x

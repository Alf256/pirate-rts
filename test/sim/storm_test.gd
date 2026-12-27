extends GdUnitTestSuite
## Tempêtes : trajet, ralentissement des navires et visibilité.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()
	# D'ici, on voit toute la carte : ces tests suivent la tempête elle-même.
	_balance.ship_vision = 100000.0
	_balance.night_vision = 1.0


func test_storm_is_born_small_grows_then_fades_without_a_jump() -> void:
	_expect_storms_at_once()
	var simulation: Simulation = _on_real_map()
	simulation.advance(Simulation.STEP)
	var storm: Storm = _storms(simulation)[0]
	assert_float(storm.strength).is_less(0.01)
	assert_float(storm.radius).is_less(_balance.storm_radius * 0.4)
	var strongest: float = 0.0
	var largest: float = 0.0
	var last: Storm = storm
	while true:
		simulation.advance(0.5)
		var now: Dictionary[int, Storm] = simulation.view_for(FRENCH_ID).storms
		if not now.has(storm.id):
			break
		var seen: Storm = now[storm.id]
		assert_float(absf(seen.strength - last.strength)).is_less(0.05)
		assert_float(absf(seen.radius - last.radius)).is_less(_balance.storm_radius * 0.05)
		assert_float(seen.lobes.distance_to(last.lobes)).is_less(0.02)
		strongest = maxf(strongest, seen.strength)
		largest = maxf(largest, seen.radius)
		last = seen
	assert_float(strongest).is_greater(0.8)
	assert_float(largest).is_greater(_balance.storm_radius * 0.8)
	assert_float(last.strength).is_less(0.02)


func test_storm_leaving_the_map_fades_instead_of_vanishing() -> void:
	var simulation: Simulation = _on_open_sea()
	var bounds: Rect2 = simulation._state.map.bounds
	_add_storm(simulation, Vector2(bounds.end.x - 1.0, 0))
	var storm: Storm = simulation._state.storms[1]
	storm.time_left = 1000.0
	storm.velocity = Vector2(_balance.storm_speed, 0)
	simulation.advance(2.0)
	assert_bool(bounds.has_point(storm.position)).is_false()
	assert_float(storm.strength).is_greater(0.9)
	simulation.advance(_balance.storm_duration * _balance.storm_fading_share / 2.0)
	assert_float(storm.strength).is_between(0.3, 0.7)
	simulation.advance(_balance.storm_duration * _balance.storm_fading_share)
	assert_array(_storms(simulation)).is_empty()


func test_storm_bends_its_course_and_changes_shape() -> void:
	var simulation: Simulation = _on_open_sea()
	_add_storm(simulation, Vector2.ZERO)
	var storm: Storm = simulation._state.storms[1]
	storm.velocity = Vector2(_balance.storm_speed, 0)
	storm.phase = 1.0
	simulation.advance(Simulation.STEP)
	var before: Storm = _storms(simulation)[0]
	simulation.advance(20.0)
	var after: Storm = _storms(simulation)[0]
	assert_float(absf(after.velocity.angle())).is_greater(0.1)
	assert_float(after.velocity.length()).is_equal_approx(_balance.storm_speed, 0.01)
	assert_float(after.lobes.distance_to(before.lobes)).is_greater(0.05)


func test_zone_is_exactly_the_outline() -> void:
	var storm := Storm.new()
	storm.position = Vector2(100, 50)
	storm.radius = 60.0
	storm.lobes = Vector4(0.15, 0.0, 0.0, 0.1)
	var shortest: float = INF
	for point: Vector2 in storm.outline(48):
		var arm: Vector2 = point - storm.position
		assert_bool(storm.covers(storm.position + arm * 0.99)).is_true()
		assert_bool(storm.covers(storm.position + arm * 1.01)).is_false()
		assert_float(arm.length()).is_less_equal(60.01)
		shortest = minf(shortest, arm.length())
	assert_float(shortest).is_between(29.0, 45.0)


func test_weak_storm_slows_less() -> void:
	var simulation: Simulation = _on_open_sea()
	_add_storm(simulation, Vector2.ZERO)
	var storm: Storm = simulation._state.storms[1]
	storm.strength = 0.5
	assert_float(StormSystem.speed_factor(simulation._state, Vector2.ZERO)).is_equal_approx(
		lerpf(1.0, _balance.storm_speed_factor, 0.5), 0.001
	)


func test_the_sea_is_calm_between_two_spells() -> void:
	var simulation: Simulation = _on_real_map()
	var calm: float = 0.0
	var spells: int = 0
	for _second: int in 900:
		simulation.advance(1.0)
		var count: int = _storms(simulation).size()
		assert_int(count).is_less_equal(_balance.storm_count)
		if count == 0:
			calm += 1.0
		elif calm > 0.0:
			assert_float(calm).is_greater_equal(_balance.storm_calm_min - 1.0)
			spells += 1
			calm = 0.0
	assert_int(spells).is_greater(1)


func test_storms_never_form_on_a_port_or_on_land() -> void:
	# Des tempêtes très courtes, pour en voir se former beaucoup.
	_expect_storms_at_once()
	_balance.storm_duration = 0.01
	var simulation: Simulation = _on_real_map()
	var map: SeaMap = CaribbeanMap.create()
	var seen: int = 0
	for _step: int in 300:
		simulation.advance(Simulation.STEP)
		var view: PlayerView = simulation.view_for(FRENCH_ID)
		for storm: Storm in view.storms.values():
			seen += 1
			assert_bool(map.is_land(storm.position)).is_false()
			for port: Port in view.ports.values():
				assert_float(storm.position.distance_to(port.position)).is_greater(_balance.storm_radius)
	assert_int(seen).is_greater(100)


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


func test_everyone_inside_receives_the_same_storm_and_no_hidden_ship() -> void:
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


func test_a_storm_is_sent_only_to_those_who_see_a_part_of_it() -> void:
	_balance.ship_vision = 40.0
	_balance.port_vision = 40.0
	var simulation: Simulation = _on_open_sea()
	_add_storm(simulation, Vector2(0, 400))
	var storm: Storm = simulation._state.storms[1]
	storm.lobes = Vector4(0.1, 0.0, 0.0, 0.05)
	var ship: Ship = simulation._state.ships[1]
	for angle: float in [0.0, 1.0, 2.5, 4.0]:
		var way := Vector2.from_angle(angle)
		var edge: Vector2 = storm.position + way * storm.reach(way)
		var closest: float = INF
		# Le contour n'est pas un cercle : on s'écarte jusqu'à ne plus le toucher.
		for step: int in 80:
			ship.position = edge + way * step
			closest = INF
			for point: Vector2 in storm.outline(720):
				closest = minf(closest, point.distance_to(ship.position))
			if absf(closest - 40.0) > 0.5:
				assert_bool(_storms(simulation).is_empty()).override_failure_message(
					"angle %.1f, à %.1f du bord" % [angle, closest]
				).is_equal(closest > 40.0)
	ship.position = storm.position
	assert_array(_storms(simulation)).has_size(1)
	assert_array(simulation.view_for(PIRATE_ID).to_dict()["storms"] as Array).is_empty()


func test_storm_numbers_do_not_count_the_ships_built() -> void:
	_expect_storms_at_once()
	_balance.storm_count = 1
	_balance.storm_duration = 0.01
	var simulation: Simulation = _on_real_map()
	simulation.advance(Simulation.STEP)
	var before: int = _storms(simulation)[0].id
	for _index: int in 5:
		simulation._state.add_ship(PIRATE_ID, Vector2.ZERO)
	simulation.advance(Simulation.STEP)
	assert_int(_storms(simulation)[0].id).is_equal(before + 1)


func _expect_storms_at_once() -> void:
	_balance.storm_calm_min = 0.0
	_balance.storm_calm_max = 0.0
	_balance.storm_gap_max = 0.0


func _storms(simulation: Simulation) -> Array[Storm]:
	return simulation.view_for(FRENCH_ID).storms.values()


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
	# Assez vieille pour avoir toute sa force.
	storm.age = _balance.storm_duration * _balance.storm_forming_share
	storm.time_left = _balance.storm_duration
	simulation._state.storms[storm.id] = storm


func _x(simulation: Simulation, player_id: int) -> float:
	return simulation.view_for(player_id).own_ships()[0].position.x

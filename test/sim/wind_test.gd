extends GdUnitTestSuite
## Vent de la mer, sur une mer sans île mais avec du temps.

const PLAYER_ID: int = 1

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	var map: SeaMap = SeaMap.open_sea()
	map.has_weather = true
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH], [Vector2(0, 0), Vector2(0, 900)], 1000, map
	), _balance)
	_state = _simulation._state
	_state.wind.heading = 0.0
	_state.wind.time_left = 10000.0


func test_a_trip_is_faster_with_the_wind_than_against_it() -> void:
	_balance.gun_weight = 0.0  # Testé dans gunsmith_test.
	var speed: float = _speed_towards(0.0)
	assert_float(speed).is_equal_approx(_balance.ship_speed * (1.0 + _balance.wind_effect), 0.01)
	assert_float(_speed_towards(PI)).is_equal_approx(
		_balance.ship_speed * (1.0 - _balance.wind_effect), 0.01
	)
	assert_float(_speed_towards(PI / 2.0)).is_equal_approx(_balance.ship_speed, 0.01)


func test_the_effect_multiplies_with_cargo_and_storm() -> void:
	_balance.gun_weight = 0.0  # Testé dans gunsmith_test.
	_ship().hold = [Goods.GOLD]
	var storm := Storm.new()
	storm.id = 1
	storm.radius = 400.0
	storm.time_left = 1000.0
	storm.age = 1000.0
	_balance.storm_duration = 1000.0
	_balance.storm_radius = 400.0
	storm.evolve(_balance)
	_state.storms[1] = storm
	assert_float(_speed_towards(PI)).is_equal_approx(
		_balance.ship_speed * _balance.loaded_speed_factor * _balance.storm_speed_factor
		* (1.0 - _balance.wind_effect), 0.01
	)


func test_a_ship_facing_the_wind_always_arrives() -> void:
	var ship: Ship = _ship()
	ship.heading = 0.0
	_simulation.submit(PLAYER_ID, MovementSystem.move_order([ship.id], Vector2(-300, 0)))
	_simulation.advance(300.0 / (_balance.ship_speed * (1.0 - _balance.wind_effect)) + 12.0)
	assert_bool(ship.has_destination).is_false()


func test_the_wind_turns_slowly_at_regular_times() -> void:
	_state.wind.time_left = _balance.wind_change_time
	for _change: int in 6:
		var before: float = _state.wind.heading
		_simulation.advance(_balance.wind_change_time - 0.1)
		assert_float(_state.wind.heading).is_equal_approx(before, 0.0001)
		_simulation.advance(0.1 + _balance.wind_turn_time / 2.0)
		var half: float = absf(angle_difference(before, _state.wind.heading))
		assert_float(half).is_between(
			_balance.wind_turn_min / 2.0 - 0.02, _balance.wind_turn_max / 2.0 + 0.02
		)
		_simulation.advance(_balance.wind_turn_time / 2.0 + 0.1)
		var full: float = absf(angle_difference(before, _state.wind.heading))
		assert_float(full).is_equal_approx(half * 2.0, 0.05)
		_state.wind.time_left = _balance.wind_change_time


func test_every_player_gets_the_same_wind_even_after_an_absence() -> void:
	_simulation.set_absent(PLAYER_ID, true)
	_state.wind.time_left = 1.0
	_simulation.advance(9.0)
	_simulation.set_absent(PLAYER_ID, false)
	for player_id: int in _simulation.player_ids():
		var seen: Wind = PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).wind
		assert_float(seen.heading).is_equal(_state.wind.heading)
		assert_float(seen.time_left).is_equal(_state.wind.time_left)
		assert_float(seen.turn_left).is_equal(0.0)


func _ship() -> Ship:
	return _state.ships.values()[0]


func _speed_towards(heading: float) -> float:
	var ship: Ship = _ship()
	ship.position = Vector2.ZERO
	ship.heading = heading
	_simulation.submit(
		PLAYER_ID, MovementSystem.move_order([ship.id], Vector2.from_angle(heading) * 500.0)
	)
	_simulation.advance(5.0)
	return ship.position.length() / 5.0

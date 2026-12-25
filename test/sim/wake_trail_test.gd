extends GdUnitTestSuite
## Traces des navires : taille, durée, brouillard et tempêtes.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FAR := Vector2(600, 0)

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()


func test_a_loaded_ship_leaves_a_wider_trail_that_lasts_longer() -> void:
	var light: Simulation = _sailing(false)
	var loaded: Simulation = _sailing(true)
	assert_bool(_seen(light, FRENCH_ID).is_empty()).is_false()
	for trail: WakeTrail in _seen(light, FRENCH_ID):
		assert_bool(trail.is_wide).is_false()
	for trail: WakeTrail in _seen(loaded, FRENCH_ID):
		assert_bool(trail.is_wide).is_true()
	assert_float(_balance.wake_width(true)).is_equal(_balance.wake_width(false) * 2.0)

	for simulation: Simulation in [light, loaded]:
		_ship(simulation, 0).cancel_orders()
		_ship(simulation, 0).has_destination = false
		simulation.advance(_balance.wake_duration(false) + 1.0)
	assert_array(_seen(light, FRENCH_ID)).is_empty()
	assert_array(_seen(loaded, FRENCH_ID)).is_not_empty()
	loaded.advance(_balance.wake_duration(true) - _balance.wake_duration(false))
	assert_array(_seen(loaded, FRENCH_ID)).is_empty()


func test_the_trail_tells_which_way_the_ship_went() -> void:
	var simulation: Simulation = _sailing(false)
	var trails: Array[WakeTrail] = _seen(simulation, FRENCH_ID)
	for index: int in trails.size():
		assert_float(absf(angle_difference(trails[index].heading, 0.0))).is_less(0.02)
		if index > 0:
			assert_float(trails[index].position.x).is_greater(trails[index - 1].position.x)
			assert_float(trails[index].freshness).is_greater(trails[index - 1].freshness)


func test_a_ship_at_anchor_leaves_nothing() -> void:
	var simulation: Simulation = _start()
	simulation.advance(10.0)
	assert_array(simulation._state.wake_trails).is_empty()


func test_only_the_part_in_sight_of_a_hidden_ship_is_sent() -> void:
	_balance.ship_vision = 60.0
	_balance.wake_empty_duration = 1000.0
	var simulation: Simulation = _start()
	simulation._state.ships.values()[1].position = Vector2(0, 40)
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(200, 0)))
	simulation.advance(12.0)
	var view: PlayerView = simulation.view_for(PIRATE_ID)
	var hidden: Ship = _ship(simulation, 0)
	assert_bool(view.ships.has(hidden.id)).is_false()
	assert_array(view.wake_trails).is_not_empty()
	assert_int(view.wake_trails.size()).is_less(simulation._state.wake_trails.size())
	for trail: WakeTrail in view.wake_trails:
		assert_float(trail.position.distance_to(Vector2(0, 40))).is_less_equal(60.1)
		assert_float(trail.position.distance_to(hidden.position)).is_greater(_balance.wake_piece_length)
	# Rien d'autre que la trace : ni navire, ni propriétaire.
	var sent: Dictionary = view.to_dict()
	assert_int((sent["wake_trails"] as PackedByteArray).size()).is_equal(
		view.wake_trails.size() * WakeTrail.BYTES
	)


func test_a_storm_erases_the_trails_it_covers() -> void:
	var simulation: Simulation = _sailing(false)
	var before: Array[WakeTrail] = _seen(simulation, FRENCH_ID)
	var storm := Storm.new()
	storm.id = 1
	storm.radius = 25.0
	storm.position = Vector2.ZERO
	storm.time_left = 100.0
	simulation._state.storms[1] = storm
	simulation.advance(Simulation.STEP)
	var after: Array[WakeTrail] = _seen(simulation, FRENCH_ID)
	assert_int(after.size()).is_between(1, before.size() - 1)
	for trail: WakeTrail in after:
		assert_bool(simulation._state.storms[1].covers(trail.position)).is_false()


func test_a_ship_back_from_europe_draws_no_line_across_the_sea() -> void:
	var simulation: Simulation = _start()
	simulation.advance(1.0)
	_ship(simulation, 0).position = Vector2(300, 300)
	simulation.advance(1.0)
	assert_array(simulation._state.wake_trails).is_empty()


func test_the_client_receives_what_the_host_sees() -> void:
	var view: PlayerView = _sailing(true).view_for(FRENCH_ID)
	var received: Array[WakeTrail] = PlayerView.from_dict(view.to_dict()).wake_trails
	assert_int(received.size()).is_equal(view.wake_trails.size())
	for index: int in received.size():
		assert_vector(received[index].position).is_equal_approx(
			view.wake_trails[index].position, Vector2(0.06, 0.06)
		)
		assert_float(received[index].freshness).is_equal_approx(view.wake_trails[index].freshness, 0.003)
		assert_bool(received[index].is_wide).is_true()


func _start() -> Simulation:
	return Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, FAR],
		_balance.target_score, SeaMap.open_sea(),
		[Vector2(-900, 0), Vector2(900, 0)]
	), _balance)


func _sailing(loaded: bool) -> Simulation:
	var simulation: Simulation = _start()
	if loaded:
		_ship(simulation, 0).cargo = Goods.FURS
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(400, 0)))
	simulation.advance(8.0)
	return simulation


func _ship(simulation: Simulation, index: int) -> Ship:
	return simulation._state.ships.values()[index]


func _seen(simulation: Simulation, player_id: int) -> Array[WakeTrail]:
	return simulation.view_for(player_id).wake_trails

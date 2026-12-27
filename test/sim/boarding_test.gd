extends GdUnitTestSuite

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_SHIP: int = 1
const PIRATE_SHIP: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = TestBalance.same_ships()
	# Le port de départ est tout près : sans effet ici, il a ses propres tests.
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.


func test_only_pirates_can_board() -> void:
	var simulation: Simulation = _simulation(Vector2(100, 0))
	var none: Array[int] = []
	assert_str(
		simulation.submit(FRENCH_ID, BoardingSystem.board_order([FRENCH_SHIP], PIRATE_SHIP))
	).is_not_empty()
	assert_str(_submit(simulation, BoardingSystem.board_order(none, FRENCH_SHIP))).is_not_empty()
	assert_str(_submit(simulation, BoardingSystem.board_order([PIRATE_SHIP], 99))).is_not_empty()
	assert_str(
		_submit(simulation, BoardingSystem.board_order([PIRATE_SHIP], PIRATE_SHIP))
	).is_not_empty()
	assert_str(_board(simulation)).is_empty()


func test_contact_does_nothing_above_half_hull() -> void:
	_balance.shot_damage = 0.0
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time * 3.0)
	assert_int(_target(simulation).owner_id).is_equal(FRENCH_ID)
	assert_float(_target(simulation).boarding_progress).is_equal(0.0)


func test_capture_needs_the_full_contact_time() -> void:
	_make_boardable()
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time - 0.5)
	assert_int(_target(simulation).owner_id).is_equal(FRENCH_ID)
	simulation.advance(1.0)
	var captured: Ship = _target(simulation)
	assert_int(captured.owner_id).is_equal(PIRATE_ID)
	assert_float(captured.hull).is_equal(_balance.max_hull)
	assert_bool(captured.has_explorer).is_true()
	assert_float(captured.boarding_progress).is_equal(0.0)
	assert_int(_score(simulation)).is_equal(_balance.boarding_points)
	var pirate: Ship = simulation.view_for(PIRATE_ID).ships[PIRATE_SHIP]
	assert_int(pirate.boarding_target_id).is_equal(0)


func test_both_players_see_the_progress() -> void:
	_make_boardable()
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time / 2.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = PlayerView.from_dict(simulation.view_for(player_id).to_dict())
		assert_float(view.ships[FRENCH_SHIP].boarding_progress).is_equal_approx(0.5, 0.05)
	assert_int(simulation.view_for(FRENCH_ID).ships[PIRATE_SHIP].boarding_target_id).is_equal(0)


func test_separation_resets_the_contact_time() -> void:
	_make_boardable()
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time - 1.0)
	_submit(simulation, MovementSystem.move_order([PIRATE_SHIP], Vector2(60, 4)))
	simulation.advance(3.0)
	assert_float(_target(simulation).boarding_progress).is_equal(0.0)
	_board(simulation)
	# Le temps de revenir au contact, puis presque tout le temps d'abordage.
	for _step: int in 400:
		simulation.advance(Simulation.STEP)
		if _target(simulation).boarding_progress > 0.0:
			break
	simulation.advance(_balance.boarding_time - 0.5)
	assert_int(_target(simulation).owner_id).is_equal(FRENCH_ID)
	simulation.advance(1.0)
	assert_int(_target(simulation).owner_id).is_equal(PIRATE_ID)


func test_repeating_the_order_keeps_the_contact_time() -> void:
	_make_boardable()
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time - 1.0)
	_board(simulation)
	simulation.advance(1.5)
	assert_int(_target(simulation).owner_id).is_equal(PIRATE_ID)


func test_any_cargo_gives_the_same_extra_points_and_disappears(
	goods: int, _test_parameters := [[Goods.GOLD], [Goods.FURS], [Goods.RUM]]
) -> void:
	_make_boardable()
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_load(simulation, goods)
	assert_int(_target(simulation).cargo).is_equal(goods)
	_board(simulation)
	simulation.advance(_balance.boarding_time + 1.0)
	assert_int(_target(simulation).owner_id).is_equal(PIRATE_ID)
	assert_bool(_target(simulation).has_cargo).is_false()
	assert_int(_score(simulation)).is_equal(
		_balance.boarding_points + _balance.stolen_cargo_points
	)


func test_full_fleet_scuttles_the_ship_but_scores() -> void:
	_make_boardable()
	_balance.tiers = [Balance.Tier.new(0, 1, 2)]
	var simulation: Simulation = _simulation(Vector2(0, 4))
	_board(simulation)
	simulation.advance(_balance.boarding_time + 1.0)
	var view: PlayerView = simulation.view_for(PIRATE_ID)
	assert_bool(view.ships.has(FRENCH_SHIP)).is_false()
	assert_int(view.own_ships().size()).is_equal(1)
	assert_int(_score(simulation)).is_equal(_balance.boarding_points)
	var sunk: Array[MatchEvent] = simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == SinkingSystem.SUNK
	)
	assert_int(sunk.size()).is_equal(1)


## Une partie sans triche : le pirate canonne, épargne, puis capture.
func test_boarding_order_never_sinks_its_target(
	start: Vector2,
	_test_parameters := [[Vector2(0, 30)], [Vector2(120, 0)], [Vector2(-90, 40)]]
) -> void:
	var simulation: Simulation = _simulation(start)
	_board(simulation)
	assert_bool(_captured_within(simulation, 90.0)).is_true()
	assert_float(_target(simulation).hull).is_less(
		_balance.max_hull * _balance.boarding_hull_ratio
	)
	assert_float(_target(simulation).hull).is_greater(0.0)


func test_loaded_merchant_cannot_outrun_a_pirate() -> void:
	var simulation: Simulation = _simulation(Vector2(-50, 10))
	_load(simulation, Goods.GOLD)
	simulation.submit(FRENCH_ID, MovementSystem.move_order([FRENCH_SHIP], Vector2(1400, 0)))
	_board(simulation)
	assert_bool(_captured_within(simulation, 150.0)).is_true()


func test_boarding_stops_when_the_target_is_out_of_sight() -> void:
	var simulation: Simulation = _simulation(Vector2(80, 0))
	assert_str(_board(simulation)).is_empty()
	simulation.advance(Simulation.STEP)
	assert_int(simulation.view_for(PIRATE_ID).ships[PIRATE_SHIP].boarding_target_id).is_equal(
		FRENCH_SHIP
	)
	_balance.ship_vision = 10.0
	simulation.advance(Simulation.STEP)
	var pirate: Ship = simulation.view_for(PIRATE_ID).ships[PIRATE_SHIP]
	assert_int(pirate.boarding_target_id).is_equal(0)
	assert_bool(pirate.has_destination).is_true()
	assert_str(_board(simulation)).is_not_empty()


func test_capture_is_announced_to_witnesses_only() -> void:
	_make_boardable()
	var factions: Array[int] = [Faction.FRENCH, Faction.PIRATE, Faction.SPANISH]
	var places: Array[Vector2] = [Vector2.ZERO, Vector2(0, 4), Vector2(3000, 0)]
	var simulation := TestFleet.without_flagships(Simulation.new(MatchConfig.create(factions, places, 1000), _balance))
	_balance.ship_vision = 90.0
	_board(simulation)
	simulation.advance(_balance.boarding_time + 1.0)
	for player_id: int in [1, 2, 3]:
		var captures: Array[MatchEvent] = simulation.take_events(player_id).filter(
			func(event: MatchEvent) -> bool: return event.type == BoardingSystem.CAPTURED
		)
		assert_int(captures.size()).is_equal(0 if player_id == 3 else 1)


func test_attack_order_still_sinks() -> void:
	TestBalance.sure_shots(_balance)
	var simulation: Simulation = _simulation(Vector2(0, 30))
	_submit(simulation, AttackSystem.attack_order([PIRATE_SHIP], FRENCH_SHIP))
	for _second: int in 90:
		simulation.advance(1.0)
	assert_bool(simulation.view_for(PIRATE_ID).ships.has(FRENCH_SHIP)).is_false()
	assert_int(_score(simulation)).is_equal(0)


## Rend toute coque abordable et les canons inoffensifs.
func _make_boardable() -> void:
	_balance.boarding_hull_ratio = 1.1
	_balance.shot_damage = 0.0


func _simulation(pirate_position: Vector2) -> Simulation:
	return TestFleet.without_flagships(Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2.ZERO, pirate_position],
			_balance.target_score,
			SeaMap.open_sea(),
			[Vector2(0, -10), Vector2(0, 900)]
		),
		_balance
	))


func _submit(simulation: Simulation, order: Order) -> String:
	return simulation.submit(PIRATE_ID, order)


func _board(simulation: Simulation) -> String:
	return _submit(simulation, BoardingSystem.board_order([PIRATE_SHIP], FRENCH_SHIP))


func _load(simulation: Simulation, goods: int) -> void:
	var port_id: int = simulation.view_for(FRENCH_ID).own_ports()[0].id
	simulation._state.ports[port_id].stockpile = {goods: 1}
	simulation.submit(FRENCH_ID, LoadingSystem.load_order([FRENCH_SHIP], port_id, goods))
	simulation.advance(Simulation.STEP)


func _target(simulation: Simulation) -> Ship:
	return simulation.view_for(FRENCH_ID).ships[FRENCH_SHIP]


func _score(simulation: Simulation) -> int:
	return simulation.view_for(PIRATE_ID).players[PIRATE_ID].score


func _captured_within(simulation: Simulation, seconds: float) -> bool:
	for _second: int in int(seconds):
		simulation.advance(1.0)
		var view: PlayerView = simulation.view_for(PIRATE_ID)
		if not view.ships.has(FRENCH_SHIP) or not view.ships.has(PIRATE_SHIP):
			return false
		if view.ships[FRENCH_SHIP].owner_id == PIRATE_ID:
			return true
	return false

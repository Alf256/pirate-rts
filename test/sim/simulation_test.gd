extends GdUnitTestSuite


func test_each_player_starts_with_a_ship_and_an_explorer() -> void:
	var balance := TestBalance.same_ships()
	var simulation: Simulation = _simulation(balance)
	for player_id: int in [1, 2]:
		var view: PlayerView = simulation.view_for(player_id)
		assert_int(view.own_ships().size()).is_equal(1)
		assert_bool(view.own_ships()[0].has_explorer).is_true()
		assert_bool(view.own_ships()[0].has_cargo).is_false()
		assert_float(view.own_ships()[0].hull).is_equal(balance.max_hull)
		assert_int(view.players[player_id].score).is_equal(0)
		assert_int(view.players[player_id].max_ships).is_equal(balance.tiers[0].max_ships)


func test_time_advances_by_fixed_steps_whatever_the_frame_rate() -> void:
	var smooth: Simulation = _simulation()
	var choppy: Simulation = _simulation()
	var order: Order = MovementSystem.move_order([1], Vector2(40, 60))
	smooth.submit(1, order)
	choppy.submit(1, order)
	for _frame: int in 300:
		smooth.advance(1.0 / 60.0)
	choppy.advance(5.0)
	assert_float(smooth.view_for(1).time).is_equal_approx(5.0, 0.001)
	assert_vector(smooth.view_for(1).ships[1].position).is_equal(
		choppy.view_for(1).ships[1].position
	)


func test_changing_a_view_does_not_change_the_match() -> void:
	var simulation: Simulation = _simulation()
	simulation.view_for(1).ships[1].hull = 0.0
	assert_float(simulation.view_for(1).ships[1].hull).is_greater(0.0)


func test_unknown_order_and_player_are_rejected() -> void:
	var simulation: Simulation = _simulation()
	assert_str(simulation.submit(1, Order.create(&"unknown"))).is_not_empty()
	assert_str(simulation.submit(1, null)).is_not_empty()
	assert_str(simulation.submit(9, MovementSystem.move_order([1], Vector2.ZERO))).is_not_empty()


func test_malformed_order_data_is_rejected(
	field: String,
	value: Variant,
	_test_parameters := [
		["type", 3],
		["ship_ids", "1"],
		["target", Vector2(NAN, 0)],
		["target", Vector2(INF, 0)],
		["target_id", null],
		["goods", "or"],
	]
) -> void:
	var data: Dictionary = MovementSystem.move_order([1], Vector2.ONE).to_dict()
	assert_object(Order.from_dict(data)).is_not_null()
	data[field] = value
	assert_object(Order.from_dict(data)).is_null()
	assert_object(Order.from_dict({})).is_null()


func test_limits_follow_the_score() -> void:
	var state := Match.new(Balance.new(), 1000)
	var player: Player = state.add_player(1, Faction.FRENCH)
	for tier: Balance.Tier in state.balance.tiers:
		state.add_score(1, tier.score - player.score)
		assert_int(player.max_ships).is_equal(tier.max_ships)
		assert_int(player.max_ports).is_equal(tier.max_ports)


func test_events_reach_their_audience_once() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	state.add_player(2, Faction.PIRATE)
	state.emit_event(MatchEvent.create(&"for_all"))
	state.emit_event(MatchEvent.create(&"for_one"), [2])
	assert_int(state.take_events(1).size()).is_equal(1)
	assert_int(state.take_events(2).size()).is_equal(2)
	assert_int(state.take_events(2).size()).is_equal(0)


func _simulation(balance: Balance = Balance.new()) -> Simulation:
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, Vector2(500, 0)], balance.target_score
		),
		balance
	)

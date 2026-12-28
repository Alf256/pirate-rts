extends GdUnitTestSuite
## Les fêtes des villages. Le joueur 1 est indigène, le 2 français, le 3 pirate.

const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2
const PIRATE_ID: int = 3
const VILLAGE: Vector2 = Vector2.ZERO

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _village: Port


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.happiness_time = 100000.0
	_start(1000)


func test_a_feast_is_paid_lasts_then_gives_its_points() -> void:
	_village.happiness.points = 9
	assert_str(_hold()).contains("bonheur")
	_village.happiness.points = 12
	_village.stockpile = {}
	assert_str(_hold()).contains("nourriture")
	_village.stockpile = {Goods.FOOD: 1}
	assert_str(_hold()).is_empty()
	assert_int(_village.happiness.points).is_equal(2)
	assert_int(_village.stock_of(Goods.FOOD)).is_equal(0)
	_simulation.advance(29.0)
	assert_bool(_village.is_feasting()).is_true()
	assert_int(_state.players[ISLANDER_ID].score).is_equal(0)
	_simulation.advance(1.5)
	assert_bool(_village.is_feasting()).is_false()
	assert_int(_state.players[ISLANDER_ID].score).is_equal(50)
	_simulation.advance(60.0)
	assert_int(_state.players[ISLANDER_ID].score).is_equal(50)


func test_one_feast_at_a_time_in_each_village() -> void:
	_fill(_village)
	assert_str(_hold()).is_empty()
	assert_str(_hold()).is_equal(FeastSystem.UNDER_WAY)
	var other: Port = _state.add_port(ISLANDER_ID, Vector2(0, 300))
	_fill(other)
	assert_str(_hold(other)).is_empty()
	_simulation.advance(31.0)
	assert_int(_state.players[ISLANDER_ID].score).is_equal(100)
	_fill(_village)
	assert_str(_hold()).is_empty()


func test_only_islanders_hold_feasts_and_only_at_home() -> void:
	var french: Port = _state.ports_of(FRENCH_ID)[0]
	assert_str(_simulation.submit(
		FRENCH_ID, FeastSystem.hold_order(french.id)
	)).contains("indigène")
	assert_str(_hold(french)).contains("pas à vous")


func test_a_village_taken_during_its_feast_loses_it() -> void:
	_fill(_village)
	assert_str(_hold()).is_empty()
	_simulation.advance(10.0)
	_state.transfer_port(_village, FRENCH_ID)
	assert_bool(_village.is_feasting()).is_false()
	_simulation.advance(40.0)
	for player: Player in _state.players.values():
		assert_int(player.score).is_equal(0)


func test_an_islander_can_win_the_match_with_feasts() -> void:
	_start(200)
	for _feast: int in 4:
		assert_bool(_state.is_over).is_false()
		_fill(_village)
		assert_str(_hold()).is_empty()
		_simulation.advance(31.0)
	assert_bool(_state.is_over).is_true()
	assert_int(_state.players[ISLANDER_ID].score).is_equal(200)


func test_only_those_who_see_the_village_learn_of_the_feast() -> void:
	_state.add_ship(PIRATE_ID, VILLAGE + Vector2(0, -40))
	for player_id: int in _state.players:
		_simulation.take_events(player_id)
	_fill(_village)
	assert_str(_hold()).is_empty()
	_simulation.advance(5.0)
	assert_bool(_seen_by(ISLANDER_ID).is_feasting()).is_true()
	assert_bool(_seen_by(PIRATE_ID).is_feasting()).is_true()
	assert_bool(_seen_by(FRENCH_ID).is_feasting()).is_false()
	_simulation.advance(30.0)
	assert_array(_types(ISLANDER_ID)).contains([FeastSystem.ENDED])
	assert_array(_types(FRENCH_ID)).not_contains([FeastSystem.ENDED])


func test_price_length_and_points_come_from_the_balance() -> void:
	_balance.feast_cost = {Goods.HAPPINESS: 2}
	_balance.feast_time = 5.0
	_balance.feast_points = 80
	_village.happiness.points = 2
	_village.stockpile = {}
	assert_str(_hold()).is_empty()
	_simulation.advance(5.5)
	assert_int(_state.players[ISLANDER_ID].score).is_equal(80)


func _start(target_score: int) -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH, Faction.PIRATE],
		[Vector2(0, -400), Vector2(900, -400), Vector2(-900, -400)],
		target_score, SeaMap.open_sea(), [VILLAGE, Vector2(900, 0), Vector2(-900, 0)]
	), _balance)
	_state = _simulation._state
	_village = _state.ports_of(ISLANDER_ID)[0]


func _fill(port: Port) -> void:
	port.happiness.points = 10
	port.stockpile = {Goods.FOOD: 1}


func _hold(port: Port = _village) -> String:
	return _simulation.submit(ISLANDER_ID, FeastSystem.hold_order(port.id))


func _seen_by(player_id: int) -> Port:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).ports[_village.id]


func _types(player_id: int) -> Array:
	return _simulation.take_events(player_id).map(
		func(event: MatchEvent) -> StringName: return event.type
	)

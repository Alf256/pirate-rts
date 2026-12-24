extends GdUnitTestSuite
## Paliers annoncés et fin de partie.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const TARGET: int = 200

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	var map := SeaMap.new()
	map.bounds = Rect2(-300, -300, 600, 600)
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.SPANISH],
			[Vector2(290, -200), Vector2(290, 200)],
			TARGET,
			map
		),
		_balance
	)


func test_a_new_tier_is_announced_to_its_player_with_the_new_limits() -> void:
	_score(FRENCH_ID, _balance.tiers[1].score - 1)
	assert_array(_events(FRENCH_ID, Match.TIER_REACHED)).is_empty()
	_score(FRENCH_ID, 1)
	var events: Array[MatchEvent] = _events(FRENCH_ID, Match.TIER_REACHED)
	assert_int(events.size()).is_equal(1)
	assert_int(events[0].data["max_ships"]).is_equal(_balance.tiers[1].max_ships)
	assert_int(events[0].data["max_ports"]).is_equal(_balance.tiers[1].max_ports)
	assert_array(_events(SPANISH_ID, Match.TIER_REACHED)).is_empty()
	var player: Player = _simulation.view_for(FRENCH_ID).players[FRENCH_ID]
	assert_int(player.max_ships).is_equal(_balance.tiers[1].max_ships)


func test_exporting_the_last_cargo_ends_the_match() -> void:
	_score(FRENCH_ID, TARGET - _balance.export_points)
	_score(SPANISH_ID, 50)
	_simulation.advance(1.0)
	assert_bool(_simulation._state.is_over).is_false()
	_simulation._state.ships[1].cargo = Goods.FURS
	_simulation.advance(1.0)
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		var result: MatchEvent = _events(player_id, VictorySystem.MATCH_OVER)[0]
		assert_int(result.data["player_id"]).is_equal(player_id)
		assert_array(_ranked_ids(result)).contains_exactly([FRENCH_ID, SPANISH_ID])


func test_nothing_moves_after_the_end() -> void:
	_score(FRENCH_ID, TARGET)
	assert_int(_simulation.advance(1.0)).is_equal(1)
	var time: float = _simulation.view_for(FRENCH_ID).time
	assert_int(_simulation.advance(5.0)).is_equal(0)
	assert_float(_simulation.view_for(FRENCH_ID).time).is_equal(time)
	var order: Order = MovementSystem.move_order([1], Vector2.ZERO)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_not_empty()


func test_highest_score_wins_when_both_reach_the_target_together() -> void:
	_score(FRENCH_ID, TARGET)
	_score(SPANISH_ID, TARGET + 50)
	_simulation.advance(1.0)
	var result: MatchEvent = _events(FRENCH_ID, VictorySystem.MATCH_OVER)[0]
	assert_array(_ranked_ids(result)).contains_exactly([SPANISH_ID, FRENCH_ID])


func _score(player_id: int, points: int) -> void:
	_simulation._state.add_score(player_id, points)


func _events(player_id: int, type: StringName) -> Array[MatchEvent]:
	return _simulation.take_events(player_id).filter(
		func(event: MatchEvent) -> bool: return event.type == type
	)


func _ranked_ids(result: MatchEvent) -> Array:
	return (result.data["ranking"] as Array).map(
		func(line: Dictionary) -> int: return line["player_id"]
	)

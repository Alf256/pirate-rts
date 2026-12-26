extends GdUnitTestSuite
## Vieilles baleines qui heurtent les navires. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship
var _whale: Whale


func before_test() -> void:
	_balance = Balance.new()
	_balance.wide_shot_damage = 0.0
	# Elle reste sur place : seule la distance compte ici.
	_balance.whale_speed = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(40, 0), Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_ship = _state.add_ship(FRENCH_ID, PLACE + Vector2(0, 6), 0.0, ShipClass.FRIGATE)
	_whale = Whale.new()
	_whale.id = -1
	_whale.position = PLACE
	_whale.home = PLACE
	_whale.phase_left = 1000.0
	_state.whales[_whale.id] = _whale


func test_only_an_old_whale_hurts_a_ship_too_close() -> void:
	var hull: float = _ship.hull
	for expected: Vector2 in [Vector2(1, 0), Vector2(3, 0), Vector2(4, 15), Vector2(5, 25)]:
		_whale.level = int(expected.x)
		_whale.ram_wait = 0.0
		_ship.hull = hull
		_simulation.advance(0.1)
		assert_float(hull - _ship.hull).is_equal(expected.y)


func test_a_ship_that_keeps_its_distance_is_safe() -> void:
	_whale.level = 5
	_ship.position = PLACE + Vector2(0, _balance.whale_ram_range + 1.0)
	var hull: float = _ship.hull
	_simulation.advance(5.0)
	assert_float(_ship.hull).is_equal(hull)


func test_it_waits_before_it_strikes_again() -> void:
	_whale.level = 4
	var hull: float = _ship.hull
	_simulation.advance(19.0)
	assert_float(hull - _ship.hull).is_equal(15.0)
	_simulation.advance(1.5)
	assert_float(hull - _ship.hull).is_equal(30.0)


func test_a_whale_under_water_or_hunted_strikes_nobody() -> void:
	_whale.level = 5
	var hull: float = _ship.hull
	_whale.is_under = true
	_simulation.advance(1.0)
	assert_float(_ship.hull).is_equal(hull)
	_whale.is_under = false
	_whale.hunter_id = _ship.id
	WhaleRamSystem.new().tick(_state, 1.0)
	assert_float(_ship.hull).is_equal(hull)


func test_a_raft_and_a_rescue_ship_are_spared() -> void:
	_whale.level = 5
	var hull: float = _ship.hull
	_ship.is_rescue = true
	_simulation.advance(1.0)
	assert_float(_ship.hull).is_equal(hull)
	_ship.is_rescue = false
	_ship.is_raft = true
	WhaleRamSystem.new().tick(_state, 1.0)
	assert_float(_ship.hull).is_equal(hull)


func test_a_ship_it_sinks_gives_nothing_to_anyone() -> void:
	_whale.level = 5
	var pirate: Ship = _state.add_ship(PIRATE_ID, PLACE + Vector2(0, 40))
	_ship.hull = 10.0
	_ship.last_foe_id = PIRATE_ID
	_simulation.advance(0.2)
	assert_dict(_state.ships).not_contains_keys([_ship.id])
	assert_int(pirate.experience).is_equal(0)
	assert_int(_state.players[PIRATE_ID].score).is_equal(0)


func test_the_owner_is_told_and_a_blind_player_is_not() -> void:
	_whale.level = 4
	_simulation.take_events(PIRATE_ID)
	_simulation.advance(0.1)
	var told: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == WhaleRamSystem.RAMMED
	)
	assert_int(told.size()).is_equal(1)
	assert_int(told[0].data["ship_id"]).is_equal(_ship.id)
	assert_float(told[0].data["damage"]).is_equal(15.0)
	assert_bool(_simulation.take_events(PIRATE_ID).any(
		func(event: MatchEvent) -> bool: return event.type == WhaleRamSystem.RAMMED
	)).is_false()

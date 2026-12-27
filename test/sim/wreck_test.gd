extends GdUnitTestSuite
## L'épave d'un navire amiral et ses modules. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const AT_SEA: Vector2 = Vector2(400, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship
var _pirate: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.port_cannon_damage = 0.0
	_balance.shot_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [AT_SEA, Vector2(0, 1400)], 1000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 1500)]
	), _balance)
	_state = _simulation._state
	_ship = _state.ships.values()[0]
	_pirate = _state.ships.values()[1]
	_ship.level = 3
	_ship.modules = [ShipModule.LARGE_HOLD, ShipModule.LARGE_RUDDER]


func test_the_rebuilt_flagship_takes_its_modules_back() -> void:
	_sink()
	assert_array(_ship.modules).is_empty()
	# Le radeau, resté sur place, ne reprend rien.
	_simulation.advance(_balance.wreck_search_time * 2.0)
	assert_array(_ship.modules).is_empty()
	_ship.is_raft = false
	_ship.position = AT_SEA + Vector2(_balance.wreck_search_range + 2.0, 0)
	_simulation.advance(_balance.wreck_search_time * 2.0)
	assert_array(_ship.modules).is_empty()
	_ship.position = AT_SEA + Vector2(_balance.wreck_search_range - 2.0, 0)
	_simulation.advance(_balance.wreck_search_time - 1.0)
	assert_float(_view(FRENCH_ID).wrecks[FRENCH_ID].search_progress).is_equal_approx(0.8, 0.02)
	_simulation.advance(1.5)
	assert_array(_ship.modules).is_equal([ShipModule.LARGE_HOLD, ShipModule.LARGE_RUDDER])
	assert_dict(_view(FRENCH_ID).wrecks).is_empty()
	assert_int(_simulation.take_events(FRENCH_ID).filter(func(event: MatchEvent) -> bool:
		return event.type == WreckSystem.RECOVERED
	).size()).is_equal(1)


func test_passing_by_is_not_enough() -> void:
	_sink()
	_ship.is_raft = false
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship.id], AT_SEA + Vector2(300, 0)))
	_simulation.advance(0.2)
	assert_float(_state.wrecks[FRENCH_ID].search_progress).is_equal(0.0)


func test_no_other_ship_can_take_them() -> void:
	_sink()
	_ship.position = Vector2(-400, 0)
	var other: Ship = _state.add_ship(FRENCH_ID, AT_SEA + Vector2(5, 0))
	_pirate.position = AT_SEA + Vector2(0, 12)
	_simulation.advance(_balance.wreck_search_time * 3.0)
	assert_array(other.modules).is_empty()
	assert_array(_pirate.modules).is_empty()
	assert_array(_state.wrecks[FRENCH_ID].modules).has_size(2)


func test_modules_go_back_to_their_slot_and_a_later_one_stays() -> void:
	_sink()
	_ship.is_raft = false
	# L'épave n'a gardé que le premier.
	_state.wrecks[FRENCH_ID].modules = [ShipModule.LARGE_HOLD]
	_ship.modules = [ShipModule.REINFORCED_SAILS, ShipModule.DOUBLED_HULL]
	_ship.hull = _balance.max_hull_of(_ship)
	_simulation.advance(_balance.wreck_search_time + 0.5)
	assert_array(_ship.modules).is_equal(
		[ShipModule.LARGE_HOLD, ShipModule.DOUBLED_HULL]
	)
	assert_float(_ship.hull).is_less_equal(_balance.max_hull_of(_ship))


func test_only_the_last_wreck_remains() -> void:
	_sink()
	_ship.is_raft = false
	_ship.position = Vector2(-400, 0)
	_ship.modules = [ShipModule.REINFORCED_SAILS]
	_sink()
	assert_int(_state.wrecks.size()).is_equal(1)
	assert_vector(_state.wrecks[FRENCH_ID].position).is_equal(Vector2(-400, 0))
	assert_array(_state.wrecks[FRENCH_ID].modules).is_equal([ShipModule.REINFORCED_SAILS])
	# Rien à reprendre : pas d'épave, et l'ancienne disparaît.
	_ship.is_raft = false
	_sink()
	assert_dict(_state.wrecks).is_empty()


func test_the_owner_always_sees_it_and_others_only_nearby() -> void:
	_sink()
	_ship.position = Vector2(-400, 0)
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.advance(1.0)
	_simulation.set_absent(FRENCH_ID, false)
	assert_array(_view(FRENCH_ID).wrecks[FRENCH_ID].modules).has_size(2)
	assert_dict(_view(PIRATE_ID).wrecks).is_empty()
	_pirate.position = AT_SEA + Vector2(20, 0)
	var seen: Wreck = _view(PIRATE_ID).wrecks[FRENCH_ID]
	assert_vector(seen.position).is_equal(AT_SEA)
	assert_array(seen.modules).is_empty()


func test_a_wreck_is_always_where_a_ship_can_go() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	for port: Vector2 in map.all_ports():
		var ship: Ship = state.add_ship(FRENCH_ID, port)
		ship.modules = [ShipModule.LARGE_HOLD]
		WreckSystem.leave(state, ship)
		var place: Vector2 = state.wrecks[FRENCH_ID].position
		assert_float(state.navigation.nearest_navigable(place).distance_to(place)).is_less(0.1)


func _sink() -> void:
	_ship.hull = 0.0
	_simulation.advance(Simulation.STEP)
	assert_bool(_ship.is_raft).is_true()


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

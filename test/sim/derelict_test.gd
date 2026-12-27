extends GdUnitTestSuite
## Les épaves à explorer. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE: Vector2 = Vector2(500, 0)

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
		[Faction.FRENCH, Faction.PIRATE], [Vector2(300, 0), Vector2(0, 1400)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 1500)]
	), _balance)
	_state = _simulation._state
	_ship = _state.ships.values()[0]
	_ship.modules = [ShipModule.LARGE_HOLD]
	_pirate = _state.ships.values()[1]


func test_each_player_has_as_many_at_the_same_distances() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for count: int in [2, 3]:
		var ports: Array[Vector2] = map.start_ports.slice(0, count)
		var factions: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
		var simulation := Simulation.new(MatchConfig.create(
			factions.slice(0, count), map.start_positions.slice(0, count), 1000, map, ports
		), _balance)
		var derelicts: Array = simulation._state.derelicts.values()
		assert_int(derelicts.size()).is_equal(count * _balance.derelict_distances.size())
		for port: Vector2 in ports:
			for distance: float in _balance.derelict_distances:
				assert_int(derelicts.filter(func(derelict: Derelict) -> bool:
					return absf(derelict.position.distance_to(port) - distance) < 0.1
				).size()).is_equal(1)
		for derelict: Derelict in derelicts:
			assert_bool(simulation._state.navigation.is_navigable(derelict.position)).is_true()
			assert_int(derelict.contents.size()).is_between(1, 3)
			for goods: int in derelict.contents:
				assert_array(Derelict.FINDS).contains([goods])
		# Aucune ne se voit au départ : il faut explorer.
		simulation.advance(1.0)
		for player_id: int in range(1, count + 1):
			assert_dict(simulation.view_for(player_id).derelicts).is_empty()


func test_a_ship_that_stops_beside_it_takes_everything() -> void:
	var derelict: Derelict = _add([Goods.GOLD, Goods.WOOD, Goods.WOOD])
	_ship.position = PLACE + Vector2(_balance.derelict_search_range + 2.0, 0)
	_simulation.advance(_balance.derelict_search_time * 1.5)
	assert_array(_ship.hold).is_empty()
	_ship.position = PLACE + Vector2(_balance.derelict_search_range - 2.0, 0)
	_simulation.advance(_balance.derelict_search_time / 2.0)
	assert_float(_view(FRENCH_ID).derelicts[derelict.id].progress).is_equal_approx(0.5, 0.02)
	assert_array(_ship.hold).is_empty()
	_simulation.advance(_balance.derelict_search_time / 2.0 + 0.5)
	assert_array(_ship.hold).contains_exactly_in_any_order([Goods.GOLD, Goods.WOOD, Goods.WOOD])
	assert_dict(_state.derelicts).is_empty()
	assert_dict(_view(FRENCH_ID).derelicts).is_empty()
	var told: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == DerelictSystem.EXPLORED
	)
	assert_int(told.size()).is_equal(1)
	assert_dict(told[0].data["loads"]).is_equal({Goods.GOLD: 1, Goods.WOOD: 2})
	# Plus rien pour personne.
	_ship.position = Vector2(0, 700)
	_pirate.position = PLACE
	_pirate.hold.clear()
	_simulation.advance(_balance.derelict_search_time * 2.0)
	assert_array(_pirate.hold).is_empty()


func test_leaving_too_soon_starts_it_all_over() -> void:
	var derelict: Derelict = _add([Goods.GOLD])
	_ship.position = PLACE
	_simulation.advance(_balance.derelict_search_time * 0.8)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship.id], PLACE + Vector2(200, 0)))
	_simulation.advance(0.2)
	assert_float(derelict.progress).is_equal(0.0)
	assert_array(derelict.contents).is_equal([Goods.GOLD])


func test_what_does_not_fit_stays_for_the_next_ship() -> void:
	var derelict: Derelict = _add([Goods.GOLD, Goods.SPICES, Goods.GOLD])
	_ship.position = PLACE
	var room: int = _balance.holds_of(_ship)
	for _load: int in room - 1:
		_ship.hold.append(Goods.RUM)
	_simulation.advance(_balance.derelict_search_time + 0.5)
	assert_int(_ship.hold.size()).is_equal(room)
	assert_int(derelict.contents.size()).is_equal(2)
	# Cale pleine : il n'explore plus.
	_simulation.advance(_balance.derelict_search_time * 2.0)
	assert_float(derelict.progress).is_equal(0.0)
	assert_int(derelict.contents.size()).is_equal(2)


func test_nobody_learns_an_exploration_out_of_sight() -> void:
	var derelict: Derelict = _add([Goods.GOLD])
	_pirate.position = PLACE + Vector2(0, 60)
	_simulation.advance(0.2)
	assert_dict(_view(PIRATE_ID).derelicts).contains_keys([derelict.id])
	_pirate.position = Vector2(0, 1400)
	_ship.position = PLACE
	_simulation.advance(_balance.derelict_search_time / 2.0)
	assert_float(_view(PIRATE_ID).derelicts[derelict.id].progress).is_equal(0.0)
	_simulation.advance(_balance.derelict_search_time)
	assert_dict(_state.derelicts).is_empty()
	assert_array(_simulation.take_events(PIRATE_ID).filter(func(event: MatchEvent) -> bool:
		return event.type == DerelictSystem.EXPLORED
	)).is_empty()
	# Il s'en souvient encore, et ne la voit vide qu'en y retournant.
	assert_dict(_view(PIRATE_ID).derelicts).contains_keys([derelict.id])
	_ship.position = Vector2(300, 0)
	_pirate.position = PLACE + Vector2(0, 60)
	_simulation.advance(0.2)
	assert_dict(_view(PIRATE_ID).derelicts).is_empty()


func test_the_first_to_stop_keeps_the_lead() -> void:
	var derelict: Derelict = _add([Goods.GOLD])
	_ship.position = PLACE + Vector2(10, 0)
	_simulation.advance(_balance.derelict_search_time / 2.0)
	_pirate.position = PLACE - Vector2(10, 0)
	_simulation.advance(1.0)
	assert_int(derelict.explorer_id).is_equal(_ship.id)
	assert_float(_view(PIRATE_ID).derelicts[derelict.id].progress).is_equal(0.0)


func _add(contents: Array[int]) -> Derelict:
	var derelict: Derelict = DerelictSystem.add(_state, PLACE)
	derelict.contents = contents
	return derelict


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

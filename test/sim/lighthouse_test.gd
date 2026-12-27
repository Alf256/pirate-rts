extends GdUnitTestSuite
## Phare : sa vue, son interrupteur et l'huile qu'il brûle. Le joueur 1 est français, le
## 2 pirate. Leurs ports sont trop loin pour se voir.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PORTS: Array[Vector2] = [Vector2.ZERO, Vector2(5000, 0)]
const PLACE: Vector2 = Vector2(0, 70)
const PLENTY: int = 20

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_balance.quest_earliest = INF
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 3000), Vector2(5000, 3000)], 100000,
		SeaMap.open_sea(), PORTS
	), _balance)
	_state = _simulation._state
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		_port(player_id).stockpile = {Goods.WOOD: PLENTY, Goods.STONE: PLENTY}


func test_a_lighthouse_is_built_farther_than_other_buildings() -> void:
	assert_dict(_balance.building_cost(Building.LIGHTHOUSE)).is_equal(
		{Goods.WOOD: 3, Goods.STONE: 4}
	)
	assert_str(_build(
		FRENCH_ID, Building.DISTILLERY, Vector2(0, _balance.building_reach(Building.DISTILLERY) + 5.0)
	)).contains("trop loin")
	assert_str(_build(FRENCH_ID, Building.LIGHTHOUSE, Vector2(0, 85))).contains("trop loin")
	assert_str(_build(FRENCH_ID, Building.WRECKERS_LIGHT, PLACE)).contains("autre camp")
	assert_str(_build(PIRATE_ID, Building.LIGHTHOUSE, PLACE)).contains("autre camp")
	assert_str(_build(FRENCH_ID, Building.LIGHTHOUSE, PLACE)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_bool(Lighthouse.is_in(_port(FRENCH_ID))).is_true()
	assert_str(_build(FRENCH_ID, Building.LIGHTHOUSE, -PLACE)).contains("déjà un phare")


func test_it_sees_far_by_day_without_oil_and_farther_with_its_level() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		port.building_levels[0] = level
		_simulation.advance(0.1)
		var reach: float = 400.0 + 60.0 * (level - 1)
		assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, reach - 1.0))).is_true()
		assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, reach + 1.0))).is_false()
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)


func test_it_burns_one_oil_each_night() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	port.stockpile[Goods.WHALE_OIL] = 2
	for left: int in [1, 0]:
		_go_to(_dusk())
		assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(left)
		_go_to(_midnight())
		assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(left)
		assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 399))).is_true()
		_go_to(0.0)
	assert_array(_events(FRENCH_ID)).is_empty()


func test_without_oil_it_goes_out_and_the_player_is_told_once() -> void:
	_lighthouse(FRENCH_ID)
	_go_to(_midnight())
	assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 100))).is_false()
	_simulation.advance(3.0)
	var told: Array[MatchEvent] = _events(FRENCH_ID)
	assert_int(told.size()).is_equal(1)
	assert_array(_events(PIRATE_ID)).is_empty()
	_go_to(0.0)
	assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 399))).is_true()


func test_oil_brought_at_night_lights_it_again() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	_go_to(_midnight())
	port.add_goods(Goods.WHALE_OIL)
	_simulation.advance(0.1)
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 399))).is_true()


func test_its_owner_turns_it_off_and_on() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	var far: Vector2 = PLACE + Vector2(0, 399)
	assert_bool(_sees(FRENCH_ID, far)).is_true()
	assert_str(_simulation.submit(PIRATE_ID, LightSystem.turn_off_order(port.id))).contains(
		"pas à vous"
	)
	assert_str(_simulation.submit(
		PIRATE_ID, LightSystem.turn_off_order(_port(PIRATE_ID).id)
	)).contains("pas de phare")
	_turn(FRENCH_ID, false)
	assert_bool(_sees(FRENCH_ID, far)).is_false()
	_turn(FRENCH_ID, true)
	assert_bool(_sees(FRENCH_ID, far)).is_true()


func test_turned_off_at_dusk_it_burns_nothing() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	port.stockpile[Goods.WHALE_OIL] = 2
	_turn(FRENCH_ID, false)
	_go_to(_dusk())
	_go_to(_midnight())
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(2)
	assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 100))).is_false()
	assert_array(Array(Lighthouse.shining(port))).is_empty()
	assert_array(_events(FRENCH_ID)).is_empty()


func test_lit_again_twice_the_same_night_it_burns_one_oil() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	port.stockpile[Goods.WHALE_OIL] = 3
	_turn(FRENCH_ID, false)
	_go_to(_midnight())
	for _time: int in 2:
		_turn(FRENCH_ID, true)
		assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(2)
		assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 399))).is_true()
		_turn(FRENCH_ID, false)
	_turn(FRENCH_ID, true)
	_go_to(0.0)
	_go_to(_midnight())
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(1)


func test_without_oil_turning_it_on_tells_its_owner() -> void:
	_lighthouse(FRENCH_ID)
	_turn(FRENCH_ID, false)
	_go_to(_midnight())
	assert_array(_events(FRENCH_ID)).is_empty()
	_turn(FRENCH_ID, true)
	assert_int(_events(FRENCH_ID).size()).is_equal(1)


func test_a_new_lighthouse_is_lit() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	_turn(FRENCH_ID, false)
	port.remove_building(0)
	_simulation.advance(0.1)
	_lighthouse(FRENCH_ID)
	_simulation.advance(0.1)
	assert_bool(_sees(FRENCH_ID, PLACE + Vector2(0, 399))).is_true()


func test_only_its_owner_knows_it_was_turned_off() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	_turn(FRENCH_ID, false)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var seen: Port = PlayerView.from_dict(
			_simulation.view_for(player_id).to_dict()
		).ports[port.id]
		assert_bool(seen.is_light_out).is_true()
		assert_bool(seen.is_light_turned_off).is_equal(player_id == FRENCH_ID)


func test_a_pirate_port_with_a_light_keeps_three_oils() -> void:
	var port: Port = _port(PIRATE_ID)
	_unload(PIRATE_ID, 2)
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_int(_state.players[PIRATE_ID].score).is_equal(2 * _balance.smuggled_oil_points)
	port.add_building(Building.WRECKERS_LIGHT, port.position + PLACE)
	_unload(PIRATE_ID, 4)
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(3)
	assert_int(_state.players[PIRATE_ID].score).is_equal(3 * _balance.smuggled_oil_points)


func test_a_lost_lighthouse_stops_lighting_at_once() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	var far: Vector2 = PLACE + Vector2(0, 390)
	assert_bool(_sees(FRENCH_ID, far)).is_true()
	_state.transfer_port(port, PIRATE_ID)
	assert_bool(_sees(FRENCH_ID, far)).is_false()
	assert_bool(_sees(PIRATE_ID, far)).is_true()
	port.remove_building(0)
	assert_bool(_sees(PIRATE_ID, far)).is_false()


func test_everyone_knows_which_lights_shine() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	port.stockpile[Goods.WHALE_OIL] = 1
	_go_to(_midnight())
	var seen: Port = PlayerView.from_dict(
		_simulation.view_for(PIRATE_ID).to_dict()
	).ports[port.id]
	assert_array(Array(Lighthouse.shining(seen))).is_equal([PLACE])
	assert_int(seen.stock_of(Goods.WHALE_OIL)).is_equal(0)


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _lighthouse(player_id: int) -> Port:
	var port: Port = _port(player_id)
	port.add_building(Building.LIGHTHOUSE, port.position + PLACE)
	return port


func _build(player_id: int, building: int, place: Vector2) -> String:
	return _simulation.submit(player_id, BuildingSystem.build_order(
		_port(player_id).id, building, _port(player_id).position + place
	))


func _turn(player_id: int, is_on: bool) -> void:
	var port_id: int = _port(player_id).id
	assert_str(_simulation.submit(player_id, (
		LightSystem.turn_on_order(port_id) if is_on else LightSystem.turn_off_order(port_id)
	))).is_empty()
	_simulation.advance(0.1)


func _unload(player_id: int, count: int) -> void:
	var port: Port = _port(player_id)
	var ship: Ship = _state.add_ship(player_id, port.position + Vector2(20, 0), 0.0, ShipClass.WHALER)
	for _cargo: int in count:
		ship.hold.append(Goods.WHALE_OIL)
	_simulation.submit(player_id, ExchangeSystem.dock_order([ship.id], port.id))
	_simulation.advance(0.1)
	assert_str(_simulation.submit(
		player_id, ExchangeSystem.drop_order(ship.id, port.id, Goods.NONE)
	)).is_empty()
	_simulation.advance(0.2)
	assert_array(ship.hold).is_empty()


func _go_to(time: float) -> void:
	_state.time = time
	_simulation.advance(0.1)


func _sees(player_id: int, place: Vector2) -> bool:
	return FogOfWar.sees(_state, player_id, place)


func _events(player_id: int) -> Array[MatchEvent]:
	return _simulation.take_events(player_id).filter(
		func(event: MatchEvent) -> bool: return event.type == LightSystem.WENT_OUT
	)


func _dusk() -> float:
	return _balance.day_duration + 1.0


func _midnight() -> float:
	return _balance.day_duration + _balance.twilight_duration + _balance.night_duration / 2.0

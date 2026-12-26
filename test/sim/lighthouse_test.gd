extends GdUnitTestSuite
## Phare et feu de port : leur vue, et l'huile qu'ils brûlent. Le joueur 1 est français, le
## 2 pirate. Leurs ports sont trop loin pour se voir.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PORTS: Array[Vector2] = [Vector2.ZERO, Vector2(5000, 0)]
const PLACE: Vector2 = Vector2(0, 60)
const PLENTY: int = 20

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_balance.quest_first_wait = INF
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
	assert_str(_build(FRENCH_ID, Building.DISTILLERY, PLACE)).contains("trop loin")
	assert_str(_build(FRENCH_ID, Building.LIGHTHOUSE, Vector2(0, 85))).contains("trop loin")
	assert_str(_build(FRENCH_ID, Building.WRECKERS_LIGHT, PLACE)).contains("autre camp")
	assert_str(_build(PIRATE_ID, Building.LIGHTHOUSE, PLACE)).contains("autre camp")
	assert_str(_build(FRENCH_ID, Building.LIGHTHOUSE, PLACE)).is_empty()
	_simulation.advance(_balance.building_time + 60.0)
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
	assert_dict(told[0].data).is_equal({"lighthouse": true, "harbour_light": false})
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


func test_the_harbour_light_is_an_upgrade_of_a_grown_port() -> void:
	var port: Port = _port(FRENCH_ID)
	port.level = 2
	assert_str(_build_harbour_light(FRENCH_ID)).contains("niveau 3")
	port.level = 3
	assert_str(_build_harbour_light(FRENCH_ID)).is_empty()
	assert_int(port.stock_of(Goods.STONE)).is_equal(PLENTY - 2)
	assert_int(port.stock_of(Goods.WOOD)).is_equal(PLENTY - 1)
	_simulation.advance(_balance.building_time + 1.0)
	assert_bool(port.has_harbour_light).is_true()
	assert_array(port.buildings).is_empty()
	assert_int(port.level).is_equal(3)
	assert_str(_build_harbour_light(FRENCH_ID)).contains("déjà")


func test_a_harbour_light_keeps_the_day_sight_of_its_port() -> void:
	var port: Port = _port(FRENCH_ID)
	var edge := Vector2(_balance.port_vision - 1.0, 0)
	port.has_harbour_light = true
	port.stockpile[Goods.WHALE_OIL] = 1
	_go_to(_midnight())
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_bool(_sees(FRENCH_ID, edge)).is_true()
	_go_to(0.0)
	_go_to(_midnight())
	assert_bool(_sees(FRENCH_ID, edge)).is_false()
	assert_bool(_sees(FRENCH_ID, edge * 0.5)).is_true()
	assert_dict(_events(FRENCH_ID)[0].data).is_equal({"lighthouse": false, "harbour_light": true})


func test_each_light_works_without_the_other() -> void:
	var port: Port = _lighthouse(FRENCH_ID)
	port.has_harbour_light = true
	port.stockpile[Goods.WHALE_OIL] = 1
	_go_to(_midnight())
	assert_bool(port.is_light_out).is_false()
	assert_bool(port.is_harbour_light_out).is_true()
	_go_to(0.0)
	port.stockpile[Goods.WHALE_OIL] = 2
	_go_to(_midnight())
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_bool(port.is_harbour_light_out).is_false()


func test_a_pirate_port_with_a_light_keeps_three_oils() -> void:
	var port: Port = _port(PIRATE_ID)
	_unload(PIRATE_ID, 2)
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_int(_state.players[PIRATE_ID].score).is_equal(2 * _balance.smuggled_oil_points)
	port.has_harbour_light = true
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
	port.has_harbour_light = true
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
		_settlers(player_id), building, _port(player_id).position + place
	))


func _build_harbour_light(player_id: int) -> String:
	return _simulation.submit(player_id, LightSystem.harbour_light_order(_settlers(player_id)))


func _settlers(player_id: int) -> int:
	return _state.settlers_of(_port(player_id))[0].id


func _unload(player_id: int, count: int) -> void:
	var port: Port = _port(player_id)
	var ship: Ship = _state.add_ship(player_id, port.position + Vector2(20, 0), 0.0, ShipClass.WHALER)
	for _cargo: int in count:
		ship.hold.append(Goods.WHALE_OIL)
	assert_str(_simulation.submit(
		player_id, OilUnloadingSystem.unload_order([ship.id], port.id)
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

extends GdUnitTestSuite
## Les gisements sont sauvages : un port bâtit une exploitation, qui travaille ensuite seule.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PIRATE_PORT: Vector2 = Vector2(600, 0)
const FIELD: Vector2 = Vector2(0, 40)
const MINE: Vector2 = Vector2(45, 0)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.starting_stockpile = 0
	_create()


func test_nothing_is_built_at_the_start_and_nothing_comes_in() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		assert_array(_port(player_id).opened).is_empty()
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(0)


func test_no_deposit_of_the_real_map_is_ready() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [map.start_positions[0], map.start_positions[2]],
		1000, map, [map.start_ports[0], map.start_ports[2]]
	))
	for port: Port in simulation._state.ports.values():
		assert_array(port.opened).is_empty()
		assert_int(port.stock_of(Goods.WOOD)).is_greater_equal(
			_balance.opening_cost[Goods.WOOD]
		)


func test_the_port_builds_the_field_then_it_works_alone() -> void:
	assert_str(_open(FRENCH_ID, Goods.FOOD)).is_empty()
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(
		_balance.starting_wood - _balance.opening_cost[Goods.WOOD]
	)
	_simulation.advance(_balance.opening_time - 2.0)
	var site: Worksite = _simulation.view_for(FRENCH_ID).worksites_of(_port(FRENCH_ID).id)[0]
	assert_bool(site.is_working).is_true()
	assert_vector(site.place).is_equal(FIELD)
	assert_array(_port(FRENCH_ID).opened).is_empty()
	TestMaps.finish_works(_simulation)
	assert_array(_port(FRENCH_ID).opened).contains_exactly([Goods.FOOD])
	_simulation.advance(_balance.harvest_time)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(1)


## L'angle suit la maison, et tous les joueurs voient le même.
func test_the_house_keeps_the_turn_its_owner_chose() -> void:
	var port_id: int = _port(FRENCH_ID).id
	for wrong: String in ["4", "-1", "nord"]:
		var order: Order = OpeningSystem.open_order(port_id, Goods.FOOD)
		order.text = wrong
		assert_str(_simulation.submit(FRENCH_ID, order)).contains("angle")
	assert_str(_simulation.submit(
		FRENCH_ID, OpeningSystem.open_order(port_id, Goods.FOOD, 3)
	)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_port(FRENCH_ID).opened_turns[Goods.FOOD]).is_equal(3)
	assert_int(Port.from_dict(_state_port(FRENCH_ID).to_dict(false)).opened_turns[Goods.FOOD]).is_equal(3)


func test_only_a_wild_deposit_in_reach_can_be_opened() -> void:
	_state_port(FRENCH_ID).stockpile[Goods.WOOD] = 9
	assert_str(_open(FRENCH_ID, Goods.FURS)).contains("pas de gisement")
	assert_str(_open(FRENCH_ID, Goods.WOOD)).contains("arbres")
	assert_str(_open(FRENCH_ID, Goods.RUM)).contains("se fabrique")
	assert_str(_open(PIRATE_ID, Goods.GOLD)).contains("pirates")
	assert_str(_simulation.submit(
		PIRATE_ID, OpeningSystem.open_order(_port(FRENCH_ID).id, Goods.FOOD)
	)).contains("pas à vous")
	assert_str(_open(FRENCH_ID, Goods.FOOD)).is_empty()
	var order: Order = OpeningSystem.open_order(_port(FRENCH_ID).id, Goods.FOOD)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("déjà en chantier")
	TestMaps.finish_works(_simulation)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("l'a déjà")
	assert_int(_state_port(FRENCH_ID).stock_of(Goods.WOOD)).is_greater_equal(7)


func test_without_wood_the_order_says_what_is_missing() -> void:
	_state_port(FRENCH_ID).stockpile.clear()
	assert_str(_open(FRENCH_ID, Goods.GOLD)).contains("2 bois")
	assert_dict(_simulation.view_for(FRENCH_ID).worksites).is_empty()


func test_a_port_opens_several_deposits_at_once() -> void:
	_state_port(FRENCH_ID).stockpile[Goods.WOOD] = 9
	assert_str(_open(FRENCH_ID, Goods.FOOD)).is_empty()
	assert_str(_open(FRENCH_ID, Goods.GOLD)).is_empty()
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(5)
	TestMaps.finish_works(_simulation)
	assert_array(_port(FRENCH_ID).opened).contains_exactly_in_any_order([Goods.FOOD, Goods.GOLD])


func test_everyone_sees_what_is_built_but_not_the_orders() -> void:
	_open(FRENCH_ID, Goods.FOOD)
	TestMaps.finish_works(_simulation)
	var port_id: int = _port(FRENCH_ID).id
	var seen: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	assert_array(seen.ports[port_id].opened).contains_exactly([Goods.FOOD])
	assert_array(seen.ports[port_id].harvestable).is_empty()


func test_a_trial_match_starts_wild_too_with_shorter_works() -> void:
	_balance = Balance.trial()
	_create()
	assert_array(_port(FRENCH_ID).opened).is_empty()
	assert_float(_balance.opening_time).is_equal(Balance.new().opening_time / Balance.TRIAL_SPEED)
	assert_str(_open(FRENCH_ID, Goods.GOLD)).is_empty()


func _create() -> void:
	var map := SeaMap.open_sea()
	for port: Vector2 in [Vector2.ZERO, PIRATE_PORT]:
		map.deposits.append(Deposit.create(Goods.FOOD, port + FIELD))
		map.deposits.append(Deposit.create(Goods.GOLD, port + MINE))
		TestMaps.plant(map, port + Vector2(0, -40))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 200), Vector2(600, 200)],
		_balance.target_score, map, [Vector2.ZERO, PIRATE_PORT]
	), _balance)


func _open(player_id: int, goods: int) -> String:
	return _simulation.submit(player_id, OpeningSystem.open_order(_port(player_id).id, goods))


func _port(player_id: int) -> Port:
	return _simulation.view_for(player_id).own_ports()[0]


func _state_port(player_id: int) -> Port:
	return _simulation._state.ports[_port(player_id).id]



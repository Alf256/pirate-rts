extends GdUnitTestSuite
## Prix des navires, payé avec le stock de tous les ports du joueur.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(60, 0), Vector2(900, 0)],
			_balance.target_score,
			SeaMap.open_sea(),
			[Vector2.ZERO, Vector2(900, 60)]
		),
		_balance
	)


func test_building_is_refused_and_names_what_is_missing() -> void:
	var refusal: String = _build(FRENCH_ID)
	assert_str(refusal).contains("bois").contains("rhum")
	_give(FRENCH_ID, 0, Goods.WOOD, _balance.ship_cost[Goods.WOOD])
	refusal = _build(FRENCH_ID)
	assert_str(refusal).contains("1 rhum").not_contains("bois")
	assert_bool(_ports(FRENCH_ID)[0].is_building()).is_false()
	assert_int(_stock(FRENCH_ID, Goods.WOOD)).is_equal(_balance.ship_cost[Goods.WOOD])


func test_the_price_comes_from_every_port_and_the_building_one_pays_first() -> void:
	_simulation._state.add_port(FRENCH_ID, Vector2(200, 0))
	_give(FRENCH_ID, 0, Goods.WOOD, 1)
	_give(FRENCH_ID, 1, Goods.WOOD, 3)
	_give(FRENCH_ID, 1, Goods.RUM, 1)
	assert_str(_build(FRENCH_ID)).is_empty()
	assert_int(_ports(FRENCH_ID)[0].stock_of(Goods.WOOD)).is_equal(0)
	assert_int(_ports(FRENCH_ID)[1].stock_of(Goods.WOOD)).is_equal(2)
	assert_int(_ports(FRENCH_ID)[1].stock_of(Goods.RUM)).is_equal(0)


func test_cancelling_gives_everything_back_to_the_ports_that_paid() -> void:
	_simulation._state.add_port(FRENCH_ID, Vector2(200, 0))
	_give(FRENCH_ID, 0, Goods.WOOD, 1)
	_give(FRENCH_ID, 1, Goods.WOOD, 1)
	_give(FRENCH_ID, 1, Goods.RUM, 1)
	_build(FRENCH_ID)
	assert_int(_stock(FRENCH_ID, Goods.WOOD)).is_equal(0)
	_simulation.advance(5.0)
	_cancel(FRENCH_ID)
	assert_int(_ports(FRENCH_ID)[0].stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_ports(FRENCH_ID)[1].stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_ports(FRENCH_ID)[1].stock_of(Goods.RUM)).is_equal(1)


func test_a_finished_ship_is_paid_for_good() -> void:
	_give(FRENCH_ID, 0, Goods.WOOD, 2)
	_give(FRENCH_ID, 0, Goods.RUM, 1)
	_build(FRENCH_ID)
	_simulation.advance(_balance.ship_build_time + 1.0)
	assert_int(_simulation.view_for(FRENCH_ID).own_ships().size()).is_equal(2)
	assert_str(_cancel(FRENCH_ID)).is_not_empty()
	assert_int(_stock(FRENCH_ID, Goods.WOOD)).is_equal(0)


## Leurs colons ne récoltent que du bois : du rhum les bloquerait pour toujours.
func test_pirates_only_pay_what_they_can_harvest() -> void:
	assert_str(_build(PIRATE_ID)).contains("bois").not_contains("rhum")
	_give(PIRATE_ID, 0, Goods.WOOD, _balance.ship_cost[Goods.WOOD])
	assert_str(_build(PIRATE_ID)).is_empty()
	assert_int(_stock(PIRATE_ID, Goods.WOOD)).is_equal(0)


func test_nobody_pays_with_the_stock_of_another_player() -> void:
	_give(FRENCH_ID, 0, Goods.WOOD, 3)
	assert_str(_build(PIRATE_ID)).contains("bois")
	assert_int(_stock(FRENCH_ID, Goods.WOOD)).is_equal(3)


func test_the_rescue_ship_is_free() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var ship: Ship = _simulation.view_for(player_id).own_ships()[0]
		_simulation._state.ships[ship.id].hull = 0.0
	_simulation.advance(1.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var ships: Array[Ship] = _simulation.view_for(player_id).own_ships()
		assert_int(ships.size()).is_equal(1)
		assert_bool(ships[0].is_rescue).is_true()


func _build(player_id: int) -> String:
	return _simulation.submit(player_id, ConstructionSystem.build_order(_ports(player_id)[0].id))


func _cancel(player_id: int) -> String:
	return _simulation.submit(player_id, ConstructionSystem.cancel_order(_ports(player_id)[0].id))


func _give(player_id: int, port_index: int, goods: int, count: int) -> void:
	var port: Port = _simulation._state.ports[_ports(player_id)[port_index].id]
	for unit: int in count:
		port.add_goods(goods)


func _stock(player_id: int, goods: int) -> int:
	return Cost.available(_ports(player_id), goods)


func _ports(player_id: int) -> Array[Port]:
	return _simulation.view_for(player_id).own_ports()

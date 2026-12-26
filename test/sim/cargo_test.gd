extends GdUnitTestSuite
## Production des ports et chargement des navires.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

const FRENCH_PORT: Vector2 = Vector2.ZERO
const PIRATE_PORT: Vector2 = Vector2(840, 0)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.endless_day()
	_start([Goods.GOLD])


## Chaque port a ces ressources à portée.
func _start(goods: Array[int]) -> void:
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(60, 0), Vector2(900, 0)],
			_balance.target_score,
			TestMaps.open_sea_with(goods, [FRENCH_PORT, PIRATE_PORT]),
			[FRENCH_PORT, PIRATE_PORT]
		),
		_balance
	)
	TestMaps.open_everything(_simulation)


func test_each_player_starts_with_one_port_and_only_merchants_have_stock() -> void:
	assert_int(_simulation.view_for(FRENCH_ID).own_ports().size()).is_equal(1)
	assert_int(_simulation.view_for(PIRATE_ID).own_ports().size()).is_equal(1)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.starting_stockpile)
	assert_int(_stock(PIRATE_ID)).is_equal(0)


func test_merchant_port_produces_until_its_stock_is_full() -> void:
	# La première charrette n'a que l'aller à faire, puis il en arrive une par récolte.
	_wait_for_stock(_balance.starting_stockpile + 1)
	_simulation.advance(_balance.harvest_time - 1.0)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.starting_stockpile + 1)
	_simulation.advance(2.0)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.starting_stockpile + 2)
	_simulation.advance(_balance.harvest_time * _balance.max_stockpile)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.max_stockpile)


func test_a_cart_that_waited_brings_its_load_as_soon_as_there_is_room() -> void:
	_simulation.advance(_balance.harvest_time * (_balance.max_stockpile + 1))
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.max_stockpile)
	_order_load()
	_wait_for_cargo()
	_simulation.advance(Simulation.STEP)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.max_stockpile)
	# Puis elle repart de zéro.
	_port_in_state().take_goods(Goods.GOLD)
	_simulation.advance(_balance.harvest_time - 2.0)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.max_stockpile - 1)
	_simulation.advance(3.0)
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.max_stockpile)


func test_ship_loads_one_cargo_at_its_port() -> void:
	assert_str(_order_load()).is_empty()
	_simulation.advance(1.0)
	assert_bool(_ship_of(FRENCH_ID).has_cargo).is_false()
	_wait_for_cargo()
	assert_int(_stock(FRENCH_ID)).is_equal(_balance.starting_stockpile - 1)
	assert_int(_ship_of(FRENCH_ID).loading_port_id).is_equal(0)
	assert_str(_order_load()).is_not_empty()


func test_the_ship_takes_the_goods_it_was_sent_for() -> void:
	_start([Goods.GOLD, Goods.FURS])
	_simulation.advance(_balance.harvest_time)
	var port_id: int = _port_of(FRENCH_ID).id
	assert_str(_submit_load(FRENCH_ID, port_id, Goods.FURS)).is_empty()
	_wait_for_cargo()
	assert_int(_ship_of(FRENCH_ID).cargo).is_equal(Goods.FURS)
	assert_int(_stock(FRENCH_ID, Goods.FURS)).is_equal(0)
	assert_int(_stock(FRENCH_ID, Goods.GOLD)).is_equal(_balance.starting_stockpile + 1)


func test_goods_for_the_port_and_missing_goods_are_refused_with_a_reason() -> void:
	_start([Goods.WOOD, Goods.GOLD])
	_simulation.advance(_balance.harvest_time)
	var port_id: int = _port_of(FRENCH_ID).id
	assert_int(_stock(FRENCH_ID, Goods.WOOD)).is_greater_equal(1)
	for goods: int in [Goods.WOOD, Goods.STONE, Goods.FOOD, Goods.CLOTH, Goods.GUNPOWDER]:
		_simulation._state.ports[port_id].add_goods(goods)
		assert_str(_submit_load(FRENCH_ID, port_id, goods)).contains("ne s'exporte pas")
	assert_str(_submit_load(FRENCH_ID, port_id, Goods.RUM)).is_not_empty()
	assert_str(_submit_load(FRENCH_ID, port_id, Goods.NONE)).is_not_empty()
	assert_str(_submit_load(FRENCH_ID, port_id, 99)).is_not_empty()


func test_ship_waits_at_an_empty_port_for_the_next_cargo() -> void:
	_order_load()
	_wait_for_cargo()
	var second: Ship = _simulation._state.add_ship(FRENCH_ID, Vector2(0, 40))
	_simulation.submit(FRENCH_ID, LoadingSystem.load_order([second.id], _port_of(FRENCH_ID).id, Goods.GOLD))
	_simulation.advance(30.0)
	assert_bool(_simulation.view_for(FRENCH_ID).ships[second.id].has_cargo).is_false()
	_simulation.advance(_balance.harvest_time)
	assert_bool(_simulation.view_for(FRENCH_ID).ships[second.id].has_cargo).is_true()
	assert_int(_stock(FRENCH_ID)).is_equal(0)


func test_moving_next_to_the_port_does_not_load() -> void:
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(5, 0)))
	_simulation.advance(20.0)
	assert_bool(_ship_of(FRENCH_ID).has_cargo).is_false()


func test_a_new_order_cancels_loading() -> void:
	_order_load()
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(5, 0)))
	_simulation.advance(20.0)
	assert_bool(_ship_of(FRENCH_ID).has_cargo).is_false()


func test_only_a_merchant_can_load_and_only_at_its_own_port() -> void:
	var french_port: int = _port_of(FRENCH_ID).id
	var pirate_port: int = _port_of(PIRATE_ID).id
	assert_str(_submit_load(PIRATE_ID, french_port)).is_not_empty()
	assert_str(_submit_load(PIRATE_ID, pirate_port)).is_not_empty()
	assert_str(_submit_load(FRENCH_ID, pirate_port)).is_not_empty()
	assert_str(_submit_load(FRENCH_ID, 999)).is_not_empty()


func test_loaded_ship_is_slower() -> void:
	_order_load()
	_wait_for_cargo()
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(2000, 0)))
	_simulation.advance(10.0)
	var before: Vector2 = _ship_of(FRENCH_ID).position
	_simulation.advance(1.0)
	assert_float(before.distance_to(_ship_of(FRENCH_ID).position)).is_equal_approx(
		_balance.ship_speed * _balance.loaded_speed_factor, 0.01
	)


func test_view_sent_to_players_hides_enemy_stock() -> void:
	var port_id: int = _port_of(FRENCH_ID).id
	var own: PlayerView = PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict())
	var enemy: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	assert_int(own.ports[port_id].stock_of(Goods.GOLD)).is_equal(_balance.starting_stockpile)
	assert_vector(enemy.ports[port_id].position).is_equal(Vector2.ZERO)
	assert_int(enemy.ports[port_id].stock_of(Goods.GOLD)).is_equal(0)


func test_every_start_can_load_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for start: int in 2:
		_simulation = Simulation.new(
			MatchConfig.create(
				[Faction.FRENCH],
				[map.start_positions[start]],
				_balance.target_score,
				map,
				[map.start_ports[start]]
			),
			_balance
		)
		TestMaps.open_everything(_simulation)
		var goods: int = _port_of(FRENCH_ID).harvestable.filter(Goods.is_exportable)[0]
		assert_str(_submit_load(FRENCH_ID, _port_of(FRENCH_ID).id, goods)).is_empty()
		_simulation.advance(_balance.harvest_time)
		assert_int(_ship_of(FRENCH_ID).cargo).is_equal(goods)


func _order_load() -> String:
	return _submit_load(FRENCH_ID, _port_of(FRENCH_ID).id)


func _submit_load(player_id: int, port_id: int, goods: int = Goods.GOLD) -> String:
	return _simulation.submit(
		player_id, LoadingSystem.load_order([_ship_of(player_id).id], port_id, goods)
	)


func _wait_for_stock(stock: int) -> void:
	for step: int in ceili(_balance.harvest_time / Simulation.STEP):
		if _stock(FRENCH_ID) >= stock:
			return
		_simulation.advance(Simulation.STEP)


func _port_in_state() -> Port:
	return _simulation._state.ports[_port_of(FRENCH_ID).id]


func _stock(player_id: int, goods: int = Goods.GOLD) -> int:
	return _port_of(player_id).stock_of(goods)


func _wait_for_cargo() -> void:
	for _second: int in 30:
		if _ship_of(FRENCH_ID).has_cargo:
			return
		_simulation.advance(1.0)
	fail("Le navire n'a pas chargé")


func _ship_of(player_id: int) -> Ship:
	return _simulation.view_for(player_id).own_ships()[0]


func _port_of(player_id: int) -> Port:
	return _simulation.view_for(player_id).own_ports()[0]

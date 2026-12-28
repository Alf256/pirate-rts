extends GdUnitTestSuite
## Bâtiments construits par un port. Le port français est à l'origine.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const EVERYTHING: int = 40

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_arc = TAU  # Testé dans `port_defense_test.gd`.
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.starting_wood = 0
	_balance.sawmill_cost = {}  # Le bois gardé est testé dans sawmill_test.
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_create(Vector2(600, 0))


func test_the_port_builds_with_what_its_carts_bring() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.WOOD] = 2
	_simulation.advance(20.0)
	assert_str(_build(FRENCH_ID, Building.WAREHOUSE)).is_empty()
	var place: Vector2 = _site(FRENCH_ID).place
	_simulation.advance(_balance.building_time - 3.0)
	assert_bool(_port(FRENCH_ID).has_building(Building.WAREHOUSE)).is_false()
	TestMaps.finish_works(_simulation)
	assert_vector(_port(FRENCH_ID).building_places[0]).is_equal(place)
	assert_array(_sites(FRENCH_ID)).is_empty()


func test_the_price_is_paid_and_missing_goods_are_named() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile.clear()
	assert_str(_build(FRENCH_ID, Building.TOWER)).contains("pierres").contains("or")
	assert_array(_sites(FRENCH_ID)).is_empty()
	for building: int in _without_sawmill(Faction.FRENCH):
		_create(Vector2(600, 0))
		_simulation._state.players[FRENCH_ID].skills.assign([&"royal_arsenal", &"fur_house"])
		var cost: Dictionary[int, int] = _balance.building_cost(building)
		_simulation._state.ports[_port(FRENCH_ID).id].stockpile = cost.duplicate()
		assert_str(_build(FRENCH_ID, building)).is_empty()
		for goods: int in cost:
			assert_int(_port(FRENCH_ID).stock_of(goods)).is_equal(0)


func test_pirates_never_pay_what_can_be_exported() -> void:
	var stockpile: Dictionary[int, int] = {}
	for goods: int in Goods.ALL:
		stockpile[goods] = 0 if Goods.is_exportable(goods) else EVERYTHING
	_simulation._state.ports[_port(PIRATE_ID).id].stockpile = stockpile
	for building: int in _without_sawmill(Faction.PIRATE):
		var before: Dictionary[int, int] = _port(PIRATE_ID).stockpile.duplicate()
		assert_str(_build(PIRATE_ID, building)).is_empty()
		for goods: int in Goods.ALL:
			var price: int = _balance.building_cost(building).get(goods, 0)
			assert_int(_port(PIRATE_ID).stock_of(goods)).is_equal(
				before.get(goods, 0) - (0 if Goods.is_exportable(goods) else price)
			)
		TestMaps.finish_works(_simulation)
	assert_array(_port(PIRATE_ID).buildings).is_equal(_without_sawmill(Faction.PIRATE))


func test_a_second_copy_is_refused_but_another_building_starts_at_once() -> void:
	_build(FRENCH_ID, Building.TOWER)
	assert_str(_build(FRENCH_ID, Building.TOWER)).contains("en chantier")
	assert_str(_build(FRENCH_ID, Building.WAREHOUSE)).is_empty()
	assert_array(_sites(FRENCH_ID)).has_size(2)
	TestMaps.finish_works(_simulation)
	assert_str(_build(FRENCH_ID, Building.TOWER)).contains("a déjà ce bâtiment")
	assert_str(_simulation.submit(PIRATE_ID, BuildingSystem.build_order(
		_port(FRENCH_ID).id, Building.TOWER, _place(FRENCH_ID)
	))).contains("pas à vous")


func test_the_warehouse_enlarges_the_stock_once_finished() -> void:
	var before: int = _port(FRENCH_ID).stockpile_limit(_balance)
	_build(FRENCH_ID, Building.WAREHOUSE)
	assert_int(_port(FRENCH_ID).stockpile_limit(_balance)).is_equal(before)
	TestMaps.finish_works(_simulation)
	var port: Port = _port(FRENCH_ID)
	assert_int(port.stockpile_limit(_balance)).is_equal(
		_balance.stockpile_limit(port.level) + _balance.warehouse_stockpile[0]
	)
	_simulation._state.ports[port.id].stockpile = {}
	_simulation.advance(_balance.harvest_time * 12.0)
	port = _port(FRENCH_ID)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(port.stockpile_limit(_balance))


func test_the_shipyard_builds_ships_faster() -> void:
	_build(FRENCH_ID, Building.SHIPYARD)
	TestMaps.finish_works(_simulation)
	_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port(FRENCH_ID).id))
	assert_float(_balance.shipyard_build_time[0]).is_less(_balance.ship_build_time)
	assert_float(_port(FRENCH_ID).build_time_left).is_equal(_balance.shipyard_build_time[0])


func test_the_tower_has_a_cannon() -> void:
	_create(Vector2(25, 20))
	_simulation._state.ports[_port(FRENCH_ID).id].add_building(
		Building.TOWER, _place(FRENCH_ID)
	)
	_simulation.advance(Simulation.STEP)
	assert_float(_simulation.view_for(PIRATE_ID).ships[2].hull).is_equal(
		_balance.max_hull - _balance.port_cannon_damage
	)


func test_everyone_sees_the_site_but_only_its_owner_knows_the_price() -> void:
	_simulation._state.ships[2].position = Vector2(0, 80)
	_build(FRENCH_ID, Building.TOWER)
	var port_id: int = _port(FRENCH_ID).id
	_simulation.advance(1.0)
	assert_dict(_site(FRENCH_ID).price).is_equal(_balance.building_cost(Building.TOWER))
	var seen: Array[Worksite] = _view(PIRATE_ID).worksites_of(port_id)
	assert_array(seen).has_size(1)
	assert_int(seen[0].building).is_equal(Building.TOWER)
	assert_dict(seen[0].price).is_empty()
	assert_bool(_view(PIRATE_ID).ports[port_id].has_building(Building.TOWER)).is_false()
	TestMaps.finish_works(_simulation)
	assert_bool(_view(PIRATE_ID).ports[port_id].has_building(Building.TOWER)).is_true()


## Ils tombent dès le début des travaux, sans donner de bois.
func test_the_trees_at_the_place_fall_when_the_work_starts() -> void:
	var state: Match = _simulation._state
	var place: Vector2 = _place(FRENCH_ID)
	state.map.planted.append(place + Vector2(1, 1))
	state.map.planted.append(place + Vector2(_balance.building_radius + 4.0, 0))
	state.map._forest = null
	var wood: int = state.ports[_port(FRENCH_ID).id].stock_of(Goods.WOOD)
	assert_str(_build(FRENCH_ID, Building.TOWER)).is_empty()
	assert_int(state.felled.size()).is_equal(1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(
		wood - _balance.building_cost(Building.TOWER).get(Goods.WOOD, 0)
	)


func test_a_fort_clears_the_trees_all_around() -> void:
	var state: Match = _simulation._state
	var place: Vector2 = PortExtension.place_of(state.map, Vector2.ZERO, Building.FORT)
	for distance: float in [Balance.FORT_GLACIS - 1.0, Balance.FORT_GLACIS + 1.0]:
		state.map.planted.append(place - Vector2(distance, 0))
	state.map._forest = null
	assert_str(_build(FRENCH_ID, Building.FORT)).is_empty()
	assert_int(state.felled.size()).is_equal(1)


## Un chantier naval reste face à l'eau.
func test_the_chosen_angle_is_kept_and_seen_by_everyone() -> void:
	for building: int in [Building.TOWER, Building.SHIPYARD]:
		_create(Vector2(600, 0))
		var turn: int = 5 if building == Building.TOWER else 0
		var order: Order = BuildingSystem.build_order(
			_port(FRENCH_ID).id, building, _place(FRENCH_ID), Building.TURNS + 5
		)
		_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.GOLD] = 2
		# Comme par le réseau.
		assert_str(_simulation.submit(FRENCH_ID, Order.from_dict(order.to_dict()))).is_empty()
		assert_int(_site(FRENCH_ID).turn).is_equal(turn)
		TestMaps.finish_works(_simulation)
		var port_id: int = _port(FRENCH_ID).id
		for player_id: int in [FRENCH_ID, PIRATE_ID]:
			assert_array(_view(player_id).ports[port_id].building_turns).is_equal([turn])


func test_an_extension_has_only_one_place_next_to_the_port() -> void:
	for building: int in PortExtension.ALL:
		_create(Vector2(600, 0))
		assert_str(_build(FRENCH_ID, building)).is_empty()
		assert_vector(_site(FRENCH_ID).place).is_equal(PortExtension.place_of(
			_simulation._state.map, _port(FRENCH_ID).position, building
		))


func test_the_place_of_an_extension_stays_free() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.GOLD] = EVERYTHING
	for building: int in PortExtension.ALL:
		var port: Vector2 = _port(FRENCH_ID).position
		var place: Vector2 = PortExtension.place_of(_simulation._state.map, port, building)
		assert_str(_simulation.submit(FRENCH_ID, BuildingSystem.build_order(
			_port(FRENCH_ID).id, Building.TOWER, place + port.direction_to(place) * 4.0
		))).contains("agrandir le port")


func test_a_destroyed_building_leaves_the_angle_of_the_others() -> void:
	var port := Port.new()
	port.add_building(Building.TOWER, Vector2(0, 10), 3)
	port.add_building(Building.WAREHOUSE, Vector2(0, 20), 7)
	port.remove_building(0)
	assert_array(port.building_turns).is_equal([7])


## Une scierie demande des arbres : voir sawmill_test.
func _without_sawmill(faction: int) -> Array[int]:
	return Building.of_faction(faction).filter(
		func(building: int) -> bool: return not Building.is_exploitation(building)
	)


func _create(pirate_ship: Vector2, goods: Array[int] = [Goods.GOLD]) -> void:
	var ports: Array[Vector2] = [Vector2.ZERO, Vector2(1000, 0)]
	var map: SeaMap = TestMaps.open_sea_with(goods, ports)
	# Loin des places où l'on bâtit.
	for deposit: Deposit in map.deposits:
		deposit.position += Vector2(0, -50)
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(-600, 0), pirate_ship],
			_balance.target_score,
			map,
			ports
		),
		_balance
	)
	for owned: int in Goods.ALL:
		if owned != Goods.GOLD:
			_simulation._state.ports[_port(FRENCH_ID).id].stockpile[owned] = EVERYTHING
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.GOLD] = 0
	TestMaps.open_everything(_simulation)
	_balance.starting_stockpile = 0


func _build(player_id: int, building: int) -> String:
	var port: Port = _simulation._state.ports[_port(player_id).id]
	# De l'or pour payer, sans remplir le stock.
	var cost: Dictionary[int, int] = _balance.building_cost(building)
	var is_rich: bool = port.stock_of(Goods.WOOD) == EVERYTHING
	if player_id == FRENCH_ID and is_rich and cost.has(Goods.GOLD):
		port.stockpile[Goods.GOLD] = cost[Goods.GOLD]
	return _simulation.submit(
		player_id, BuildingSystem.build_order(_port(player_id).id, building, _place(player_id))
	)


## Une place par bâtiment et par chantier de ce port.
func _place(player_id: int) -> Vector2:
	var port: Port = _port(player_id)
	return TestMaps.building_place(
		port.position, port.taken_places(_sites(player_id)).size()
	)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _view(player_id).own_ports()[0]


func _sites(player_id: int) -> Array[Worksite]:
	return _view(player_id).worksites_of(_port(player_id).id)


func _site(player_id: int) -> Worksite:
	return _sites(player_id)[0]

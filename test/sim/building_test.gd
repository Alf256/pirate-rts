extends GdUnitTestSuite
## Bâtiments construits par les colons. Le port français est à l'origine.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const EVERYTHING: int = 40

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.starting_wood = 0
	_balance.sawmill_cost = {}  # Le bois gardé est testé dans sawmill_test.
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_create(Vector2(600, 0))


func test_settlers_finish_their_trip_then_build_without_harvesting() -> void:
	_create(Vector2(600, 0), [Goods.WOOD])
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.WOOD] = 2
	_simulation.advance(20.0)
	assert_bool(_unit(FRENCH_ID).is_working).is_true()
	assert_str(_build(FRENCH_ID, Building.WAREHOUSE)).is_empty()
	var trip: float = _unit(FRENCH_ID).time_left
	assert_float(trip).is_greater(0.0)
	_simulation.advance(trip + 1.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(1)
	assert_bool(_unit(FRENCH_ID).is_travelling()).is_false()
	var place: Vector2 = _unit(FRENCH_ID).building_place
	_simulation.advance(_balance.building_time - 3.0)
	assert_bool(_unit(FRENCH_ID).is_working).is_true()
	assert_float(_unit(FRENCH_ID).position.distance_to(place)).is_less(_balance.building_radius + 0.1)
	assert_bool(_unit(FRENCH_ID).is_travelling()).is_false()
	assert_bool(_port(FRENCH_ID).has_building(Building.WAREHOUSE)).is_false()
	_simulation.advance(_walk_time() + 3.0)
	assert_vector(_port(FRENCH_ID).building_places[0]).is_equal(place)
	assert_bool(_port(FRENCH_ID).has_building(Building.WAREHOUSE)).is_true()
	assert_bool(_unit(FRENCH_ID).is_building()).is_false()
	assert_bool(_unit(FRENCH_ID).is_travelling()).is_true()


func test_the_price_is_paid_and_missing_goods_are_named() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile.clear()
	assert_str(_build(FRENCH_ID, Building.TOWER)).contains("pierres").contains("or")
	assert_bool(_unit(FRENCH_ID).is_building()).is_false()
	for building: int in _without_sawmill(Faction.FRENCH):
		_create(Vector2(600, 0))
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
		_finish(PIRATE_ID)
	assert_array(_port(PIRATE_ID).buildings).is_equal(_without_sawmill(Faction.PIRATE))


func test_a_second_copy_or_a_busy_unit_is_refused() -> void:
	_build(FRENCH_ID, Building.TOWER)
	assert_str(_build(FRENCH_ID, Building.WAREHOUSE)).contains("déjà")
	var second: Settlers = _simulation._state.add_settlers(
		_simulation._state.ports[_port(FRENCH_ID).id]
	)
	var order: Order = BuildingSystem.build_order(second.id, Building.TOWER, _place(FRENCH_ID))
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("en chantier")
	_finish(FRENCH_ID)
	assert_str(_build(FRENCH_ID, Building.TOWER)).contains("a déjà ce bâtiment")
	assert_str(_simulation.submit(PIRATE_ID, order)).contains("pas à vous")


func test_the_warehouse_enlarges_the_stock_once_finished() -> void:
	var before: int = _port(FRENCH_ID).stockpile_limit(_balance)
	_build(FRENCH_ID, Building.WAREHOUSE)
	assert_int(_port(FRENCH_ID).stockpile_limit(_balance)).is_equal(before)
	_finish(FRENCH_ID)
	var port: Port = _port(FRENCH_ID)
	assert_int(port.stockpile_limit(_balance)).is_equal(
		_balance.stockpile_limit(port.level) + _balance.warehouse_stockpile[0]
	)
	_simulation._state.ports[port.id].stockpile = {}
	_simulation.advance(_balance.harvest_time * 12.0)
	port = _port(FRENCH_ID)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(port.stockpile_limit(_balance))


func test_a_house_lodges_one_more_unit_as_soon_as_it_is_finished() -> void:
	assert_int(_units(FRENCH_ID).size()).is_equal(1)
	_build(FRENCH_ID, Building.HOUSE)
	_simulation.advance(_unit(FRENCH_ID).time_left + _balance.building_time - 1.0)
	assert_int(_units(FRENCH_ID).size()).is_equal(1)
	_simulation.advance(_walk_time() + 2.0)
	assert_int(_units(FRENCH_ID).size()).is_equal(2)


func test_a_port_has_two_houses_at_most() -> void:
	var state_port: Port = _simulation._state.ports[_port(FRENCH_ID).id]
	state_port.level = 3
	_simulation.advance(1.0)
	var units: Array[Settlers] = _units(FRENCH_ID)
	assert_int(units.size()).is_equal(3)
	for unit: Settlers in units.slice(0, 2):
		assert_str(_simulation.submit(
			FRENCH_ID, BuildingSystem.build_order(unit.id, Building.HOUSE, _place(FRENCH_ID))
		)).is_empty()
	var third: Order = BuildingSystem.build_order(units[2].id, Building.HOUSE, _place(FRENCH_ID))
	assert_str(_simulation.submit(FRENCH_ID, third)).contains("en chantier")
	_simulation.advance(_balance.harvest_time + _balance.building_time + _walk_time())
	assert_str(_simulation.submit(FRENCH_ID, third)).contains("2 maisons")
	assert_int(_units(FRENCH_ID).size()).is_equal(5)


func test_the_shipyard_builds_ships_faster() -> void:
	_build(FRENCH_ID, Building.SHIPYARD)
	_finish(FRENCH_ID)
	_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port(FRENCH_ID).id))
	assert_float(_balance.shipyard_build_time[0]).is_less(_balance.ship_build_time)
	assert_float(_port(FRENCH_ID).build_time_left).is_equal(_balance.shipyard_build_time[0])


func test_the_tower_adds_a_cannon() -> void:
	_create(Vector2(_balance.port_cannon_range - 5.0, 0))
	_simulation._state.ports[_port(FRENCH_ID).id].add_building(
		Building.TOWER, _place(FRENCH_ID)
	)
	_simulation.advance(Simulation.STEP)
	assert_float(_simulation.view_for(PIRATE_ID).ships[2].hull).is_equal(
		_balance.max_hull - 2.0 * _balance.port_cannon_damage
	)


func test_everyone_sees_a_building_but_only_its_owner_sees_the_work() -> void:
	_build(FRENCH_ID, Building.TOWER)
	var port_id: int = _port(FRENCH_ID).id
	var unit_id: int = _unit(FRENCH_ID).id
	_simulation.advance(1.0)
	var seen: PlayerView = _view(PIRATE_ID)
	assert_bool(seen.ports[port_id].has_building(Building.TOWER)).is_false()
	if seen.settlers.has(unit_id):
		assert_bool(seen.settlers[unit_id].is_building()).is_false()
	_finish(FRENCH_ID)
	assert_bool(_view(PIRATE_ID).ports[port_id].has_building(Building.TOWER)).is_true()


## Un chantier naval reste face à l'eau.
func test_the_chosen_angle_is_kept_and_seen_by_everyone() -> void:
	for building: int in [Building.TOWER, Building.SHIPYARD]:
		_create(Vector2(600, 0))
		var turn: int = 5 if building == Building.TOWER else 0
		var order: Order = BuildingSystem.build_order(
			_unit(FRENCH_ID).id, building, _place(FRENCH_ID), Building.TURNS + 5
		)
		_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.GOLD] = 2
		# Comme par le réseau.
		assert_str(_simulation.submit(FRENCH_ID, Order.from_dict(order.to_dict()))).is_empty()
		assert_int(_unit(FRENCH_ID).building_turn).is_equal(turn)
		_finish(FRENCH_ID)
		var port_id: int = _port(FRENCH_ID).id
		for player_id: int in [FRENCH_ID, PIRATE_ID]:
			assert_array(_view(player_id).ports[port_id].building_turns).is_equal([turn])


func test_an_extension_has_only_one_place_next_to_the_port() -> void:
	for building: int in PortExtension.SIDES:
		_create(Vector2(600, 0))
		assert_str(_build(FRENCH_ID, building)).is_empty()
		assert_vector(_unit(FRENCH_ID).building_place).is_equal(PortExtension.place_of(
			_simulation._state.map, _port(FRENCH_ID).position, building
		))


func test_the_place_of_an_extension_stays_free() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile[Goods.GOLD] = EVERYTHING
	for building: int in PortExtension.SIDES:
		var place: Vector2 = PortExtension.place_of(
			_simulation._state.map, _port(FRENCH_ID).position, building
		)
		assert_str(_simulation.submit(FRENCH_ID, BuildingSystem.build_order(
			_unit(FRENCH_ID).id, Building.TOWER, place + Vector2(3, 3)
		))).contains("agrandir le port")


func test_a_destroyed_building_leaves_the_angle_of_the_others() -> void:
	var port := Port.new()
	port.add_building(Building.TOWER, Vector2(0, 10), 3)
	port.add_building(Building.HOUSE, Vector2(0, 20), 7)
	port.remove_building(0)
	assert_array(port.building_turns).is_equal([7])


## Une scierie demande des arbres : voir sawmill_test.
func _without_sawmill(faction: int) -> Array[int]:
	return Building.of_faction(faction).filter(
		func(building: int) -> bool: return not Building.is_exploitation(building)
	)


func _create(pirate_ship: Vector2, goods: Array[int] = [Goods.GOLD]) -> void:
	var ports: Array[Vector2] = [Vector2.ZERO, Vector2(1000, 0)]
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(-600, 0), pirate_ship],
			_balance.target_score,
			TestMaps.open_sea_with(goods, ports),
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
	# De l'or pour payer, sans remplir le stock que les colons alimentent.
	var cost: Dictionary[int, int] = _balance.building_cost(building)
	var is_rich: bool = port.stock_of(Goods.WOOD) == EVERYTHING
	if player_id == FRENCH_ID and is_rich and cost.has(Goods.GOLD):
		port.stockpile[Goods.GOLD] = cost[Goods.GOLD]
	return _simulation.submit(
		player_id, BuildingSystem.build_order(_unit(player_id).id, building, _place(player_id))
	)


## Une place par bâtiment et par chantier de ce port.
func _place(player_id: int) -> Vector2:
	var port: Port = _port(player_id)
	return TestMaps.building_place(
		port.position, port.taken_places(_units(player_id)).size()
	)


## Temps maximum pour aller à pied jusqu'au chantier.
func _walk_time() -> float:
	return _balance.building_range / _balance.settlers_speed


## Avance jusqu'à la fin du chantier, trajet en cours compris.
func _finish(player_id: int) -> void:
	_simulation.advance(_unit(player_id).time_left + _walk_time() + _balance.building_time + 1.0)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _view(player_id).own_ports()[0]


func _units(player_id: int) -> Array[Settlers]:
	return _view(player_id).settlers_of(_port(player_id).id)


func _unit(player_id: int) -> Settlers:
	return _units(player_id)[0]

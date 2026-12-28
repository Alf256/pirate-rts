extends GdUnitTestSuite
## Casernes : sans elle, pas de soldats, et chaque camp a sa petite fonction. Le joueur 1
## est français, le 2 espagnol, le 3 pirate.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const PLACE: Vector2 = Vector2(15, -15)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.port_cannon_arc = TAU  # Testé dans `port_defense_test.gd`.
	_balance.cart_speed = 1000.0  # Leur trajet est testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		FACTIONS, [Vector2(0, -300), Vector2(600, -300), Vector2(-600, -300)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(600, 0), Vector2(-600, 0)]
	), _balance)
	_state = _simulation._state
	for port: Port in _state.ports.values():
		_fill(port)


func test_each_side_builds_its_own_barracks_once_then_recruits() -> void:
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		var port: Port = _port(player_id)
		assert_str(_recruit(player_id)).is_equal(Barracks.advice(_balance, player_id))
		if player_id != PIRATE_ID:
			assert_str(_build(player_id, Building.TAVERN)).contains("Un autre camp")
		assert_str(_build(player_id, _own(player_id))).is_empty()
		assert_int(port.stock_of(Goods.WOOD)).is_equal(20 - 3)
		assert_int(port.stock_of(Goods.STONE)).is_equal(20 - (2 if player_id == PIRATE_ID else 3))
	_simulation.advance(_balance.building_time + 30.0)
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		assert_array(_port(player_id).buildings).is_equal([_own(player_id)])
		assert_str(_build(player_id, _own(player_id))).contains("a déjà ce bâtiment")
		assert_str(_recruit(player_id)).is_empty()
		_simulation.advance(1.0)
		assert_float(_unit(player_id).position.distance_to(
			Barracks.place_of(_balance, _port(player_id))
		)).is_less(_balance.building_radius + SoldiersSystem.AIM_REACH)


func test_a_fort_adds_its_cannons_to_those_of_the_tower_until_it_falls() -> void:
	var port: Port = _port(PIRATE_ID)
	assert_int(port.cannons(_balance)).is_equal(0)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_give(PIRATE_ID, Building.FORT, level)
		assert_int(port.cannons(_balance)).is_equal(level)
	port.add_building(Building.TOWER, port.position + Vector2(20, 0))
	assert_int(port.cannons(_balance)).is_equal(Balance.MAX_LEVEL + 1)
	var target: Ship = _state.add_ship(FRENCH_ID, port.position + Vector2(15, 30))
	var hull: float = target.hull
	_simulation.advance(Simulation.STEP)
	assert_float(target.hull).is_equal_approx(
		hull - 6.0 * _balance.port_cannon_damage_at(port.level), 0.01
	)
	port.remove_building(0)
	assert_int(port.cannons(_balance)).is_equal(1)
	assert_str(_build(PIRATE_ID, Building.FORT)).is_empty()


func test_a_pirate_fort_does_not_recruit_and_a_tavern_does_not_need_it() -> void:
	_give(PIRATE_ID, Building.FORT, 5)
	assert_str(_recruit(PIRATE_ID)).contains("Bâtissez une taverne")
	_port(PIRATE_ID).add_building(Building.TAVERN, _port(PIRATE_ID).position + PLACE)
	assert_str(_recruit(PIRATE_ID)).is_empty()


func test_a_french_recruit_has_already_fought() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_give(FRENCH_ID, Building.FORT, level)
		assert_str(_recruit(FRENCH_ID)).is_empty()
		assert_int(_unit(FRENCH_ID).experience).is_equal(
			_balance.fort_recruit_experience[level - 1]
		)
		_state.soldiers.clear()
	assert_int(_balance.fort_recruit_experience[0]).is_equal(2)
	_give(SPANISH_ID, Building.FORT, 1)
	_recruit(SPANISH_ID)
	assert_int(_unit(SPANISH_ID).experience).is_equal(0)


func test_refills_arrive_twice_as_fast_at_a_spanish_fort() -> void:
	_give(FRENCH_ID, Building.FORT, 1)
	_give(SPANISH_ID, Building.FORT, 1)
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		_recruit(player_id)
		_unit(player_id).count = 1
		assert_str(_refill(player_id)).is_empty()
	_simulation.advance(_balance.soldiers_refill_time * 2.0 + 0.2)
	assert_int(_unit(FRENCH_ID).count).is_equal(3)
	assert_int(_unit(SPANISH_ID).count).is_equal(5)


## 2 % par niveau, épargnés d'une recrue à l'autre : au niveau 5, une cargaison sur dix.
func test_a_bakery_makes_recruits_cheaper() -> void:
	assert_array(_balance.bakery_soldier_discount).is_equal([2, 4, 6, 8, 10])
	_give(FRENCH_ID, Building.FORT, 1)
	var port: Port = _port(FRENCH_ID)
	port.bakery_level = 5
	var paid: int = 0
	for recruit: int in 10:
		var price: Dictionary[int, int] = Barracks.recruit_price(
			_balance, _state.players[FRENCH_ID], port
		)
		var before: Dictionary[int, int] = port.stockpile.duplicate()
		assert_str(_recruit(FRENCH_ID)).is_empty()
		for goods: int in price:
			assert_int(before[goods] - port.stock_of(goods)).is_equal(price[goods])
		paid += Cost.units(price)
		_state.soldiers.clear()
		_fill(port)
	assert_int(paid).is_equal(27)
	assert_int(port.soldier_savings).is_equal(0)
	port.soldier_savings = 60
	assert_int(_view(FRENCH_ID).ports[port.id].soldier_savings).is_equal(60)
	assert_int(_view(SPANISH_ID).ports[port.id].soldier_savings).is_equal(0)


func test_a_boarding_offers_the_next_recruit_of_a_tavern() -> void:
	_board()
	assert_int(_state.players[PIRATE_ID].free_recruits).is_equal(0)
	_give(PIRATE_ID, Building.TAVERN, 1)
	_board()
	_board()
	assert_int(_view(PIRATE_ID).players[PIRATE_ID].free_recruits).is_equal(1)
	assert_int(_view(FRENCH_ID).players[PIRATE_ID].free_recruits).is_equal(0)
	_port(PIRATE_ID).stockpile = {}
	assert_str(_recruit(PIRATE_ID)).is_empty()
	assert_str(_recruit(PIRATE_ID)).contains("Il manque")


func test_a_tavern_recruits_arms_refills_and_trains_the_special_unit() -> void:
	var port: Port = _port(PIRATE_ID)
	_give(PIRATE_ID, Building.TAVERN, 2)
	assert_str(_recruit(PIRATE_ID)).is_empty()
	var unit: Soldiers = _unit(PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, WeaponSystem.equip_order(unit.id, SoldiersWeapon.SABRE)
	)).is_empty()
	unit.count = 1
	unit.reload = 0.0  # Changer d'arme fait attendre, les renforts aussi.
	assert_str(_refill(PIRATE_ID)).is_empty()
	_simulation.advance(_balance.soldiers_refill_time + 0.2)
	assert_int(unit.count).is_equal(2)
	assert_bool(Barracks.trains_special(_balance, port)).is_true()
	assert_bool(Building.is_supplied(Building.TAVERN)).is_true()


func test_a_captured_fort_serves_the_units_of_its_new_side() -> void:
	var port: Port = _port(FRENCH_ID)
	_give(FRENCH_ID, Building.FORT, 1)
	_state.transfer_port(port, SPANISH_ID)
	assert_str(_build(SPANISH_ID, Building.FORT, port)).contains("a déjà ce bâtiment")
	assert_str(_simulation.submit(SPANISH_ID, SoldiersSystem.recruit_order(port.id))).is_empty()
	assert_int(_unit(SPANISH_ID).weapon).is_equal(SoldiersWeapon.ARQUEBUS)
	assert_int(_unit(SPANISH_ID).experience).is_equal(0)
	assert_float(Barracks.refill_time(_balance, port)).is_equal(_balance.soldiers_refill_time / 2.0)


func test_a_captured_port_recruits_only_where_its_new_side_does() -> void:
	var fort: Port = _port(FRENCH_ID)
	_give(FRENCH_ID, Building.FORT, 1)
	_state.transfer_port(fort, PIRATE_ID)
	assert_int(fort.cannons(_balance)).is_equal(1)
	assert_str(_simulation.submit(PIRATE_ID, SoldiersSystem.recruit_order(fort.id))) \
		.contains("Bâtissez une taverne")
	var tavern: Port = _port(PIRATE_ID)
	if tavern == fort:
		tavern = _state.ports_of(PIRATE_ID)[1]
	tavern.add_building(Building.TAVERN, tavern.position + PLACE)
	_state.transfer_port(tavern, SPANISH_ID)
	assert_str(_simulation.submit(SPANISH_ID, SoldiersSystem.recruit_order(tavern.id))) \
		.contains("Bâtissez un Fort")


func test_a_destroyed_barracks_stops_everything_but_a_paid_soldier_is_not_lost() -> void:
	var port: Port = _port(FRENCH_ID)
	_give(FRENCH_ID, Building.FORT, 1)
	_recruit(FRENCH_ID)
	var unit: Soldiers = _unit(FRENCH_ID)
	unit.count = 5
	_refill(FRENCH_ID)
	_simulation.advance(1.0)
	var food: int = port.stock_of(Goods.FOOD)
	port.remove_building(0)
	_simulation.advance(20.0)
	assert_int(unit.count).is_equal(5)
	assert_str(_recruit(FRENCH_ID)).contains("Bâtissez un Fort")
	assert_str(_refill(FRENCH_ID)).contains("Aucun de vos lieux de recrutement")
	# Rebâtie, elle envoie le soldat déjà payé.
	_give(FRENCH_ID, Building.FORT, 1)
	assert_str(_refill(FRENCH_ID)).is_empty()
	_simulation.advance(20.0)
	assert_int(unit.count).is_equal(6)
	assert_int(port.stock_of(Goods.FOOD)).is_equal(food)


func _own(player_id: int) -> int:
	return Building.BARRACKS[FACTIONS[player_id - 1]]


func _fill(port: Port) -> void:
	for goods: int in Goods.ALL:
		port.stockpile[goods] = 20


func _give(player_id: int, building: int, level: int) -> void:
	var port: Port = _port(player_id)
	while not port.buildings.is_empty():
		port.remove_building(0)
	port.add_building(building, port.position + PLACE)
	port.building_levels[0] = level


func _build(player_id: int, building: int, port: Port = _port(player_id)) -> String:
	return _simulation.submit(player_id, BuildingSystem.build_order(
		port.id, building, port.position + Vector2(PLACE.x, PLACE.y)
	))


func _recruit(player_id: int) -> String:
	return _simulation.submit(player_id, SoldiersSystem.recruit_order(_port(player_id).id))


func _refill(player_id: int) -> String:
	return _simulation.submit(player_id, LandCombatSystem.refill_order(_unit(player_id).id))


## Les pirates prennent un navire français.
func _board() -> void:
	var raider: Ship = _state.add_ship(PIRATE_ID, Vector2(300, 300))
	var target: Ship = _state.add_ship(FRENCH_ID, Vector2(305, 300))
	target.hull = 1.0
	assert_str(_simulation.submit(
		PIRATE_ID, BoardingSystem.board_order([raider.id], target.id)
	)).is_empty()
	_simulation.advance(_balance.boarding_time_of(raider) + 1.0)
	assert_int(target.owner_id if _state.ships.has(target.id) else PIRATE_ID).is_equal(PIRATE_ID)
	_state.ships.erase(raider.id)
	_state.ships.erase(target.id)


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _unit(player_id: int) -> Soldiers:
	for unit: Soldiers in _state.soldiers.values():
		if unit.owner_id == player_id:
			return unit
	return null


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

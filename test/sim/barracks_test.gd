extends GdUnitTestSuite
## Casernes : sans elle, pas de soldats, et chaque camp a sa petite fonction. Le joueur 1
## est français, le 2 espagnol, le 3 pirate.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const PLACE: Vector2 = Vector2(0, -15)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.porters_speed = 1000.0  # Leur trajet est testé à part.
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
		assert_str(_recruit(player_id)).is_equal("Ce port n'a pas de caserne")
		for building: int in Building.BARRACKS.values():
			if building != _own(player_id):
				assert_str(_build(player_id, building)).contains("Un autre camp")
		assert_str(_build(player_id, _own(player_id))).is_empty()
		assert_int(port.stock_of(Goods.WOOD)).is_equal(20 - 3)
		assert_int(port.stock_of(Goods.STONE)).is_equal(20 - 2)
	_simulation.advance(_balance.building_time + 30.0)
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		assert_array(_port(player_id).buildings).is_equal([_own(player_id)])
		assert_str(_build(player_id, _own(player_id))).contains("déjà une caserne")
		assert_str(_recruit(player_id)).is_empty()
		_simulation.advance(1.0)
		assert_float(_unit(player_id).position.distance_to(
			_port(player_id).position + PLACE
		)).is_less(_balance.building_radius + SoldiersSystem.AIM_REACH)


func test_a_french_recruit_has_already_fought() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_give(FRENCH_ID, Building.MUSKETEERS_HALL, level)
		assert_str(_recruit(FRENCH_ID)).is_empty()
		assert_int(_unit(FRENCH_ID).experience).is_equal(
			_balance.musketeers_hall_experience[level - 1]
		)
		_state.soldiers.clear()
	assert_int(_balance.musketeers_hall_experience[0]).is_equal(2)
	_give(SPANISH_ID, Building.PRESIDIO, 1)
	_recruit(SPANISH_ID)
	assert_int(_unit(SPANISH_ID).experience).is_equal(0)


func test_refills_arrive_twice_as_fast_at_a_presidio() -> void:
	_give(FRENCH_ID, Building.MUSKETEERS_HALL, 1)
	_give(SPANISH_ID, Building.PRESIDIO, 1)
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		_recruit(player_id)
		_unit(player_id).count = 1
		assert_str(_refill(player_id)).is_empty()
	_simulation.advance(_balance.soldiers_refill_time * 2.0 + 0.2)
	assert_int(_unit(FRENCH_ID).count).is_equal(3)
	assert_int(_unit(SPANISH_ID).count).is_equal(5)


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


func test_a_captured_tavern_recruits_for_its_new_owner_and_blocks_another_barracks() -> void:
	var port: Port = _port(PIRATE_ID)
	_give(PIRATE_ID, Building.TAVERN, 1)
	_state.transfer_port(port, FRENCH_ID)
	assert_str(_build(FRENCH_ID, Building.MUSKETEERS_HALL, port)).contains("déjà une caserne")
	assert_str(_simulation.submit(FRENCH_ID, SoldiersSystem.recruit_order(port.id))).is_empty()
	assert_int(_unit(FRENCH_ID).weapon).is_equal(SoldiersWeapon.MUSKET)
	port.remove_building(0)
	assert_str(
		_simulation.submit(FRENCH_ID, SoldiersSystem.recruit_order(port.id))
	).is_equal("Ce port n'a pas de caserne")


func test_a_captured_barracks_keeps_its_function_and_recruits_for_its_new_owner() -> void:
	var port: Port = _port(FRENCH_ID)
	_give(FRENCH_ID, Building.MUSKETEERS_HALL, 1)
	_state.transfer_port(port, SPANISH_ID)
	assert_str(_build(SPANISH_ID, Building.PRESIDIO, port)).contains("déjà une caserne")
	assert_str(
		_simulation.submit(SPANISH_ID, SoldiersSystem.recruit_order(port.id))
	).is_empty()
	assert_int(_unit(SPANISH_ID).weapon).is_equal(SoldiersWeapon.ARQUEBUS)
	assert_int(_unit(SPANISH_ID).experience).is_equal(2)


func test_a_destroyed_barracks_stops_everything_but_a_paid_soldier_is_not_lost() -> void:
	var port: Port = _port(FRENCH_ID)
	_give(FRENCH_ID, Building.MUSKETEERS_HALL, 1)
	_recruit(FRENCH_ID)
	var unit: Soldiers = _unit(FRENCH_ID)
	unit.count = 5
	_refill(FRENCH_ID)
	_simulation.advance(1.0)
	var food: int = port.stock_of(Goods.FOOD)
	port.remove_building(0)
	_simulation.advance(20.0)
	assert_int(unit.count).is_equal(5)
	assert_str(_recruit(FRENCH_ID)).is_equal("Ce port n'a pas de caserne")
	assert_str(_refill(FRENCH_ID)).contains("Aucune de tes casernes")
	# Rebâtie, elle envoie le soldat déjà payé.
	_give(FRENCH_ID, Building.MUSKETEERS_HALL, 1)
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
		_state.settlers_of(port)[0].id, building, port.position + Vector2(PLACE.x, PLACE.y)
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

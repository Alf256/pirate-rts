extends GdUnitTestSuite
## Soldats, sur la vraie carte : ils ont besoin de terre, de plages et de montagnes.
## Le joueur 1 est français, le 2 espagnol, le 3 pirate.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const LONGEST_WALK: float = 1000.0

var _balance: Balance
var _map: SeaMap
var _simulation: Simulation
var _state: Match


func before() -> void:
	_map = CaribbeanMap.create()


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		FACTIONS, _map.start_positions, 1000, _map, _map.start_ports
	), _balance)
	_state = _simulation._state
	for port: Port in _state.ports.values():
		port.add_building(
			Building.BARRACKS[_state.players[port.owner_id].faction],
			_state.land.nearest_walkable(port.position, _balance.port_radius + 20.0)
		)


func test_a_barracks_recruits_the_unit_of_its_side_for_food_and_gunpowder() -> void:
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		var port: Port = _port(player_id)
		port.stockpile = {Goods.FOOD: 2}
		assert_str(_recruit(player_id)).contains("poudre noire")
		port.add_goods(Goods.GUNPOWDER)
		assert_str(_recruit(player_id)).is_empty()
		assert_int(port.stock_of(Goods.FOOD) + port.stock_of(Goods.GUNPOWDER)).is_equal(0)
		var unit: Soldiers = _unit(player_id)
		assert_int(unit.count).is_equal(_balance.soldiers_per_unit)
		assert_int(unit.home_port_id).is_equal(port.id)
		assert_bool(_state.land.is_walkable(unit.position)).is_true()
	assert_str(Soldiers.describe(6, Faction.FRENCH)).is_equal("6 mousquetaires")
	assert_str(Soldiers.describe(1, Faction.PIRATE)).is_equal("1 boucanier")


func test_a_player_recruits_only_in_its_own_port_and_up_to_the_limit() -> void:
	_port(FRENCH_ID).stockpile = {Goods.FOOD: 20, Goods.GUNPOWDER: 20}
	assert_str(
		_simulation.submit(FRENCH_ID, SoldiersSystem.recruit_order(_port(SPANISH_ID).id))
	).is_equal("Ce port n'est pas à vous")
	for _unit_index: int in _balance.max_soldiers:
		assert_str(_recruit(FRENCH_ID)).is_empty()
	assert_str(_recruit(FRENCH_ID)).is_equal("3 unités de soldats au maximum")


func test_they_walk_and_run_only_when_asked() -> void:
	_port(FRENCH_ID).stockpile = {Goods.FOOD: 20, Goods.GUNPOWDER: 20}
	_recruit(FRENCH_ID)
	var unit: Soldiers = _unit(FRENCH_ID)
	var home: Vector2 = unit.position
	var goal: Vector2 = _state.land.nearest_walkable(home + Vector2(25, 0), 30.0)
	# Sans destination, courir ne veut rien dire.
	assert_str(_simulation.submit(FRENCH_ID, SoldiersSystem.run_order(unit.id))).is_empty()
	assert_bool(unit.is_running).is_false()
	assert_str(_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, goal))).is_empty()
	assert_float(_walked_in_a_second(unit)).is_equal_approx(_balance.soldiers_speed, 0.1)
	assert_str(_simulation.submit(SPANISH_ID, SoldiersSystem.run_order(unit.id))).is_not_empty()
	assert_bool(unit.is_running).is_false()
	_simulation.submit(FRENCH_ID, SoldiersSystem.run_order(unit.id))
	assert_float(_walked_in_a_second(unit)).is_equal_approx(
		_balance.soldiers_speed * _balance.soldiers_run_factor, 0.1
	)
	_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, home))
	assert_float(_walked_in_a_second(unit)).is_equal_approx(_balance.soldiers_speed, 0.1)


## Le long de sa route, qui peut tourner.
func _walked_in_a_second(unit: Soldiers) -> float:
	var walked: float = 0.0
	for step: int in 20:
		var before: Vector2 = unit.position
		_simulation.advance(0.05)
		walked += before.distance_to(unit.position)
	return walked


func test_every_port_has_a_way_out_and_a_beach() -> void:
	var ports: PackedVector2Array = _map.all_ports()
	var obstacles: PackedVector3Array = []
	for port: Vector2 in ports:
		obstacles.append(Vector3(port.x, port.y, _balance.port_radius))
	_state.land.set_obstacles(obstacles)
	for port: Vector2 in ports:
		var out: Vector2 = _state.land.nearest_walkable(port, _balance.port_radius + 20.0)
		assert_vector(out).is_not_equal(LandNavigation.NOWHERE)
		var beach: Vector2 = _state.land.nearest_walkable(port, _balance.beach_search_range, true)
		assert_vector(beach).is_not_equal(LandNavigation.NOWHERE)
		assert_array(_state.land.find_route(out, beach)).is_not_empty()
		assert_float(
			_state.navigation.nearest_navigable(beach).distance_to(beach)
		).is_less(_balance.landing_range)


func test_they_walk_around_the_sea_the_mountains_and_the_buildings() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	var home: Vector2 = unit.position
	var walks: int = 0
	for angle: int in 12:
		var target: Vector2 = home + Vector2.from_angle(TAU * angle / 12.0) * 70.0
		if not _simulation.submit(
			FRENCH_ID, SoldiersSystem.move_order(unit.id, target)
		).is_empty():
			continue
		walks += 1
		_walk_until_stopped(unit)
		assert_float(unit.position.distance_to(target)).is_less(SoldiersSystem.AIM_REACH + 0.1)
	assert_int(walks).is_greater(2)


func test_a_new_building_on_their_way_makes_them_turn() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	var target: Vector2 = _state.land.nearest_walkable(_map.plains[0].position, 400.0)
	for plain: Plain in _map.plains:
		if not _state.land.find_route(unit.position, plain.position).is_empty():
			target = plain.position
	assert_str(_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, target))).is_empty()
	_simulation.submit(FRENCH_ID, SoldiersSystem.run_order(unit.id))
	_simulation.advance(2.0)
	var ahead: Vector2 = unit.position + unit.position.direction_to(unit.route[0]) * 8.0
	_port(FRENCH_ID).add_building(Building.TOWER, ahead)
	_walk_until_stopped(unit)
	assert_float(unit.position.distance_to(target)).is_less(1.0)


func test_they_refuse_the_sea_and_another_island() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	assert_str(
		_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, _ship(FRENCH_ID).position))
	).is_not_empty()
	var elsewhere: Vector2 = _add_unit(SPANISH_ID).position
	assert_str(
		_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, elsewhere))
	).contains("il faut un navire")
	assert_str(
		_simulation.submit(SPANISH_ID, SoldiersSystem.move_order(unit.id, unit.position))
	).is_equal("Ces soldats ne sont pas à vous")


func test_they_cross_the_sea_aboard_a_ship_and_land_on_a_beach() -> void:
	var unit: Soldiers = _embark(FRENCH_ID)
	var ship: Ship = _ship(FRENCH_ID)
	assert_int(unit.ship_id).is_equal(ship.id)
	assert_str(
		_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(unit.id, unit.position))
	).contains("en mer")
	# De l'autre côté de la mer : la plage d'un emplacement libre.
	var site: Vector2 = _nearest_site_overseas(ship.position)
	assert_str(_simulation.submit(FRENCH_ID, SoldiersSystem.land_order([ship.id], site))).is_empty()
	_simulation.advance(1.0)
	assert_vector(unit.position).is_equal(ship.position)
	for _second: int in int(LONGEST_WALK):
		if not unit.is_aboard():
			break
		_simulation.advance(1.0)
	assert_bool(unit.is_aboard()).is_false()
	assert_bool(_state.land.is_walkable(unit.position)).is_true()
	assert_float(_map.height_at(unit.position)).is_less(LandNavigation.BEACH_HEIGHT + 2.0)
	assert_bool(ship.has_destination).is_false()


func test_a_ship_far_from_a_beach_or_already_full_takes_nobody() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	var other: Soldiers = _add_unit(FRENCH_ID)
	var ship: Ship = _ship(FRENCH_ID)
	var near: Vector2 = _bring_ship_to(unit)
	ship.position = Vector2(_map.bounds.end.x - 100.0, 0.0)
	assert_str(_order_aboard(FRENCH_ID, unit)).contains("Approche")
	ship.position = near
	assert_str(_order_aboard(FRENCH_ID, unit)).is_empty()
	assert_str(_order_aboard(FRENCH_ID, other)).contains("vont embarquer")
	# Le navire repart : ils ne marchent pas sur l'eau pour le rattraper.
	ship.position = Vector2(_map.bounds.end.x - 100.0, 0.0)
	_simulation.advance(1.0)
	assert_bool(unit.has_destination).is_false()
	assert_bool(unit.is_aboard()).is_false()


func test_a_ship_without_soldiers_lands_nobody() -> void:
	assert_str(_simulation.submit(
		FRENCH_ID, SoldiersSystem.land_order([_ship(FRENCH_ID).id], _port(FRENCH_ID).position)
	)).is_equal("Aucun soldat à bord")


func test_a_sunk_or_captured_ship_takes_its_soldiers_with_it() -> void:
	var french: Soldiers = _embark(FRENCH_ID)
	var spanish: Soldiers = _embark(SPANISH_ID)
	_ship(FRENCH_ID).hull = 0.0
	_ship(SPANISH_ID).owner_id = PIRATE_ID
	_simulation.advance(0.1)
	assert_bool(_state.soldiers.has(french.id)).is_false()
	assert_bool(_state.soldiers.has(spanish.id)).is_false()


func test_they_wait_aboard_during_a_trip_to_europe() -> void:
	var unit: Soldiers = _embark(FRENCH_ID)
	var ship: Ship = _ship(FRENCH_ID)
	ship.cargo = Goods.FURS
	ship.position = Vector2(_map.europe_edge_x() - 5.0, ship.position.y)
	_ship(SPANISH_ID).position = ship.position - Vector2(30.0, 0.0)
	_simulation.advance(0.1)
	assert_bool(_state.voyages.has(ship.id)).is_true()
	assert_bool(_view(FRENCH_ID).soldiers.has(unit.id)).is_true()
	assert_bool(_view(SPANISH_ID).soldiers.has(unit.id)).is_false()
	_simulation.advance(_balance.voyage_time + 1.0)
	assert_int(unit.ship_id).is_equal(ship.id)
	assert_vector(unit.position).is_equal(ship.position)


func test_an_enemy_sees_them_only_in_sight_and_never_their_destination() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	assert_bool(_view(PIRATE_ID).soldiers.has(unit.id)).is_false()
	_bring_ship_to(unit)
	assert_str(_order_aboard(FRENCH_ID, unit)).is_empty()
	_ship(PIRATE_ID).position = _ship(FRENCH_ID).position + Vector2(20.0, 0.0)
	var seen: Soldiers = _view(PIRATE_ID).soldiers[unit.id]
	assert_bool(seen.has_destination).is_false()
	assert_int(seen.boarding_ship_id).is_equal(0)
	assert_int(seen.count).is_equal(6)
	assert_bool(_view(FRENCH_ID).soldiers[unit.id].has_destination).is_true()
	_ship(PIRATE_ID).position = Vector2(_map.bounds.position.x + 50.0, _map.bounds.end.y - 50.0)
	unit.ship_id = _ship(FRENCH_ID).id
	assert_bool(_view(PIRATE_ID).soldiers.has(unit.id)).is_false()
	_ship(PIRATE_ID).position = _ship(FRENCH_ID).position + Vector2(20.0, 0.0)
	assert_int(_view(PIRATE_ID).soldiers[unit.id].ship_id).is_equal(_ship(FRENCH_ID).id)


func test_the_soldiers_of_an_absent_player_stop() -> void:
	var unit: Soldiers = _add_unit(FRENCH_ID)
	_bring_ship_to(unit)
	_order_aboard(FRENCH_ID, unit)
	_simulation.set_absent(FRENCH_ID, true)
	assert_bool(unit.has_destination).is_false()


func _recruit(player_id: int) -> String:
	return _simulation.submit(player_id, SoldiersSystem.recruit_order(_port(player_id).id))


func _add_unit(player_id: int) -> Soldiers:
	_port(player_id).stockpile = {Goods.FOOD: 2, Goods.GUNPOWDER: 1}
	var count: int = _state.soldiers.size()
	assert_str(_recruit(player_id)).is_empty()
	# Une fois sa route tracée, la caserne attend ce que les porteurs lui apportent.
	for _second: int in int(LONGEST_WALK):
		if _state.soldiers.size() > count:
			break
		_simulation.advance(1.0)
	return _state.soldiers.values().back()


func _unit(player_id: int) -> Soldiers:
	for unit: Soldiers in _state.soldiers.values():
		if unit.owner_id == player_id:
			return unit
	return null


## Place le navire du joueur devant la plage la plus proche de son port.
func _bring_ship_to(unit: Soldiers) -> Vector2:
	var beach: Vector2 = _state.land.nearest_walkable(unit.position, 80.0, true)
	var ship: Ship = _ship(unit.owner_id)
	ship.cancel_orders()
	ship.position = _state.navigation.nearest_navigable(beach)
	return ship.position


func _order_aboard(player_id: int, unit: Soldiers) -> String:
	return _simulation.submit(
		player_id, SoldiersSystem.embark_order(unit.id, _ship(player_id).id)
	)


func _embark(player_id: int) -> Soldiers:
	var unit: Soldiers = _add_unit(player_id)
	_bring_ship_to(unit)
	assert_str(_order_aboard(player_id, unit)).is_empty()
	for _second: int in int(LONGEST_WALK):
		if unit.is_aboard():
			break
		_simulation.advance(1.0)
	assert_bool(unit.is_aboard()).is_true()
	return unit


func _walk_until_stopped(unit: Soldiers) -> void:
	var elapsed: float = 0.0
	while unit.has_destination and elapsed < LONGEST_WALK:
		_simulation.advance(Simulation.STEP)
		elapsed += Simulation.STEP
		if not _state.land.is_walkable(unit.position):
			assert_bool(_state.land.is_walkable(unit.position)).is_true()
			return
	assert_bool(unit.has_destination).is_false()


func _nearest_site_overseas(from: Vector2) -> Vector2:
	var home: Vector2 = _state.land.nearest_walkable(_port(FRENCH_ID).position, 40.0)
	var best := Vector2.INF
	for site: Vector2 in _map.port_sites:
		var out: Vector2 = _state.land.nearest_walkable(site, 40.0)
		if _state.land.find_route(home, out).is_empty() and (
			best == Vector2.INF or from.distance_to(site) < from.distance_to(best)
		):
			best = site
	return best


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _ship(player_id: int) -> Ship:
	for ship: Ship in _state.ships.values():
		if ship.owner_id == player_id:
			return ship
	return null

extends GdUnitTestSuite
## Routes et porteurs. Sans île, on marche partout sauf dans les ports et les bâtiments :
## le joueur 1 est français, le 2 pirate. Les pentes demandent la vraie carte.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE: Vector2 = Vector2(30, 0)
const STOCK: Dictionary[int, int] = {
	Goods.GOLD: 20, Goods.WOOD: 20, Goods.FOOD: 20, Goods.STONE: 20, Goods.FURS: 20,
	Goods.CLOTH: 20, Goods.GUNPOWDER: 20,
}

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -300), Vector2(900, -300)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 0)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]


func test_a_road_goes_from_the_port_to_each_building() -> void:
	for index: int in Building.NAMES.size():
		if index != Building.WAREHOUSE:
			_port.add_building(index, _wing(index) if PortExtension.is_extension(index) else (
				PLACE.rotated(TAU * index / Building.NAMES.size())
			))
	_simulation.advance(0.1)
	var served: Array = _state.porters.values().map(
		func(porters: Porters) -> int: return porters.building
	)
	assert_array(served).contains_exactly_in_any_order([
		Building.SHIPYARD, Building.DISTILLERY, Building.CLOTH_WORKSHOP, Building.POWDER_MILL,
		Building.FORT, Building.TAVERN,
	])
	# Le Fort est le port lui-même : les routes en partent.
	assert_int(_seen(PIRATE_ID).roads.size()).is_equal(_port.buildings.size() - 1)
	for index: int in _port.buildings.size():
		if _port.buildings[index] == Building.FORT:
			assert_array(_port.road_to(_port.building_places[index])).is_empty()
			continue
		var road: PackedVector2Array = _port.road_to(_port.building_places[index])
		assert_vector(road[0]).is_equal(_road()[0])
		if PortExtension.is_extension(_port.buildings[index]):
			continue  # Ses portes sont dans port_extension_test.
		assert_float(road[-1].distance_to(_port.building_places[index])).is_equal_approx(
			_balance.building_radius * Doorway.WALL, 0.1
		)


## La clôture d'une exploitation n'empiète pas sur les routes : elles en font le tour, et n'y
## entrent que pour finir à la porte.
func test_roads_do_not_run_along_a_fence() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var none: Array[Worksite] = []
	for site: Vector2 in map.start_ports:
		var state := Match.new(_balance, 1000, map)
		state.add_player(FRENCH_ID, Faction.FRENCH)
		var port: Port = state.add_port(FRENCH_ID, site)
		port.opened = port.harvestable.filter(func(goods: int) -> bool: return goods != Goods.WOOD)
		var farms: Array[FarmDomain] = []
		for goods: int in port.opened:
			var farm: FarmDomain = FarmDomain.of_farm(
				_balance, map, port, none, map.deposit_for(site, _balance.harvest_range, goods)
			)
			port.extension_spots.append(farm.settle(FarmExtension.RESERVE))
			farms.append(farm)
		RoadSystem.new().tick(state, 0.1)
		assert_int(port.roads.size()).is_equal(farms.size())
		for road: PackedVector2Array in port.roads:
			for farm: FarmDomain in farms:
				var fence: PackedVector2Array = farm.outline()
				fence.append(fence[0])
				var band: Array[PackedVector2Array] = Geometry2D.offset_polyline(
					fence, RoadGround.VERGE
				)
				var beside: float = 0.0
				for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(road, band[0]):
					beside += RoadSystem.length_of(piece)
				if band.size() > 1:
					for hole: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(road, band[1]):
						beside -= RoadSystem.length_of(hole)
				assert_float(beside).override_failure_message(
					"port %s, domaine %s : %.1f le long de la clôture" % [site, farm.home, beside]
				).is_less(4.0)


## Un Fort ferme la porte du rempart : les routes partent de la sienne, vers les terres. Détruit,
## il rend au port sa porte.
func test_roads_leave_through_the_gate_of_the_fort() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var roads := RoadSystem.new()
	for site: Vector2 in map.start_ports:
		var port: Port = state.add_port(FRENCH_ID, site)
		port.opened = port.harvestable.filter(func(goods: int) -> bool: return goods != Goods.WOOD)
		roads.tick(state, 0.1)
		var before: Array = port.roads.duplicate(true)
		var fort: Vector2 = PortExtension.place_of(map, site, Building.FORT)
		port.add_building(Building.FORT, fort)
		roads.tick(state, 0.1)
		assert_int(port.roads.size()).is_equal(before.size())
		var gate: Doorway = Doorway.of_building(map, port, 0, _balance)[0]
		assert_float(gate.outward.dot((fort - site).normalized())).is_greater(0.99)
		for road: PackedVector2Array in port.roads:
			assert_vector(road[0]).is_equal(gate.place)
		port.remove_building(0)
		roads.tick(state, 0.1)
		assert_array(port.roads).is_equal(before)


## Sans entrepôt, tout est déjà dans les murs : personne n'a de chemin à faire.
func test_a_recruit_of_the_fort_waits_for_a_cart_only_from_the_warehouse() -> void:
	_give(Building.FORT, _wing(Building.FORT))
	_simulation.advance(0.1)
	assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).is_empty()
	_simulation.advance(0.1)
	assert_int(_state.soldiers.size()).is_equal(1)
	_give(Building.WAREHOUSE, _wing(Building.WAREHOUSE))
	_simulation.advance(0.1)
	assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).is_empty()
	_simulation.advance(0.1)
	assert_int(_state.soldiers.size()).is_equal(1)
	_simulation.advance(RoadSystem.length_of(_port.roads[0]) / _balance.cart_speed + 1.0)
	assert_int(_state.soldiers.size()).is_equal(2)


## Le rempart d'un port a une seule porte, à côté de son milieu : la route en part, quel que
## soit le côté où il voit la mer.
func test_a_road_leaves_through_the_gate_of_the_port() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for site: Vector2 in map.port_sites:
		var sea: Vector2 = map.seaward(site).normalized()
		var door: Doorway = Doorway.of_port(map, site, _balance)[0]
		var from_port: Vector2 = door.place - site
		assert_float(from_port.dot(-sea)).is_equal_approx(_balance.port_radius * Doorway.QUAY, 0.01)
		assert_float(from_port.dot(sea.rotated(PI / 2.0))).is_equal_approx(Doorway.PORT_GATE, 0.01)
		assert_vector(door.outward).is_equal_approx(-sea, Vector2.ONE * 0.01)
	_port.add_building(Building.DISTILLERY, PLACE)
	_simulation.advance(0.1)
	assert_vector(_road()[0]).is_equal(Doorway.of_port(_state.map, Vector2.ZERO, _balance)[0].place)


## La route finit devant la façade et suit le bâtiment qu'on tourne.
func test_a_road_reaches_the_front_door() -> void:
	for turn: int in 3:
		_port.buildings.clear()
		_port.building_places.clear()
		_port.building_turns.clear()
		_port.add_building(Building.TOWER, PLACE, turn)
		_port.add_building(Building.TAVERN, -PLACE + Vector2(0, turn))
		_simulation.advance(0.1)
		var road: PackedVector2Array = _port.road_to(PLACE)
		var facing := Vector2.from_angle(Doorway.FRONT - turn * Building.TURN_ANGLE)
		assert_float(absf(facing.angle_to(road[-1] - PLACE))).is_less(0.01)
		assert_float(absf(facing.angle_to(road[-2] - road[-1]))).is_less(0.2)


## Ses bastions ne ferment jamais la porte d'une aile. Au pied d'une montagne, la route peut
## finir contre un flanc.
func test_the_warehouse_reaches_the_gate_of_every_fort() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var by_the_gate: int = 0
	for site: Vector2 in map.port_sites:
		var state := Match.new(_balance, 1000, map)
		state.add_player(FRENCH_ID, Faction.FRENCH)
		var port: Port = state.add_port(FRENCH_ID, site)
		for building: int in PortExtension.ALL:
			port.add_building(building, PortExtension.place_of(map, site, building))
		RoadSystem.new().tick(state, 0.0)
		var place: Vector2 = map.port_plan(site).citadel()
		var road: PackedVector2Array = port.road_to(place)
		assert_array(road).override_failure_message("port %s" % site).is_not_empty()
		if road.is_empty():
			continue
		var gate: Doorway = Doorway.of_site(map, Building.FORT, place, 0, _balance)[0]
		by_the_gate += int(road[-1].is_equal_approx(gate.place))
	assert_int(by_the_gate).is_greater_equal(map.port_sites.size() - 1)


func test_the_warehouse_becomes_the_start_of_the_road() -> void:
	_port.add_building(Building.DISTILLERY, -PLACE)
	_simulation.advance(0.1)
	var place: Vector2 = _wing(Building.WAREHOUSE)
	assert_float(_road()[0].distance_to(place)).is_greater(_balance.building_radius)
	_port.add_building(Building.WAREHOUSE, place)
	_simulation.advance(0.1)
	assert_float(_road()[0].distance_to(place)).is_less(_balance.building_radius)


func test_two_roads_going_the_same_way_are_one_until_they_part() -> void:
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.add_building(Building.CLOTH_WORKSHOP, PLACE + Vector2(4, 14))
	_port.add_building(Building.POWDER_MILL, -PLACE)
	_simulation.advance(0.1)
	var first: PackedVector2Array = _port.roads[0]
	assert_float(_shared(first, _port.roads[1])).is_greater(8.0)
	# Toutes partent de la même porte.
	assert_float(_shared(first, _port.roads[2])).is_less(4.0)
	# Un détour, mais pas plus long que ce que vaut une route toute faite.
	assert_float(RoadSystem.length_of(_port.roads[1])).is_less(
		_port.roads[1][0].distance_to(_port.roads[1][-1]) * RoadGround.OFF_ROAD
	)


func test_a_road_turns_softly() -> void:
	_port.add_building(Building.TOWER, PLACE / 2.0)
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.add_building(Building.CLOTH_WORKSHOP, PLACE + Vector2(4, 14))
	_simulation.advance(0.1)
	for road: PackedVector2Array in _port.roads:
		for index: int in range(1, road.size() - 1):
			var turn: float = (road[index] - road[index - 1]).angle_to(road[index + 1] - road[index])
			# Devant une porte, la place manque pour un grand virage.
			var room: float = minf(road[index].distance_to(road[0]), road[index].distance_to(road[-1]))
			assert_float(absf(turn)).is_less(PI / 4.0 if room < 5.0 else PI / 6.0)


func test_a_road_reaches_each_farm_and_goes_around_the_others() -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, Vector2(30, 0)))
	map.deposits.append(Deposit.create(Goods.STONE, Vector2(60, 0)))
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var port: Port = state.add_port(FRENCH_ID, Vector2.ZERO)
	var roads := RoadSystem.new()
	roads.tick(state, 0.1)
	assert_array(port.roads).is_empty()
	port.opened = [Goods.STONE, Goods.FOOD]
	roads.tick(state, 0.1)
	assert_int(port.roads.size()).is_equal(2)
	for deposit: Deposit in map.deposits:
		var road: PackedVector2Array = port.road_to(deposit.position)
		var door: Doorway = Doorway.of_deposit(map, deposit, port.position)[0]
		assert_vector(road[-1]).is_equal_approx(door.place, Vector2.ONE * 0.1)
		for point: Vector2 in road:
			assert_float(point.distance_to(Vector2(30, 0))).is_greater(Doorway.FARM_WALL - 1.0)
	port.opened = [Goods.FOOD]
	roads.tick(state, 0.1)
	assert_int(port.roads.size()).is_equal(1)


## Sur la vraie carte, avec toute la ville et toutes les exploitations de chaque port.
func test_roads_avoid_buildings_and_slopes() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var roads := RoadSystem.new()
	var lonely: int = 0
	for place: Vector2 in map.all_ports():
		var port: Port = state.add_port(FRENCH_ID, place)
		for tree: int in map.forest().near(place, 60.0):
			state.felled[tree] = true
		for building: int in [
			Building.WAREHOUSE, Building.SHIPYARD, Building.TOWER, Building.DISTILLERY,
			Building.CLOTH_WORKSHOP, Building.POWDER_MILL, Building.FORT,
		]:
			var free: Variant = TestMaps.free_place(
				_balance, map, state.felled, place, port.building_places, building
			)
			if free != null:
				port.add_building(building, free as Vector2)
		port.opened = port.harvestable.filter(func(goods: int) -> bool: return goods != Goods.WOOD)
		roads.tick(state, 0.1)
		# L'entrepôt est le départ des autres routes.
		lonely += port.buildings.size() - 1 + port.opened.size() - port.roads.size()
		var walls: PackedVector3Array = []
		for building: int in port.buildings.size():
			walls.append_array(Doorway.walls_of(
				map, port.buildings[building], port.building_places[building], _balance
			))
		for road: PackedVector2Array in port.roads:
			var lowest: float = INF
			# Un virage arrondi peut entamer un peu un mur, comme celui d'un bâtiment ordinaire.
			var deepest: float = 0.0
			for index: int in range(1, road.size()):
				for step: int in 5:
					var point: Vector2 = road[index - 1].lerp(road[index], step / 4.0)
					lowest = minf(lowest, map.height_at(point))
					for wall: Vector3 in walls:
						deepest = maxf(deepest, wall.z - point.distance_to(Vector2(wall.x, wall.y)))
			assert_float(lowest).is_greater(0.0)
			assert_float(deepest).override_failure_message(
				"port %s : %.2f dans un mur" % [place, deepest]
			).is_less(_balance.building_radius * Doorway.WALL * 0.2)
			for index: int in range(1, road.size()):
				var climb: float = absf(map.height_at(road[index]) - map.height_at(road[index - 1]))
				assert_float(climb).is_less_equal(
					maxf(road[index].distance_to(road[index - 1]), 0.5) * 0.8
				)
	assert_int(lonely).is_equal(0)


func test_a_workshop_starts_once_loaded_porters_have_arrived() -> void:
	_give(Building.DISTILLERY)
	_simulation.advance(1.0)
	var pair: Porters = _porters()
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(18)
	assert_int(pair.carried).is_equal(Goods.FOOD)
	assert_float(_port.refining[Goods.RUM]).is_equal(_balance.refining_time[0])
	var trip: float = RoadSystem.length_of(_road()) / _balance.cart_speed
	_simulation.advance(trip)
	assert_bool(pair.is_delivered).is_true()
	assert_int(pair.carried).is_equal(Goods.NONE)
	assert_int(pair.step).is_equal(Porters.Step.BACK)
	_simulation.advance(trip)
	assert_int(pair.step).is_equal(Porters.Step.HOME)
	assert_int(_port.stock_of(Goods.RUM)).is_equal(0)
	_simulation.advance(_balance.refining_time[0] - trip + 0.5)
	assert_int(_port.stock_of(Goods.RUM)).is_equal(1)
	# Le chargement suivant est parti.
	_simulation.advance(0.5)
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(16)


func test_a_ship_and_a_recruit_wait_for_the_porters() -> void:
	_give(Building.WAREHOUSE, PLACE.orthogonal())
	_give(Building.SHIPYARD)
	_give(Building.FORT, -PLACE)
	_simulation.advance(0.1)
	_state.players[FRENCH_ID].max_ships = 9
	assert_str(_submit(ConstructionSystem.build_order(_port.id))).is_empty()
	assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).is_empty()
	assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).contains("déjà")
	_simulation.advance(2.0)
	assert_float(_port.build_time_left).is_equal(_balance.shipyard_build_time[0])
	assert_dict(_state.soldiers).is_empty()
	assert_bool(_seen(FRENCH_ID).is_recruiting()).is_true()
	assert_bool(_seen(PIRATE_ID).is_recruiting()).is_false()
	var longest: float = _port.roads.map(RoadSystem.length_of).max()
	_simulation.advance(longest / _balance.cart_speed)
	assert_float(_port.build_time_left).is_less(_balance.shipyard_build_time[0])
	assert_int(_state.soldiers.size()).is_equal(1)
	assert_bool(_port.is_recruiting()).is_false()


func test_porters_under_fire_run_away_and_come_back_later_with_their_load() -> void:
	_give(Building.DISTILLERY)
	_simulation.advance(6.0)
	var pair: Porters = _porters()
	var enemies: Soldiers = _state.add_soldiers(PIRATE_ID, pair.position + Vector2(0, 12))
	_simulation.advance(1.0)
	assert_bool(pair.is_fleeing()).is_true()
	_state.soldiers.erase(enemies.id)
	_simulation.advance(_balance.cart_shelter_time / 2.0)
	assert_int(pair.step).is_equal(Porters.Step.HOME)
	assert_float(_port.refining[Goods.RUM]).is_equal(_balance.refining_time[0])
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(18)
	_simulation.advance(_balance.cart_shelter_time / 2.0)
	assert_int(pair.step).is_equal(Porters.Step.OUT)
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(18)


func test_an_opponent_only_sees_porters_within_sight() -> void:
	_give(Building.DISTILLERY)
	_simulation.advance(5.0)
	assert_dict(_view(PIRATE_ID).porters).is_empty()
	assert_int(_view(FRENCH_ID).porters.size()).is_equal(1)
	_state.add_soldiers(PIRATE_ID, PLACE + Vector2(0, 40))
	var seen: Porters = _view(PIRATE_ID).porters.values()[0]
	assert_int(seen.carried).is_equal(Goods.FOOD)
	assert_dict(seen.cargo).is_empty()


## Le trajet, puis le travail : rien ne se perd et rien ne se compte deux fois.
func test_a_destroyed_building_gives_back_what_it_was_using() -> void:
	_give(Building.WAREHOUSE, PortExtension.place_of(
		_state.map, _port.position, Building.WAREHOUSE
	))
	for wait: float in [3.0, 40.0]:
		for building: int in [Building.DISTILLERY, Building.FORT, Building.SHIPYARD]:
			_port.stockpile = STOCK.duplicate()
			_port.add_building(building, PLACE)
			_simulation.advance(0.1)
			if building == Building.SHIPYARD:
				_state.players[FRENCH_ID].max_ships = 9
				assert_str(_submit(ConstructionSystem.build_order(_port.id))).is_empty()
			elif building == Building.FORT and wait < 10.0:
				assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).is_empty()
			_simulation.advance(wait)
			_port.remove_building(1)
			_simulation.advance(0.1)
			# Un navire commencé se finit au port : on peut encore l'annuler.
			if _port.is_building():
				assert_str(_submit(ConstructionSystem.cancel_order(_port.id))).is_empty()
			elif building == Building.SHIPYARD:
				continue
			assert_dict(_stock()).is_equal(STOCK)
			assert_dict(_state.porters).is_empty()
			assert_array(_port.roads).is_empty()


func test_a_captured_port_keeps_everything_once() -> void:
	_give(Building.WAREHOUSE, PLACE.orthogonal())
	_give(Building.DISTILLERY)
	_give(Building.FORT, -PLACE)
	_simulation.advance(0.1)
	assert_str(_submit(SoldiersSystem.recruit_order(_port.id))).is_empty()
	_simulation.advance(3.0)
	_state.transfer_port(_port, PIRATE_ID)
	_port.paused_products = [Goods.RUM]
	_simulation.advance(0.1)
	assert_dict(_stock()).is_equal(STOCK)
	assert_dict(_state.soldiers).is_empty()
	assert_int(_state.porters.size()).is_equal(2)
	for pair: Porters in _state.porters.values():
		assert_int(pair.owner_id).is_equal(PIRATE_ID)


func _give(building: int, place: Vector2 = PLACE) -> void:
	_port.add_building(building, place)
	_port.stockpile = STOCK.duplicate()


## Sans les ressources à zéro.
func _stock() -> Dictionary:
	var kept: Dictionary = {}
	for goods: int in _port.stockpile:
		if _port.stock_of(goods) > 0:
			kept[goods] = _port.stock_of(goods)
	return kept


func _submit(order: Order) -> String:
	return _simulation.submit(FRENCH_ID, order)


func _porters() -> Porters:
	return _state.porters.values()[0]


func _road() -> PackedVector2Array:
	return _port.roads[0]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _seen(player_id: int) -> Port:
	return _view(player_id).ports[_port.id]


## Longueur du début commun à ces deux routes.
static func _shared(first: PackedVector2Array, second: PackedVector2Array) -> float:
	var length: float = 0.0
	for index: int in range(1, mini(first.size(), second.size())):
		var foot: Vector2 = Geometry2D.get_closest_point_to_segment(
			second[index], first[index - 1], first[index]
		)
		if not second[index - 1].is_equal_approx(first[index - 1]) or foot.distance_to(second[index]) > 0.01:
			break
		length += second[index - 1].distance_to(second[index])
	return length


## Où ce port reçoit cette aile.
func _wing(building: int) -> Vector2:
	return PortExtension.place_of(_state.map, _port.position, building)

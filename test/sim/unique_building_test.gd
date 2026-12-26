extends GdUnitTestSuite
## Bâtiment que chaque camp est seul à construire, et son effet. Chaque port peut
## récolter de l'or ; celui du joueur 1 est à l'origine.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const PORTS: Array[Vector2] = [Vector2.ZERO, Vector2(0, 900), Vector2(0, -900)]
const PLACE: Vector2 = Vector2(15, 0)
## Entre les places gardées pour agrandir le port.
const PLACES: Array[Vector2] = [PLACE, Vector2(18.5, -7.7)]
const PLENTY: int = 99

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.port_cannon_damage = 0.0
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(20, 0))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		FACTIONS, ships, 5000, TestMaps.open_sea_with([Goods.GOLD], PORTS), PORTS
	), _balance))
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		_port(player_id).stockpile = {
			Goods.WOOD: PLENTY, Goods.FOOD: PLENTY, Goods.STONE: PLENTY,
		}


func test_each_faction_builds_its_own_and_not_the_others() -> void:
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		_port(player_id).stockpile[Goods.GOLD] = PLENTY
		for building: int in Building.UNIQUE:
			if building not in _own(player_id):
				assert_str(_build(player_id, building)).contains("autre camp")
	for index: int in 2:
		for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
			if index < _own(player_id).size():
				assert_str(_build(player_id, _own(player_id)[index], PLACES[index])).is_empty()
		_simulation.advance(_balance.building_time + 30.0)
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		assert_array(_port(player_id).buildings).is_equal(_own(player_id))
		for building: int in _own(player_id):
			assert_str(_build(player_id, building)).contains("déjà")


func test_the_fur_house_only_raises_the_price_of_furs() -> void:
	for level: int in [0, 1, 2, 3]:
		_set_level(FRENCH_ID, Building.FUR_HOUSE, level)
		var bonus: int = _balance.fur_house_points[level - 1] if level > 0 else 0
		assert_int(_export(FRENCH_ID, [Goods.FURS])).is_equal(_balance.export_points + bonus)
		assert_int(_export(FRENCH_ID, [Goods.SPICES, Goods.FURS])).is_equal(
			_balance.export_points * 2 + bonus
		)
		assert_int(_export(FRENCH_ID, [Goods.GOLD])).is_equal(_balance.export_points)
		assert_int(_export(SPANISH_ID, [Goods.FURS])).is_equal(_balance.export_points)


func test_the_mission_only_speeds_up_the_gold_of_its_port() -> void:
	var before: float = _harvest_time(SPANISH_ID, Goods.GOLD)
	for level: int in [1, 2, 3]:
		_set_level(SPANISH_ID, Building.MISSION, level)
		assert_float(_harvest_time(SPANISH_ID, Goods.GOLD)).is_equal_approx(
			before / (1.0 + _balance.mission_gold_speed[level - 1]), 0.1
		)
	assert_float(_harvest_time(FRENCH_ID, Goods.GOLD)).is_equal_approx(before, 0.1)
	var port: Port = _port(SPANISH_ID)
	for goods: int in [Goods.FURS, Goods.SPICES, Goods.WOOD, Goods.STONE]:
		assert_float(port.harvest_speed(_balance, goods)).is_equal(1.0)


func test_a_crew_rested_in_a_tavern_boards_faster_once() -> void:
	_repair(PIRATE_ID)
	assert_int(_ship(PIRATE_ID).crew_rest).is_equal(0)
	var usual: float = _time_to_board()
	for level: int in [1, 2, 3]:
		_set_level(PIRATE_ID, Building.TAVERN, level)
		_repair(PIRATE_ID)
		assert_int(_ship(PIRATE_ID).crew_rest).is_equal(level)
		assert_float(_time_to_board()).is_equal_approx(
			usual / (1.0 + _balance.tavern_boarding_speed[level - 1]), 0.15
		)
		assert_int(_ship(PIRATE_ID).crew_rest).is_equal(0)
	assert_float(_time_to_board()).is_equal_approx(usual, 0.15)


func test_a_ship_repaired_halfway_is_not_rested_and_only_its_owner_knows_it_is() -> void:
	_set_level(PIRATE_ID, Building.TAVERN, 1)
	var ship: Ship = _ship(PIRATE_ID)
	ship.hull = _balance.max_hull_of(ship) - 10.0
	_simulation.advance(1.0)
	assert_int(ship.crew_rest).is_equal(0)
	_repair(PIRATE_ID)
	assert_int(_simulation.view_for(PIRATE_ID).ships[ship.id].crew_rest).is_equal(1)
	assert_int(_simulation.view_for(FRENCH_ID).ships[ship.id].crew_rest).is_equal(0)


func test_the_price_can_be_stored_by_a_new_port() -> void:
	for building: int in Building.UNIQUE:
		assert_int(_balance.building_cost(building).values().max()).is_less_equal(
			_balance.stockpile_limit(1)
		)


func _port(player_id: int) -> Port:
	return _simulation._state.ports_of(player_id)[0]


func _ship(player_id: int) -> Ship:
	for ship: Ship in _simulation._state.ships.values():
		if ship.owner_id == player_id:
			return ship
	return null


## Bâtiments que ce joueur est seul à construire.
func _own(player_id: int) -> Array[int]:
	var own: Array[int] = []
	for building: int in Building.UNIQUE:
		if Building.UNIQUE[building] == FACTIONS[player_id - 1]:
			own.append(building)
	return own


func _build(player_id: int, building: int, place: Vector2 = PLACE) -> String:
	var unit: Settlers = _simulation._state.settlers_of(_port(player_id))[0]
	return _simulation.submit(player_id, BuildingSystem.build_order(
		unit.id, building, _port(player_id).position + place
	))


## 0 : le port n'a pas ce bâtiment.
func _set_level(player_id: int, building: int, level: int) -> void:
	var port: Port = _port(player_id)
	port.buildings.clear()
	port.building_places.clear()
	port.building_levels.clear()
	if level > 0:
		port.add_building(building, port.position + PLACE)
		port.building_levels[0] = level


## Points gagnés en vendant ces cargaisons en Europe.
func _export(player_id: int, hold: Array[int]) -> int:
	var ship: Ship = _ship(player_id)
	var before: int = _simulation._state.players[player_id].score
	ship.hold = hold.duplicate()
	ship.position = Vector2(_simulation._state.map.europe_edge_x(), 300)
	_simulation.advance(Simulation.STEP)
	var points: int = _simulation._state.players[player_id].score - before
	_simulation._state.voyages[ship.id].time_left = 0.0
	_simulation.advance(Simulation.STEP)
	return points


## Durée d'un trajet complet des colons de ce port.
func _harvest_time(player_id: int, goods: int) -> float:
	var port: Port = _port(player_id)
	port.opened = [goods]
	var unit: Settlers = _simulation._state.settlers_of(port)[0]
	unit.end_trip()
	unit.position = port.position
	unit.goods = goods
	for _step: int in 20:
		_simulation.advance(Simulation.STEP)
		if unit.is_travelling() and unit.trip_goods == goods:
			return unit.time_left
	return 0.0


## Ramène le navire à son port, abîmé, et le laisse se réparer.
func _repair(player_id: int) -> void:
	var ship: Ship = _ship(player_id)
	ship.cancel_orders()
	ship.position = _port(player_id).position + Vector2(12, 0)
	ship.hull = _balance.max_hull_of(ship) - 0.5
	_simulation.advance(0.5 / _balance.port_repair_per_second + 1.0)
	assert_float(ship.hull).is_equal(_balance.max_hull_of(ship))


## Secondes de contact avant la prise d'un navire français, rendu ensuite.
func _time_to_board() -> float:
	var target: Ship = _ship(FRENCH_ID)
	var ship: Ship = _ship(PIRATE_ID)
	target.position = Vector2(400, -400)
	target.hull = 1.0
	ship.position = target.position + Vector2(3, 0)
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([ship.id], target.id))
	var time: float = 0.0
	while target.owner_id == FRENCH_ID and time < 60.0:
		_simulation.advance(Simulation.STEP)
		time += Simulation.STEP
	target.owner_id = FRENCH_ID
	return time

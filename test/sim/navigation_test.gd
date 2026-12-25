extends GdUnitTestSuite
## Vérifie la carte et le contournement des îles en faisant naviguer des navires.

const PLAYER_ID: int = 1
## Repère de la spécification, en secondes.
const MIN_EUROPE_TRIP: float = 90.0
const MAX_EUROPE_TRIP: float = 120.0
const MIN_PORT_SITES: int = 13
const MAX_TRIP: float = 300.0

var _balance: Balance
var _map: SeaMap


func before_test() -> void:
	_balance = Balance.new()
	_balance.ship_vision = 5000.0  # Le brouillard a ses propres tests.
	_balance.storm_count = 0  # Les tempêtes ont leurs propres tests.
	_balance.wind_effect = 0.0  # Le vent aussi.
	_map = CaribbeanMap.create()


func test_map_offers_enough_distinct_port_sites() -> void:
	assert_int(_map.port_sites.size()).is_greater_equal(MIN_PORT_SITES)
	assert_int(_map.start_ports.size()).is_equal(3)
	var ports: Array[Vector2] = _map.port_sites + _map.start_ports
	for index: int in ports.size():
		for other: int in range(index + 1, ports.size()):
			assert_float(ports[index].distance_to(ports[other])).is_greater(40.0)


func test_merchants_reach_the_europe_edge_in_the_expected_time(
	start: int, _test_parameters := [[0], [1]]
) -> void:
	for y: float in [-200.0, 0.0, 200.0]:
		var simulation: Simulation = _simulation_from([_map.start_positions[start]])
		_order_move(simulation, Vector2(_map.europe_edge_x(), y))
		var time: float = _sail_until_arrival(simulation)
		assert_float(time).is_between(MIN_EUROPE_TRIP, MAX_EUROPE_TRIP)


func test_ship_reaches_every_port_without_crossing_an_island(
	start: int, _test_parameters := [[0], [1], [2]]
) -> void:
	var simulation: Simulation = _simulation_from([_map.start_positions[start]])
	for port: Vector2 in _map.port_sites + _map.start_ports:
		_order_move(simulation, port)
		_sail_until_arrival(simulation)
		var ship: Ship = _ships(simulation)[0]
		assert_float(ship.position.distance_to(port)).is_less(
			_balance.ship_coast_clearance * 2.0 + _balance.ship_arrival_radius
		)


func test_ship_goes_around_an_island_between_it_and_its_destination() -> void:
	var simulation: Simulation = _simulation_from([Vector2(-60, 0)], _single_island())
	_order_move(simulation, Vector2(60, 0))
	var time: float = _sail_until_arrival(simulation)
	assert_float(time).is_greater(120.0 / _balance.ship_speed)
	assert_float(_ships(simulation)[0].position.distance_to(Vector2(60, 0))).is_less_equal(
		_balance.ship_arrival_radius
	)


func test_ship_sent_inland_stops_at_the_coast() -> void:
	var simulation: Simulation = _simulation_from([Vector2(-60, 0)], _single_island())
	_order_move(simulation, Vector2(-15, 0))
	_sail_until_arrival(simulation)
	assert_float(_ships(simulation)[0].position.distance_to(Vector2(-20, 0))).is_less(
		_balance.ship_coast_clearance + _balance.ship_arrival_radius + 1.0
	)


func test_ship_sent_off_the_map_stops_at_its_edge() -> void:
	var simulation: Simulation = _simulation_from([_map.start_positions[0]])
	_order_move(simulation, Vector2(5000, 0))
	_sail_until_arrival(simulation)
	assert_float(_ships(simulation)[0].position.x).is_equal_approx(
		_map.europe_edge_x(), _balance.ship_arrival_radius
	)


func test_point_level_with_a_vertex_is_not_mistaken_for_land() -> void:
	assert_bool(_map.is_land(Vector2(-467.084, -131.5571))).is_false()
	assert_bool(_single_island().is_land(Vector2(-60, 40))).is_false()
	assert_bool(_single_island().is_land(Vector2(0, 0))).is_true()


func test_ship_never_crosses_land_when_orders_keep_changing() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var simulation: Simulation = _simulation_from([_map.start_positions[0]])
	for _order: int in 60:
		_order_move(
			simulation,
			Vector2(
				random.randf_range(_map.bounds.position.x, _map.bounds.end.x),
				random.randf_range(_map.bounds.position.y, _map.bounds.end.y)
			)
		)
		for _step: int in roundi(random.randf_range(1.0, 30.0) / Simulation.STEP):
			simulation.advance(Simulation.STEP)
			_assert_at_sea(_ships(simulation)[0])


func test_attacker_goes_around_the_island_hiding_its_target() -> void:
	_map = _single_island()
	var config: MatchConfig = MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE],
		[Vector2(-70, 0), Vector2(70, 0)],
		_balance.target_score,
		_map
	)
	var simulation := Simulation.new(config, _balance)
	var target: Ship = simulation.view_for(2).own_ships()[0]
	var attack: Order = AttackSystem.attack_order([_ships(simulation)[0].id], target.id)
	assert_str(simulation.submit(PLAYER_ID, attack)).is_empty()
	for _step: int in roundi(40.0 / Simulation.STEP):
		simulation.advance(Simulation.STEP)
		for ship: Ship in simulation.view_for(PLAYER_ID).ships.values():
			_assert_at_sea(ship)
	assert_float(simulation.view_for(2).own_ships()[0].hull).is_less(_balance.max_hull)


func test_group_spreads_around_the_destination() -> void:
	var simulation: Simulation = _simulation_from(
		[Vector2(-100, 0)], SeaMap.open_sea(), 5
	)
	_order_move(simulation, Vector2(100, 50))
	_sail_until_arrival(simulation)
	var ships: Array[Ship] = _ships(simulation)
	assert_int(ships.size()).is_equal(5)
	for index: int in ships.size():
		assert_float(ships[index].position.distance_to(Vector2(100, 50))).is_less_equal(
			_balance.formation_spacing + _balance.ship_arrival_radius
		)
		for other: int in range(index + 1, ships.size()):
			assert_float(ships[index].position.distance_to(ships[other].position)).is_greater(8.0)


func _simulation_from(
	starts: Array[Vector2], map: SeaMap = _map, ship_count: int = 1
) -> Simulation:
	_map = map
	var config: MatchConfig = MatchConfig.create(
		[Faction.FRENCH], starts, _balance.target_score, map
	)
	var simulation := Simulation.new(config, _balance)
	for index: int in ship_count - 1:
		simulation._state.add_ship(PLAYER_ID, starts[0] + Vector2(0, 14.0 * (index + 1)))
	return simulation


func _single_island() -> SeaMap:
	var map := SeaMap.new()
	map.bounds = Rect2(-100, -100, 200, 200)
	map.islands = [
		PackedVector2Array([Vector2(-20, -40), Vector2(20, -40), Vector2(20, 40), Vector2(-20, 40)])
	]
	return map


func _ships(simulation: Simulation) -> Array[Ship]:
	return simulation.view_for(PLAYER_ID).own_ships()


func _order_move(simulation: Simulation, target: Vector2) -> void:
	var ids: Array[int] = []
	for ship: Ship in _ships(simulation):
		ids.append(ship.id)
	assert_str(simulation.submit(PLAYER_ID, MovementSystem.move_order(ids, target))).is_empty()


## Avance jusqu'à l'arrêt de tous les navires, en vérifiant chaque pas.
func _sail_until_arrival(simulation: Simulation) -> float:
	for step: int in roundi(MAX_TRIP / Simulation.STEP):
		simulation.advance(Simulation.STEP)
		var sailing: bool = false
		for ship: Ship in _ships(simulation):
			_assert_at_sea(ship)
			sailing = sailing or ship.has_destination
		if not sailing:
			return (step + 1) * Simulation.STEP
	fail("Un navire n'arrive jamais")
	return INF


func _assert_at_sea(ship: Ship) -> void:
	if _map.is_land(ship.position):
		fail("Navire à terre en %s" % ship.position)

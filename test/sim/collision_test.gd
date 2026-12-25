extends GdUnitTestSuite

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.ship_vision = 5000.0  # Le brouillard a ses propres tests.
	_balance.storm_count = 0
	_balance.wide_shot_damage = 0.0
	_start(null, [Vector2.ZERO, Vector2(500, 0)], [])


func test_two_ships_that_overlap_drift_apart(
	heading: float, _test_parameters := [[0.0], [PI], [PI / 2.0], [0.7]]
) -> void:
	var first: Ship = _add(FRENCH_ID, Vector2(100, 0), 0.0)
	var second: Ship = _add(PIRATE_ID, Vector2(100, 0), heading)
	_simulation.advance(4.0)
	assert_bool(CollisionSystem.are_touching(_balance, first, second)).is_false()


func test_ships_face_to_face_go_around_each_other() -> void:
	var eastward: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0)
	var westward: Ship = _add(PIRATE_ID, Vector2(80, 100), PI)
	_order_move(FRENCH_ID, eastward, Vector2(80, 100))
	_order_move(PIRATE_ID, westward, Vector2(0, 100))
	var deepest: float = _smallest_gap(eastward, westward, 20.0)
	assert_float(deepest).is_greater(_balance.ship_beam * 0.6)
	assert_bool(eastward.has_destination).is_false()
	assert_bool(westward.has_destination).is_false()


func test_a_ship_never_goes_through_an_anchored_one() -> void:
	var anchored: Ship = _add(PIRATE_ID, Vector2(40, 100), PI / 2.0)
	var moving: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0)
	_order_move(FRENCH_ID, moving, Vector2(80, 100))
	assert_float(_smallest_gap(anchored, moving, 25.0)).is_greater(_balance.ship_beam * 0.6)
	assert_bool(moving.has_destination).is_false()


func test_ships_sent_one_by_one_to_the_same_point_all_stop() -> void:
	for index: int in 4:
		_order_move(FRENCH_ID, _add(FRENCH_ID, Vector2(20 * index, 60), 0.0), Vector2(200, 0))
	_simulation.advance(60.0)
	for ship: Ship in _simulation._state.ships.values():
		assert_bool(ship.has_destination).is_false()
	_assert_nobody_touches()


func test_a_whole_fleet_loads_at_the_same_port() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_balance.max_stockpile = 10
	_start(map, map.start_positions.slice(0, 2), map.start_ports.slice(0, 2))
	var state: Match = _simulation._state
	var port: Port = state.ports_of(FRENCH_ID)[0]
	var start: Vector2 = state.navigation.nearest_navigable(port.position)
	for index: int in 5:
		_add(FRENCH_ID, start + port.position.direction_to(start) * (30.0 + 10.0 * index), 0.0)
	var ship_ids: Array[int] = []
	for ship: Ship in state.ships.values():
		if ship.owner_id == FRENCH_ID:
			ship_ids.append(ship.id)
	port.stockpile[Goods.GOLD] = ship_ids.size()
	assert_str(_simulation.submit(
		FRENCH_ID, LoadingSystem.load_order(ship_ids, port.id, Goods.GOLD)
	)).is_empty()
	_simulation.advance(40.0)
	for ship_id: int in ship_ids:
		assert_int(state.ships[ship_id].cargo).is_equal(Goods.GOLD)
		assert_bool(state.navigation.is_navigable(state.ships[ship_id].position)).is_true()
	_assert_nobody_touches()


func _start(map: SeaMap, starts: Array[Vector2], ports: Array[Vector2]) -> void:
	var factions: Array[int] = [Faction.FRENCH, Faction.PIRATE]
	var config: MatchConfig = (
		MatchConfig.create(factions, starts, _balance.target_score) if map == null
		else MatchConfig.create(factions, starts, _balance.target_score, map, ports)
	)
	_simulation = Simulation.new(config, _balance)


func _add(owner_id: int, place: Vector2, heading: float) -> Ship:
	return _simulation._state.add_ship(owner_id, place, heading)


func _order_move(player_id: int, ship: Ship, target: Vector2) -> void:
	assert_str(_simulation.submit(
		player_id, MovementSystem.move_order([ship.id], target)
	)).is_empty()


## Plus petit écart entre les quilles pendant ce temps.
func _smallest_gap(ship: Ship, other: Ship, duration: float) -> float:
	var smallest: float = INF
	for step: int in roundi(duration / 0.1):
		_simulation.advance(0.1)
		smallest = minf(smallest, CollisionSystem._gap(_balance, ship, other).length())
	return smallest


func _assert_nobody_touches() -> void:
	var ships: Array[Ship] = _simulation._state.ships.values()
	for index: int in ships.size():
		for other: Ship in ships.slice(index + 1):
			assert_bool(CollisionSystem.are_touching(_balance, ships[index], other)).is_false()

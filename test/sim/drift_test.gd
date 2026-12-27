extends GdUnitTestSuite
## Un petit navire vide dérive avec le vent. Une île ronde au centre, la mer autour.

const PLAYER_ID: int = 1
const FOE_ID: int = 2
const AT_SEA := Vector2(-400, 0)
const WAIT: float = 20.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	var map: SeaMap = SeaMap.open_sea()
	map.has_weather = true
	var island: PackedVector2Array = []
	for corner: int in 24:
		island.append(Vector2.from_angle(TAU * corner / 24.0) * 60.0)
	map.islands = [island]
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-800, 700), Vector2(800, 700)], 1000, map
	), _balance))
	_state = _simulation._state
	_state.wind.heading = 0.0
	_state.wind.time_left = 10000.0


func test_an_empty_small_ship_drifts_with_the_wind() -> void:
	for heading: float in [0.0, 2.0, -PI / 2.0]:
		_state.wind.heading = heading
		var ship: Ship = _small()
		ship.heading = 1.0
		var shift: Vector2 = _drift_of(ship)
		assert_vector(shift).is_equal_approx(
			Vector2.from_angle(heading) * _balance.drift_speed * WAIT, Vector2.ONE * 0.1
		)
		assert_float(ship.heading).is_equal(1.0)
		_state.ships.erase(ship.id)


func test_weight_holds_it() -> void:
	var armed: Ship = _small()
	armed.guns = {GunType.HEAVY_CANNON: 1}
	assert_vector(_drift_of(armed)).is_equal(Vector2.ZERO)
	_state.ships.erase(armed.id)
	var loaded: Ship = _small()
	loaded.hold = [Goods.WOOD]
	assert_vector(_drift_of(loaded)).is_equal(Vector2.ZERO)
	loaded.hold.clear()
	_state.add_soldiers(PLAYER_ID, AT_SEA).ship_id = loaded.id
	assert_vector(_drift_of(loaded)).is_equal(Vector2.ZERO)


func test_a_big_ship_or_a_flagship_does_not_drift() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.FRIGATE, ShipClass.WHALER]:
		var ship: Ship = _small()
		ship.ship_class = ship_class
		assert_vector(_drift_of(ship)).is_equal(Vector2.ZERO)
		_state.ships.erase(ship.id)


func test_a_ship_near_its_port_stays() -> void:
	var ship: Ship = _small()
	ship.position = _state.ports_of(PLAYER_ID)[0].position + Vector2(-40, 0)
	assert_vector(_drift_of(ship)).is_equal(Vector2.ZERO)


func test_a_boarded_or_boarding_ship_stays() -> void:
	_balance.boarding_time = 1000.0
	var prey: Ship = _small()
	var pirate: Ship = _small(FOE_ID)
	pirate.position = AT_SEA + Vector2(0, 6)
	prey.hull *= 0.3
	assert_str(_simulation.submit(
		FOE_ID, BoardingSystem.board_order([pirate.id], prey.id)
	)).is_empty()
	_simulation.advance(3.0)
	assert_float(prey.boarding_progress).is_greater(0.0)
	var places: Array[Vector2] = [prey.position, pirate.position]
	_simulation.advance(WAIT)
	assert_vector(prey.position).is_equal_approx(places[0], Vector2.ONE * 0.5)
	assert_vector(pirate.position).is_equal_approx(places[1], Vector2.ONE * 0.5)


## Poussé droit vers l'île, de chaque côté, il s'arrête à distance et des soldats peuvent le
## rejoindre.
func test_the_wind_never_drives_it_aground() -> void:
	_balance.drift_speed = 10.0
	for side: int in 8:
		var ship: Ship = _small()
		ship.position = Vector2.from_angle(TAU * side / 8.0) * 200.0
		_state.wind.heading = (-ship.position).angle()
		_simulation.advance(40.0)
		assert_float(ship.position.length()).is_between(
			60.0 + _balance.landing_range, 62.0 + _balance.mooring_distance
		)
		assert_bool(_state.navigation.is_navigable(ship.position)).is_true()
		_state.ships.erase(ship.id)


func test_it_stays_on_the_map() -> void:
	_balance.drift_speed = 10.0
	var ship: Ship = _small()
	ship.position = Vector2(_state.map.bounds.end.x - 20.0, 0)
	_simulation.advance(WAIT)
	assert_float(ship.position.x).is_less_equal(_state.map.bounds.end.x)


func test_an_order_gets_it_under_way() -> void:
	var ship: Ship = _small()
	_simulation.advance(5.0)
	var goal: Vector2 = ship.position + Vector2(0, 120)
	assert_str(_simulation.submit(PLAYER_ID, MovementSystem.move_order([ship.id], goal))).is_empty()
	_simulation.advance(12.0)
	assert_float(ship.position.distance_to(goal)).is_less(10.0)


func _small(player_id: int = PLAYER_ID) -> Ship:
	var ship: Ship = _state.add_ship(player_id, AT_SEA)
	ship.ship_class = ShipClass.SMALL
	ship.guns.clear()
	ship.hull = _balance.max_hull_of(ship)
	return ship


func _drift_of(ship: Ship) -> Vector2:
	var before: Vector2 = ship.position
	_simulation.advance(WAIT)
	return ship.position - before

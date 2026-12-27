extends GdUnitTestSuite
## Les navires se contournent avant de se toucher, à la taille de chaque classe.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const ISLAND_GAP: float = 46.0
const CONTACT_MARGIN: float = 0.3

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_balance.shot_damage = 0.0
	_start(SeaMap.open_sea())


## Même joueur ou ennemis, petits ou grands, pile en face ou un peu décalés.
func test_ships_face_to_face_cross_without_touching(
	ship_class: int, shift: float, _test_parameters := [
		[ShipClass.NONE, 0.0], [ShipClass.NONE, 3.0], [ShipClass.NONE, -3.0],
		[ShipClass.SHIP_OF_THE_LINE, 0.0], [ShipClass.SHIP_OF_THE_LINE, 4.0],
		[ShipClass.SHIP_OF_THE_LINE, -4.0], [ShipClass.SMALL, 0.0], [ShipClass.FRIGATE, 0.0],
	]
) -> void:
	for other_id: int in [FRENCH_ID, PIRATE_ID]:
		var east: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0, ship_class)
		var west: Ship = _add(other_id, Vector2(120, 100 + shift), PI, ship_class)
		_move(east, Vector2(120, 100))
		_move(west, Vector2(0, 100 + shift))
		assert_int(_touches([east, west], 30.0)).is_equal(0)
		assert_bool(east.has_destination).is_false()
		assert_bool(west.has_destination).is_false()
		_simulation._state.ships.erase(east.id)
		_simulation._state.ships.erase(west.id)


## Des deux côtés, et sans arriver tout à fait en même temps.
func test_crossing_routes_do_not_meet() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SHIP_OF_THE_LINE]:
		for side: float in [-1.0, 1.0]:
			for late: float in [-8.0, 0.0, 8.0]:
				var east: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0, ship_class)
				var other: Ship = _add(
					PIRATE_ID, Vector2(60, 100 - side * (60.0 + late)), side * PI / 2.0, ship_class
				)
				_move(east, Vector2(120, 100))
				_move(other, Vector2(60, 100 + side * 60.0))
				assert_int(_touches([east, other], 30.0)).is_equal(0)
				assert_bool(east.has_destination or other.has_destination).is_false()
				_simulation._state.ships.erase(east.id)
				_simulation._state.ships.erase(other.id)


func test_a_ship_goes_around_an_anchored_one(
	ship_class: int, heading: float, _test_parameters := [
		[ShipClass.NONE, 0.0], [ShipClass.NONE, PI / 2.0], [ShipClass.NONE, 0.7],
		[ShipClass.SHIP_OF_THE_LINE, 0.0], [ShipClass.SHIP_OF_THE_LINE, PI / 2.0],
	]
) -> void:
	var anchored: Ship = _add(PIRATE_ID, Vector2(60, 100), heading, ship_class)
	var moving: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0, ship_class)
	_move(moving, Vector2(120, 100))
	assert_int(_touches([anchored, moving], 30.0)).is_equal(0)
	assert_bool(moving.has_destination).is_false()
	assert_vector(anchored.position).is_equal(Vector2(60, 100))


## Sans personne sur sa route, il va tout droit.
func test_a_ship_far_from_the_route_changes_nothing() -> void:
	_add(PIRATE_ID, Vector2(60, 130), 0.0)
	var moving: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0)
	_move(moving, Vector2(120, 100))
	_simulation.advance(4.0)
	assert_float(moving.position.y).is_equal(100.0)


func test_six_ships_pass_a_strait_without_blocking_nor_running_aground() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SHIP_OF_THE_LINE]:
		_start(_strait())
		var fleet: Array[Ship] = []
		var ids: Array[int] = []
		for index: int in 6:
			var ship: Ship = _add(
				FRENCH_ID, Vector2(-120 - 20 * (index / 3), 18 * (index % 3 - 1)), 0.0, ship_class
			)
			fleet.append(ship)
			ids.append(ship.id)
		assert_str(_simulation.submit(
			FRENCH_ID, MovementSystem.move_order(ids, Vector2(170, 0))
		)).is_empty()
		for _step: int in 900:
			_simulation.advance(0.1)
			for ship: Ship in fleet:
				assert_bool(_simulation._state.navigation.is_navigable(ship.position)).is_true()
		for ship: Ship in fleet:
			assert_bool(ship.has_destination).is_false()
			assert_float(ship.position.x).is_greater(100.0)


## Deux flottes se croisent dans le même détroit.
func test_two_groups_cross_in_a_strait() -> void:
	_start(_strait())
	var east: Array[int] = []
	var west: Array[int] = []
	for index: int in 3:
		east.append(_add(FRENCH_ID, Vector2(-120, 18 * (index - 1)), 0.0).id)
		west.append(_add(PIRATE_ID, Vector2(120, 18 * (index - 1)), PI).id)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order(east, Vector2(150, 0)))
	_simulation.submit(PIRATE_ID, MovementSystem.move_order(west, Vector2(-150, 0)))
	_simulation.advance(80.0)
	for id: int in east + west:
		assert_bool(_simulation._state.ships[id].has_destination).is_false()


## Un navire à l'arrêt juste au coude d'une route qui contourne une île.
func test_a_ship_anchored_on_a_waypoint_is_avoided_too() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SHIP_OF_THE_LINE]:
		_start(_cape())
		var moving: Ship = _add(FRENCH_ID, Vector2(-100, 60), 0.0, ship_class)
		_move(moving, Vector2(100, 60))
		_simulation.advance(Simulation.STEP)
		assert_int(moving.route.size()).is_greater(1)
		var anchored: Ship = _add(PIRATE_ID, moving.route[0], 0.0, ship_class)
		assert_int(_touches([moving, anchored], 60.0)).is_equal(0)
		assert_bool(moving.has_destination).is_false()


func test_two_ships_meet_at_a_cape() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SHIP_OF_THE_LINE]:
		_start(_cape())
		var east: Ship = _add(FRENCH_ID, Vector2(-100, 60), 0.0, ship_class)
		var west: Ship = _add(PIRATE_ID, Vector2(100, 60), PI, ship_class)
		_move(east, Vector2(100, 60))
		_move(west, Vector2(-100, 60))
		assert_int(_touches([east, west], 60.0)).is_equal(0)
		assert_bool(east.has_destination or west.has_destination).is_false()
		assert_bool(_simulation._state.navigation.is_navigable(east.position)).is_true()


## Le même trajet, au pas près, qu'il y ait ou non un navire que son joueur ne voit pas.
func test_avoiding_never_betrays_a_hidden_ship() -> void:
	_balance.ship_vision = 40.0
	var paths: Array[PackedVector2Array] = []
	for is_there: bool in [false, true]:
		_start(SeaMap.open_sea())
		var moving: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0)
		_move(moving, Vector2(300, 100))
		if is_there:
			_add(PIRATE_ID, Vector2(100, 100), PI / 2.0)
		var path: PackedVector2Array = []
		while moving.position.x < 100.0 - _balance.ship_vision - 1.0:
			_simulation.advance(Simulation.STEP)
			path.append(moving.position)
		paths.append(path)
	assert_int(paths[0].size()).is_greater(20)
	assert_array(Array(paths[1])).is_equal(Array(paths[0]))


## L'éviter rendrait tout abordage impossible.
func test_nobody_swerves_from_its_target_nor_from_its_hunter() -> void:
	var prey: Ship = _add(FRENCH_ID, Vector2(0, 100), 0.0)
	var hunter: Ship = _add(PIRATE_ID, Vector2(60, 100), PI)
	prey.hull = 10.0
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([hunter.id], prey.id))
	_move(prey, Vector2(200, 100))
	_simulation.advance(0.5)
	assert_float(prey.position.y).is_equal(100.0)
	_simulation.advance(40.0)
	assert_int(prey.owner_id).is_equal(PIRATE_ID)


## Une île en pointe, entre le départ et l'arrivée.
func _cape() -> SeaMap:
	var map: SeaMap = SeaMap.open_sea()
	map.islands = [PackedVector2Array([Vector2(0, -20), Vector2(40, 200), Vector2(-40, 200)])]
	return map


## Deux îles longues, avec la place d'un navire et demi entre leurs côtes.
func _strait() -> SeaMap:
	var map: SeaMap = SeaMap.open_sea()
	var half: float = ISLAND_GAP / 2.0
	map.islands = [
		PackedVector2Array([
			Vector2(-60, half), Vector2(60, half), Vector2(60, half + 120), Vector2(-60, half + 120)
		]),
		PackedVector2Array([
			Vector2(-60, -half - 120), Vector2(60, -half - 120), Vector2(60, -half), Vector2(-60, -half)
		]),
	]
	return map


func _start(map: SeaMap) -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-900, 900), Vector2(900, 900)], 1000, map,
		[Vector2(-900, 950), Vector2(900, 950)]
	), _balance)


func _add(
	owner_id: int, place: Vector2, heading: float, ship_class: int = ShipClass.NONE
) -> Ship:
	return _simulation._state.add_ship(owner_id, place, heading, ship_class)


func _move(ship: Ship, target: Vector2) -> void:
	assert_str(_simulation.submit(
		ship.owner_id, MovementSystem.move_order([ship.id], target)
	)).is_empty()


## Nombre de pas où deux de ces coques se touchent. CollisionSystem les a déjà repoussées
## bord à bord : un contact se lit donc avec un peu de marge.
func _touches(ships: Array[Ship], duration: float) -> int:
	var count: int = 0
	for _step: int in roundi(duration / Simulation.STEP):
		_simulation.advance(Simulation.STEP)
		for index: int in ships.size():
			for other: Ship in ships.slice(index + 1):
				var gap: float = CollisionSystem._gap(_balance, ships[index], other).length()
				var contact: float = CollisionSystem.contact_of(_balance, ships[index], other)
				count += int(gap < contact + CONTACT_MARGIN)
	return count

extends GdUnitTestSuite
## Phare des naufrageurs : il voit les navires ennemis proches et les ralentit. Le joueur 1 est
## pirate, son phare est près de l'origine ; le 2 est français.

const PIRATE_ID: int = 1
const FRENCH_ID: int = 2
const LIGHT: Vector2 = Vector2(0, -30)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.port_cannon_damage = 0.0
	_balance.port_vision = 5.0
	_balance.ship_vision = 5.0
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.PIRATE, Faction.FRENCH], [Vector2(900, 900), Vector2(900, -900)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(1200, 0)]
	), _balance))
	_state = _simulation._state
	_port = _state.ports_of(PIRATE_ID)[0]


func test_it_shows_the_enemy_ships_as_far_as_any_lighthouse() -> void:
	for level: int in [0, 1, 2, 3]:
		_set_light(level)
		var reach: float = _balance.lighthouse_vision[level - 1] if level > 0 else 0.0
		assert_bool(_sees_enemy_at(reach + 6.0)).is_false()
		if level > 0:
			assert_bool(_sees_enemy_at(reach - 1.0)).is_true()


func test_it_slows_enemies_but_not_its_own_ships() -> void:
	var usual: float = _distance_sailed(2)
	_set_light(1)
	assert_float(_distance_sailed(2)).is_equal_approx(usual * 0.8, 0.1)
	assert_float(_distance_sailed(1)).is_equal_approx(usual, 0.1)
	_set_light(0)
	assert_float(_distance_sailed(2)).is_equal_approx(usual, 0.1)


func test_two_lights_do_not_slow_twice() -> void:
	_set_light(1)
	var once: float = _distance_sailed(2)
	_state.add_port(PIRATE_ID, Vector2(0, -80)).add_building(
		Building.WRECKERS_LIGHT, Vector2(0, -90)
	)
	assert_float(_distance_sailed(2)).is_equal_approx(once, 0.1)


func test_a_taken_light_turns_against_the_pirates() -> void:
	var usual: float = _distance_sailed(1)
	_set_light(1)
	_state.transfer_port(_port, FRENCH_ID)
	assert_float(_distance_sailed(1)).is_equal_approx(usual * 0.8, 0.1)
	assert_float(_distance_sailed(2)).is_equal_approx(usual, 0.1)


## 0 : pas de phare.
func _set_light(level: int) -> void:
	if _port.has_building(Building.WRECKERS_LIGHT):
		_port.remove_building(0)
	if level > 0:
		_port.add_building(Building.WRECKERS_LIGHT, LIGHT)
		_port.building_levels[0] = level


func _sees_enemy_at(distance: float) -> bool:
	_state.ships[2].position = LIGHT + Vector2(0, -distance)
	return _simulation.view_for(PIRATE_ID).ships.has(2)


func _distance_sailed(id: int) -> float:
	var ship: Ship = _state.ships[id]
	ship.position = LIGHT + Vector2(-50, -40)
	ship.heading = 0.0
	_simulation.submit(ship.owner_id, MovementSystem.move_order([id], ship.position + Vector2(600, 0)))
	_simulation.advance(3.0)
	var sailed: float = ship.position.x - LIGHT.x + 50.0
	ship.cancel_orders()
	ship.position = Vector2(900, 900.0 if id == 1 else -900.0)
	return sailed

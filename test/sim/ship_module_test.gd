extends GdUnitTestSuite
## Modules des navires. Navires 1, 2 et 3 : français, espagnol et pirate, chacun près
## de son port.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 3

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.port_cannon_damage = 0.0
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE],
		[Vector2(20, 0), Vector2(20, 600), Vector2(20, 1200)], 1000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 600), Vector2(0, 1200)]
	), _balance))
	for port: Port in _state().ports.values():
		for goods: int in Goods.ALL:
			port.stockpile[goods] = 20


func test_each_level_opens_one_choice_between_at_least_two_modules() -> void:
	for player_id: int in [1, 2, 3]:
		var faction: int = _state().players[player_id].faction
		for level: int in [1, 2, 3]:
			_ship(player_id).level = level
			var choices: Array[int] = ShipModule.open_choices(_ship(player_id), faction)
			assert_int(choices.size()).is_greater_equal(2)
			assert_str(_install(player_id, choices[0])).is_empty()
			# Un seul par niveau, et l'autre est perdu.
			assert_array(ShipModule.open_choices(_ship(player_id), faction)).is_empty()
			for module: int in choices:
				assert_str(_install(player_id, module)).is_not_empty()
		assert_int(_seen(player_id, player_id).modules.size()).is_equal(3)


func test_a_late_module_comes_before_the_next_one() -> void:
	_ship(1).level = 3
	assert_str(_install(FRENCH_ID, ShipModule.LONG_GUNS)).is_not_empty()
	assert_str(_install(FRENCH_ID, ShipModule.LARGE_HOLD)).is_empty()
	assert_str(_install(FRENCH_ID, ShipModule.LONG_GUNS)).is_empty()


func test_it_is_paid_and_refused_far_from_a_port_or_without_goods() -> void:
	var port: Port = _state().ports_of(FRENCH_ID)[0]
	_ship(1).position = Vector2(_balance.port_repair_range + 5.0, 0)
	assert_str(_install(FRENCH_ID, ShipModule.LARGE_HOLD)).contains("port")
	_ship(1).position = Vector2(20, 0)
	port.stockpile = {Goods.WOOD: 2, Goods.STONE: 5}
	assert_str(_install(FRENCH_ID, ShipModule.LARGE_HOLD)).contains("bois")
	assert_array(_ship(1).modules).is_empty()
	port.stockpile[Goods.WOOD] = 5
	assert_str(_install(FRENCH_ID, ShipModule.LARGE_HOLD)).is_empty()
	assert_int(port.stock_of(Goods.WOOD)).is_equal(2)
	assert_int(port.stock_of(Goods.STONE)).is_equal(4)


func test_nobody_equips_the_ship_of_another() -> void:
	assert_str(_simulation.submit(
		PIRATE_ID, ModuleSystem.install_order(1, ShipModule.REINFORCED_SAILS)
	)).is_not_empty()


## Le numéro d'un module ne doit pas être pris pour celui d'un navire caché.
func test_a_hidden_ship_never_prevents_a_purchase() -> void:
	_balance.ship_vision = 50.0
	_balance.port_vision = 50.0
	_ship(1).level = 3
	assert_int(_simulation.view_for(FRENCH_ID).ships.size()).is_equal(1)
	for level: int in [1, 2, 3]:
		assert_str(_install(FRENCH_ID, ShipModule.choices(level, Faction.FRENCH)[0])).is_empty()


func test_every_module_can_be_paid_by_those_who_choose_it() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		for level: int in [1, 2, 3]:
			for module: int in ShipModule.choices(level, faction):
				for goods: int in _balance.module_cost[module]:
					assert_bool(Goods.can_obtain(faction, goods)).is_true()


func test_sails_and_hold_change_the_speed() -> void:
	var usual: float = _distance_sailed(1, [])
	assert_float(_distance_sailed(1, [ShipModule.REINFORCED_SAILS])).is_equal_approx(usual * 1.15, 0.1)
	assert_float(_distance_sailed(1, [ShipModule.LARGE_HOLD])).is_equal_approx(usual * 0.9, 0.1)


func test_the_large_hold_carries_one_more_cargo() -> void:
	_install(FRENCH_ID, ShipModule.LARGE_HOLD)
	var port: Port = _state().ports_of(FRENCH_ID)[0]
	_ship(1).position = port.position + Vector2(15, 0)
	_simulation.submit(FRENCH_ID, LoadingSystem.load_order([1], port.id, Goods.FURS))
	_simulation.advance(1.0)
	assert_array(_seen(FRENCH_ID, 1).hold).is_equal([Goods.FURS, Goods.FURS])


func test_grapnels_shorten_a_boarding() -> void:
	_install(PIRATE_ID, ShipModule.GRAPNELS)
	_ship(1).hull = 10.0
	_ship(1).position = _ship(3).position + Vector2(5, 0)
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([3], 1))
	_simulation.advance(_balance.boarding_time * _balance.ship_stats[ShipType.BRIG].boarding_time * 0.6 + 0.1)
	assert_int(_ship(1).owner_id).is_equal(PIRATE_ID)


func test_long_guns_shoot_farther() -> void:
	TestBalance.sure_shots(_balance)
	var reach: float = _balance.gun_stats[GunType.SHORT].reach
	_ship(3).position = _ship(1).position + Vector2(0, reach * 1.2)
	_simulation.advance(Simulation.STEP)
	var hull: float = _ship(3).hull
	assert_float(hull).is_equal(_balance.max_hull_of(_ship(3)))
	_ship(1).modules = [ShipModule.LARGE_HOLD, ShipModule.LONG_GUNS]
	_simulation.advance(Simulation.STEP)
	assert_float(_ship(3).hull).is_less(hull)


func test_light_carriages_reload_faster() -> void:
	_ship(1).modules = [ShipModule.LARGE_HOLD, ShipModule.LIGHT_CARRIAGES]
	_ship(3).position = _ship(1).position + Vector2(0, 15)
	_simulation.advance(Simulation.STEP)
	var reload: float = maxf(_seen(FRENCH_ID, 1).larboard_reload, _seen(FRENCH_ID, 1).starboard_reload)
	assert_float(reload).is_equal_approx(_balance.gun_reload_time * 0.75, 0.01)


func test_a_doubled_hull_adds_its_points_at_once() -> void:
	_ship(1).level = 3
	_ship(1).modules = [ShipModule.LARGE_HOLD, ShipModule.LONG_GUNS]
	_ship(1).hull -= 40.0
	_install(FRENCH_ID, ShipModule.DOUBLED_HULL)
	var full: float = _balance.max_hull * 1.25
	assert_float(_balance.max_hull_of(_seen(PIRATE_ID, 1))).is_equal_approx(full, 0.01)
	assert_float(_seen(PIRATE_ID, 1).hull).is_equal_approx(full - 40.0, 0.01)


func test_a_large_rudder_turns_faster() -> void:
	var turns: Array[float] = []
	for modules: Array in [[], [ShipModule.LARGE_RUDDER]]:
		var ship: Ship = _ship(1)
		ship.modules.assign(modules)
		ship.heading = 0.0
		_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], ship.position + Vector2(-300, 1)))
		_simulation.advance(0.5)
		turns.append(absf(ship.heading))
	assert_float(turns[1]).is_equal_approx(turns[0] * 1.4, 0.01)


func test_a_captured_ship_keeps_its_modules() -> void:
	_install(FRENCH_ID, ShipModule.LARGE_HOLD)
	_ship(1).hull = 10.0
	_ship(1).position = _ship(3).position + Vector2(5, 0)
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([3], 1))
	_simulation.advance(3.0)
	assert_int(_ship(1).owner_id).is_equal(PIRATE_ID)
	assert_array(_seen(PIRATE_ID, 1).modules).is_equal([ShipModule.LARGE_HOLD])


func _distance_sailed(id: int, modules: Array[int]) -> float:
	var ship: Ship = _ship(id)
	ship.modules = modules
	ship.position = Vector2(20, 0)
	ship.heading = 0.0
	_simulation.submit(id, MovementSystem.move_order([id], Vector2(800, 0)))
	_simulation.advance(5.0)
	return ship.position.x - 20.0


func _install(player_id: int, module: int) -> String:
	return _simulation.submit(player_id, ModuleSystem.install_order(player_id, module))


func _state() -> Match:
	return _simulation._state


func _ship(id: int) -> Ship:
	return _state().ships[id]


## Ce que ce joueur reçoit par le réseau.
func _seen(player_id: int, ship_id: int) -> Ship:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).ships[ship_id]

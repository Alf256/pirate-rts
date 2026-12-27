extends GdUnitTestSuite
## Un navire propre à chaque camp : frégate française, galion espagnol, brigantin
## pirate. Navires 1, 2 et 3, chacun à son joueur.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE],
		[Vector2.ZERO, Vector2(0, 300), Vector2(0, 600)], 1000, SeaMap.open_sea(),
		[Vector2(-900, 0), Vector2(-900, 300), Vector2(-900, 600)]
	), _balance))


func test_each_faction_starts_with_and_builds_its_own_type() -> void:
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		assert_int(_seen(player_id, player_id).type).is_equal(player_id - 1)
	_state().ports_of(SPANISH_ID)[0].stockpile = {Goods.WOOD: 9, Goods.FOOD: 9, Goods.STONE: 9}
	_submit(SPANISH_ID, ConstructionSystem.build_order(_state().ports_of(SPANISH_ID)[0].id))
	_simulation.advance(_balance.ship_build_time + 1.0)
	for ship: Ship in _simulation.view_for(SPANISH_ID).own_ships():
		assert_int(ship.type).is_equal(ShipType.GALLEON)


func test_no_two_types_share_their_strengths() -> void:
	var stats: Dictionary[int, ShipStats] = _balance.ship_stats
	var frigate: ShipStats = stats[ShipType.FRIGATE]
	var galleon: ShipStats = stats[ShipType.GALLEON]
	var brig: ShipStats = stats[ShipType.BRIG]
	assert_float(frigate.turn_rate).is_greater(maxf(galleon.turn_rate, brig.turn_rate))
	assert_float(frigate.long_shot_range).is_greater(maxf(galleon.long_shot_range, brig.long_shot_range))
	assert_float(galleon.hull).is_greater(maxf(frigate.hull, brig.hull))
	assert_float(galleon.speed).is_less(minf(frigate.speed, brig.speed))
	assert_int(galleon.holds).is_equal(2)
	assert_float(brig.speed).is_greater(frigate.speed)
	assert_float(brig.hull).is_less(frigate.hull)
	assert_float(brig.boarding_time).is_less(minf(frigate.boarding_time, galleon.boarding_time))


func test_the_brig_outruns_the_frigate_which_outruns_the_galleon() -> void:
	for id: int in [1, 2, 3]:
		_submit(id, MovementSystem.move_order([id], _ship(id).position + Vector2(900, 0)))
	_simulation.advance(20.0)
	assert_float(_ship(3).position.x).is_greater(_ship(1).position.x)
	assert_float(_ship(1).position.x).is_greater(_ship(2).position.x)


func test_the_frigate_shoots_farther() -> void:
	for id: int in [1, 2]:
		_submit(id, LongShotSystem.charge_order([id]))
	_simulation.advance(_balance.long_shot_charge_time + 0.1)
	for id: int in [1, 2]:
		_submit(id, LongShotSystem.fire_order([id], _ship(id).position + Vector2(200, 0)))
	var reach: Dictionary[int, float] = {}
	for shot: LongShot in _state().shots.values():
		reach[shot.ship_id] = shot.remaining
	assert_float(reach[1]).is_equal_approx(_balance.long_shot_max_range_of(_ship(1)), 0.1)
	assert_float(reach[1]).is_greater(reach[2])


func test_the_galleon_sells_two_cargoes_in_one_voyage() -> void:
	var port: Port = _state().ports_of(SPANISH_ID)[0]
	port.stockpile = {Goods.FURS: 1}
	_ship(2).position = port.position + Vector2(12, 0)
	var order: Order = LoadingSystem.load_order([2], port.id, Goods.FURS)
	assert_str(_submit(SPANISH_ID, order)).is_empty()
	_simulation.advance(1.0)
	assert_array(_seen(SPANISH_ID, 2).hold).is_equal([Goods.FURS])
	# Il attend la deuxième.
	assert_int(_seen(SPANISH_ID, 2).loading_port_id).is_equal(port.id)
	port.add_goods(Goods.FURS)
	_simulation.advance(1.0)
	assert_array(_seen(FRENCH_ID, 2).hold).is_equal([Goods.FURS, Goods.FURS])
	assert_int(_seen(SPANISH_ID, 2).loading_port_id).is_equal(0)
	port.add_goods(Goods.FURS)
	assert_str(_submit(SPANISH_ID, order)).contains("pleine")
	_ship(2).position = Vector2(_state().map.europe_edge_x(), 300)
	_simulation.advance(0.1)
	assert_int(_state().players[SPANISH_ID].score).is_equal(_balance.export_points * 2)
	assert_int(_state().voyages[2].ship.experience).is_equal(2)
	assert_bool(_state().voyages[2].ship.has_cargo).is_false()


func test_a_galleon_can_leave_with_a_single_cargo() -> void:
	_ship(2).cargo = Goods.FURS
	_ship(2).position = Vector2(_state().map.europe_edge_x(), 300)
	_simulation.advance(0.1)
	assert_int(_state().players[SPANISH_ID].score).is_equal(_balance.export_points)


func test_a_captured_ship_keeps_its_type_and_each_cargo_counts() -> void:
	_ship(2).hold = [Goods.FURS, Goods.GOLD]
	_ship(2).hull = 10.0
	_ship(3).position = _ship(2).position + Vector2(5, 0)
	_submit(PIRATE_ID, BoardingSystem.board_order([3], 2))
	_simulation.advance(_balance.boarding_time_of(_ship(3)) + 0.2)
	assert_int(_ship(2).owner_id).is_equal(PIRATE_ID)
	assert_int(_seen(PIRATE_ID, 2).type).is_equal(ShipType.GALLEON)
	assert_array(_ship(2).hold).is_empty()
	assert_int(_state().players[PIRATE_ID].score).is_equal(
		_balance.boarding_points + 2 * _balance.stolen_cargo_points
	)


func test_the_frigate_turns_at_once() -> void:
	_submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(-900, 1)))
	_simulation.advance(0.5)
	var usual: float = absf(_ship(1).heading)
	_ship(1).heading = 0.0
	assert_str(_submit(FRENCH_ID, AbilitySystem.use_order([1]))).is_empty()
	_simulation.advance(0.5)
	assert_float(absf(_ship(1).heading)).is_greater(usual * 3.0)


func test_the_galleon_shrugs_off_shots_even_from_a_port() -> void:
	_balance.port_gun_level = 1  # Un port neuf a déjà son canon, qui tire partout.
	_balance.port_cannon_arc = TAU
	_submit(SPANISH_ID, AbilitySystem.use_order([2]))
	var hull: float = _ship(2).hull
	_ship(2).take_shot(_balance, 20.0, 1)
	assert_float(hull - _ship(2).hull).is_equal_approx(
		20.0 * _balance.ship_stats[ShipType.GALLEON].ability_effect, 0.01
	)
	_ship(1).position = _ship(2).position + Vector2(0, -20)
	hull = _ship(2).hull
	_submit(FRENCH_ID, WideShotSystem.wide_shot_order([1], _ship(2).position))
	assert_float(hull - _ship(2).hull).is_equal_approx(_balance.wide_shot_damage / 2.0, 0.01)
	_ship(2).position = _state().ports_of(PIRATE_ID)[0].position + Vector2(20, 0)
	_ship(1).position = Vector2(500, 0)
	hull = _ship(2).hull
	_simulation.advance(0.1)
	assert_float(hull - _ship(2).hull).is_equal_approx(_balance.port_cannon_damage / 2.0, 0.01)


func test_the_brig_sprints() -> void:
	_submit(PIRATE_ID, MovementSystem.move_order([3], Vector2(900, 600)))
	_simulation.advance(1.0)
	var usual: float = _ship(3).position.x
	_submit(PIRATE_ID, AbilitySystem.use_order([3]))
	var start: float = _ship(3).position.x
	_simulation.advance(1.0)
	assert_float(_ship(3).position.x - start).is_greater(usual * 1.3)


func test_an_ability_ends_then_has_to_be_waited_for() -> void:
	var stats: ShipStats = _balance.ship_stats[ShipType.GALLEON]
	_submit(SPANISH_ID, AbilitySystem.use_order([2]))
	assert_str(_submit(SPANISH_ID, AbilitySystem.use_order([2]))).contains("recharge")
	# L'adversaire voit qu'elle est active, pas quand elle finit ni revient.
	assert_bool(_seen(FRENCH_ID, 2).is_ability_active()).is_true()
	assert_float(_seen(FRENCH_ID, 2).ability_left).is_equal(1.0)
	assert_float(_seen(FRENCH_ID, 2).ability_reload).is_equal(0.0)
	assert_float(_seen(SPANISH_ID, 2).ability_reload).is_equal(stats.ability_reload_time)
	_simulation.advance(stats.ability_time + 0.1)
	assert_bool(_seen(FRENCH_ID, 2).is_ability_active()).is_false()
	assert_str(_submit(SPANISH_ID, AbilitySystem.use_order([2]))).is_not_empty()
	_simulation.advance(stats.ability_reload_time - stats.ability_time)
	assert_str(_submit(SPANISH_ID, AbilitySystem.use_order([2]))).is_empty()


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _state() -> Match:
	return _simulation._state


func _ship(id: int) -> Ship:
	return _state().ships[id]


## Ce que ce joueur reçoit par le réseau.
func _seen(player_id: int, ship_id: int) -> Ship:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).ships[ship_id]

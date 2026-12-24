extends GdUnitTestSuite
## Tous les navires partent avec le cap 0, donc l'avant vers +X.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3

var _balance: Balance
var _near: float


func before_test() -> void:
	_balance = Balance.new()
	# Le port de départ est tout près : sans effet ici, il a ses propres tests.
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 5000.0  # Le brouillard a ses propres tests.
	_near = _balance.broadside_range * 0.75


func test_only_the_flanks_fire(
	direction: Vector2,
	hits: bool,
	_test_parameters := [
		[Vector2.RIGHT, false], [Vector2.LEFT, false], [Vector2.DOWN, true], [Vector2.UP, true]
	]
) -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, direction * _near])
	simulation.advance(Simulation.STEP)
	var expected: float = _balance.max_hull - (_balance.broadside_damage if hits else 0.0)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(expected)


func test_no_broadside_out_of_range() -> void:
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _balance.broadside_range + 1.0)]
	)
	simulation.advance(_balance.broadside_reload_time * 2.0)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_balance.max_hull)


func test_each_flank_fires_and_reloads_separately() -> void:
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _near), Vector2(0, -_near)]
	)
	simulation.advance(_balance.broadside_reload_time * 0.5)
	for enemy_id: int in [PIRATE_ID, SPANISH_ID]:
		assert_float(_hull(simulation, enemy_id)).is_equal(
			_balance.max_hull - _balance.broadside_damage
		)
	simulation.advance(_balance.broadside_reload_time)
	for enemy_id: int in [PIRATE_ID, SPANISH_ID]:
		assert_float(_hull(simulation, enemy_id)).is_equal(
			_balance.max_hull - 2.0 * _balance.broadside_damage
		)


func test_flank_prefers_the_ordered_target_to_a_nearer_enemy() -> void:
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _near), Vector2(0, _near * 0.5)]
	)
	_attack(simulation, PIRATE_ID)
	simulation.advance(Simulation.STEP)
	var shots: Array[MatchEvent] = _events(simulation, BroadsideSystem.FIRED).filter(
		func(event: MatchEvent) -> bool: return event.data["ship_id"] == 1
	)
	assert_int(shots.size()).is_equal(1)
	assert_int(shots[0].data["target_id"]).is_equal(_ship(simulation, PIRATE_ID).id)


func test_attack_brings_a_flank_to_bear(
	start: Vector2,
	target_destination: Vector2,
	_test_parameters := [
		[Vector2(150, 0), Vector2(150, 0)],
		[Vector2(-150, 10), Vector2(-150, 10)],
		[Vector2(30, 0), Vector2(30, 0)],
		[Vector2(3, 0), Vector2(3, 0)],
		[Vector2(150, 0), Vector2(150, 80)],
	]
) -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, start])
	var enemy_ship: Ship = _ship(simulation, PIRATE_ID)
	simulation.submit(PIRATE_ID, MovementSystem.move_order([enemy_ship.id], target_destination))
	assert_str(_attack(simulation, PIRATE_ID)).is_empty()
	simulation.advance(45.0)
	var shots: Array[MatchEvent] = _events(simulation, BroadsideSystem.FIRED).filter(
		func(event: MatchEvent) -> bool: return event.data["ship_id"] == 1
	)
	assert_int(shots.size()).is_greater_equal(3)


func test_move_order_cancels_the_attack() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(200, 0)])
	_attack(simulation, PIRATE_ID)
	simulation.advance(1.0)
	var away := Vector2(-50, 0)
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], away))
	simulation.advance(30.0)
	var ship: Ship = _ship(simulation, FRENCH_ID)
	assert_int(ship.attack_target_id).is_equal(0)
	assert_float(ship.position.distance_to(away)).is_less_equal(_balance.ship_arrival_radius)


func test_invalid_attacks_are_rejected() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(200, 0)])
	var none: Array[int] = []
	assert_str(simulation.submit(FRENCH_ID, AttackSystem.attack_order(none, 2))).is_not_empty()
	assert_str(simulation.submit(FRENCH_ID, AttackSystem.attack_order([1], 99))).is_not_empty()
	assert_str(simulation.submit(FRENCH_ID, AttackSystem.attack_order([1], 1))).is_not_empty()
	assert_str(simulation.submit(FRENCH_ID, AttackSystem.attack_order([2], 1))).is_not_empty()


func test_enemy_does_not_know_who_is_targeted() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(200, 0)])
	_attack(simulation, PIRATE_ID)
	assert_int(simulation.view_for(FRENCH_ID).ships[1].attack_target_id).is_equal(2)
	assert_int(simulation.view_for(PIRATE_ID).ships[1].attack_target_id).is_equal(0)


func test_equal_duel_sinks_both_ships_without_points() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	var volleys: float = ceilf(_balance.max_hull / _balance.broadside_damage)
	simulation.advance((volleys - 1.0) * _balance.broadside_reload_time - 1.0)
	assert_int(simulation.view_for(FRENCH_ID).ships.size()).is_equal(2)
	simulation.advance(2.0)
	var view: PlayerView = simulation.view_for(FRENCH_ID)
	for ship: Ship in view.ships.values():
		assert_bool(ship.is_rescue).is_true()
	assert_int(_events(simulation, SinkingSystem.SUNK).size()).is_equal(2)
	for player: Player in view.players.values():
		assert_int(player.score).is_equal(0)


func test_attacker_stops_once_its_target_has_sunk() -> void:
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _near), Vector2(0, _near * 2.0)]
	)
	_attack(simulation, PIRATE_ID)
	for _second: int in 90:
		simulation.advance(1.0)
		if not simulation.view_for(FRENCH_ID).ships.has(2):
			break
	assert_bool(simulation.view_for(FRENCH_ID).ships.has(2)).is_false()
	simulation.advance(Simulation.STEP)
	var ship: Ship = _ship(simulation, FRENCH_ID)
	assert_int(ship.attack_target_id).is_equal(0)
	assert_bool(ship.has_destination).is_false()


func _simulation(positions: Array[Vector2]) -> Simulation:
	var factions: Array[int] = [Faction.FRENCH, Faction.PIRATE, Faction.SPANISH]
	return Simulation.new(
		MatchConfig.create(factions.slice(0, positions.size()), positions, _balance.target_score),
		_balance
	)


func _attack(simulation: Simulation, enemy_id: int) -> String:
	return simulation.submit(
		FRENCH_ID, AttackSystem.attack_order([1], _ship(simulation, enemy_id).id)
	)


func _ship(simulation: Simulation, player_id: int) -> Ship:
	return simulation.view_for(player_id).own_ships()[0]


func _hull(simulation: Simulation, player_id: int) -> float:
	return _ship(simulation, player_id).hull


func _events(simulation: Simulation, type: StringName) -> Array[MatchEvent]:
	return simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == type
	)

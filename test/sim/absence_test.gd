extends GdUnitTestSuite

const ABSENT_ID: int = 1
const PIRATE_ID: int = 2


func test_absent_players_ships_stop() -> void:
	var simulation: Simulation = _simulation(500.0)
	simulation.submit(ABSENT_ID, MovementSystem.move_order([_ship(simulation).id], Vector2(100, 0)))
	simulation.advance(2.0)
	simulation.set_absent(ABSENT_ID, true)
	var stopped: Vector2 = _ship(simulation).position
	simulation.advance(3.0)
	assert_vector(_ship(simulation).position).is_equal(stopped)
	assert_bool(simulation.view_for(PIRATE_ID).players[ABSENT_ID].is_absent).is_true()


func test_absent_players_ships_stop_chasing() -> void:
	var simulation: Simulation = _simulation(200.0)
	var target: Ship = simulation.view_for(PIRATE_ID).own_ships()[0]
	simulation.submit(ABSENT_ID, AttackSystem.attack_order([_ship(simulation).id], target.id))
	simulation.advance(2.0)
	simulation.set_absent(ABSENT_ID, true)
	var stopped: Vector2 = _ship(simulation).position
	simulation.advance(3.0)
	assert_vector(_ship(simulation).position).is_equal(stopped)


func test_absent_players_ships_defend_themselves() -> void:
	var balance := Balance.new()
	var simulation: Simulation = _simulation(balance.broadside_range / 2.0)
	simulation.set_absent(ABSENT_ID, true)
	simulation.advance(1.0)
	var enemy: Ship = simulation.view_for(PIRATE_ID).own_ships()[0]
	assert_float(enemy.hull).is_less(balance.max_hull)


## Le pirate est par le travers du navire, donc dans l'angle de tir d'un flanc.
func _simulation(distance: float) -> Simulation:
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, Vector2(0, distance)], 1000
		)
	)


func _ship(simulation: Simulation) -> Ship:
	return simulation.view_for(ABSENT_ID).own_ships()[0]

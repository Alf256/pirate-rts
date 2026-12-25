extends GdUnitTestSuite
## Tir long, de la charge à l'impact. Tous les navires partent avec le cap 0.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _hit_hull: float


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 5000.0
	_balance.wide_shot_damage = 0.0
	_hit_hull = _balance.max_hull - _balance.long_shot_damage


func test_it_falls_at_the_charged_distance_wherever_the_player_points(
	charge: float,
	expected_ratio: float,
	_test_parameters := [[0.0, 0.0], [0.5, 0.5], [1.0, 1.0], [3.0, 1.0]]
) -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	assert_str(_charge(simulation)).is_empty()
	simulation.advance(_balance.long_shot_charge_time * charge)
	assert_str(_fire(simulation, Vector2(300, 0))).is_empty()
	simulation.advance(5.0)
	var landed: MatchEvent = _landed(simulation)
	assert_bool(landed.data["hit"]).is_false()
	var expected: float = lerpf(
		_balance.long_shot_min_range, _balance.long_shot_max_range, expected_ratio
	)
	assert_vector(landed.data["position"]).is_equal_approx(
		Vector2(expected, 0), Vector2.ONE * 0.1
	)
	assert_dict(_received(simulation, FRENCH_ID).shots).is_empty()


func test_the_balls_take_time_and_hit_the_first_enemy_on_their_way() -> void:
	var simulation: Simulation = _simulation(Vector2(38, 1))
	_charge(simulation)
	_fire(simulation, Vector2(100, 0))
	simulation.advance(0.3)
	assert_float(_hull(simulation)).is_equal(_balance.max_hull)
	assert_dict(_received(simulation, PIRATE_ID).shots).has_size(1)
	simulation.advance(1.0)
	assert_float(_hull(simulation)).is_equal(_hit_hull)
	assert_bool(_landed(simulation).data["hit"]).is_true()


## Le même tir, visé là où la cible sera si elle ne change rien.
func test_a_ship_that_changes_course_dodges() -> void:
	for dodges: bool in [false, true]:
		var simulation: Simulation = _simulation(Vector2(35, -10))
		simulation.submit(PIRATE_ID, MovementSystem.move_order([2], Vector2(500, -10)))
		_charge(simulation)
		simulation.advance(_balance.long_shot_charge_time)
		var target: Ship = _received(simulation, PIRATE_ID).ships[2]
		var aim: Vector2 = target.position
		for _step: int in 10:
			var flight: float = aim.length() / _balance.long_shot_speed
			aim = target.position + target.forward() * _balance.ship_speed * flight
		assert_str(_fire(simulation, aim)).is_empty()
		if dodges:
			simulation.submit(PIRATE_ID, MovementSystem.move_order([2], Vector2(90, 500)))
		simulation.advance(4.0)
		assert_float(_hull(simulation)).is_equal(_balance.max_hull if dodges else _hit_hull)


func test_steering_keeps_the_charge() -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	_charge(simulation)
	simulation.advance(1.0)
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(200, 0)))
	simulation.advance(0.5)
	assert_float(_received(simulation, FRENCH_ID).ships[1].long_charge).is_equal_approx(1.5, 0.01)


func test_orders_cannot_shorten_the_charge_or_the_wait() -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	_charge(simulation)
	simulation.advance(1.0)
	for _repeat: int in 20:
		_charge(simulation)
	assert_float(_received(simulation, FRENCH_ID).ships[1].long_charge).is_equal_approx(1.0, 0.01)
	_fire(simulation, Vector2(100, 0))
	assert_str(_charge(simulation)).is_not_empty()
	simulation.advance(_balance.long_shot_reload_time - 0.5)
	assert_str(_charge(simulation)).is_not_empty()
	simulation.advance(0.5)
	assert_str(_charge(simulation)).is_empty()


func test_releasing_without_a_charge_or_after_giving_up_fires_nothing() -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	assert_str(_fire(simulation, Vector2(100, 0))).is_empty()
	_charge(simulation)
	simulation.submit(FRENCH_ID, LongShotSystem.cancel_order([1]))
	_fire(simulation, Vector2(100, 0))
	assert_dict(_received(simulation, FRENCH_ID).shots).is_empty()
	assert_str(_charge(simulation)).is_empty()


func test_a_ship_left_alone_never_uses_it() -> void:
	var simulation: Simulation = _simulation(Vector2(60, 0))
	simulation.submit(FRENCH_ID, AttackSystem.attack_order([1], 2))
	simulation.advance(20.0)
	assert_float(_hull(simulation)).is_equal(_balance.max_hull)


func test_an_absent_player_loses_the_charge() -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	_charge(simulation)
	simulation.set_absent(FRENCH_ID, true)
	assert_bool(_received(simulation, FRENCH_ID).ships[1].is_charging()).is_false()


func test_an_enemy_knows_neither_the_charge_nor_the_wait() -> void:
	var simulation: Simulation = _simulation(Vector2(0, 500))
	_charge(simulation)
	assert_bool(_received(simulation, PIRATE_ID).ships[1].is_charging()).is_false()
	_fire(simulation, Vector2(100, 0))
	assert_float(_received(simulation, PIRATE_ID).ships[1].long_reload).is_equal(0.0)


func test_a_shot_that_hits_a_hidden_ship_tells_only_its_victim() -> void:
	_balance.ship_vision = 20.0
	_balance.port_vision = 0.0
	var simulation: Simulation = _simulation(Vector2(38, 0))
	_charge(simulation)
	_fire(simulation, Vector2(100, 0))
	simulation.advance(2.0)
	assert_float(_hull(simulation)).is_equal(_hit_hull)
	assert_object(_landed(simulation, FRENCH_ID)).is_null()
	assert_object(_landed(simulation, PIRATE_ID)).is_not_null()


func test_the_shot_that_sinks_gives_the_point() -> void:
	var simulation: Simulation = _simulation(Vector2(38, 0))
	simulation._state.ships[2].hull = _balance.long_shot_damage
	_charge(simulation)
	_fire(simulation, Vector2(100, 0))
	simulation.advance(2.0)
	assert_int(_received(simulation, FRENCH_ID).ships[1].experience).is_equal(1)


func _charge(simulation: Simulation) -> String:
	return simulation.submit(FRENCH_ID, LongShotSystem.charge_order([1]))


func _fire(simulation: Simulation, point: Vector2) -> String:
	return simulation.submit(FRENCH_ID, LongShotSystem.fire_order([1], point))


func _landed(simulation: Simulation, player_id: int = FRENCH_ID) -> MatchEvent:
	for event: MatchEvent in simulation.take_events(player_id):
		if event.type == LongShotSystem.LANDED:
			return event
	return null


func _received(simulation: Simulation, player_id: int) -> PlayerView:
	return PlayerView.from_dict(simulation.view_for(player_id).to_dict())


func _hull(simulation: Simulation) -> float:
	return _received(simulation, PIRATE_ID).own_ships()[0].hull


func _simulation(enemy: Vector2) -> Simulation:
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, enemy], _balance.target_score,
			SeaMap.open_sea(), [Vector2(-3000, 0), Vector2(-3000, 900)]
		),
		_balance
	)

extends GdUnitTestSuite
## Tir large. Tous les navires partent avec le cap 0 : bâbord est vers -Y.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3

var _balance: Balance
var _near: float
var _hit_hull: float


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 5000.0
	_near = _balance.wide_shot_range * 0.6
	_hit_hull = _balance.max_hull - _balance.wide_shot_damage


func test_it_hits_every_enemy_over_the_whole_side_and_nobody_on_the_other() -> void:
	_nobody_defends_itself()
	for angle: float in [-0.05, -PI / 4.0, -PI / 2.0, -PI + 0.05]:
		var simulation: Simulation = _simulation(
			[Vector2.ZERO, Vector2.from_angle(angle) * _near, Vector2(0, -_near)]
		)
		assert_str(_fire(simulation, Vector2(0, -500))).is_empty()
		assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull)
		assert_float(_hull(simulation, SPANISH_ID)).is_equal(_hit_hull)
		simulation = _simulation([Vector2.ZERO, Vector2.from_angle(angle) * _near])
		assert_str(_fire(simulation, Vector2(0, 500))).is_empty()
		assert_float(_hull(simulation, PIRATE_ID)).is_equal(_balance.max_hull)


## Un baleinier ne couvre que 90 degrés, au milieu de chaque flanc.
func test_a_whaler_only_hits_abeam() -> void:
	_nobody_defends_itself()
	for degrees: float in [-10.0, -40.0, -50.0, -90.0, -130.0, -140.0, 40.0, 50.0, 90.0, 140.0]:
		var place: Vector2 = Vector2.from_angle(deg_to_rad(degrees)) * _near
		var simulation: Simulation = _simulation([Vector2.ZERO, place])
		(simulation._state.ships.values()[0] as Ship).ship_class = ShipClass.WHALER
		assert_str(_fire(simulation, place)).is_empty()
		var is_abeam: bool = absf(absf(degrees) - 90.0) < 45.0
		assert_bool(_hull(simulation, PIRATE_ID) < _balance.max_hull).is_equal(is_abeam)


func test_it_does_not_reach_further_than_its_range() -> void:
	_nobody_defends_itself()
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _balance.wide_shot_range + 1.0)]
	)
	assert_str(_fire(simulation, Vector2(0, 500))).is_empty()
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_balance.max_hull)


func test_each_flank_waits_on_its_own_and_orders_cannot_shorten_it() -> void:
	_nobody_defends_itself()
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	assert_str(_fire(simulation, Vector2(0, 10))).is_empty()
	assert_str(_fire(simulation, Vector2(0, 10))).is_not_empty()
	assert_str(_fire(simulation, Vector2(0, -10))).is_empty()
	simulation.advance(_balance.wide_shot_reload_time - 0.5)
	assert_str(_fire(simulation, Vector2(0, 10))).is_not_empty()
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull)
	simulation.advance(0.5)
	assert_str(_fire(simulation, Vector2(0, 10))).is_empty()
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull - _balance.wide_shot_damage)


func test_only_the_owner_knows_the_wait() -> void:
	_nobody_defends_itself()
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	_fire(simulation, Vector2(0, 10))
	var own: Ship = _received(simulation, FRENCH_ID).ships[1]
	assert_float(own.starboard_reload).is_equal(_balance.wide_shot_reload_time)
	assert_float(own.larboard_reload).is_equal(0.0)
	assert_float(_received(simulation, PIRATE_ID).ships[1].starboard_reload).is_equal(0.0)


func test_a_ship_without_orders_defends_itself_on_both_sides() -> void:
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _near), Vector2(0, -_near)]
	)
	simulation.advance(1.0)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull)
	assert_float(_hull(simulation, SPANISH_ID)).is_equal(_hit_hull)
	simulation.advance(_balance.wide_shot_reload_time)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull - _balance.wide_shot_damage)


func test_a_ship_just_ordered_leaves_the_shot_to_its_player_then_defends_itself() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(30, _near)])
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(200, 0)))
	simulation.advance(_balance.self_defence_delay - 1.0)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_balance.max_hull)
	simulation.advance(1.2)
	assert_bool(_received(simulation, FRENCH_ID).ships[1].has_destination).is_true()
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull)


func test_a_ship_sent_to_fight_uses_it_at_once() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	simulation.submit(FRENCH_ID, AttackSystem.attack_order([1], 2))
	simulation.advance(Simulation.STEP)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_hit_hull)


func test_nobody_fires_someone_elses_ship() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	assert_str(
		simulation.submit(PIRATE_ID, WideShotSystem.wide_shot_order([1], Vector2.ZERO))
	).is_not_empty()
	assert_str(
		simulation.submit(FRENCH_ID, WideShotSystem.wide_shot_order([], Vector2.ZERO))
	).is_not_empty()


func _nobody_defends_itself() -> void:
	_balance.self_defence_delay = INF


func _fire(simulation: Simulation, point: Vector2) -> String:
	return simulation.submit(FRENCH_ID, WideShotSystem.wide_shot_order([1], point))


func _simulation(positions: Array[Vector2]) -> Simulation:
	var factions: Array[int] = [Faction.FRENCH, Faction.PIRATE, Faction.SPANISH]
	var simulation := Simulation.new(
		MatchConfig.create(factions.slice(0, positions.size()), positions, _balance.target_score),
		_balance
	)
	if _balance.self_defence_delay == INF:
		for ship: Ship in simulation._state.ships.values():
			ship.last_order_time = 0.0
	return simulation


func _received(simulation: Simulation, player_id: int) -> PlayerView:
	return PlayerView.from_dict(simulation.view_for(player_id).to_dict())


func _hull(simulation: Simulation, player_id: int) -> float:
	return _received(simulation, player_id).own_ships()[0].hull

extends GdUnitTestSuite

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.ship_vision = 5000.0  # Le brouillard a ses propres tests.
	var config: MatchConfig = MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, Vector2(500, 0)], _balance.target_score
	)
	_simulation = Simulation.new(config, _balance)


func test_ship_reaches_its_destination_and_stops() -> void:
	var target := Vector2(60, 40)
	assert_str(_order_move(target)).is_empty()
	_simulation.advance(target.length() / _balance.ship_speed + 10.0)
	var arrived: Ship = _ship_of(FRENCH_ID)
	assert_float(arrived.position.distance_to(target)).is_less_equal(_balance.ship_arrival_radius)
	assert_bool(arrived.has_destination).is_false()
	_simulation.advance(5.0)
	assert_vector(_ship_of(FRENCH_ID).position).is_equal(arrived.position)


func test_ship_without_order_stays_in_place() -> void:
	_simulation.advance(10.0)
	assert_vector(_ship_of(FRENCH_ID).position).is_equal(Vector2.ZERO)


func test_ship_never_exceeds_its_speed() -> void:
	_balance.gun_weight = 0.0  # Testé dans gunsmith_test.
	_order_move(Vector2(300, 0))
	_simulation.advance(1.0)
	var before: Vector2 = _ship_of(FRENCH_ID).position
	_simulation.advance(1.0)
	var travelled: float = before.distance_to(_ship_of(FRENCH_ID).position)
	assert_float(travelled).is_equal_approx(_balance.ship_speed, 0.01)


func test_ship_turns_progressively() -> void:
	_order_move(Vector2(-100, 1))
	_simulation.advance(1.0)
	var heading: float = _ship_of(FRENCH_ID).heading
	assert_float(absf(heading)).is_equal_approx(_balance.ship_turn_rate, 0.01)


func test_ship_reaches_any_nearby_point(
	target: Vector2,
	_test_parameters := [[Vector2(0, 3)], [Vector2(-3, 0)], [Vector2(0, -6)], [Vector2(-12, 5)]]
) -> void:
	_order_move(target)
	_simulation.advance(30.0)
	assert_bool(_ship_of(FRENCH_ID).has_destination).is_false()


func test_new_order_replaces_the_previous_one() -> void:
	_order_move(Vector2(100, 0))
	_simulation.advance(1.0)
	_order_move(Vector2(0, 80))
	assert_vector(_ship_of(FRENCH_ID).destination).is_equal(Vector2(0, 80))


func test_player_cannot_move_another_players_ship() -> void:
	var stolen: Order = MovementSystem.move_order([_ship_of(PIRATE_ID).id], Vector2.ZERO)
	assert_str(_simulation.submit(FRENCH_ID, stolen)).is_not_empty()
	_simulation.advance(2.0)
	assert_vector(_ship_of(PIRATE_ID).position).is_equal(Vector2(500, 0))


func test_enemy_destination_is_hidden() -> void:
	_order_move(Vector2(100, 0))
	var ship_id: int = _ship_of(FRENCH_ID).id
	assert_bool(_simulation.view_for(FRENCH_ID).ships[ship_id].has_destination).is_true()
	assert_bool(_simulation.view_for(PIRATE_ID).ships[ship_id].has_destination).is_false()


func _order_move(target: Vector2) -> String:
	return _simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_ship_of(FRENCH_ID).id], target)
	)


func _ship_of(player_id: int) -> Ship:
	return _simulation.view_for(player_id).own_ships()[0]

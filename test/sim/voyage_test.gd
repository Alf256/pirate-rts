extends GdUnitTestSuite
## Export vers l'Europe et retour.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SHIP_ID: int = 1
const EDGE_X: float = 200.0

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_start(Vector2(EDGE_X - 50.0, 30), Vector2(-150, -150))


func test_loaded_merchant_scores_when_leaving_the_map() -> void:
	_leave_for_europe()
	var view: PlayerView = _simulation.view_for(FRENCH_ID)
	assert_int(view.players[FRENCH_ID].score).is_equal(_balance.export_points)
	assert_bool(view.ships.has(SHIP_ID)).is_false()
	assert_float(view.voyages[SHIP_ID].time_left).is_between(
		_balance.voyage_time - 1.0, _balance.voyage_time
	)


func test_travelling_ship_counts_in_the_fleet_and_only_its_owner_knows_about_it() -> void:
	_leave_for_europe()
	assert_int(_simulation.view_for(FRENCH_ID).fleet_size()).is_equal(1)
	assert_int(_simulation._state.fleet_size(FRENCH_ID)).is_equal(1)
	var enemy: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	assert_bool(enemy.ships.has(SHIP_ID)).is_false()
	assert_bool(enemy.voyages.is_empty()).is_true()


func test_travelling_ship_cannot_be_attacked() -> void:
	_start(Vector2(EDGE_X - 50.0, 30), Vector2(EDGE_X - 30.0, 60))
	_leave_for_europe()
	var hull: float = _simulation.view_for(FRENCH_ID).voyages[SHIP_ID].ship.hull
	assert_str(_simulation.submit(PIRATE_ID, AttackSystem.attack_order([2], SHIP_ID))).is_not_empty()
	_simulation.advance(_balance.voyage_time * 0.5)
	assert_float(_simulation.view_for(FRENCH_ID).voyages[SHIP_ID].ship.hull).is_equal(hull)


func test_ship_returns_after_the_voyage_where_it_left_with_an_explorer() -> void:
	_simulation._state.ships[SHIP_ID].has_explorer = false
	_leave_for_europe()
	var time_left: float = _simulation.view_for(FRENCH_ID).voyages[SHIP_ID].time_left
	_simulation.advance(time_left - 0.5)
	assert_bool(_simulation.view_for(FRENCH_ID).ships.has(SHIP_ID)).is_false()
	_simulation.advance(1.0)
	var ship: Ship = _simulation.view_for(FRENCH_ID).ships[SHIP_ID]
	assert_bool(ship.has_explorer).is_true()
	assert_bool(ship.has_cargo).is_false()
	assert_float(ship.position.y).is_equal_approx(30.0, 3.0)
	assert_float(ship.position.x).is_greater(EDGE_X - _balance.europe_edge_width)
	assert_bool(_simulation.view_for(FRENCH_ID).voyages.is_empty()).is_true()


func test_player_chooses_the_return_point() -> void:
	_leave_for_europe()
	var order: Order = VoyageSystem.return_point_order(SHIP_ID, Vector2(-100, -120))
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	_simulation.advance(_balance.voyage_time + 1.0)
	assert_vector(_simulation.view_for(FRENCH_ID).ships[SHIP_ID].position).is_equal(
		Vector2(EDGE_X - _balance.europe_edge_width / 2.0, -120)
	)


func test_return_point_stays_on_the_map() -> void:
	_leave_for_europe()
	_simulation.submit(FRENCH_ID, VoyageSystem.return_point_order(SHIP_ID, Vector2(0, 9000)))
	assert_float(_simulation.view_for(FRENCH_ID).voyages[SHIP_ID].return_point.y).is_equal(200.0)


func test_return_point_is_refused_for_a_ship_that_is_not_the_players_or_not_away() -> void:
	var order: Order = VoyageSystem.return_point_order(SHIP_ID, Vector2.ZERO)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_not_empty()
	_leave_for_europe()
	assert_str(_simulation.submit(PIRATE_ID, order)).is_not_empty()


func test_ship_can_sail_again_after_its_return() -> void:
	_leave_for_europe()
	_simulation.advance(_balance.voyage_time + 1.0)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([SHIP_ID], Vector2(100, 30)))
	_simulation.advance(30.0)
	assert_float(
		_simulation.view_for(FRENCH_ID).ships[SHIP_ID].position.distance_to(Vector2(100, 30))
	).is_less_equal(_balance.ship_arrival_radius)


func test_empty_ship_and_pirate_cannot_leave() -> void:
	_simulation._state.ships[2].cargo = Goods.FURS
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(EDGE_X, 30)))
	_simulation.submit(PIRATE_ID, MovementSystem.move_order([2], Vector2(EDGE_X, -150)))
	_simulation.advance(80.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = _simulation.view_for(player_id)
		assert_int(view.own_ships().size()).is_equal(1)
		assert_float(view.own_ships()[0].position.x).is_greater(
			EDGE_X - _balance.europe_edge_width
		)
		assert_int(view.players[player_id].score).is_equal(0)


func _start(merchant: Vector2, pirate: Vector2) -> void:
	var map := SeaMap.new()
	map.bounds = Rect2(-200, -200, 400, 400)
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE], [merchant, pirate], _balance.target_score, map
		),
		_balance
	)


## Charge le navire sans passer par le port, puis attend son départ.
func _leave_for_europe() -> void:
	_simulation._state.ships[SHIP_ID].cargo = Goods.FURS
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([SHIP_ID], Vector2(EDGE_X, 30)))
	for _step: int in 60:
		_simulation.advance(0.5)
		if not _simulation.view_for(FRENCH_ID).voyages.is_empty():
			return
	fail("Le navire n'est pas parti")

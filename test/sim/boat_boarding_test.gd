extends GdUnitTestSuite
## Abordage à la chaloupe. Le joueur 1 est français, le 2 espagnol, le 3 pirate.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whaler: Ship
var _target: Ship


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.shot_damage = 0.0
	_balance.boat_hit_chance = 0.0
	_balance.port_cannon_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE],
		[Vector2(40, 0), Vector2(0, 1960), Vector2(0, -1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000), Vector2(0, -2000)]
	), _balance)
	_state = _simulation._state
	_whaler = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.WHALER)
	_target = _state.add_ship(SPANISH_ID, PLACE + Vector2(0, 25), 0.0, ShipClass.FRIGATE)
	_target.hull = 20.0


func test_whalers_of_every_side_capture_from_afar() -> void:
	# Une place libre dans la flotte, sinon la prise est sabordée.
	_state.ships.erase(_whaler.id)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var whaler: Ship = _state.add_ship(player_id, PLACE + Vector2(200, 0), 0.0, ShipClass.WHALER)
		var target: Ship = _state.add_ship(
			SPANISH_ID, PLACE + Vector2(200, 25), 0.0, ShipClass.FRIGATE
		)
		target.hull = 20.0
		target.hold = [Goods.GOLD]
		var before: int = _state.players[player_id].score
		assert_str(_board(player_id, whaler, target)).is_empty()
		for _step: int in 300:
			_simulation.advance(0.1)
			if target.owner_id != SPANISH_ID:
				break
			assert_float(whaler.position.distance_to(target.position)).is_greater(
				_balance.boarding_range
			)
		assert_int(target.owner_id).is_equal(player_id)
		assert_int(_state.players[player_id].score - before).is_equal(
			_balance.boarding_points + _balance.stolen_cargo_points
		)
		assert_int(whaler.boats_out).is_equal(0)
		assert_int(whaler.ready_boats(_balance)).is_equal(2)
		_state.ships.erase(whaler.id)
		_state.ships.erase(target.id)


func test_the_boats_row_then_need_the_contact_time() -> void:
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(_balance.whaleboat_time / 2.0)
	assert_int(_whaler.boats_out).is_equal(2)
	assert_float(_whaler.boats_share).is_equal_approx(0.5, 0.05)
	assert_float(_target.boarding_progress).is_equal(0.0)
	_simulation.advance(_balance.whaleboat_time / 2.0 + _balance.boarding_time / 2.0)
	assert_float(_target.boarding_progress).is_between(0.3, 0.7)


func test_a_solid_target_is_not_boarded() -> void:
	_target.hull = _balance.max_hull_of(_target)
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(20.0)
	assert_int(_whaler.boats_out).is_equal(0)
	assert_int(_target.owner_id).is_equal(SPANISH_ID)


func test_a_target_that_gets_away_costs_a_boat() -> void:
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(2.0)
	_target.position = _whaler.position + Vector2(0, _balance.boat_boarding_reach + 5.0)
	_simulation.advance(0.1)
	_check_failure()


func test_a_broadside_may_repel_the_boats() -> void:
	_balance.boat_hit_chance = 1.0
	_target.larboard_reload = 1000.0
	_target.starboard_reload = 1000.0
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(3.0)
	# De l'autre côté : rien.
	_state.add_ship(PIRATE_ID, _target.position * 2.0 - _whaler.position)
	var is_larboard: bool = _target.is_larboard_of(_whaler.position)
	_target.set(&"starboard_reload" if is_larboard else &"larboard_reload", 0.0)
	_simulation.advance(0.1)
	assert_int(_whaler.boats_out).is_equal(2)
	_target.set(&"larboard_reload" if is_larboard else &"starboard_reload", 0.0)
	_simulation.advance(0.1)
	_check_failure()


## La chance est petite : le plus souvent, les baleinières passent.
func test_most_broadsides_miss_the_boats() -> void:
	_board(FRENCH_ID, _whaler, _target)
	for _step: int in 200:
		_simulation.advance(0.1)
		if _target.owner_id == FRENCH_ID:
			break
	assert_int(_target.owner_id).is_equal(FRENCH_ID)
	assert_float(Balance.new().boat_hit_chance).is_between(0.05, 0.25)


func test_a_new_order_calls_the_boats_back_without_loss() -> void:
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(3.0)
	_simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_whaler.id], PLACE - Vector2(0, 300))
	)
	assert_int(_whaler.boats_out).is_equal(0)
	assert_int(_whaler.ready_boats(_balance)).is_equal(2)


func test_a_merchant_needs_a_whaler_with_a_ready_boat() -> void:
	var frigate: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.FRIGATE)
	assert_str(_board(FRENCH_ID, frigate, _target)).contains("les corsaires et les baleiniers")
	_whaler.broken_boats = 2
	assert_str(_board(FRENCH_ID, _whaler, _target)).contains("baleinière en état")
	_whaler.broken_boats = 1
	assert_str(_simulation.submit(
		FRENCH_ID, BoardingSystem.board_order([frigate.id, _whaler.id], _target.id)
	)).is_empty()
	assert_int(frigate.boarding_target_id).is_equal(0)
	assert_int(_whaler.boarding_target_id).is_equal(_target.id)


func test_a_flagship_boarded_by_boats_becomes_a_raft() -> void:
	var flagship: Ship = _state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.is_flagship and ship.owner_id == SPANISH_ID
	)[0]
	flagship.position = PLACE + Vector2(300, 25)
	flagship.hull = 10.0
	_whaler.position = PLACE + Vector2(300, 0)
	_board(FRENCH_ID, _whaler, flagship)
	_simulation.advance(_balance.whaleboat_time + _balance.boarding_time + 1.0)
	assert_bool(flagship.is_raft).is_true()
	assert_int(flagship.owner_id).is_equal(SPANISH_ID)


func test_a_witness_never_learns_of_a_hidden_target() -> void:
	_target.position = PLACE + Vector2(0, 29)
	_board(FRENCH_ID, _whaler, _target)
	_simulation.advance(1.0)
	assert_int(_view(SPANISH_ID).ships[_whaler.id].boats_target_id).is_equal(_target.id)
	_state.add_ship(PIRATE_ID, _whaler.position - Vector2(0, _balance.ship_vision - 5.0))
	var view: PlayerView = _view(PIRATE_ID)
	assert_dict(view.ships).contains_keys([_whaler.id]).not_contains_keys([_target.id])
	assert_int(view.ships[_whaler.id].boats_target_id).is_equal(0)
	assert_int(view.ships[_whaler.id].boats_out).is_equal(0)


func _check_failure() -> void:
	assert_int(_whaler.boats_out).is_equal(0)
	assert_int(_whaler.boarding_target_id).is_equal(0)
	assert_int(_whaler.boats_adrift.size()).is_equal(1)
	assert_int(_target.owner_id).is_equal(SPANISH_ID)
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		assert_bool(_simulation.take_events(player_id).any(
			func(event: MatchEvent) -> bool: return event.type == BoardingSystem.REPELLED
		)).is_true()


func _board(player_id: int, ship: Ship, target: Ship) -> String:
	return _simulation.submit(player_id, BoardingSystem.board_order([ship.id], target.id))


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

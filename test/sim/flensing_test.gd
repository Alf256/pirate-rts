extends GdUnitTestSuite
## Dépeçage d'une baleine prise. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whaler: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.wide_shot_damage = 0.0
	# La prise est sûre : la chance a ses propres tests.
	_balance.harpoon_chance_base = 5.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(40, 0), Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_whaler = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.WHALER)


func test_the_goods_come_aboard_one_by_one() -> void:
	_catch(1)
	assert_float(_whaler.flensing.time).is_equal(12.0)
	assert_array(_whaler.hold).is_empty()
	_simulation.advance(3.1)
	assert_array(_whaler.hold).is_equal([Goods.WHALE_OIL])
	_simulation.advance(6.0)
	assert_array(_whaler.hold).is_equal([Goods.WHALE_OIL, Goods.WHALE_OIL, Goods.FOOD])
	_simulation.advance(3.0)
	assert_array(_whaler.hold).is_equal(
		[Goods.WHALE_OIL, Goods.WHALE_OIL, Goods.FOOD, Goods.FOOD]
	)
	assert_object(_whaler.flensing).is_null()
	assert_dict(_finished()).is_equal({"oil": 2, "food": 2, "lost": 0})


func test_an_older_whale_takes_longer() -> void:
	_catch(5)
	assert_float(_whaler.flensing.time).is_equal(20.0)
	_simulation.advance(19.0)
	assert_object(_whaler.flensing).is_not_null()
	_simulation.advance(1.2)
	assert_object(_whaler.flensing).is_null()


func test_what_does_not_fit_is_lost() -> void:
	_whaler.hold = [Goods.GOLD, Goods.GOLD, Goods.GOLD]
	_catch(1)
	_simulation.advance(12.5)
	assert_array(_whaler.hold).is_equal(
		[Goods.GOLD, Goods.GOLD, Goods.GOLD, Goods.WHALE_OIL]
	)
	assert_dict(_finished()).is_equal({"oil": 1, "food": 0, "lost": 3})


func test_the_whaler_stays_still_then_follows_its_last_order() -> void:
	_catch(1)
	var start: Vector2 = _whaler.position
	_simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_whaler.id], start + Vector2(0, 300))
	)
	_simulation.advance(11.0)
	assert_vector(_whaler.position).is_equal(start)
	_simulation.advance(6.0)
	assert_float(_whaler.position.distance_to(start)).is_greater(10.0)


func test_a_moored_whaler_can_still_shoot_but_not_hunt() -> void:
	_catch(1)
	assert_str(_simulation.submit(
		FRENCH_ID, WideShotSystem.wide_shot_order([_whaler.id], PLACE + Vector2(0, 50))
	)).is_empty()
	_simulation.advance(0.1)
	assert_float(maxf(_whaler.larboard_reload, _whaler.starboard_reload)).is_greater(0.0)
	_add_whale(1)
	_simulation.submit(FRENCH_ID, WhalingSystem.hunt_order([_whaler.id], -1))
	assert_str(
		_simulation.submit(FRENCH_ID, WhalingSystem.launch_order([_whaler.id]))
	).contains("dépecer")


func test_cutting_the_ropes_keeps_what_is_aboard() -> void:
	assert_str(_cut()).contains("Aucune baleine")
	_catch(1)
	_simulation.advance(6.5)
	assert_str(_cut()).is_empty()
	assert_object(_whaler.flensing).is_null()
	_simulation.advance(20.0)
	assert_array(_whaler.hold).is_equal([Goods.WHALE_OIL, Goods.WHALE_OIL])
	assert_dict(_finished()).is_equal({"oil": 2, "food": 0, "lost": 2})


func test_a_captured_whaler_loses_its_carcass() -> void:
	_catch(3)
	var pirate: Ship = _state.add_ship(PIRATE_ID, _whaler.position + Vector2(0, 5))
	_whaler.hull = 10.0
	assert_str(_simulation.submit(
		PIRATE_ID, BoardingSystem.board_order([pirate.id], _whaler.id)
	)).is_empty()
	for _step: int in 140:
		_simulation.advance(0.1)
		if _whaler.owner_id == PIRATE_ID:
			break
	assert_int(_whaler.owner_id).is_equal(PIRATE_ID)
	assert_object(_whaler.flensing).is_null()


func test_everyone_who_sees_the_whaler_sees_the_carcass() -> void:
	_catch(1)
	_simulation.advance(6.0)
	assert_dict(_view(PIRATE_ID).ships).not_contains_keys([_whaler.id])
	_state.add_ship(PIRATE_ID, _whaler.position + Vector2(0, 60))
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var seen: Flensing = _view(player_id).ships[_whaler.id].flensing
		assert_int(seen.breed).is_equal(WhaleBreed.HUMPBACK)
		assert_float(seen.left()).is_equal_approx(0.5, 0.02)
		assert_bool(seen.is_larboard).is_equal(_whaler.flensing.is_larboard)


## Traque, lâche et prend une baleine, puis s'arrête dès qu'elle est amarrée.
func _catch(level: int) -> void:
	_add_whale(level)
	assert_str(
		_simulation.submit(FRENCH_ID, WhalingSystem.hunt_order([_whaler.id], -1))
	).is_empty()
	assert_str(
		_simulation.submit(FRENCH_ID, WhalingSystem.launch_order([_whaler.id]))
	).is_empty()
	for _step: int in 200:
		if _whaler.flensing != null:
			break
		_simulation.advance(Simulation.STEP)
	assert_object(_whaler.flensing).is_not_null()


func _add_whale(level: int) -> void:
	var whale := Whale.new()
	whale.id = -1
	whale.level = level
	whale.position = _whaler.position + Vector2(19, 0)
	whale.home = whale.position
	whale.phase_left = 1000.0
	_state.whales[whale.id] = whale


func _cut() -> String:
	return _simulation.submit(FRENCH_ID, FlensingSystem.cut_order([_whaler.id]))


func _finished() -> Dictionary:
	for event: MatchEvent in _simulation.take_events(FRENCH_ID):
		if event.type == FlensingSystem.FINISHED:
			return event.data
	return {}


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

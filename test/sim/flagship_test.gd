extends GdUnitTestSuite
## Le navire amiral et son radeau. Le joueur 1 est français, le 2 pirate, le 3 espagnol.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const FRENCH_PORT: Vector2 = Vector2(0, 0)
const AT_SEA: Vector2 = Vector2(400, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship
var _pirate: Ship


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.sawmill_cost = {}  # Le bois gardé aussi.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[AT_SEA, AT_SEA + Vector2(0, 4), Vector2(0, -1500)], 1000, SeaMap.open_sea(),
		[FRENCH_PORT, Vector2(0, 1500), Vector2(300, -1500)]
	), _balance)
	_state = _simulation._state
	_ship = _state.ships.values()[0]
	_pirate = _state.ships.values()[1]


func test_the_starting_ship_is_the_only_flagship_and_everyone_knows() -> void:
	for player_id: int in _simulation.player_ids():
		assert_int(_view(player_id).ships.values().filter(
			func(ship: Ship) -> bool: return ship.is_flagship
		).size()).is_equal(3)
	assert_bool(_state.add_ship(FRENCH_ID, Vector2.ZERO).is_flagship).is_false()


func test_a_sunk_flagship_becomes_a_raft_and_keeps_what_matters() -> void:
	_ship.modules = [ShipModule.DOUBLED_HULL]
	_ship.hold = [Goods.GOLD]
	_ship.experience = 3
	_ship.level = 2
	_ship.ship_name = "Le Têtu"
	var soldiers: Soldiers = _state.add_soldiers(FRENCH_ID, _ship.position)
	soldiers.ship_id = _ship.id
	_sink()
	var seen: Ship = _view(PIRATE_ID).ships[_ship.id]
	assert_bool(seen.is_raft).is_true()
	assert_bool(seen.has_explorer).is_true()
	assert_str(seen.ship_name).is_equal("Le Têtu")
	assert_int(seen.level).is_equal(2)
	assert_array(seen.modules).is_empty()
	assert_array(seen.hold).is_empty()
	assert_bool(_state.soldiers.has(soldiers.id)).is_false()
	assert_int(_view(FRENCH_ID).own_ships().size()).is_equal(1)
	assert_int(_events(FRENCH_ID, FlagshipSystem.LOST)).is_equal(1)
	assert_int(_events(PIRATE_ID, FlagshipSystem.LOST)).is_equal(0)


func test_nothing_can_target_a_raft() -> void:
	_sink()
	assert_str(_simulation.submit(
		PIRATE_ID, AttackSystem.attack_order([_pirate.id], _ship.id)
	)).contains("radeau")
	assert_str(_simulation.submit(
		PIRATE_ID, BoardingSystem.board_order([_pirate.id], _ship.id)
	)).contains("radeau")
	# Navire, port et soldats ennemis à bout portant.
	_ship.position = Vector2(20, 1460)
	_pirate.position = Vector2(20, 1440)
	_state.add_soldiers(PIRATE_ID, Vector2(20, 1475))
	var hull: float = _ship.hull
	_simulation.submit(PIRATE_ID, WideShotSystem.wide_shot_order([_pirate.id], _ship.position))
	_simulation.submit(PIRATE_ID, LongShotSystem.charge_order([_pirate.id]))
	_simulation.advance(2.0)
	_simulation.submit(PIRATE_ID, LongShotSystem.fire_order([_pirate.id], _ship.position))
	_simulation.advance(20.0)
	assert_float(_ship.hull).is_equal(hull)
	assert_bool(_ship.is_raft).is_true()


func test_an_attack_stops_when_its_target_becomes_a_raft() -> void:
	_simulation.submit(PIRATE_ID, AttackSystem.attack_order([_pirate.id], _ship.id))
	_sink()
	_simulation.advance(0.1)
	assert_int(_pirate.attack_target_id).is_equal(0)


func test_a_raft_is_slow_and_can_do_nothing_but_sail() -> void:
	_sink()
	_state.ports_of(FRENCH_ID)[0].stockpile = {Goods.FURS: 2}
	var refused: Array[Order] = [
		AttackSystem.attack_order([_ship.id], _pirate.id),
		WideShotSystem.wide_shot_order([_ship.id], _pirate.position),
		LongShotSystem.charge_order([_ship.id]),
		AbilitySystem.use_order([_ship.id]),
		LoadingSystem.load_order([_ship.id], _state.ports_of(FRENCH_ID)[0].id, Goods.FURS),
	]
	for order: Order in refused:
		assert_str(_simulation.submit(FRENCH_ID, order)).contains("radeau")
	_ship.position = Vector2(400, 300)
	_ship.heading = 0.0
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship.id], Vector2(900, 300)))
	_simulation.advance(10.0)
	assert_float(_ship.position.x - 400.0).is_equal_approx(_balance.raft_speed * 10.0, 0.5)


func test_the_flagship_is_rebuilt_at_a_port_for_goods() -> void:
	_ship.modules = [ShipModule.DOUBLED_HULL]
	_ship.level = 2
	_sink()
	var order: Order = FlagshipSystem.rebuild_order(_ship.id)
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	port.stockpile = {Goods.WOOD: 4}
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("près d'un de vos ports")
	_ship.position = Vector2(30, 0)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Il manque 1 pierre")
	port.stockpile[Goods.STONE] = 1
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	assert_int(port.stock_of(Goods.WOOD)).is_equal(1)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("déjà payée")
	_simulation.advance(_balance.flagship_rebuild_time - 1.0)
	assert_bool(_ship.is_raft).is_true()
	assert_float(_view(FRENCH_ID).ships[_ship.id].rebuild_progress).is_greater(0.9)
	assert_float(_view(PIRATE_ID).ships[_ship.id].rebuild_progress).is_equal(0.0)
	_simulation.advance(1.5)
	assert_bool(_ship.is_raft).is_false()
	assert_float(_ship.hull).is_equal(_balance.max_hull_of(_ship))
	assert_array(_ship.modules).is_empty()
	assert_int(_ship.level).is_equal(2)
	assert_int(_events(FRENCH_ID, FlagshipSystem.REBUILT)).is_equal(1)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("Seul un radeau")


func test_a_player_without_goods_still_gets_the_ship_back() -> void:
	_sink()
	_ship.position = Vector2(30, 0)
	_state.ports_of(FRENCH_ID)[0].stockpile = {}
	_simulation.advance(_balance.flagship_free_rebuild_time / 2.0)
	_ship.position = AT_SEA
	_simulation.advance(20.0)
	assert_float(_ship.rebuild_progress).is_equal_approx(0.5, 0.01)
	_ship.position = Vector2(30, 0)
	_simulation.advance(_balance.flagship_free_rebuild_time / 2.0 + 1.0)
	assert_bool(_ship.is_raft).is_false()


func test_a_raft_without_a_port_founds_one_or_waits_for_help() -> void:
	_sink()
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	_state.ports.erase(port.id)
	for unit: Settlers in _state.settlers_of(port):
		_state.settlers.erase(unit.id)
	var site: PortSite = _state.add_port_site(_ship.position + Vector2(10, 0))
	_simulation.advance(1.0)
	assert_int(_state.fleet_size(FRENCH_ID)).is_equal(1)
	assert_str(_simulation.submit(
		FRENCH_ID, FoundingSystem.found_order([_ship.id], site.id)
	)).is_empty()
	_simulation.advance(_balance.port_founding_time + 5.0)
	assert_int(_state.ports_of(FRENCH_ID).size()).is_equal(1)
	assert_bool(_ship.has_explorer).is_false()
	_state.ports.erase(_state.ports_of(FRENCH_ID)[0].id)
	_state.settlers.clear()
	_simulation.advance(1.0)
	var rescue: Ship = _view(FRENCH_ID).own_ships().filter(
		func(ship: Ship) -> bool: return ship.is_rescue
	)[0]
	assert_bool(rescue.has_explorer).is_true()
	assert_bool(rescue.is_flagship).is_false()


func test_a_boarded_flagship_gives_the_same_points_but_stays_french() -> void:
	_balance.boarding_hull_ratio = 1.1
	_balance.wide_shot_damage = 0.0
	_ship.hold = [Goods.GOLD]
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([_pirate.id], _ship.id))
	_simulation.advance(_balance.boarding_time + 2.0)
	assert_bool(_ship.is_raft).is_true()
	assert_int(_ship.owner_id).is_equal(FRENCH_ID)
	assert_array(_ship.hold).is_empty()
	assert_int(_state.players[PIRATE_ID].score).is_equal(
		_balance.boarding_points + _balance.stolen_cargo_points
	)
	assert_int(_state.fleet_size(PIRATE_ID)).is_equal(1)
	assert_int(_pirate.boarding_target_id).is_equal(0)


func _sink() -> void:
	_simulation.take_events(FRENCH_ID)
	_ship.hull = 0.0
	_simulation.advance(Simulation.STEP)
	assert_bool(_ship.is_raft).is_true()


func _events(player_id: int, type: StringName) -> int:
	return _simulation.take_events(player_id).filter(
		func(event: MatchEvent) -> bool: return event.type == type
	).size()


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

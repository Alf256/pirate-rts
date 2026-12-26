extends GdUnitTestSuite
## La chasse à la baleine et son huile. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const WHALE_PLACE: Vector2 = Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whale: Whale
var _whaler: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.port_cannon_damage = 0.0
	_balance.wide_shot_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(40, 0), Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_whale = _add_whale(WHALE_PLACE)
	_whaler = _add_whaler(FRENCH_ID, WHALE_PLACE - Vector2(80, 0))


func test_a_whaler_hunts_a_whale_and_fills_its_hold() -> void:
	var start: Vector2 = _whale.position
	assert_str(_hunt(FRENCH_ID, _whaler)).is_empty()
	_simulation.advance(10.0)
	assert_int(_whale.hunter_id).is_equal(_whaler.id)
	assert_float(_view(FRENCH_ID).whales[_whale.id].progress).is_greater(0.0)
	assert_int(_view(FRENCH_ID).ships[_whaler.id].hunt_target_id).is_equal(_whale.id)
	_simulation.advance(_balance.whale_hunt_time - 9.0)
	assert_dict(_state.whales).contains_keys([_whale.id])
	_simulation.advance(6.0)
	assert_dict(_state.whales).is_empty()
	assert_float(_whale.position.distance_to(start)).is_greater(60.0)
	assert_array(_view(FRENCH_ID).ships[_whaler.id].hold).is_equal(
		[Goods.WHALE_OIL, Goods.WHALE_OIL]
	)
	assert_int(_whaler.hunt_target_id).is_equal(0)
	assert_array(_events(FRENCH_ID)).contains([WhalingSystem.CAUGHT])
	assert_array(_events(PIRATE_ID)).not_contains([WhalingSystem.CAUGHT])


func test_only_a_whaler_can_hunt() -> void:
	for ship_class: int in [
		ShipClass.NONE, ShipClass.SMALL, ShipClass.FRIGATE, ShipClass.GALLEON,
		ShipClass.SHIP_OF_THE_LINE,
	]:
		var ship: Ship = _state.add_ship(FRENCH_ID, WHALE_PLACE + Vector2(0, 40), 0.0, ship_class)
		assert_str(_hunt(FRENCH_ID, ship)).contains("Seul un baleinier")
		_state.ships.erase(ship.id)


func test_the_rest_of_the_group_keeps_its_orders() -> void:
	var escort: Ship = _state.add_ship(FRENCH_ID, WHALE_PLACE, 0.0, ShipClass.FRIGATE)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([escort.id], Vector2(0, 300)))
	assert_str(_simulation.submit(
		FRENCH_ID, WhalingSystem.hunt_order([escort.id, _whaler.id], _whale.id)
	)).is_empty()
	assert_int(_whaler.hunt_target_id).is_equal(_whale.id)
	assert_int(escort.hunt_target_id).is_equal(0)
	assert_bool(escort.has_destination).is_true()


func test_a_full_or_blind_whaler_is_refused() -> void:
	_whaler.hold = [Goods.GOLD, Goods.GOLD]
	assert_str(_hunt(FRENCH_ID, _whaler)).contains("cale est pleine")
	_whaler.hold = []
	_whaler.position = Vector2(-600, 0)
	assert_str(_hunt(FRENCH_ID, _whaler)).contains("plongé")
	assert_str(_simulation.submit(
		FRENCH_ID, WhalingSystem.hunt_order([_whaler.id], -99)
	)).contains("plongé")


func test_a_half_full_whaler_only_takes_what_fits() -> void:
	_whaler.hold = [Goods.GOLD]
	_hunt(FRENCH_ID, _whaler)
	_simulation.advance(60.0)
	assert_array(_whaler.hold).is_equal([Goods.GOLD, Goods.WHALE_OIL])


func test_a_whale_escapes_when_the_whaler_sails_away() -> void:
	# Elle plonge pour longtemps : sinon, elle serait parfois déjà remontée.
	_balance.whale_dive_min = 60.0
	_balance.whale_dive_max = 60.0
	_hunt(FRENCH_ID, _whaler)
	_simulation.advance(15.0)
	assert_float(_whale.progress).is_greater(0.2)
	_simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_whaler.id], _whaler.position - Vector2(900, 0))
	)
	_simulation.advance(15.0)
	assert_float(_whale.progress).is_equal(0.0)
	assert_int(_whale.hunter_id).is_equal(0)
	assert_bool(_whale.is_under).is_true()
	assert_dict(_state.whales).contains_keys([_whale.id])
	assert_array(_events(FRENCH_ID)).contains([WhalingSystem.ESCAPED])


func test_a_whale_is_free_again_when_its_hunter_sinks() -> void:
	_hunt(FRENCH_ID, _whaler)
	_simulation.advance(10.0)
	assert_int(_whale.hunter_id).is_equal(_whaler.id)
	_whaler.hull = 0.0
	_simulation.advance(0.2)
	assert_int(_whale.hunter_id).is_equal(0)
	assert_float(_whale.progress).is_equal(0.0)


func test_two_whalers_do_not_share_a_whale() -> void:
	var other: Ship = _add_whaler(PIRATE_ID, WHALE_PLACE + Vector2(0, 90))
	_hunt(FRENCH_ID, _whaler)
	_simulation.advance(10.0)
	assert_str(_hunt(PIRATE_ID, other)).contains("Un autre baleinier")


func test_its_blow_is_seen_a_little_farther_than_itself() -> void:
	_whaler.position = WHALE_PLACE + Vector2(0, _balance.ship_vision - 5.0)
	var near: Whale = _view(FRENCH_ID).whales[_whale.id]
	assert_bool(near.is_far).is_false()
	assert_float(near.heading).is_equal(_whale.heading)
	_whaler.position = WHALE_PLACE + Vector2(0, _balance.ship_vision + 20.0)
	var far: Whale = _view(FRENCH_ID).whales[_whale.id]
	assert_bool(far.is_far).is_true()
	assert_float(far.heading).is_equal(0.0)
	_whaler.position = WHALE_PLACE + Vector2(
		0, _balance.ship_vision + _balance.whale_blow_distance + 5.0
	)
	assert_dict(_view(FRENCH_ID).whales).is_empty()
	assert_dict(_view(PIRATE_ID).whales).is_empty()


func test_a_diving_whale_is_lost_except_by_its_pursuer() -> void:
	var other: Ship = _add_whaler(PIRATE_ID, WHALE_PLACE + Vector2(0, 100))
	_hunt(FRENCH_ID, _whaler)
	_whale.is_under = true
	assert_bool(_view(FRENCH_ID).whales[_whale.id].is_under).is_true()
	assert_dict(_view(PIRATE_ID).whales).is_empty()
	assert_str(_hunt(PIRATE_ID, other)).contains("plongé")


## Un pirate voit la baleine, mais pas le baleinier français derrière elle.
func test_a_whale_never_betrays_a_hidden_hunter() -> void:
	_whaler.position = WHALE_PLACE + Vector2(20, 0)
	var watcher: Ship = _state.add_ship(PIRATE_ID, WHALE_PLACE - Vector2(_balance.ship_vision - 5.0, 0))
	var before: Dictionary = _view(PIRATE_ID).whales[_whale.id].to_dict(true)
	_whaler.hunt_target_id = _whale.id
	# La poursuite seule ne change rien à ce qu'il voit.
	assert_dict(_view(PIRATE_ID).whales[_whale.id].to_dict(true)).is_equal(before)
	_whaler.hunt_target_id = 0
	_hunt(FRENCH_ID, _whaler)
	for _step: int in 150:
		_simulation.advance(0.1)
		var view: PlayerView = _view(PIRATE_ID)
		if _whale.hunter_id != 0:
			assert_bool(view.whales.has(_whale.id)).is_equal(
				view.ships.has(_whaler.id) and FogOfWar.sees(
					_state, PIRATE_ID, _whale.position, _balance.whale_blow_distance
				)
			)
	watcher.position = _whaler.position
	assert_int(_view(PIRATE_ID).whales[_whale.id].hunter_id).is_equal(_whaler.id)


func test_a_peaceful_whale_ignores_ships() -> void:
	seed(7)
	_whale.heading = 1.0
	_whaler.position = _whale.position + Vector2(5, 0)
	_simulation.advance(20.0)
	var with_ship: Vector2 = _whale.position
	_whale.position = WHALE_PLACE
	_whale.heading = 1.0
	_whaler.position = Vector2(-900, 0)
	_simulation.advance(20.0)
	assert_vector(_whale.position).is_equal_approx(with_ship, Vector2.ONE * 0.01)
	assert_float(with_ship.distance_to(WHALE_PLACE)).is_less(_balance.whale_roaming)


func test_an_absent_player_stops_hunting() -> void:
	_hunt(FRENCH_ID, _whaler)
	_simulation.set_absent(FRENCH_ID, true)
	assert_int(_whaler.hunt_target_id).is_equal(0)


func test_a_merchant_exports_oil_like_any_other_goods() -> void:
	_whaler.hold = [Goods.WHALE_OIL, Goods.WHALE_OIL]
	_whaler.position = Vector2(_state.map.europe_edge_x() - 5.0, 0)
	_simulation.advance(0.1)
	assert_int(_state.players[FRENCH_ID].score).is_equal(_balance.export_points * 2)


func test_a_merchant_can_leave_oil_at_a_port_for_another_ship() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	_whaler.position = Vector2(60, 0)
	assert_str(_unload(FRENCH_ID, _whaler, port)).contains("Aucune huile")
	_whaler.hold = [Goods.WHALE_OIL, Goods.WHALE_OIL]
	assert_str(_unload(FRENCH_ID, _whaler, port)).is_empty()
	_simulation.advance(10.0)
	assert_array(_whaler.hold).is_empty()
	assert_int(_view(FRENCH_ID).ports[port.id].stock_of(Goods.WHALE_OIL)).is_equal(2)
	assert_int(_state.players[FRENCH_ID].score).is_equal(0)
	var carrier: Ship = _state.add_ship(FRENCH_ID, Vector2(15, 0))
	assert_str(_simulation.submit(
		FRENCH_ID, LoadingSystem.load_order([carrier.id], port.id, Goods.WHALE_OIL)
	)).is_empty()
	_simulation.advance(0.1)
	assert_int(carrier.cargo).is_equal(Goods.WHALE_OIL)


func test_a_full_port_leaves_the_rest_aboard() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	port.stockpile[Goods.WHALE_OIL] = port.stockpile_limit(_balance) - 1
	_whaler.position = Vector2(15, 0)
	_whaler.hold = [Goods.WHALE_OIL, Goods.WHALE_OIL]
	_unload(FRENCH_ID, _whaler, port)
	_simulation.advance(0.1)
	assert_array(_whaler.hold).is_equal([Goods.WHALE_OIL])
	assert_str(_unload(FRENCH_ID, _whaler, port)).contains("pleines")


func test_a_pirate_port_smuggles_the_oil() -> void:
	var port: Port = _state.ports_of(PIRATE_ID)[0]
	var ship: Ship = _add_whaler(PIRATE_ID, port.position + Vector2(50, 0))
	ship.hold = [Goods.WHALE_OIL, Goods.WHALE_OIL]
	assert_str(_unload(PIRATE_ID, ship, port)).is_empty()
	_simulation.advance(10.0)
	assert_array(ship.hold).is_empty()
	assert_int(_state.players[PIRATE_ID].score).is_equal(50)
	assert_int(port.stock_of(Goods.WHALE_OIL)).is_equal(0)
	assert_int(ship.experience).is_equal(2)
	assert_array(_events(PIRATE_ID)).contains([OilUnloadingSystem.SOLD])
	assert_str(_unload(PIRATE_ID, ship, _state.ports_of(FRENCH_ID)[0])).contains("pas à vous")


func test_whales_live_offshore_and_there_are_always_some_left() -> void:
	seed(3)
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var system := WhalingSystem.new()
	system.tick(state, 0.05)
	assert_int(state.whales.size()).is_equal(_balance.whale_count)
	for whale: Whale in state.whales.values():
		assert_float(map.closest_coast_point(whale.position).distance_to(whale.position)).is_greater_equal(
			_balance.whale_coast_distance - 1.0
		)
	# Toutes prises d'un coup : autant reviennent, ailleurs, pas avant l'heure.
	for round_index: int in 3:
		state.whales.clear()
		for _whale_index: int in _balance.whale_count:
			state.whales_due.append(_balance.whale_return_time)
		system.tick(state, _balance.whale_return_time - 1.0)
		assert_dict(state.whales).is_empty()
		system.tick(state, 1.5)
		assert_int(state.whales.size()).is_equal(_balance.whale_count)
	# Une heure au large sans jamais toucher terre.
	for _step: int in 7200:
		system.tick(state, 0.5)
	for whale: Whale in state.whales.values():
		assert_bool(state.navigation.is_navigable(whale.position)).is_true()


func _hunt(player_id: int, ship: Ship) -> String:
	return _simulation.submit(player_id, WhalingSystem.hunt_order([ship.id], _whale.id))


func _unload(player_id: int, ship: Ship, port: Port) -> String:
	return _simulation.submit(player_id, OilUnloadingSystem.unload_order([ship.id], port.id))


func _add_whaler(player_id: int, place: Vector2) -> Ship:
	return _state.add_ship(player_id, place, 0.0, ShipClass.WHALER)


## Elle reste en surface : le hasard des plongées fausserait les tests.
func _add_whale(place: Vector2) -> Whale:
	var whale := Whale.new()
	whale.id = -1
	whale.position = place
	whale.home = place
	whale.phase_left = 1000.0
	_state.whales[whale.id] = whale
	return whale


func _events(player_id: int) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		types.append(event.type)
	return types


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())

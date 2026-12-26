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


func test_a_whaler_tracks_a_whale_until_its_player_launches_the_boats() -> void:
	assert_str(_hunt(FRENCH_ID, _whaler)).is_empty()
	_simulation.advance(60.0)
	assert_int(_view(FRENCH_ID).ships[_whaler.id].hunt_target_id).is_equal(_whale.id)
	assert_int(_whale.hunter_id).is_equal(0)
	assert_float(_whaler.position.distance_to(_whale.position)).is_less(_balance.harpoon_range)
	assert_array(_whaler.hold).is_empty()


func test_the_boats_catch_the_whale_and_the_whaler_fills_its_hold() -> void:
	_balance.harpoon_chance_base = 2.0
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(_balance.whaleboat_time / 2.0)
	var seen: Whale = _view(FRENCH_ID).whales[_whale.id]
	assert_int(seen.hunter_id).is_equal(_whaler.id)
	assert_int(seen.boats).is_equal(_balance.whaleboats)
	assert_float(seen.progress).is_between(0.4, 0.6)
	_simulation.advance(_balance.whaleboat_time)
	assert_dict(_state.whales).is_empty()
	assert_array(_view(FRENCH_ID).ships[_whaler.id].hold).is_equal(
		[Goods.WHALE_OIL, Goods.WHALE_OIL, Goods.FOOD, Goods.FOOD]
	)
	assert_int(_whaler.hunt_target_id).is_equal(0)
	assert_int(_whaler.experience).is_equal(_balance.whale_catch_experience)
	assert_int(_whaler.ready_boats(_balance)).is_equal(_balance.whaleboats)
	assert_array(_events(FRENCH_ID)).contains([WhalingSystem.CAUGHT])
	assert_array(_events(PIRATE_ID)).not_contains([WhalingSystem.CAUGHT])


func test_a_whale_gives_more_points_with_its_level() -> void:
	_balance.harpoon_chance_base = 2.0
	_whale.level = 3
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(_balance.whaleboat_time + 0.1)
	assert_int(_state.players[FRENCH_ID].score).is_equal(80)


func test_the_chance_follows_the_distance_and_both_levels() -> void:
	_whaler.position = WHALE_PLACE - Vector2(19, 0)
	assert_float(_balance.harpoon_chance(_whaler, _whale)).is_equal_approx(0.5, 0.001)
	_whaler.level = 3
	assert_float(_balance.harpoon_chance(_whaler, _whale)).is_equal_approx(0.66, 0.001)
	_whale.level = 5
	assert_float(_balance.harpoon_chance(_whaler, _whale)).is_equal_approx(0.34, 0.001)
	_whaler.level = 1
	_whale.level = 1
	for distance: float in [10.0, 30.0]:
		_whaler.position = WHALE_PLACE - Vector2(distance, 0)
		assert_float(_balance.harpoon_chance(_whaler, _whale)).is_equal_approx(0.5 / 3.0, 0.001)


## La même graine donne la même chasse, et le hasard suit la chance annoncée.
func test_the_harpoons_follow_the_shown_chance() -> void:
	_balance.whaleboat_time = 0.05
	var results: Array[int] = []
	for _round: int in 2:
		seed(11)
		var caught: int = 0
		for _throw: int in 300:
			caught += int(_throw_once())
		results.append(caught)
	assert_int(results[0]).is_equal(results[1])
	assert_float(results[0] / 300.0).is_between(0.42, 0.58)


func test_the_boats_do_not_leave_without_a_good_reason() -> void:
	assert_str(_launch(FRENCH_ID, _whaler)).contains("Traque d'abord")
	_hunt(FRENCH_ID, _whaler)
	assert_str(_launch(FRENCH_ID, _whaler)).contains("Trop loin")
	_whaler.position = WHALE_PLACE - Vector2(19, 0)
	_whale.is_under = true
	assert_str(_launch(FRENCH_ID, _whaler)).contains("sous l'eau")
	_whale.is_under = false
	assert_str(_launch(FRENCH_ID, _whaler)).is_empty()
	assert_str(_launch(FRENCH_ID, _whaler)).contains("déjà parties")
	var frigate: Ship = _state.add_ship(FRENCH_ID, WHALE_PLACE, 0.0, ShipClass.FRIGATE)
	assert_str(_launch(FRENCH_ID, frigate)).contains("Seul un baleinier")


func test_a_capsized_boat_is_recovered_then_repaired_with_wood() -> void:
	_balance.harpoon_chance_base = -2.0
	_balance.whaleboat_capsize_chance = 1.0
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(_balance.whaleboat_time + 0.1)
	assert_int(_whaler.experience).is_equal(_balance.whale_miss_experience)
	assert_array(_events(FRENCH_ID)).contains([WhalingSystem.ESCAPED, WhalingSystem.CAPSIZED])
	var seen: Ship = _view(FRENCH_ID).ships[_whaler.id]
	assert_int(seen.ready_boats(_balance)).is_equal(1)
	assert_int(seen.boats_adrift.size()).is_equal(1)
	_whaler.hold = [Goods.WOOD]
	_simulation.advance(_balance.whaleboat_recovery_time - 1.0)
	assert_array(_whaler.hold).is_equal([Goods.WOOD])
	_simulation.advance(1.5)
	assert_array(_whaler.hold).is_empty()
	assert_int(_whaler.ready_boats(_balance)).is_equal(2)


func test_without_wood_a_broken_boat_stays_useless() -> void:
	_whaler.broken_boats = 2
	_whaler.position = WHALE_PLACE - Vector2(19, 0)
	_simulation.advance(60.0)
	_hunt(FRENCH_ID, _whaler)
	assert_int(_view(FRENCH_ID).ships[_whaler.id].broken_boats).is_equal(2)
	assert_str(_launch(FRENCH_ID, _whaler)).contains("bois à bord")


## De quoi réparer ses deux baleinières, pas plus, dans tous les camps.
func test_a_whaler_loads_wood_for_its_boats() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var port: Port = _state.ports_of(player_id)[0]
		port.stockpile[Goods.WOOD] = 5
		var ship: Ship = _add_whaler(player_id, port.position + Vector2(15, 0))
		ship.broken_boats = 1
		var order: Order = LoadingSystem.load_order([ship.id], port.id, Goods.WOOD)
		assert_str(_simulation.submit(player_id, order)).is_empty()
		_simulation.advance(0.2)
		assert_int(ship.ready_boats(_balance)).is_equal(2)
		assert_int(ship.hold.count(Goods.WOOD)).is_less_equal(2)
		ship.hold = [Goods.WOOD, Goods.WOOD]
		assert_str(_simulation.submit(player_id, order)).contains("assez de bois")
		var frigate: Ship = _state.add_ship(
			player_id, port.position + Vector2(15, 0), 0.0, ShipClass.FRIGATE
		)
		assert_str(_simulation.submit(
			player_id, LoadingSystem.load_order([frigate.id], port.id, Goods.WOOD)
		)).is_not_empty()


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
	_whaler.hold = [Goods.GOLD, Goods.GOLD, Goods.GOLD, Goods.GOLD]
	assert_str(_hunt(FRENCH_ID, _whaler)).contains("cale est pleine")
	_whaler.hold = []
	_whaler.position = Vector2(-600, 0)
	assert_str(_hunt(FRENCH_ID, _whaler)).contains("plongé")
	assert_str(_simulation.submit(
		FRENCH_ID, WhalingSystem.hunt_order([_whaler.id], -99)
	)).contains("plongé")


func test_a_half_full_whaler_takes_what_fits_and_the_oil_first() -> void:
	_balance.harpoon_chance_base = 2.0
	_whaler.hold = [Goods.GOLD]
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(_balance.whaleboat_time + 0.1)
	assert_array(_whaler.hold).is_equal(
		[Goods.GOLD, Goods.WHALE_OIL, Goods.WHALE_OIL, Goods.FOOD]
	)


func test_a_whale_escapes_when_the_whaler_calls_its_boats_back() -> void:
	_balance.harpoon_chance_base = 2.0
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(1.0)
	assert_float(_whale.progress).is_greater(0.1)
	_simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_whaler.id], _whaler.position - Vector2(900, 0))
	)
	_simulation.advance(0.1)
	assert_float(_whale.progress).is_equal(0.0)
	assert_int(_whale.hunter_id).is_equal(0)
	assert_dict(_state.whales).is_empty()
	assert_array(_state.whales_away).is_equal([_whale])
	assert_int(_whale.level).is_equal(2)
	assert_int(_whaler.experience).is_equal(0)
	assert_int(_whaler.ready_boats(_balance)).is_equal(2)
	assert_array(_events(FRENCH_ID)).contains([WhalingSystem.ESCAPED])


func test_a_whale_is_free_again_when_its_hunter_sinks() -> void:
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(1.0)
	assert_int(_whale.hunter_id).is_equal(_whaler.id)
	_whaler.hull = 0.0
	_simulation.advance(0.2)
	assert_int(_whale.hunter_id).is_equal(0)
	assert_float(_whale.progress).is_equal(0.0)


func test_two_whalers_do_not_share_a_whale() -> void:
	var other: Ship = _add_whaler(PIRATE_ID, WHALE_PLACE + Vector2(0, 90))
	_launch_on_the_whale(FRENCH_ID, _whaler)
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
	_balance.whaleboat_time = 15.0
	_hunt(FRENCH_ID, _whaler)
	assert_str(_launch(FRENCH_ID, _whaler)).is_empty()
	for _step: int in 140:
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


func test_each_breed_gives_its_own_goods_and_more_with_its_level() -> void:
	for expected: Array in [
		[WhaleBreed.HUMPBACK, 1, 2, 2], [WhaleBreed.BLUE, 1, 1, 4], [WhaleBreed.SPERM, 1, 4, 1],
		[WhaleBreed.HUMPBACK, 3, 4, 2], [WhaleBreed.BLUE, 5, 1, 8], [WhaleBreed.SPERM, 2, 5, 1],
	]:
		_whale.breed = expected[0]
		_whale.level = expected[1]
		var goods: Array[int] = _balance.whale_goods(_whale)
		assert_int(goods.count(Goods.WHALE_OIL)).is_equal(expected[2])
		assert_int(goods.count(Goods.FOOD)).is_equal(expected[3])


func test_a_whale_gains_levels_with_each_escape() -> void:
	var levels: Array[int] = []
	for escapes: int in [0, 1, 2, 3, 5, 6, 9, 10, 40]:
		levels.append(_balance.whale_level(escapes))
	assert_array(levels).is_equal([1, 2, 2, 3, 3, 4, 4, 5, 5])


func test_a_whale_that_fled_comes_back_elsewhere_with_its_experience() -> void:
	_whale.breed = WhaleBreed.SPERM
	_whale.escapes = 2
	_launch_on_the_whale(FRENCH_ID, _whaler)
	_simulation.advance(1.0)
	assert_int(_whale.hunter_id).is_equal(_whaler.id)
	_whaler.hull = 0.0
	_simulation.advance(0.2)
	var fled_from: Vector2 = _whale.position
	assert_dict(_state.whales).is_empty()
	_simulation.advance(_balance.whale_away_time - 1.0)
	assert_dict(_state.whales).is_empty()
	_simulation.advance(1.5)
	assert_dict(_state.whales).contains_keys([_whale.id])
	assert_array(_state.whales_away).is_empty()
	assert_float(_whale.position.distance_to(fled_from)).is_greater(
		_balance.whale_away_distance - _balance.whale_slot_distance - 5.0
	)
	assert_bool(_whale.is_under).is_true()
	assert_int(_whale.breed).is_equal(WhaleBreed.SPERM)
	assert_int(_whale.level).is_equal(3)


func test_a_whale_that_fled_joins_a_pod_of_its_breed() -> void:
	var system := WhalingSystem.new()
	var state := Match.new(_balance, 1000, SeaMap.open_sea())
	var other: WhalePod = system.add_pod(state, Vector2(900, 0), WhaleBreed.BLUE, 3)
	var full: WhalePod = system.add_pod(state, Vector2(0, 900), WhaleBreed.SPERM, 4)
	var own: WhalePod = system.add_pod(state, Vector2(-900, 0), WhaleBreed.SPERM, 3)
	var whale: Whale = _flee(state, WhaleBreed.SPERM)
	system.tick(state, 0.05)
	assert_object(whale.pod).is_same(own)
	assert_int(WhalingSystem.members(state, own).size()).is_equal(4)
	var slots: Array[Vector2] = []
	for member: Whale in WhalingSystem.members(state, own):
		assert_array(slots).not_contains([member.slot])
		slots.append(member.slot)
	# Plus de place nulle part : elle vit seule.
	var alone: Whale = _flee(state, WhaleBreed.SPERM)
	system.tick(state, 0.05)
	assert_array([other, full, own]).not_contains([alone.pod])
	assert_int(WhalingSystem.members(state, alone.pod).size()).is_equal(1)


func test_the_player_reads_the_breed_and_level_of_a_whale_in_sight_only() -> void:
	_whale.breed = WhaleBreed.BLUE
	_whale.level = 4
	var near: Whale = _view(FRENCH_ID).whales[_whale.id]
	assert_int(near.breed).is_equal(WhaleBreed.BLUE)
	assert_int(near.level).is_equal(4)
	_whaler.position = WHALE_PLACE + Vector2(0, _balance.ship_vision + 20.0)
	assert_array(_view(FRENCH_ID).whales[_whale.id].to_dict(false).keys()).is_equal(
		["id", "position"]
	)
	assert_int(_view(FRENCH_ID).whales[_whale.id].level).is_equal(1)


func test_sperm_whales_move_slowly_toward_storms_and_never_ashore() -> void:
	seed(5)
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	var system := WhalingSystem.new()
	system.tick(state, 0.05)
	var sperm: Array[WhalePod] = state.pods.filter(func(pod: WhalePod) -> bool:
		return pod.breed == WhaleBreed.SPERM
	)
	var others: Array[WhalePod] = state.pods.filter(func(pod: WhalePod) -> bool:
		return pod.breed != WhaleBreed.SPERM
	)
	var homes: Array = others.map(func(pod: WhalePod) -> Vector2: return pod.home)
	var pod: WhalePod = sperm[0]
	var start: Vector2 = pod.home
	system.tick(state, 5.0)
	assert_vector(pod.home).is_equal(start)
	var storm := Storm.new()
	storm.id = 1
	state.storms[1] = storm
	storm.position = start + start.direction_to(map.bounds.get_center()) * 200.0
	for _step: int in 40:
		system.tick(state, 0.5)
	assert_float(pod.home.distance_to(storm.position)).is_less(200.0)
	assert_float(pod.home.distance_to(start)).is_between(10.0, 25.0)
	# Une tempête à terre ne les échoue pas.
	storm.position = map.islands[0][0]
	for _step: int in 2400:
		system.tick(state, 0.5)
	for each: WhalePod in sperm:
		assert_float(map.closest_coast_point(each.home).distance_to(each.home)).is_greater_equal(
			_balance.whale_coast_distance - 0.1
		)
	assert_array(others.map(func(each: WhalePod) -> Vector2: return each.home)).is_equal(homes)
	for whale: Whale in state.whales.values():
		assert_bool(state.navigation.is_navigable(whale.position)).is_true()
		assert_float(whale.position.distance_to(whale.pod.home)).is_less(80.0)


func test_whales_live_offshore_in_pods_and_there_are_always_some_left() -> void:
	seed(3)
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var system := WhalingSystem.new()
	system.tick(state, 0.05)
	_check_pods(state)
	for pod: WhalePod in state.pods:
		assert_float(map.closest_coast_point(pod.home).distance_to(pod.home)).is_greater_equal(
			_balance.whale_coast_distance
		)
	# Tous pris d'un coup : autant reviennent, ailleurs, pas avant l'heure.
	for _round: int in 3:
		state.whales.clear()
		system.tick(state, 0.05)
		assert_array(state.pods).is_empty()
		system.tick(state, _balance.whale_return_time - 1.0)
		assert_dict(state.whales).is_empty()
		system.tick(state, 1.5)
		_check_pods(state)
	# Une heure au large sans jamais toucher terre.
	for _step: int in 7200:
		system.tick(state, 0.5)
	for whale: Whale in state.whales.values():
		assert_bool(state.navigation.is_navigable(whale.position)).is_true()


func test_the_whales_of_a_pod_swim_together_without_crossing() -> void:
	var system := WhalingSystem.new()
	var state := Match.new(_balance, 1000, SeaMap.open_sea())
	var pod: WhalePod = system.add_pod(state, Vector2.ZERO, WhaleBreed.BLUE, 3)
	for step: int in 1200:
		if step == 300:
			var late: Whale = _flee(state, WhaleBreed.BLUE)
			late.position = Vector2(900, 0)
		system.tick(state, 0.25)
		var whales: Array[Whale] = WhalingSystem.members(state, pod)
		for whale: Whale in whales:
			for other: Whale in whales:
				if other != whale:
					assert_float(whale.position.distance_to(other.position)).is_greater(25.0)
	assert_int(WhalingSystem.members(state, pod).size()).is_equal(4)


func test_europe_does_not_buy_the_food_of_a_whaler() -> void:
	_whaler.hold = [Goods.FOOD, Goods.FOOD]
	_whaler.position = Vector2(_state.map.europe_edge_x() - 5.0, 0)
	_simulation.advance(0.1)
	assert_dict(_state.voyages).is_empty()
	_whaler.hold = [Goods.WHALE_OIL, Goods.FOOD, Goods.WHALE_OIL]
	_simulation.advance(0.1)
	assert_int(_state.players[FRENCH_ID].score).is_equal(_balance.export_points * 2)
	assert_int(_whaler.experience).is_equal(2)
	assert_array(_state.voyages[_whaler.id].ship.hold).is_equal([Goods.FOOD])


func test_a_whaler_leaves_its_food_in_any_of_its_ports() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var port: Port = _state.ports_of(player_id)[0]
		var before: int = port.stock_of(Goods.FOOD)
		var ship: Ship = _add_whaler(player_id, port.position + Vector2(50, 0))
		ship.hold = [Goods.WHALE_OIL, Goods.FOOD]
		assert_str(_unload(player_id, ship, port)).is_empty()
		_simulation.advance(10.0)
		assert_array(ship.hold).is_empty()
		assert_int(port.stock_of(Goods.FOOD)).is_greater(before)
	assert_int(_state.players[PIRATE_ID].score).is_equal(_balance.smuggled_oil_points)


func _check_pods(state: Match) -> void:
	assert_int(state.pods.size()).is_equal(_balance.whale_pods)
	var breeds: Array[int] = []
	for pod: WhalePod in state.pods:
		breeds.append(pod.breed)
		var whales: Array[Whale] = WhalingSystem.members(state, pod)
		assert_int(whales.size()).is_between(_balance.whale_pod_min, _balance.whale_pod_max)
		for whale: Whale in whales:
			assert_int(whale.breed).is_equal(pod.breed)
	assert_array(breeds).contains(WhaleBreed.ALL)


## Une baleine sur le point de reparaître.
func _flee(state: Match, breed: int) -> Whale:
	var whale := Whale.new()
	whale.id = -100 - state.whales.size()
	whale.breed = breed
	state.whales_away.append(whale)
	return whale


func _hunt(player_id: int, ship: Ship) -> String:
	return _simulation.submit(player_id, WhalingSystem.hunt_order([ship.id], _whale.id))


func _launch(player_id: int, ship: Ship) -> String:
	return _simulation.submit(player_id, WhalingSystem.launch_order([ship.id]))


## Traque la baleine et lâche les baleinières dès la bonne distance.
func _launch_on_the_whale(player_id: int, ship: Ship) -> void:
	assert_str(_hunt(player_id, ship)).is_empty()
	for _step: int in 300:
		if _balance.is_good_harpoon_distance(ship, _whale):
			break
		_simulation.advance(0.1)
	assert_str(_launch(player_id, ship)).is_empty()


## Une chasse à la bonne distance, avec une baleine et un baleinier neufs. Vrai si elle réussit.
## Le score repart de zéro : sinon, la partie finirait avant le test.
func _throw_once() -> bool:
	_state.whales.clear()
	_state.whales_away.clear()
	_whale = _add_whale(WHALE_PLACE)
	_whaler.position = WHALE_PLACE - Vector2(19, 0)
	_whaler.experience = 0
	_whaler.level = 1
	_whaler.hold = []
	_whaler.boats_adrift = []
	_state.players[FRENCH_ID].score = 0
	_whaler.broken_boats = 0
	_whaler.cancel_orders()
	_hunt(FRENCH_ID, _whaler)
	_launch(FRENCH_ID, _whaler)
	_simulation.advance(0.1)
	return not _whaler.hold.is_empty()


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

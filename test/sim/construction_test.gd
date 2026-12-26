extends GdUnitTestSuite

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_cost = {}  # Le prix est testé à part.
	_simulation = _new_simulation(Vector2(900, 0))


func test_any_faction_builds_a_ship_in_front_of_its_port() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		assert_str(_build(player_id)).is_empty()
	_simulation.advance(_balance.ship_build_time - 1.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		assert_int(_view(player_id).own_ships().size()).is_equal(1)
		assert_float(_port(player_id).build_time_left).is_equal_approx(1.0, 0.01)
	_simulation.advance(1.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var ships: Array[Ship] = _view(player_id).own_ships()
		assert_int(ships.size()).is_equal(2)
		assert_float(ships[1].hull).is_equal(_balance.max_hull_of(ships[1]))
		assert_bool(ships[1].has_explorer).is_false()
		assert_float(ships[1].position.distance_to(_port(player_id).position)).is_less(30.0)
		assert_bool(_port(player_id).is_building()).is_false()


func test_new_ship_does_not_cover_another_one() -> void:
	_simulation = _new_simulation(Vector2(900, 0), Vector2.ZERO)
	_build(FRENCH_ID)
	_simulation.advance(_balance.ship_build_time)
	var ships: Array[Ship] = _view(FRENCH_ID).own_ships()
	assert_float(ships[0].position.distance_to(ships[1].position)).is_greater(5.0)


func test_new_ship_appears_at_sea_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var positions: Array[Vector2] = [map.start_positions[0]]
	var ports: Array[Vector2] = [map.start_ports[0]]
	_simulation = Simulation.new(
		MatchConfig.create([Faction.FRENCH], positions, 1000, map, ports), _balance
	)
	_build(FRENCH_ID)
	_simulation.advance(_balance.ship_build_time + _balance.ship_launch_time + 0.1)
	var ship: Ship = _view(FRENCH_ID).own_ships()[1]
	var navigation := Navigation.new(map, _balance.ship_coast_clearance)
	assert_bool(navigation.is_navigable(ship.position)).is_true()


func test_one_ship_at_a_time_per_port() -> void:
	_balance.tiers = [Balance.Tier.new(0, 5, 5)]
	_simulation = _new_simulation(Vector2(900, 0))
	assert_str(_build(FRENCH_ID)).is_empty()
	assert_str(_build(FRENCH_ID)).is_not_empty()


func test_full_fleet_is_refused_until_there_is_room() -> void:
	_build(FRENCH_ID)
	_simulation.advance(_balance.ship_build_time)
	assert_bool(_view(FRENCH_ID).has_fleet_room()).is_false()
	assert_str(_build(FRENCH_ID)).contains("Flotte pleine")


func test_only_the_owner_builds_and_sees_the_construction() -> void:
	var order: Order = ConstructionSystem.build_order(_port(FRENCH_ID).id)
	assert_str(_simulation.submit(PIRATE_ID, order)).is_not_empty()
	assert_str(_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(99))).is_not_empty()
	_build(FRENCH_ID)
	var port_id: int = _port(FRENCH_ID).id
	assert_bool(PlayerView.from_dict(_view(FRENCH_ID).to_dict()).ports[port_id].is_building()).is_true()
	assert_bool(PlayerView.from_dict(_view(PIRATE_ID).to_dict()).ports[port_id].is_building()).is_false()


func test_cancelling_frees_the_place() -> void:
	var cancel: Order = ConstructionSystem.cancel_order(_port(FRENCH_ID).id)
	assert_str(_simulation.submit(FRENCH_ID, cancel)).is_not_empty()
	_build(FRENCH_ID)
	assert_bool(_view(FRENCH_ID).has_fleet_room()).is_false()
	_simulation.advance(10.0)
	assert_str(_simulation.submit(PIRATE_ID, cancel)).is_not_empty()
	assert_str(_simulation.submit(FRENCH_ID, cancel)).is_empty()
	assert_bool(_view(FRENCH_ID).has_fleet_room()).is_true()
	_simulation.advance(_balance.ship_build_time)
	assert_int(_view(FRENCH_ID).own_ships().size()).is_equal(1)
	# Une nouvelle construction repart de zéro.
	_build(FRENCH_ID)
	assert_float(_port(FRENCH_ID).build_time_left).is_equal(_balance.ship_build_time)


func test_construction_keeps_its_place_from_a_captured_ship() -> void:
	_balance.boarding_hull_ratio = 1.1
	_balance.wide_shot_damage = 0.0
	# Assez de points pour aborder sans ouvrir un palier : deux places au plus.
	_balance.boarding_points = 1
	_simulation = _new_simulation(Vector2(60, 4))
	_build(PIRATE_ID)
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([2], 1))
	_simulation.advance(_balance.boarding_time + 1.0)
	assert_int(_view(PIRATE_ID).players[PIRATE_ID].score).is_equal(1)
	assert_int(_view(PIRATE_ID).own_ships().size()).is_equal(1)
	_simulation.advance(_balance.ship_build_time)
	assert_int(_view(PIRATE_ID).own_ships().size()).is_equal(2)


func _new_simulation(
	pirate_ship: Vector2, french_port: Vector2 = Vector2(0, 60)
) -> Simulation:
	var french_ship := Vector2(60, 0) if french_port != Vector2.ZERO else Vector2.ZERO
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[french_ship, pirate_ship],
			_balance.target_score,
			SeaMap.open_sea(),
			[french_port, Vector2(900, 60)]
		),
		_balance
	)


func _build(player_id: int) -> String:
	return _simulation.submit(player_id, ConstructionSystem.build_order(_port(player_id).id))


func _view(player_id: int) -> PlayerView:
	return _simulation.view_for(player_id)


func _port(player_id: int) -> Port:
	return _view(player_id).own_ports()[0]

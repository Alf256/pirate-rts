extends GdUnitTestSuite
## Fondation d'un port par un navire portant un explorateur.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SITE: Vector2 = Vector2.ZERO
const OTHER_SITE: Vector2 = Vector2(0, 300)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	var map: SeaMap = TestMaps.open_sea_with([Goods.GOLD], [SITE])
	map.port_sites = [SITE, OTHER_SITE]
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(-30, 0), Vector2(60, 0)],
			_balance.target_score,
			map,
			[Vector2(-900, 0), Vector2(900, 0)]
		),
		_balance
	)
	# Les navires ne doivent pas se couler pendant les tests.
	_balance.shot_damage = 0.0


func test_ship_with_an_explorer_founds_a_port_in_the_expected_time() -> void:
	assert_str(_order_found(FRENCH_ID)).is_empty()
	_wait_for_reservation()
	_simulation.advance(_balance.port_founding_time - 1.0)
	assert_int(_view().own_ports().size()).is_equal(1)
	assert_float(_site().founding_time_left).is_between(0.0, 1.0)
	_simulation.advance(1.0)
	var ports: Array[Port] = _view().own_ports()
	assert_int(ports.size()).is_equal(2)
	assert_vector(ports[1].position).is_equal(SITE)
	assert_int(ports[1].stock_of(Goods.GOLD)).is_equal(0)
	assert_object(_site()).is_null()
	assert_bool(_ship(FRENCH_ID).has_explorer).is_false()


func test_the_whole_load_of_the_founder_enters_the_new_port() -> void:
	var load: Array[int] = [Goods.WOOD, Goods.WOOD, Goods.WOOD, Goods.WOOD]
	var founder: Ship = _simulation._state.ships[_ship(FRENCH_ID).id]
	founder.hold = load.duplicate()
	assert_int(_balance.max_stockpile).is_less(load.size())
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	_simulation.advance(_balance.port_founding_time)
	assert_dict(_view().own_ports()[1].stockpile).is_equal({Goods.WOOD: load.size()})
	assert_array(founder.hold).is_empty()
	assert_int(_view().own_ports()[0].stock_of(Goods.WOOD)).is_equal(_balance.starting_wood)


func test_founding_a_port_earns_points_its_founder_alone_hears_about() -> void:
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	_simulation.advance(_balance.port_founding_time - 1.0)
	assert_int(_view().players[FRENCH_ID].score).is_equal(0)
	_simulation.advance(1.0)
	assert_int(_view().players[FRENCH_ID].score).is_equal(50)
	var founded: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == FoundingSystem.FOUNDED
	)
	assert_int(founded.size()).is_equal(1)
	assert_dict(founded[0].data).is_equal({
		"position": SITE, "points": 50,
		"port_name": _simulation.view_for(FRENCH_ID).own_ports()[1].port_name,
	})
	for event: MatchEvent in _simulation.take_events(PIRATE_ID):
		assert_str(event.type).is_not_equal(FoundingSystem.FOUNDED)


func test_founded_merchant_port_produces_and_pirate_port_does_not(
	player_id: int, stock: int, _test_parameters := [[FRENCH_ID, 1], [PIRATE_ID, 0]]
) -> void:
	_order_found(player_id)
	_simulation.advance(30.0)
	assert_int(_simulation.view_for(player_id).own_ports().size()).is_equal(2)
	TestMaps.open_everything(_simulation)
	_simulation.advance(_balance.harvest_time)
	assert_int(_simulation.view_for(player_id).own_ports()[1].stock_of(Goods.GOLD)).is_equal(stock)


func test_the_first_to_start_reserves_the_site() -> void:
	_order_found(PIRATE_ID)
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	assert_int(_site().founder_id).is_equal(FRENCH_ID)
	assert_str(_order_found(PIRATE_ID)).contains("réservé")
	_simulation.advance(_balance.port_founding_time + 5.0)
	assert_int(_view().own_ports().size()).is_equal(2)
	assert_int(_simulation.view_for(PIRATE_ID).own_ports().size()).is_equal(1)
	assert_bool(_ship(PIRATE_ID).has_explorer).is_true()


func test_moving_away_frees_the_site_and_loses_the_progress() -> void:
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	_simulation.advance(_balance.port_founding_time * 0.5)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(-200, 0)))
	_simulation.advance(1.0)
	assert_bool(_site().is_reserved()).is_false()
	assert_bool(_ship(FRENCH_ID).has_explorer).is_true()
	_simulation.advance(_balance.port_founding_time)
	assert_int(_view().own_ports().size()).is_equal(1)


func test_sinking_frees_the_site() -> void:
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	_simulation._state.ships[1].hull = 0.0
	_simulation.advance(1.0)
	assert_bool(_site().is_reserved()).is_false()


func test_founding_is_refused_at_the_port_limit_and_the_explorer_stays() -> void:
	_simulation._state.add_port(FRENCH_ID, Vector2(-900, 100))
	assert_str(_order_found(FRENCH_ID)).contains("Limite")
	assert_bool(_ship(FRENCH_ID).has_explorer).is_true()


func test_limit_reached_on_the_way_is_explained_on_arrival() -> void:
	_order_found(FRENCH_ID)
	_simulation._state.add_port(FRENCH_ID, Vector2(-900, 100))
	_simulation.advance(10.0)
	var types: Array = _simulation.take_events(FRENCH_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)
	assert_array(types).contains([FoundingSystem.REFUSED])
	assert_bool(_site().is_reserved()).is_false()
	assert_bool(_ship(FRENCH_ID).has_explorer).is_true()


func test_two_foundings_cannot_exceed_the_limit() -> void:
	var second: Ship = _simulation._state.add_ship(FRENCH_ID, OTHER_SITE + Vector2(30, 0))
	second.has_explorer = true
	_order_found(FRENCH_ID)
	_simulation.submit(
		FRENCH_ID, FoundingSystem.found_order([second.id], _site_at(OTHER_SITE).id)
	)
	_simulation.advance(40.0)
	assert_int(_view().own_ports().size()).is_equal(_balance.tiers[0].max_ports)


func test_ship_without_explorer_cannot_found() -> void:
	_simulation._state.ships[1].has_explorer = false
	assert_str(_order_found(FRENCH_ID)).contains("explorateur")


func test_founding_by_a_hidden_ship_reveals_nothing() -> void:
	_balance.ship_vision = 20.0
	var free: Dictionary = _simulation.view_for(PIRATE_ID).port_sites[_site().id].to_dict()
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	var seen: PortSite = _simulation.view_for(PIRATE_ID).port_sites[_site().id]
	assert_dict(seen.to_dict()).is_equal(free)
	assert_str(_order_found(PIRATE_ID)).is_empty()


func test_site_in_sight_does_not_betray_a_hidden_ship_beside_it() -> void:
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	var pirate: Vector2 = _ship(PIRATE_ID).position
	_balance.ship_vision = (
		pirate.distance_to(SITE) + pirate.distance_to(_ship(FRENCH_ID).position)
	) / 2.0
	assert_float(pirate.distance_to(SITE)).is_less(_balance.ship_vision)
	assert_bool(_simulation.view_for(PIRATE_ID).port_sites[_site().id].is_reserved()).is_false()


func test_those_who_see_the_ship_see_the_progress() -> void:
	_order_found(FRENCH_ID)
	_wait_for_reservation()
	var enemy: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	var site: PortSite = enemy.port_sites[_site().id]
	assert_int(site.founder_id).is_equal(FRENCH_ID)
	assert_float(site.founding_time_left).is_greater(0.0)


func test_every_site_of_the_real_map_can_be_founded() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_balance.tiers = [Balance.Tier.new(0, 99, 99)]
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH], [map.start_positions[0]], 1000, map, [map.start_ports[0]]
		),
		_balance
	)
	for site: PortSite in _view().port_sites.values():
		var ship: Ship = _simulation._state.ships[1]
		ship.has_explorer = true
		ship.position = _simulation._state.navigation.nearest_navigable(site.position)
		_simulation.submit(FRENCH_ID, FoundingSystem.found_order([1], site.id))
		_simulation.advance(_balance.port_founding_time + 5.0)
	assert_bool(_view().port_sites.is_empty()).is_true()
	assert_int(_view().own_ports().size()).is_equal(map.port_sites.size() + 1)


func _order_found(player_id: int) -> String:
	return _simulation.submit(
		player_id, FoundingSystem.found_order([_ship(player_id).id], _site().id)
	)


func _wait_for_reservation() -> void:
	for _step: int in 200:
		if _site().is_reserved():
			return
		_simulation.advance(0.1)
	fail("Emplacement jamais réservé")


func _view() -> PlayerView:
	return _simulation.view_for(FRENCH_ID)


func _ship(player_id: int) -> Ship:
	return _simulation.view_for(player_id).own_ships()[0]


func _site() -> PortSite:
	return _site_at(SITE)


func _site_at(point: Vector2) -> PortSite:
	for site: PortSite in _view().port_sites.values():
		if site.position == point:
			return site
	return null

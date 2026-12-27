extends GdUnitTestSuite
## Le port français est à l'origine, le pirate à (0, 900).

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = TestBalance.same_ships()
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_cost = {}  # Le prix est testé à part.
	_balance.ship_vision = 9000.0  # Le brouillard est testé à part.
	_balance.port_gun_level = 1  # Un port neuf a déjà son canon, qui tire partout.
	_balance.port_cannon_arc = TAU


func test_rescue_comes_from_europe_with_an_explorer_for_any_faction() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	var edge: float = SeaMap.open_sea().europe_edge_x()
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var ships: Array[Ship] = simulation.view_for(player_id).own_ships()
		assert_int(ships.size()).is_equal(1)
		assert_float(ships[0].position.x).is_between(edge - _balance.europe_edge_width, edge)
		assert_bool(ships[0].has_explorer).is_true()
		assert_bool(ships[0].is_protected).is_true()
		assert_float(ships[0].hull).is_equal(_balance.max_hull_of(ships[0]))
		var arrivals: int = simulation.take_events(player_id).filter(
			func(event: MatchEvent) -> bool: return event.type == RescueSystem.SENT
		).size()
		assert_int(arrivals).is_equal(1)


## Sans ces 2 bois, la scierie du port qu'il va fonder ne se bâtirait jamais.
func test_a_player_without_any_port_gets_the_wood_of_a_sawmill() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	assert_array(simulation.view_for(FRENCH_ID).own_ships()[0].hold).is_empty()
	simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	var state: Match = simulation._state
	state.transfer_port(state.ports_of(FRENCH_ID)[0], PIRATE_ID)
	_sink_both(simulation)
	assert_array(simulation.view_for(FRENCH_ID).own_ships()[0].hold).is_equal([Goods.WOOD, Goods.WOOD])


func test_only_one_rescue_at_a_time() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	simulation.advance(5.0)
	assert_int(simulation.view_for(FRENCH_ID).own_ships().size()).is_equal(1)


func test_everyone_sees_the_protection() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	var rescue_id: int = _rescue(simulation).id
	var view: PlayerView = PlayerView.from_dict(simulation.view_for(PIRATE_ID).to_dict())
	assert_bool(view.ships[rescue_id].is_protected).is_true()
	assert_bool(view.ships[rescue_id].is_rescue).is_true()


func test_ship_in_europe_prevents_the_rescue() -> void:
	var edge: float = SeaMap.open_sea().europe_edge_x()
	var start := Vector2(edge - 60.0, 0)
	var simulation: Simulation = _simulation(start, Vector2(0, 900), start)
	simulation.submit(
		FRENCH_ID,
		LoadingSystem.load_order(
			[1], simulation.view_for(FRENCH_ID).own_ports()[0].id, Goods.FURS
		)
	)
	simulation.advance(1.0)
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(edge, 0)))
	simulation.advance(20.0)
	assert_int(simulation.view_for(FRENCH_ID).voyages.size()).is_equal(1)
	assert_array(simulation.view_for(FRENCH_ID).own_ships()).is_empty()


func test_ship_under_construction_does_not_prevent_the_rescue() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	var port_id: int = simulation.view_for(FRENCH_ID).own_ports()[0].id
	simulation.submit(FRENCH_ID, ConstructionSystem.build_order(port_id))
	_sink_both(simulation)
	assert_int(simulation.view_for(FRENCH_ID).own_ships().size()).is_equal(1)
	assert_int(simulation.view_for(FRENCH_ID).fleet_places_used()).is_equal(2)


func test_protected_ship_neither_fires_nor_takes_damage() -> void:
	_balance.gun_stats[GunType.SHORT].reach = 9000.0
	_balance.port_cannon_range = 9000.0
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	simulation.take_events(FRENCH_ID)
	simulation.advance(12.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var ship: Ship = simulation.view_for(player_id).own_ships()[0]
		assert_float(ship.hull).is_equal(_balance.max_hull_of(ship))
	for event: MatchEvent in simulation.take_events(FRENCH_ID):
		assert_bool(event.type in [BroadsideSystem.FIRED, PortCannonSystem.FIRED]).is_false()


func test_protected_ship_cannot_be_targeted_nor_target() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_sink_both(simulation)
	var french: int = _rescue(simulation).id
	var pirate: int = simulation.view_for(PIRATE_ID).own_ships()[0].id
	assert_str(
		simulation.submit(PIRATE_ID, AttackSystem.attack_order([pirate], french))
	).contains("protégé")
	assert_str(
		simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate], french))
	).contains("protégé")


func test_protected_ship_cannot_attack_an_ordinary_one() -> void:
	var simulation: Simulation = _sink_the_french_one_only()
	var rescue: Ship = _rescue(simulation)
	var refusal: String = simulation.submit(
		FRENCH_ID, AttackSystem.attack_order([rescue.id], 2)
	)
	assert_str(refusal).contains("ne peut pas attaquer")


func test_protection_ends_at_an_own_port_where_it_sails_by_itself() -> void:
	var simulation: Simulation = _sink_the_french_one_only()
	var edge: float = SeaMap.open_sea().europe_edge_x()
	var port: Vector2 = simulation.view_for(FRENCH_ID).own_ports()[0].position
	simulation.advance((edge - port.x) / _balance.ship_speed / 2.0)
	assert_bool(_rescue(simulation).is_protected).is_true()
	simulation.advance((edge - port.x) / _balance.ship_speed / 2.0 + 20.0)
	assert_bool(_rescue(simulation).is_protected).is_false()
	assert_float(_rescue(simulation).position.distance_to(port)).is_less_equal(
		_balance.port_loading_range
	)


## Une fois au port, il redevient abordable, mais ne rapporte rien.
func test_captured_rescue_gives_no_points_even_with_cargo() -> void:
	var simulation: Simulation = _sink_the_french_one_only()
	simulation.advance(SeaMap.open_sea().europe_edge_x() / _balance.ship_speed + 20.0)
	var rescue: Ship = _rescue(simulation)
	var port_id: int = simulation.view_for(FRENCH_ID).own_ports()[0].id
	simulation.submit(FRENCH_ID, LoadingSystem.load_order([rescue.id], port_id, Goods.FURS))
	simulation.advance(1.0)
	assert_bool(_rescue(simulation).has_cargo).is_true()
	_balance.shot_damage = 0.0
	_balance.port_cannon_damage = 0.0
	_balance.boarding_hull_ratio = 1.1
	assert_str(
		simulation.submit(PIRATE_ID, BoardingSystem.board_order([2], rescue.id))
	).is_empty()
	simulation.advance(120.0)
	var captured: Ship = simulation.view_for(PIRATE_ID).ships[rescue.id]
	assert_int(captured.owner_id).is_equal(PIRATE_ID)
	assert_bool(captured.has_cargo).is_false()
	assert_int(simulation.view_for(PIRATE_ID).players[PIRATE_ID].score).is_equal(0)
	# Il n'avait que celui-là : un autre part d'Europe.
	assert_bool(_rescue(simulation).is_protected).is_true()


## Coule les deux navires, placés flanc contre flanc, au même instant.
func _sink_both(simulation: Simulation) -> void:
	var usual: float = _balance.shot_damage
	TestBalance.sure_shots(_balance).shot_damage = _balance.max_hull
	simulation.advance(Simulation.STEP)
	_balance.shot_damage = usual


## Le port pirate, tout près, coule le navire français d'un tir.
func _sink_the_french_one_only() -> Simulation:
	_balance.port_cannon_damage = _balance.max_hull
	var simulation: Simulation = _simulation(Vector2(40, 900), Vector2(0, 700))
	simulation.advance(Simulation.STEP)
	_balance.port_cannon_damage = 0.0
	assert_int(simulation.view_for(PIRATE_ID).own_ships()[0].id).is_equal(2)
	assert_bool(_rescue(simulation).is_rescue).is_true()
	return simulation


func _rescue(simulation: Simulation) -> Ship:
	return simulation.view_for(FRENCH_ID).own_ships()[0]


func _simulation(
	french_ship: Vector2, pirate_ship: Vector2, french_port: Vector2 = Vector2.ZERO
) -> Simulation:
	return TestFleet.without_flagships(Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[french_ship, pirate_ship],
			_balance.target_score,
			TestMaps.open_sea_with([Goods.FURS], [french_port]),
			[french_port, Vector2(0, 900)]
		),
		_balance
	))

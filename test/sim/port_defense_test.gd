extends GdUnitTestSuite
## Réparation et tir des ports. Le port français est à l'origine.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.port_gun_level = 1  # Un port neuf a déjà son canon.
	_balance.port_cannon_arc = TAU  # L'arc de chaque canon est testé à part.


func test_port_fires_in_every_direction() -> void:
	for index: int in 8:
		var place: Vector2 = Vector2.from_angle(TAU * index / 8) * _balance.port_cannon_range * 0.9
		var simulation: Simulation = _simulation(Vector2(600, 0), place)
		simulation.advance(Simulation.STEP)
		assert_float(_hull(simulation, PIRATE_ID)).is_equal(
			_balance.max_hull - _balance.port_cannon_damage
		)


## Règle d'Alf : jamais de boulet sans canon visible.
func test_a_port_without_cannon_does_not_fire() -> void:
	_balance.port_gun_level = 3
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(45, 0))
		var port: Port = simulation._state.ports_of(FRENCH_ID)[0]
		port.level = level
		simulation.advance(Simulation.STEP)
		assert_bool(_hull(simulation, PIRATE_ID) < _balance.max_hull).is_equal(level >= 3)


## Un boulet par canon : la petite tour, le Fort et la Tour tirent chacun de chez eux.
func test_each_cannon_fires_its_own_ball() -> void:
	_balance.port_gun_level = 3
	_balance.port_cannon_damage_per_level = 0.0
	var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(45, 0))
	var port: Port = simulation._state.ports_of(FRENCH_ID)[0]
	port.level = 3
	port.add_building(Building.FORT, Vector2(-9, 0))
	port.add_building(Building.TOWER, Vector2(0, 25))
	port.building_levels = [2, 3]
	simulation.advance(Simulation.STEP)
	var shots: Array[String] = []
	for event: MatchEvent in simulation.take_events(FRENCH_ID):
		if event.type == PortCannonSystem.FIRED:
			shots.append("%d/%d" % [event.data["building"], event.data["gun"]])
	assert_array(shots).contains_exactly_in_any_order([
		"%d/0" % Building.NONE, "%d/0" % Building.FORT, "%d/1" % Building.FORT,
		"%d/0" % Building.TOWER, "%d/1" % Building.TOWER, "%d/2" % Building.TOWER,
	])
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(
		_balance.max_hull - 6.0 * _balance.port_cannon_damage
	)


## Règle d'Alf : un canon ne tire que devant lui. Ceux de l'arrière du Fort ne visent pas la mer.
func test_a_cannon_only_fires_within_its_arc() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	var map: SeaMap = SeaMap.open_sea()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	state.add_player(PIRATE_ID, Faction.PIRATE)
	var port: Port = state.add_port(FRENCH_ID, Vector2.ZERO)
	port.add_building(Building.FORT, PortExtension.place_of(map, port.position, Building.FORT))
	port.building_levels = [5]
	var fort: Vector2 = port.building_places[0]
	var sea: Vector2 = map.port_plan(port.position).shore.sea()
	var target: Ship = state.add_ship(PIRATE_ID, Vector2.ZERO)
	for turn: int in 12:
		var way: Vector2 = sea.rotated(TAU * turn / 12.0)
		target.position = fort + way * 40.0
		target.hull = 1000.0
		port.cannon_reload = 0.0
		state.take_events(FRENCH_ID)
		PortCannonSystem.new().tick(state, 0.0)
		var fired: Array[int] = []
		for event: MatchEvent in state.take_events(FRENCH_ID):
			if event.type == PortCannonSystem.FIRED:
				fired.append(event.data["gun"] as int)
		assert_array(fired).override_failure_message("rien vers %s" % way).is_not_empty()
		if way.dot(sea) > 0.01:
			assert_array(fired).not_contains([3, 4])
		elif way.dot(sea) < -0.3:
			assert_array(fired).not_contains([0, 1, 2])


func test_port_reloads_between_shots() -> void:
	var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(45, 0))
	simulation.advance(_balance.port_cannon_reload_time * 2.5)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(
		_balance.max_hull - 3.0 * _balance.port_cannon_damage
	)


func test_port_ignores_allies_and_distant_enemies() -> void:
	var simulation: Simulation = _simulation(
		Vector2(20, 0), Vector2(_balance.port_cannon_range + 5.0, 0)
	)
	simulation.advance(_balance.port_cannon_reload_time * 2.0)
	assert_float(_hull(simulation, FRENCH_ID)).is_equal(_balance.max_hull)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(_balance.max_hull)


func test_port_can_sink_a_ship_without_points() -> void:
	_balance.port_cannon_damage = _balance.max_hull
	var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(45, 0))
	simulation.advance(Simulation.STEP)
	var view: PlayerView = simulation.view_for(FRENCH_ID)
	assert_bool(view.ships.has(2)).is_false()
	assert_int(view.players[FRENCH_ID].score).is_equal(0)


func test_port_cannot_be_attacked() -> void:
	var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(45, 0))
	var port_id: int = simulation.view_for(FRENCH_ID).own_ports()[0].id
	for order: Order in [
		AttackSystem.attack_order([2], port_id), BoardingSystem.board_order([2], port_id)
	]:
		assert_str(simulation.submit(PIRATE_ID, order)).is_not_empty()


## Une seule bordée abîme le navire, qui va ensuite se faire réparer.
func test_port_repairs_its_own_ships_up_to_full_hull() -> void:
	_balance.port_cannon_damage = 0.0
	_balance.gun_reload_time = 10000.0
	TestBalance.sure_shots(_balance)
	var simulation: Simulation = _simulation(Vector2(200, 0), Vector2(200, 30))
	simulation.advance(10.0)
	var damaged: float = _balance.max_hull - TestBalance.volley(_balance)
	assert_float(_hull(simulation, FRENCH_ID)).is_equal(damaged)
	assert_bool(_ship(simulation, FRENCH_ID).is_repairing).is_false()

	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(20, 0)))
	while _ship(simulation, FRENCH_ID).position.length() > _balance.port_repair_range:
		assert_float(_hull(simulation, FRENCH_ID)).is_equal(damaged)
		simulation.advance(Simulation.STEP)
	simulation.advance(2.0)
	assert_float(_hull(simulation, FRENCH_ID)).is_equal_approx(
		damaged + 2.0 * _balance.port_repair_per_second, 0.2
	)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = PlayerView.from_dict(simulation.view_for(player_id).to_dict())
		assert_bool(view.ships[1].is_repairing).is_true()
	simulation.advance(TestBalance.volley(_balance) / _balance.port_repair_per_second)
	assert_float(_hull(simulation, FRENCH_ID)).is_equal(_balance.max_hull)
	assert_bool(_ship(simulation, FRENCH_ID).is_repairing).is_false()


## Flotte pirate pleine : la prise est sabordée, même devant son propre port.
func test_port_does_not_save_a_scuttled_ship() -> void:
	_balance.boarding_hull_ratio = 1.1
	_balance.shot_damage = 0.0
	_balance.port_cannon_damage = 0.0
	_balance.tiers = [Balance.Tier.new(0, 1, 2)]
	var simulation: Simulation = _simulation(Vector2(20, 0), Vector2(20, 4))
	simulation.submit(PIRATE_ID, BoardingSystem.board_order([2], 1))
	simulation.advance(_balance.boarding_time + 1.0)
	assert_bool(simulation.view_for(FRENCH_ID).ships.has(1)).is_false()


func test_port_does_not_repair_enemies() -> void:
	_balance.port_cannon_reload_time = 10000.0
	var simulation: Simulation = _simulation(Vector2(600, 0), Vector2(20, 0))
	simulation.advance(10.0)
	assert_float(_hull(simulation, PIRATE_ID)).is_equal(
		_balance.max_hull - _balance.port_cannon_damage
	)


## Le port pirate est à (0, 900) : il ne doit pas couler la prise en cours.
func test_pirate_port_spares_a_ship_being_boarded() -> void:
	_balance.boarding_hull_ratio = 1.1
	_balance.shot_damage = 0.0
	_balance.port_cannon_damage = _balance.max_hull
	var simulation: Simulation = _simulation(Vector2(60, 900), Vector2(60, 904))
	simulation.submit(PIRATE_ID, BoardingSystem.board_order([2], 1))
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(40, 900)))
	simulation.advance(_balance.boarding_time + 10.0)
	assert_int(simulation.view_for(PIRATE_ID).own_ships().size()).is_equal(2)


func _simulation(french_ship: Vector2, pirate_ship: Vector2) -> Simulation:
	return TestFleet.without_flagships(Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[french_ship, pirate_ship],
			_balance.target_score,
			SeaMap.open_sea(),
			[Vector2.ZERO, Vector2(0, 900)]
		),
		_balance
	))


func _ship(simulation: Simulation, player_id: int) -> Ship:
	return simulation.view_for(player_id).own_ships()[0]


func _hull(simulation: Simulation, player_id: int) -> float:
	return _ship(simulation, player_id).hull

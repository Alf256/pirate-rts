extends GdUnitTestSuite

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const FAR: Vector2 = Vector2(0, 3700)

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()


func test_enemy_ship_is_visible_only_within_ship_vision() -> void:
	for offset: float in [-1.0, 1.0]:
		var simulation: Simulation = _simulation(Vector2(_balance.ship_vision + offset, 0))
		var visible: bool = offset < 0.0
		assert_bool(_sees_pirate(simulation)).is_equal(visible)
		assert_int(simulation.view_for(PIRATE_ID).ships.size()).is_equal(2 if visible else 1)


func test_enemy_ship_is_visible_only_within_port_vision() -> void:
	for offset: float in [-1.0, 1.0]:
		var simulation: Simulation = _simulation(
			FAR + Vector2(_balance.port_vision + offset, 0), FAR
		)
		assert_bool(_sees_pirate(simulation)).is_equal(offset < 0.0)


func test_own_ships_and_all_ports_are_always_visible() -> void:
	var simulation: Simulation = _simulation(FAR)
	assert_int(simulation.view_for(PIRATE_ID).own_ships().size()).is_equal(1)
	assert_int(simulation.view_for(PIRATE_ID).ports.size()).is_equal(3)


func test_hidden_ship_is_absent_from_the_data_sent() -> void:
	var simulation: Simulation = _simulation(FAR)
	var sent: Dictionary = simulation.view_for(FRENCH_ID).to_dict()
	assert_int((sent["ships"] as Array).size()).is_equal(1)
	assert_str(str(sent)).not_contains(str(FAR.y))


func test_attacking_a_hidden_ship_answers_like_an_unknown_ship() -> void:
	var simulation: Simulation = _simulation(FAR)
	var pirate_id: int = simulation.view_for(PIRATE_ID).own_ships()[0].id
	assert_str(_attack(simulation, pirate_id)).is_not_empty()
	assert_str(_attack(simulation, pirate_id)).is_equal(_attack(simulation, 9999))


func test_pursuit_ends_where_the_target_was_last_seen() -> void:
	var simulation: Simulation = _simulation(Vector2(_balance.ship_vision - 5.0, 0))
	var pirate: Ship = simulation.view_for(PIRATE_ID).own_ships()[0]
	# Le pirate prend un peu d'avance avant d'être poursuivi.
	simulation.submit(PIRATE_ID, MovementSystem.move_order([pirate.id], Vector2(2000, 0)))
	assert_str(_attack(simulation, pirate.id)).is_empty()
	simulation.advance(1.0)
	assert_bool(_sees_pirate(simulation)).is_true()
	_balance.ship_vision -= 10.0
	simulation.advance(1.0)
	var ship: Ship = simulation.view_for(FRENCH_ID).own_ships()[0]
	assert_int(ship.attack_target_id).is_equal(0)
	assert_bool(ship.has_destination).is_true()
	var last_seen: Vector2 = ship.destination
	simulation.submit(PIRATE_ID, MovementSystem.move_order([pirate.id], Vector2(0, 3000)))
	simulation.advance(1.0)
	assert_vector(simulation.view_for(FRENCH_ID).own_ships()[0].destination).is_equal(last_seen)


func test_fight_out_of_sight_is_unknown_to_others() -> void:
	var simulation: Simulation = _simulation(Vector2(0, _balance.wide_shot_range / 2.0))
	var volleys: float = _balance.max_hull / _balance.wide_shot_damage + 3.0
	simulation.advance(_balance.wide_shot_reload_time * volleys)
	assert_array(_event_types(simulation, FRENCH_ID)).contains(
		[WideShotSystem.FIRED, SinkingSystem.SUNK]
	)
	assert_array(_event_types(simulation, SPANISH_ID)).is_empty()


func test_fight_in_sight_is_known_to_others() -> void:
	_balance.ship_vision = 9000.0
	var simulation: Simulation = _simulation(Vector2(0, _balance.wide_shot_range / 2.0))
	simulation.advance(1.0)
	assert_array(_event_types(simulation, SPANISH_ID)).contains([WideShotSystem.FIRED])


## Le Français est à l'origine et l'Espagnol très loin de tout. Sauf précision, les
## ports sont hors de vue de tous les navires.
func _simulation(
	pirate_position: Vector2, french_port: Vector2 = Vector2(4000, 0)
) -> Simulation:
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
			[Vector2.ZERO, pirate_position, -FAR],
			1000,
			SeaMap.open_sea(),
			[french_port, Vector2(-4000, 2000), Vector2(-4000, -2000)]
		),
		_balance
	)


func _sees_pirate(simulation: Simulation) -> bool:
	var pirate: Ship = simulation.view_for(PIRATE_ID).own_ships()[0]
	return simulation.view_for(FRENCH_ID).ships.has(pirate.id)


func _attack(simulation: Simulation, target_id: int) -> String:
	var ship: Ship = simulation.view_for(FRENCH_ID).own_ships()[0]
	return simulation.submit(FRENCH_ID, AttackSystem.attack_order([ship.id], target_id))


func _event_types(simulation: Simulation, player_id: int) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: MatchEvent in simulation.take_events(player_id):
		types.append(event.type)
	return types

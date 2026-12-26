extends GdUnitTestSuite
## Mise à l'eau d'un navire neuf. Le joueur 1 est français, le 2 pirate, le 3 espagnol.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(-200, 0), Vector2(0, 1900), Vector2(0, -1900)], 100000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 2000), Vector2(0, -2000)]
	), _balance)
	_state = _simulation._state


func test_a_new_ship_slides_from_the_slip_to_the_sea_without_a_jump() -> void:
	var ship: Ship = _launch()
	var before: Vector2 = ship.position
	var longest: float = 0.0
	for _step: int in roundi(_balance.ship_launch_time / Simulation.STEP):
		assert_object(ship.launching).is_not_null()
		_simulation.advance(Simulation.STEP)
		longest = maxf(longest, before.distance_to(ship.position))
		before = ship.position
	assert_object(ship.launching).is_null()
	assert_float(longest).is_less(0.6)
	assert_bool(_state.navigation.is_navigable(ship.position)).is_true()
	assert_str(_move(ship)).is_empty()


func test_nobody_commands_nor_touches_it_before_it_floats() -> void:
	var ship: Ship = _launch()
	assert_str(_move(ship)).contains("pas encore à l'eau")
	var enemy: Ship = _state.add_ship(PIRATE_ID, ship.position + Vector2(0, 15))
	var hull: float = ship.hull
	for order: Order in [
		AttackSystem.attack_order([enemy.id], ship.id), BoardingSystem.board_order([enemy.id], ship.id),
	]:
		assert_str(_simulation.submit(PIRATE_ID, order)).contains("pas encore à l'eau")
	_simulation.submit(PIRATE_ID, WideShotSystem.wide_shot_order([enemy.id], ship.position))
	ship.take_shot(_balance, 50.0, enemy.id)
	_simulation.advance(3.0)
	assert_float(ship.hull).is_equal(hull)


func test_only_who_sees_the_slip_sees_the_launch() -> void:
	var ship: Ship = _launch()
	_state.add_ship(PIRATE_ID, ship.position + Vector2(0, 60))
	_simulation.advance(2.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
		assert_float(view.ships[ship.id].launching.share).is_equal_approx(
			ship.launching.share, 0.001
		)
	assert_dict(_simulation.view_for(SPANISH_ID).ships).not_contains_keys([ship.id])


func test_two_new_ships_do_not_end_at_the_same_place() -> void:
	var first: Ship = _launch()
	var second: Ship = _launch()
	assert_float(first.launching.to.distance_to(second.launching.to)).is_greater(
		_balance.formation_spacing * 0.85
	)


## Sur chaque emplacement de la vraie carte, avec et sans chantier naval.
func test_every_port_of_the_map_launches_into_the_sea() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 100000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var wrong: PackedStringArray = []
	for place: Vector2 in map.all_ports():
		for has_shipyard: bool in [false, true]:
			var port: Port = state.add_port(FRENCH_ID, place)
			if has_shipyard:
				port.add_building(
					Building.SHIPYARD, PortExtension.place_of(map, place, Building.SHIPYARD)
				)
			var launching: Launching = LaunchSystem.launch(state, port, ShipClass.SMALL).launching
			if not state.navigation.is_navigable(launching.to):
				wrong.append("%s %s : finit à terre" % [place, has_shipyard])
			# Une fois à flot, plus rien ne le sépare de la mer.
			for step: int in range(5, 21):
				launching.share = step / 20.0
				if step >= 10 and map.is_land(launching.place()):
					wrong.append("%s %s : traverse la terre à %d %%" % [place, has_shipyard, step * 5])
					break
			state.ships.clear()
			state.ports.erase(port.id)
	assert_array(Array(wrong)).is_empty()


func _launch() -> Ship:
	return LaunchSystem.launch(_state, _state.ports_of(FRENCH_ID)[0], ShipClass.SMALL)


func _move(ship: Ship) -> String:
	return _simulation.submit(
		FRENCH_ID, MovementSystem.move_order([ship.id], ship.position + Vector2(80, 80))
	)

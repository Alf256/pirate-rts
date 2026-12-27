extends GdUnitTestSuite
## Nom donné à chaque navire, et changement par son propriétaire.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE],
		[Vector2.ZERO, Vector2(6, 0)],
		_balance.target_score,
		SeaMap.open_sea(),
		[Vector2(-900, 0), Vector2(900, 0)]
	), _balance))


func test_new_ships_get_distinct_names_of_their_faction() -> void:
	for faction: int in ShipNames.BY_FACTION:
		var state := Match.new(_balance, _balance.target_score)
		state.add_player(1, faction)
		var names: Array = ShipNames.BY_FACTION[faction]
		var given: Dictionary[String, bool] = {}
		for _index: int in names.size():
			given[state.add_ship(1, Vector2.ZERO).ship_name] = true
		assert_array(given.keys()).contains_exactly_in_any_order(names)
		# Liste épuisée : un nom sert deux fois plutôt que de manquer.
		assert_array(names).contains([state.add_ship(1, Vector2.ZERO).ship_name])
		for ship_name: String in names:
			assert_int(ship_name.length()).is_between(1, _balance.ship_name_max_length)


func test_owner_renames_a_ship_for_everyone_who_sees_it() -> void:
	assert_str(_rename(FRENCH_ID, "  L'Écume d'Or ")).is_empty()
	assert_str(_name_seen_by(FRENCH_ID)).is_equal("L'Écume d'Or")
	assert_str(_name_seen_by(PIRATE_ID)).is_equal("L'Écume d'Or")


func test_renaming_does_not_stop_the_ship() -> void:
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(300, 0)))
	_rename(FRENCH_ID, "Neuf")
	assert_bool(_simulation.view_for(FRENCH_ID).ships[1].has_destination).is_true()


func test_invalid_names_are_refused_with_a_reason(
	text: String, reason: String, _test_parameters := [
		["", "vide"], ["   ", "vide"], ["\u200b\n\t", "vide"], ["\u00a0", "vide"],
		["123456789012345678901", "20"],
	]
) -> void:
	var before: String = _name_seen_by(FRENCH_ID)
	assert_str(_rename(FRENCH_ID, text)).contains(reason)
	assert_str(_name_seen_by(FRENCH_ID)).is_equal(before)


func test_longest_name_is_accepted_and_invisible_characters_are_removed() -> void:
	var longest: String = "é".repeat(_balance.ship_name_max_length)
	assert_str(_rename(FRENCH_ID, longest)).is_empty()
	assert_str(_name_seen_by(PIRATE_ID)).is_equal(longest)
	_rename(FRENCH_ID, "La\n Mou\u202eette")
	assert_str(_name_seen_by(PIRATE_ID)).is_equal("La Mouette")


func test_another_player_cannot_rename_the_ship() -> void:
	assert_str(_rename(PIRATE_ID, "Volé")).is_not_empty()
	assert_str(_name_seen_by(FRENCH_ID)).is_not_equal("Volé")


func test_captured_ship_keeps_its_name_and_obeys_its_new_owner() -> void:
	_balance.shot_damage = 0.0
	_rename(FRENCH_ID, "Fidèle")
	_simulation._state.ships[1].hull = _balance.max_hull * _balance.boarding_hull_ratio - 1.0
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([2], 1))
	_simulation.advance(_balance.boarding_time + 2.0)
	assert_int(_simulation.view_for(PIRATE_ID).own_ships().size()).is_equal(2)
	assert_str(_name_seen_by(PIRATE_ID)).is_equal("Fidèle")
	assert_str(_rename(PIRATE_ID, "Butin")).is_empty()
	assert_str(_name_seen_by(PIRATE_ID)).is_equal("Butin")
	assert_str(_rename(FRENCH_ID, "À moi")).is_not_empty()


func test_each_colony_gets_its_own_name() -> void:
	for faction: int in PortNames.BY_FACTION:
		var state := Match.new(_balance, _balance.target_score)
		state.add_player(1, faction)
		var names: Array = PortNames.BY_FACTION[faction]
		var given: Dictionary[String, bool] = {}
		for index: int in names.size():
			given[state.add_port(1, Vector2(300 * index, 0)).port_name] = true
		assert_array(given.keys()).contains_exactly_in_any_order(names)
		for port_name: String in names:
			assert_int(port_name.length()).is_between(1, _balance.port_name_max_length)


func test_only_its_owner_renames_a_colony() -> void:
	var port: Port = _simulation.view_for(FRENCH_ID).own_ports()[0]
	assert_str(_rename_port(FRENCH_ID, port.id, " Belle\n-Rive ")).is_empty()
	assert_str(_port_name(FRENCH_ID, port.id)).is_equal("Belle-Rive")
	for text: String in ["", "  ", "x".repeat(_balance.port_name_max_length + 1)]:
		assert_str(_rename_port(FRENCH_ID, port.id, text)).is_not_empty()
	assert_str(_rename_port(PIRATE_ID, port.id, "Volée")).contains("pas à vous")
	assert_str(_rename_port(FRENCH_ID, 9999, "Rien")).contains("pas à vous")
	assert_str(_port_name(FRENCH_ID, port.id)).is_equal("Belle-Rive")


func test_an_opponent_reads_the_name_of_a_colony_only_while_seeing_it() -> void:
	var port: Port = _simulation.view_for(FRENCH_ID).own_ports()[0]
	_rename_port(FRENCH_ID, port.id, "Belle-Rive")
	assert_str(_port_name(PIRATE_ID, port.id)).is_empty()
	_simulation._state.ships[2].position = port.position + Vector2(30, 0)
	assert_str(_port_name(PIRATE_ID, port.id)).is_equal("Belle-Rive")


func test_a_captured_colony_keeps_its_name_until_its_new_owner_changes_it() -> void:
	var state: Match = _simulation._state
	var port: Port = state.ports_of(FRENCH_ID)[0]
	_rename_port(FRENCH_ID, port.id, "Belle-Rive")
	state.transfer_port(port, PIRATE_ID)
	assert_str(_port_name(PIRATE_ID, port.id)).is_equal("Belle-Rive")
	assert_str(_rename_port(PIRATE_ID, port.id, "Port-Canaille")).is_empty()
	assert_str(_port_name(PIRATE_ID, port.id)).is_equal("Port-Canaille")


func _rename_port(player_id: int, port_id: int, text: String) -> String:
	var data: Dictionary = NamingSystem.rename_port_order(port_id, text).to_dict()
	return _simulation.submit(player_id, Order.from_dict(data))


func _port_name(player_id: int, port_id: int) -> String:
	return PlayerView.from_dict(
		_simulation.view_for(player_id).to_dict()
	).ports[port_id].port_name


func _rename(player_id: int, text: String) -> String:
	# Comme par le réseau.
	var data: Dictionary = NamingSystem.rename_order(1, text).to_dict()
	return _simulation.submit(player_id, Order.from_dict(data))


func _name_seen_by(player_id: int) -> String:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).ships[1].ship_name

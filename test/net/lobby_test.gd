extends GdUnitTestSuite


func test_a_faction_belongs_to_one_player() -> void:
	var lobby: Lobby = _lobby_of([1, 20])
	assert_bool(lobby.choose_faction(1, Faction.PIRATE)).is_true()
	assert_bool(lobby.choose_faction(20, Faction.PIRATE)).is_false()
	assert_bool(lobby.choose_faction(20, Faction.FRENCH)).is_true()
	lobby.choose_faction(1, Faction.SPANISH)
	assert_bool(lobby.choose_faction(20, Faction.PIRATE)).is_true()


func test_unavailable_factions_are_refused() -> void:
	var lobby: Lobby = _lobby_of([1])
	assert_bool(lobby.choose_faction(1, Faction.ENGLISH)).is_false()
	assert_bool(lobby.choose_faction(1, 99)).is_false()
	assert_bool(lobby.choose_faction(1, Lobby.NO_FACTION)).is_false()


func test_match_starts_once_everyone_has_chosen() -> void:
	var lobby: Lobby = _lobby_of([1, 20])
	lobby.choose_faction(1, Faction.FRENCH)
	assert_bool(lobby.can_start()).is_false()
	lobby.choose_faction(20, Faction.PIRATE)
	assert_bool(lobby.can_start()).is_true()


func test_target_score_defaults_to_balance_and_stays_in_range() -> void:
	var lobby := Lobby.new()
	assert_int(lobby.target_score).is_equal(Balance.new().target_score)
	lobby.set_target_score(-5)
	assert_int(lobby.target_score).is_equal(Lobby.MIN_TARGET_SCORE)


func test_the_trial_is_off_by_default_and_reaches_the_guests() -> void:
	var lobby: Lobby = _lobby_of([1])
	assert_bool(lobby.is_trial).is_false()
	lobby.is_trial = true
	assert_bool(Lobby.from_dict(lobby.to_dict()).is_trial).is_true()


func test_the_computer_takes_a_free_faction_and_leaves_it() -> void:
	var lobby: Lobby = _lobby_of([1])
	lobby.choose_faction(1, Faction.FRENCH)
	lobby.toggle_computer(Faction.FRENCH)
	assert_bool(lobby.has_computer(Faction.FRENCH)).is_false()
	lobby.toggle_computer(Faction.PIRATE)
	lobby.toggle_computer(Faction.SPANISH)
	assert_bool(lobby.is_full()).is_true()
	assert_bool(lobby.can_start()).is_true()
	assert_bool(Lobby.from_dict(lobby.to_dict()).has_computer(Faction.PIRATE)).is_true()
	lobby.toggle_computer(Faction.PIRATE)
	assert_array(lobby.factions.values()).contains_exactly([Faction.FRENCH, Faction.SPANISH])
	lobby.toggle_computer(Faction.PIRATE)
	assert_int(lobby.factions.size()).is_equal(3)


func test_a_match_is_with_or_without_computers() -> void:
	var lobby: Lobby = _lobby_of([1])
	lobby.choose_faction(1, Faction.PIRATE)
	assert_bool(lobby.has_computers()).is_false()
	lobby.set_computers(true)
	assert_bool(lobby.has_computer(Faction.SPANISH)).is_true()
	assert_int(lobby.factions.size()).is_equal(2)
	lobby.toggle_computer(Faction.FRENCH)
	lobby.set_computers(false)
	assert_array(lobby.factions.keys()).contains_exactly([1])


func test_the_computer_never_plays_the_islanders() -> void:
	var lobby: Lobby = _lobby_of([1])
	lobby.choose_faction(1, Faction.FRENCH)
	lobby.toggle_computer(Faction.ISLANDER)
	assert_bool(lobby.has_computers()).is_false()
	lobby.set_computers(true)
	assert_bool(lobby.has_computer(Faction.PIRATE)).is_true()


## Un Indigène et deux ordinateurs : chacun a son départ.
func test_an_islander_can_face_two_computers() -> void:
	var lobby: Lobby = _lobby_of([1])
	lobby.choose_faction(1, Faction.ISLANDER)
	lobby.set_computers(true)
	lobby.toggle_computer(Faction.FRENCH)
	assert_bool(lobby.can_start()).is_true()
	var ports: Array[Vector2] = lobby.match_config().start_ports
	assert_int(ports.size()).is_equal(3)
	for index: int in ports.size():
		assert_int(ports.count(ports[index])).is_equal(1)


func _lobby_of(peers: Array[int]) -> Lobby:
	var lobby := Lobby.new()
	for peer_id: int in peers:
		lobby.add_peer(peer_id)
	return lobby


func test_each_faction_starts_at_its_own_place_whatever_the_arrival_order() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var lobby := Lobby.new()
	lobby.add_peer(1)
	lobby.add_peer(2)
	lobby.choose_faction(1, Faction.PIRATE)
	lobby.choose_faction(2, Faction.FRENCH)
	assert_array(lobby.match_config().start_positions).contains_exactly(
		[map.start_positions[2], map.start_positions[0]]
	)


func test_islanders_take_the_start_of_an_absent_faction() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for others: Array in [
		[], [Faction.FRENCH], [Faction.SPANISH], [Faction.PIRATE],
		[Faction.FRENCH, Faction.SPANISH], [Faction.FRENCH, Faction.PIRATE],
		[Faction.SPANISH, Faction.PIRATE],
	]:
		var lobby: Lobby = _lobby_of([1])
		lobby.choose_faction(1, Faction.ISLANDER)
		for index: int in others.size():
			lobby.add_peer(index + 2)
			lobby.choose_faction(index + 2, others[index])
		var ports: Array[Vector2] = lobby.match_config().start_ports
		assert_array(map.start_ports).contains([ports[0]])
		assert_int(ports.count(ports[0])).is_equal(1)

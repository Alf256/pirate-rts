extends GdUnitTestSuite
## Trois joueurs dans le même processus, reliés par de vraies connexions locales.

const PORT: int = 24917
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


class Seat:
	extends RefCounted
	var branch: Node
	var session: NetSession
	var lobby: Lobby
	var client: MatchClient
	var view: PlayerView
	var rejections: Array[String] = []
	var paused_by: int = 0
	var endings: Array[String] = []


var _seats: Array[Seat] = []


func after_test() -> void:
	for seat: Seat in _seats:
		var path: NodePath = seat.branch.get_path()
		seat.branch.free()
		get_tree().set_multiplayer(null, path)
	_seats.clear()


func test_three_players_share_the_lobby_and_the_match() -> void:
	await _start_match_of_three()
	for index: int in 3:
		var view: PlayerView = _seats[index].view
		assert_int(view.player_id).is_equal(index + 1)
		assert_int(view.players[view.player_id].faction).is_equal(FACTIONS[index])
		assert_int(view.target_score).is_equal(500)
		assert_int(view.ships.size()).is_equal(3)


func test_only_the_host_starts_a_trial_and_everyone_knows_it() -> void:
	await _open_lobby_of_three()
	_seats[1].session.set_trial(true)
	assert_bool(_seats[0].lobby.is_trial).is_false()
	_seats[0].session.set_trial(true)
	await _wait_until(func() -> bool: return _seats[2].lobby.is_trial)
	for index: int in 3:
		_seats[index].session.choose_faction(FACTIONS[index])
	await _wait_until(func() -> bool: return _seats[0].lobby.can_start())
	_seats[0].session.start_match()
	for seat: Seat in _seats:
		await _wait_until(func() -> bool: return seat.view != null)
		assert_bool(seat.view.is_trial).is_true()


func test_the_host_plays_alone_against_the_computer() -> void:
	await _open_lobby_of_three()
	_seats[1].session.leave()
	_seats[2].session.leave()
	await _wait_until(func() -> bool: return _seats[0].lobby.factions.size() == 1)
	var host: NetSession = _seats[0].session
	host.choose_faction(Faction.FRENCH)
	host.toggle_computer(Faction.PIRATE)
	host.start_match()
	await _wait_until(func() -> bool: return _seats[0].view != null)
	assert_int(_seats[0].view.players.size()).is_equal(2)
	# Il prend sa première décision tout seul.
	var state: Match = host._host._simulation._state
	await _wait_until(func() -> bool: return state.players[2].specialty != Skill.Specialty.NONE)
	assert_int(state.players[1].specialty).is_equal(Skill.Specialty.NONE)


func test_everyone_sees_a_guest_move() -> void:
	await _start_match_of_three()
	var guest: Seat = _seats[2]
	var ship: Ship = guest.view.own_ships()[0]
	guest.client.send_order(MovementSystem.move_order([ship.id], ship.position + Vector2(40, 0)))
	for seat: Seat in _seats:
		await _wait_until(
			func() -> bool: return seat.view.ships[ship.id].position.x > ship.position.x + 1.0
		)


func test_everyone_sees_a_guest_fight() -> void:
	await _start_match_of_three()
	var witnesses: Array[int] = []
	for seat: Seat in _seats:
		seat.client.event_received.connect(
			func(event: MatchEvent) -> void:
				if event.type == BroadsideSystem.FIRED:
					witnesses.append(seat.view.player_id)
		)
	var guest: Seat = _seats[2]
	var target: Ship = _seats[0].view.own_ships()[0]
	guest.client.send_order(
		AttackSystem.attack_order([guest.view.own_ships()[0].id], target.id)
	)
	# Les départs sont éloignés : le trajet dure 45 secondes de jeu.
	Engine.time_scale = 4.0
	for seat: Seat in _seats:
		await _wait_until(
			func() -> bool: return seat.view.ships[target.id].hull < target.hull, 25.0
		)
	Engine.time_scale = 1.0
	for player_id: int in [1, 2, 3]:
		assert_array(witnesses).contains([player_id])


func test_host_rejects_a_guest_order_for_another_players_ship() -> void:
	await _start_match_of_three()
	var guest: Seat = _seats[1]
	var target: Ship = _seats[0].view.own_ships()[0]
	guest.client.send_order(MovementSystem.move_order([target.id], Vector2(300, 300)))
	await _wait_until(func() -> bool: return not guest.rejections.is_empty())
	var time: float = _seats[0].view.time
	await _wait_until(func() -> bool: return _seats[0].view.time > time + 0.3)
	assert_vector(_seats[0].view.ships[target.id].position).is_equal(target.position)


func test_two_guests_cannot_take_the_same_faction() -> void:
	await _open_lobby_of_three()
	for seat: Seat in _seats:
		seat.session.choose_faction(Faction.PIRATE)
	await _wait_until(func() -> bool: return Faction.PIRATE in _seats[2].lobby.factions.values())
	await await_millis(200)
	for seat: Seat in _seats:
		assert_int(seat.lobby.factions.values().count(Faction.PIRATE)).is_equal(1)


func test_guest_leaving_the_lobby_frees_the_place() -> void:
	await _open_lobby_of_three()
	_seats[1].session.leave()
	await _wait_until(func() -> bool: return _seats[2].lobby.factions.size() == 2)
	assert_int(_seats[0].lobby.factions.size()).is_equal(2)


func test_fourth_player_is_told_the_lobby_is_full() -> void:
	await _open_lobby_of_three()
	var fourth: Seat = _add_seat()
	fourth.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return not fourth.endings.is_empty())
	assert_str(fourth.endings[0]).contains("complet")


func test_late_player_is_told_the_match_has_started() -> void:
	await _start_match_of_three()
	var late: Seat = _add_seat()
	late.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return not late.endings.is_empty())
	assert_str(late.endings[0]).contains("commencé")


func test_guests_are_told_when_the_host_leaves() -> void:
	await _start_match_of_three()
	_seats[0].session.leave()
	for seat: Seat in [_seats[1], _seats[2]]:
		await _wait_until(func() -> bool: return not seat.endings.is_empty())
		assert_str(seat.endings[0]).contains("L'hôte a quitté")


func test_match_continues_when_a_guest_leaves() -> void:
	await _start_match_of_three()
	_seats[1].session.leave()
	var time: float = _seats[2].view.time
	await _wait_until(func() -> bool: return _seats[2].view.time > time + 0.3)
	assert_int(_seats[2].view.ships.size()).is_equal(3)


func test_absent_player_comes_back_to_the_same_place() -> void:
	await _start_match_of_three()
	var guest: Seat = _seats[1]
	var ship: Ship = guest.view.own_ships()[0]
	guest.client.send_order(MovementSystem.move_order([ship.id], ship.position + Vector2(40, 0)))
	await _wait_until(
		func() -> bool: return _seats[0].view.ships[ship.id].position.x > ship.position.x + 1.0
	)
	guest.session.leave()
	for other: Seat in [_seats[0], _seats[2]]:
		await _wait_until(func() -> bool: return other.view.players[2].is_absent)
	var stopped: Vector2 = _seats[0].view.ships[ship.id].position

	guest.view = null
	guest.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return guest.view != null)
	assert_int(guest.view.player_id).is_equal(2)
	assert_int(guest.view.players[2].faction).is_equal(FACTIONS[1])
	assert_vector(guest.view.own_ships()[0].position).is_equal(stopped)
	await _wait_until(func() -> bool: return not _seats[2].view.players[2].is_absent)
	guest.client.send_order(MovementSystem.move_order([ship.id], stopped + Vector2(40, 0)))
	await _wait_until(
		func() -> bool: return _seats[2].view.ships[ship.id].position.x > stopped.x + 1.0
	)


func test_a_pause_stops_the_match_for_everyone_until_someone_resumes() -> void:
	await _start_match_of_three()
	_seats[1].client.ask_pause(true)
	for seat: Seat in _seats:
		await _wait_until(func() -> bool: return seat.paused_by == 2)
	var time: float = _seats[0].view.time
	var ship: Ship = _seats[2].view.own_ships()[0]
	_seats[2].client.send_order(
		MovementSystem.move_order([ship.id], ship.position + Vector2(40, 0))
	)
	await _wait_until(func() -> bool: return not _seats[2].rejections.is_empty())
	assert_str(_seats[2].rejections[0]).contains("pause")
	await await_millis(400)
	assert_float(_seats[0].view.time).is_equal(time)

	_seats[2].client.ask_pause(false)
	for seat: Seat in _seats:
		await _wait_until(func() -> bool: return seat.paused_by == 0)
		await _wait_until(func() -> bool: return seat.view.time > time + 0.2)


func test_a_player_who_comes_back_during_a_pause_sees_it_and_the_map() -> void:
	await _start_match_of_three()
	_seats[0].client.ask_pause(true)
	var guest: Seat = _seats[1]
	guest.session.leave()
	await _wait_until(func() -> bool: return _seats[0].view.players[2].is_absent)
	guest.view = null
	guest.paused_by = 0
	guest.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return guest.view != null and guest.paused_by == 1)


func test_stranger_cannot_take_the_place_of_an_absent_player() -> void:
	await _start_match_of_three()
	_seats[1].session.leave()
	await _wait_until(func() -> bool: return _seats[0].view.players[2].is_absent)
	var tokens := RejoinTokens.new()
	tokens.remember("127.0.0.1", "jeton inventé")
	var stranger: Seat = _add_seat(tokens)
	stranger.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return not stranger.endings.is_empty())
	assert_str(stranger.endings[0]).contains("commencé")
	assert_object(stranger.view).is_null()
	assert_bool(_seats[0].view.players[2].is_absent).is_true()


## Le jeu a planté et redémarre avant que l'hôte ne remarque la coupure.
func test_player_comes_back_before_the_host_notices_the_loss() -> void:
	await _start_match_of_three()
	var restarted: Seat = _add_seat(_seats[1].session.rejoin_tokens)
	restarted.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return restarted.view != null)
	assert_int(restarted.view.player_id).is_equal(2)
	await _wait_until(func() -> bool: return not _seats[1].endings.is_empty())
	await await_millis(200)
	assert_bool(_seats[0].view.players[2].is_absent).is_false()


func test_nobody_comes_back_once_the_match_is_over() -> void:
	await _start_match_of_three()
	var guest: Seat = _seats[1]
	guest.session.leave()
	await _wait_until(func() -> bool: return _seats[0].view.players[2].is_absent)
	_seats[0].session._host._simulation._state.add_score(1, 500)
	await _wait_until(func() -> bool: return _seats[0].session._host.is_over())
	guest.endings.clear()
	guest.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return not guest.endings.is_empty())
	assert_str(guest.endings[0]).contains("terminée")


func test_everyone_learns_the_result() -> void:
	await _start_match_of_three()
	var results: Array[int] = []
	for seat: Seat in _seats:
		seat.client.event_received.connect(
			func(event: MatchEvent) -> void:
				if event.type == VictorySystem.MATCH_OVER:
					results.append(event.data["player_id"])
		)
	_seats[0].session._host._simulation._state.add_score(2, 500)
	await _wait_until(func() -> bool: return results.size() == 3)
	assert_array(results).contains_exactly_in_any_order([1, 2, 3])


func test_unreachable_address_ends_with_a_message() -> void:
	var seat: Seat = _add_seat()
	assert_str(seat.session.join("127.0.0.1", PORT + 1, 0.3)).is_empty()
	await _wait_until(func() -> bool: return not seat.endings.is_empty())
	assert_str(seat.endings[0]).contains("Aucune partie")


func test_guest_with_another_version_is_refused_with_both_versions() -> void:
	assert_str(_add_seat().session.host(PORT)).is_empty()
	var guest: Seat = _add_seat()
	guest.session.version = "autre"
	guest.session.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return not guest.endings.is_empty())
	assert_str(guest.endings[0]).contains("autre").contains(GameVersion.current())
	assert_int(_seats[0].lobby.factions.size()).is_equal(1)


func test_invalid_address_and_busy_port_are_reported() -> void:
	assert_str(_add_seat().session.join("pas une adresse", PORT)).is_not_empty()
	assert_str(_add_seat().session.host(PORT)).is_empty()
	assert_str(_add_seat().session.host(PORT)).contains("déjà utilisé")


func _open_lobby_of_three() -> void:
	assert_str(_add_seat().session.host(PORT)).is_empty()
	for _guest: int in 2:
		var seat: Seat = _add_seat()
		assert_str(seat.session.join("127.0.0.1", PORT)).is_empty()
		# Un par un, pour que l'ordre d'arrivée soit connu.
		await _wait_until(func() -> bool: return seat.lobby != null)
	await _wait_until(func() -> bool: return _seats[1].lobby.factions.size() == 3)


func _start_match_of_three() -> void:
	await _open_lobby_of_three()
	_seats[0].session.set_target_score(500)
	for index: int in 3:
		_seats[index].session.choose_faction(FACTIONS[index])
	await _wait_until(func() -> bool: return _seats[0].lobby.can_start())
	_seats[0].session.start_match()
	for seat: Seat in _seats:
		await _wait_until(func() -> bool: return seat.view != null)


func _add_seat(tokens: RejoinTokens = RejoinTokens.new()) -> Seat:
	var seat := Seat.new()
	seat.branch = Node.new()
	add_child(seat.branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), seat.branch.get_path())
	seat.session = NetSession.new()
	seat.session.name = "NetSession"
	seat.session.rejoin_tokens = tokens
	# Les départs sont éloignés : sans brouillard, chacun voit les autres navires.
	seat.session.balance.ship_vision = 5000.0
	seat.session.lobby_changed.connect(func(lobby: Lobby) -> void: seat.lobby = lobby)
	seat.session.session_ended.connect(func(why: String) -> void: seat.endings.append(why))
	seat.session.match_started.connect(
		func(client: MatchClient) -> void:
			seat.client = client
			client.view_received.connect(func(view: PlayerView) -> void: seat.view = view)
			client.pause_changed.connect(func(by: int) -> void: seat.paused_by = by)
			client.order_rejected.connect(func(why: String) -> void: seat.rejections.append(why))
	)
	seat.branch.add_child(seat.session)
	_seats.append(seat)
	return seat


func _wait_until(condition: Callable, timeout: float = 3.0) -> void:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			fail("Condition jamais remplie en %.1f s" % timeout)
			return
		await get_tree().process_frame

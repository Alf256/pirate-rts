extends GdUnitTestSuite
## L'ambiance : brume du matin, averse légère et lucioles.

const DAYS: int = 400
const PLAYER_ID: int = 1
const RIVAL_ID: int = 2


func test_one_morning_in_three_is_misty_and_clears_before_full_day() -> void:
	for is_trial: bool in [false, true]:
		var balance: Balance = Balance.trial() if is_trial else Balance.new()
		var misty: int = 0
		for day: int in DAYS:
			var dawn: float = (day + 1) * _length(balance) - balance.twilight_duration
			if Ambience.at(balance, dawn + 0.3 * balance.twilight_duration, 7).mist > 0.9:
				misty += 1
			assert_float(Ambience.at(balance, dawn + balance.twilight_duration - 0.01, 7).mist).is_zero()
			for hour: float in [0.1, 0.5, 0.9]:
				var noon: float = day * _length(balance) + balance.day_duration * hour
				assert_float(Ambience.at(balance, noon, 7).mist).is_zero()
		assert_int(misty).is_between(int(DAYS * 0.26), int(DAYS * 0.42))


func test_a_light_shower_comes_at_most_once_a_day() -> void:
	var balance := Balance.new()
	var rainy: int = 0
	for day: int in DAYS:
		var arrivals: int = 0
		var before: float = 0.0
		for step: int in 111:
			var now: Ambience = Ambience.at(balance, day * _length(balance) + step * 6.0, 7)
			if before == 0.0 and now.shower > 0.0:
				arrivals += 1
			before = now.shower
		assert_int(arrivals).is_less_equal(1)
		rainy += arrivals
	assert_int(rainy).is_between(int(DAYS * 0.27), int(DAYS * 0.45))


func test_fireflies_and_bright_sunsets_come_on_some_days_only() -> void:
	var balance := Balance.new()
	var lit: int = 0
	var bright: int = 0
	for day: int in DAYS:
		var start: float = day * _length(balance)
		assert_float(Ambience.at(balance, start + balance.day_duration * 0.5, 7).fireflies).is_zero()
		var night: Ambience = Ambience.at(balance, start + balance.day_duration + 180.0, 7)
		lit += int(night.fireflies == 1.0)
		bright += int(night.blaze > 0.0)
	assert_int(lit).is_between(int(DAYS * 0.4), int(DAYS * 0.6))
	assert_int(bright).is_between(int(DAYS * 0.3), int(DAYS * 0.5))


func test_two_matches_have_different_skies() -> void:
	var balance := Balance.new()
	var same: int = 0
	for day: int in DAYS:
		var dawn: float = (day + 1) * _length(balance) - balance.twilight_duration
		same += int(
			(Ambience.at(balance, dawn, 7).mist > 0.0) == (Ambience.at(balance, dawn, 8).mist > 0.0)
		)
	assert_int(same).is_less(int(DAYS * 0.8))


## Un rival caché qui bouge ne change rien, et les deux joueurs ont la même ambiance.
func test_everyone_shares_the_sky_and_it_tells_nothing() -> void:
	var state: Match = _create_match()
	var hidden: Ship = state.add_ship(RIVAL_ID, state.map.start_positions[1])
	state.time = _length(state.balance) - state.balance.twilight_duration
	var own: PlayerView = PlayerView.from_dict(PlayerView.capture(state, PLAYER_ID).to_dict())
	var rival: PlayerView = PlayerView.from_dict(PlayerView.capture(state, RIVAL_ID).to_dict())
	assert_int(own.sky_seed).is_equal(state.sky_seed)
	assert_int(rival.sky_seed).is_equal(state.sky_seed)
	assert_bool(own.ships.has(hidden.id)).is_false()
	hidden.position += Vector2(40, 0)
	assert_int(PlayerView.capture(state, PLAYER_ID).sky_seed).is_equal(own.sky_seed)


## Un joueur ne doit pas pouvoir prévoir les tirs.
func test_the_sky_is_not_the_dice() -> void:
	var state: Match = _create_match()
	assert_int(state.sky_seed).is_not_equal(state.dice.seed)
	var before: int = state.dice.state
	PlayerView.capture(state, PLAYER_ID)
	assert_int(state.dice.state).is_equal(before)


func test_the_scene_draws_only_what_is_there() -> void:
	var state: Match = _create_match()
	var client: MatchClient = auto_free(MatchClient.new())
	var scene: MatchScene = preload("res://game/match_scene.tscn").instantiate()
	scene.setup(client, state.map)
	add_child(auto_free(scene))
	var display: AmbienceDisplay = scene.get_node("AmbienceDisplay")
	client.view_received.emit(PlayerView.capture(state, PLAYER_ID))
	await await_idle_frame()
	display.set_process(false)
	for part: Node3D in _parts(display):
		assert_bool(part.visible).is_false()
	var night := Ambience.new()
	night.fireflies = 1.0
	display.show_ambience(night)
	assert_array(_shown(display)).is_equal([false, true])
	assert_int((_parts(display)[1] as MultiMeshInstance3D).multimesh.instance_count).is_greater(20)
	var morning := Ambience.new()
	morning.mist = 1.0
	display.show_ambience(morning)
	assert_array(_shown(display)).is_equal([true, false])


func _create_match() -> Match:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(Balance.new(), 1000, map)
	state.add_player(PLAYER_ID, Faction.FRENCH)
	state.add_player(RIVAL_ID, Faction.PIRATE)
	state.add_port(PLAYER_ID, map.start_ports[0])
	state.add_ship(PLAYER_ID, map.start_positions[0])
	return state


func _length(balance: Balance) -> float:
	return balance.day_duration + balance.night_duration + 2.0 * balance.twilight_duration


## Voile, puis lucioles.
func _parts(display: AmbienceDisplay) -> Array:
	return display.get_children()


func _shown(display: AmbienceDisplay) -> Array:
	return _parts(display).map(func(part: Node3D) -> bool: return part.visible)

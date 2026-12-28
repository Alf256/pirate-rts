extends GdUnitTestSuite
## L'ambiance : brume du matin, météo légère, vent du soir et lucioles.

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


func test_light_weather_comes_at_most_once_a_day() -> void:
	var balance := Balance.new()
	var cloudy: int = 0
	var rainy: int = 0
	for day: int in DAYS:
		var arrivals: int = 0
		var rains: bool = false
		var before: float = 0.0
		for step: int in 111:
			var now: Ambience = Ambience.at(balance, day * _length(balance) + step * 6.0, 7)
			if before == 0.0 and now.clouds > 0.0:
				arrivals += 1
			before = now.clouds
			rains = rains or now.shower > 0.0
			assert_float(now.shower).is_less_equal(now.clouds)
		assert_int(arrivals).is_less_equal(1)
		cloudy += arrivals
		rainy += int(rains)
	assert_int(cloudy).is_between(int(DAYS * 0.55), int(DAYS * 0.75))
	assert_int(rainy).is_between(int(DAYS * 0.25), int(DAYS * 0.46))


func test_the_wind_blows_at_dusk_and_fireflies_at_night() -> void:
	var balance := Balance.new()
	var windy: int = 0
	for day: int in DAYS:
		var start: float = day * _length(balance)
		var dusk: Ambience = Ambience.at(balance, start + balance.day_duration + 25.0, 7)
		windy += int(dusk.gust > 0.9)
		var noon: Ambience = Ambience.at(balance, start + balance.day_duration * 0.5, 7)
		assert_float(noon.gust).is_zero()
		assert_float(noon.fireflies).is_zero()
		var night: Ambience = Ambience.at(balance, start + balance.day_duration + 180.0, 7)
		assert_float(night.gust).is_zero()
		assert_float(night.fireflies).is_equal(1.0)
	assert_int(windy).is_between(int(DAYS * 0.6), int(DAYS * 0.8))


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
	var evening := Ambience.new()
	evening.gust = 1.0
	display.show_ambience(evening)
	assert_array(_shown(display)).is_equal([false, true, true, false])
	var night := Ambience.new()
	night.fireflies = 1.0
	display.show_ambience(night)
	assert_array(_shown(display)).is_equal([false, false, false, true])
	assert_int((_parts(display)[3] as MultiMeshInstance3D).multimesh.instance_count).is_greater(500)
	var morning := Ambience.new()
	morning.mist = 1.0
	display.show_ambience(morning)
	assert_array(_shown(display)).is_equal([true, false, false, false])


## En plein jour, seuls les nuages changent la lumière, qui revient ensuite exactement.
func test_clouds_soften_the_sun() -> void:
	var sun: DirectionalLight3D = auto_free(DirectionalLight3D.new())
	sun.light_energy = 2.0
	var light: DayLight = auto_free(DayLight.new())
	light.setup(sun, Environment.new())
	light.show_night(0.0, false, DayCycle.Moon.HALF, 1.0)
	assert_float(sun.light_energy).is_less(1.6)
	light.show_night(0.0)
	assert_float(sun.light_energy).is_equal(2.0)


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


## Voile, feuilles, rubans, lucioles.
func _parts(display: AmbienceDisplay) -> Array:
	return display.get_children()


func _shown(display: AmbienceDisplay) -> Array:
	return _parts(display).map(func(part: Node3D) -> bool: return part.visible)

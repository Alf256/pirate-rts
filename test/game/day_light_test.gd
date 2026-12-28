extends GdUnitTestSuite
## La nuit dans la scène de partie : lune, lanternes, puis retour du plein jour.

const PLAYER_ID: int = 1

var _state: Match
var _client: MatchClient
var _scene: MatchScene
var _sun: DirectionalLight3D
var _environment: Environment


func before_test() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_port(PLAYER_ID, map.start_ports[0])
	_state.add_ship(PLAYER_ID, map.start_positions[0])
	_state.add_soldiers(PLAYER_ID, map.start_ports[0])
	_client = auto_free(MatchClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_sun = _scene.get_node("Sun")
	_environment = (_scene.get_node("Environment") as WorldEnvironment).environment


func test_night_lights_the_lanterns_and_changes_the_sky() -> void:
	await _show_at(0.0)
	var day_sun: Color = _sun.light_color
	var day_sky: Color = _environment.background_color
	# Le navire, le port et les soldats.
	assert_int(_lamps().size()).is_greater_equal(3)
	for lamp: NightLamp in _lamps():
		assert_bool(lamp.visible).is_false()
	await _show_at(_state.balance.day_duration + _state.balance.twilight_duration + 5.0)
	assert_that(_sun.light_color).is_equal(DayLight.MOON)
	assert_bool(_environment.glow_enabled).is_true()
	for lamp: NightLamp in _lamps():
		assert_bool(lamp.visible).is_true()
		assert_float(lamp.light_energy).is_greater(0.0)
	await _show_at(0.0)
	assert_that(_sun.light_color).is_equal(day_sun)
	assert_that(_environment.background_color).is_equal(day_sky)
	assert_bool(_environment.glow_enabled).is_false()


## Orange puis violet le soir, rose puis doré le matin, sans saut au milieu de la nuit.
func test_dusk_and_dawn_have_their_own_colours() -> void:
	var balance: Balance = _state.balance
	var dusk: float = balance.day_duration
	var dawn: float = dusk + balance.twilight_duration + balance.night_duration
	var colours: Array[Color] = []
	for time: float in [
		dusk + balance.twilight_duration * 0.25, dusk + balance.twilight_duration * 0.5,
		dawn + balance.twilight_duration * 0.5, dawn + balance.twilight_duration * 0.75,
	]:
		await _show_at(time)
		colours.append(_environment.background_color)
	for index: int in 4:
		for other: int in index:
			assert_float(_distance(colours[index], colours[other])).is_greater(0.15)
	# Violet : plus de bleu que de rouge. Orange, rose et or : l'inverse.
	assert_float(colours[1].b).is_greater(colours[1].r)
	for warm: int in [0, 2, 3]:
		assert_float(colours[warm].r).is_greater(colours[warm].b)
	var light: DayLight = _scene.get_node("DayLight")
	light.show_night(1.0, false)
	var before: Color = _environment.ambient_light_color
	light.show_night(1.0, true)
	assert_that(_environment.ambient_light_color).is_equal(before)


func test_the_fuller_the_moon_the_brighter_the_night() -> void:
	var light: DayLight = _scene.get_node("DayLight")
	var last_moon: float = 0.0
	var last_sky: float = 0.0
	for moon: DayCycle.Moon in [DayCycle.Moon.CRESCENT, DayCycle.Moon.HALF, DayCycle.Moon.FULL]:
		light.show_night(1.0, false, moon)
		assert_float(_sun.light_energy).is_greater(last_moon)
		assert_float(_environment.ambient_light_energy).is_greater(last_sky)
		last_moon = _sun.light_energy
		last_sky = _environment.ambient_light_energy
	# Le jour reste le même après toutes les lunes.
	light.show_night(0.0, false, DayCycle.Moon.FULL)
	var day: float = _sun.light_energy
	assert_float(day).is_greater(last_moon)
	light.show_night(0.0, false, DayCycle.Moon.CRESCENT)
	assert_float(_sun.light_energy).is_equal(day)


func _distance(first: Color, second: Color) -> float:
	return Vector3(first.r, first.g, first.b).distance_to(Vector3(second.r, second.g, second.b))


func test_leaving_the_match_brings_the_day_back() -> void:
	await _show_at(_state.balance.day_duration + _state.balance.twilight_duration + 5.0)
	assert_float(DayLight.lamps).is_equal(1.0)
	remove_child(_scene)
	assert_float(DayLight.lamps).is_equal(0.0)
	add_child(_scene)


func _show_at(time: float) -> void:
	_state.time = time
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))
	await await_idle_frame()
	await await_idle_frame()


func _lamps() -> Array:
	return _scene.find_children("*", "NightLamp", true, false)

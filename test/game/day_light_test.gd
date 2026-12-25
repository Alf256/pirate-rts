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
	# Le navire, le port, les colons et les soldats.
	assert_int(_lamps().size()).is_greater_equal(4)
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

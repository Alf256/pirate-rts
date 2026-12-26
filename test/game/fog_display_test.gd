extends GdUnitTestSuite
## Le brouillard en carte au trésor, dans la scène de partie.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2

var _state: Match
var _client: MatchClient
var _scene: MatchScene
var _map: SeaMap
var _ship: Ship
var _fog: FogDisplay


func before_test() -> void:
	_map = CaribbeanMap.create()
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_state.add_port(PLAYER_ID, _map.start_ports[0])
	_state.add_port(ENEMY_ID, _map.start_ports[1])
	_ship = _state.add_ship(PLAYER_ID, _map.start_positions[0])
	_client = auto_free(MatchClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
	_scene.setup(_client, _map)
	add_child(auto_free(_scene))
	_show()
	_fog = _scene.get_node("FogDisplay")


func test_the_map_is_known_around_ports_and_ships_only() -> void:
	assert_bool(_fog.is_known(_map.start_ports[0])).is_true()
	assert_bool(_fog.is_known(_map.start_positions[0])).is_true()
	assert_bool(_fog.is_known(_map.start_ports[1])).is_false()


func test_a_place_left_behind_stays_known() -> void:
	await _sail_to(_map.start_positions[1])
	assert_bool(_fog.is_known(_map.start_ports[1])).is_true()
	await _sail_to(_map.start_positions[0])
	assert_bool(_fog.is_known(_map.start_ports[1])).is_true()


func test_an_enemy_port_shows_no_sign_before_it_is_found() -> void:
	var ports: PortDisplay = _scene.get_node("PortDisplay")
	var own_id: int = _port_of(PLAYER_ID)
	var enemy_id: int = _port_of(ENEMY_ID)
	assert_bool(ports.node_for(own_id).visible).is_true()
	assert_bool(ports.node_for(enemy_id).visible).is_false()
	await _sail_to(_map.start_positions[1])
	_show()
	assert_bool(ports.node_for(enemy_id).visible).is_true()


func test_a_free_site_shows_no_sign_before_it_is_found() -> void:
	var sites: PortSiteDisplay = _scene.get_node("PortSiteDisplay")
	for site: PortSite in _state.port_sites.values():
		assert_bool(sites.node_for(site.id).visible).is_equal(_fog.is_known(site.position))


func test_the_edge_tightens_smoothly_at_night_and_the_moon_says_so() -> void:
	var balance: Balance = _state.balance
	var sign: NightSign = _scene.find_child("NightSign", true, false)
	assert_bool(sign.visible).is_false()
	assert_float(_widest()).is_equal(balance.port_vision)
	_state.time = balance.day_duration
	_show()
	var last: float = _widest()
	for _frame: int in 130:
		_fog._process(0.5)
		assert_float(last - _widest()).is_between(-0.001, 2.0)
		last = _widest()
	assert_float(last).is_equal_approx(balance.port_vision * balance.night_vision, 0.01)
	_state.time = balance.day_duration + balance.twilight_duration + 5.0
	_show()
	assert_bool(sign.visible).is_true()
	assert_str((sign.get_node("%VisionShare") as Label).text).is_equal("vue 50 %")
	assert_str(sign.tooltip_text).contains("moins loin").contains("295 s")
	assert_str((_scene.find_child("Notice", true, false) as Label).text).contains("La nuit tombe")


## Le fond du parchemin est rendu à travers les réglages d'image de la partie.
func test_the_paper_knows_the_film_settings() -> void:
	var environment: Environment = (_scene.get_node("Environment") as WorldEnvironment).environment
	var code: String = (load("res://game/fog/fog.gdshader") as Shader).code
	assert_int(environment.tonemap_mode).is_equal(Environment.TONE_MAPPER_ACES)
	assert_str(code).contains("FILM_EXPOSURE = %.2f;" % environment.tonemap_exposure)
	assert_str(code).contains("FILM_WHITE = %.1f;" % environment.tonemap_white)


## Le navire affiché glisse jusqu'à sa nouvelle place.
func _sail_to(place: Vector2) -> void:
	_ship.position = place
	_show()
	await await_millis(600)


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _port_of(player_id: int) -> int:
	for port: Port in _state.ports.values():
		if port.owner_id == player_id:
			return port.id
	return 0


func _widest() -> float:
	var widest: float = 0.0
	for source: Vector3 in _fog.sources():
		widest = maxf(widest, source.z)
	return widest

extends GdUnitTestSuite
## La minimap à la souris, dans la scène de partie.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _minimap: Minimap
var _ship: int


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_ship = _state.add_ship(PLAYER_ID, Vector2.ZERO).id
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, CaribbeanMap.create())
	add_child(auto_free(_scene))
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_minimap = _scene.get_node("Interface/ControlBar/%Minimap")


func test_every_port_shows_inside_the_round_frame() -> void:
	for port: Vector2 in CaribbeanMap.create().all_ports():
		assert_bool(_minimap._is_in_hole(_minimap.position_of(port))).is_true()


func test_a_ship_in_a_corner_of_the_map_shows_at_the_edge_of_the_circle() -> void:
	for corner: Vector2 in MinimapTerrain.corners_of(CaribbeanMap.create().bounds):
		assert_bool(_minimap._is_in_hole(_minimap.position_of(corner))).is_false()
		assert_bool(_minimap._is_in_hole(_minimap.marker_of(corner))).is_true()
	assert_vector(_minimap.marker_of(Vector2(200, 100))).is_equal(_minimap.position_of(Vector2(200, 100)))


func test_the_map_and_the_compass_points_turn_with_the_view(
	yaw: float, _test_parameters := [[0.0], [0.8], [PI], [-1.6]]
) -> void:
	_camera.turn_to(yaw)
	_minimap._process(0.0)
	var middle: Vector2 = _minimap.size * Minimap.MIDDLE
	for point: String in Minimap.CARDINALS:
		# Un point du monde et le même sur la minimap : la même direction, vue d'en haut.
		var way: Vector2 = Minimap.CARDINALS[point]
		var shown: Vector2 = _minimap.position_of(way * 100.0) - _minimap.position_of(Vector2.ZERO)
		var in_world: Vector3 = MapSpace.to_scene(way)
		var right: float = in_world.dot(_camera.global_basis.x)
		assert_float(shown.normalized().x).is_equal_approx(right, 0.001)
		var letter: TextureRect = _minimap._cardinals[point]
		assert_float((letter.position + letter.size / 2.0 - middle).angle_to(shown)).is_equal_approx(0.0, 0.001)
		assert_float(letter.rotation).is_equal(0.0)


func test_a_click_on_the_turned_map_goes_to_the_right_place() -> void:
	_camera.turn_to(2.0)
	_minimap._process(0.0)
	_click(Vector2(300, 200), MOUSE_BUTTON_LEFT, true)
	assert_float(_camera.center().distance_to(Vector2(300, 200))).is_less(5.0)


func test_the_hand_shows_where_the_wind_blows_on_the_screen() -> void:
	for yaw: float in [0.0, 2.0]:
		_camera.turn_to(yaw)
		for heading: float in [0.0, 1.0, PI, 5.0]:
			_state.wind.heading = heading
			_state.wind.time_left = 41.5
			_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))
			for _frame: int in 40:
				_minimap._process(0.25)
			var expected: Vector2 = MatchCamera.flat_at(yaw).basis_xform(Vector2.from_angle(heading))
			assert_float(_minimap.wind_way().dot(expected)).is_equal_approx(1.0, 0.001)
	var on_the_case: Vector2 = _minimap.size * Minimap.MIDDLE + Vector2(0, _minimap.size.x * 0.38)
	assert_str(_minimap.get_tooltip(on_the_case)).contains("25 % plus vite").contains("42 s")
	assert_str(_minimap.get_tooltip(_minimap.size * Minimap.MIDDLE)).is_empty()


func test_the_watch_is_the_one_of_the_player(
	faction: int, _test_parameters := [[Faction.FRENCH], [Faction.SPANISH], [Faction.PIRATE]]
) -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(PLAYER_ID, faction)
	_client.view_received.emit(PlayerView.capture(state, PLAYER_ID))
	assert_str((_minimap.get_node("Case") as TextureRect).texture.resource_path).contains(
		Minimap.FRAMES[faction]
	)


func test_left_click_then_drag_moves_the_camera_and_keeps_the_selection() -> void:
	_select_ship()
	_click(Vector2(300, 200), MOUSE_BUTTON_LEFT, true)
	assert_float(_camera.center().distance_to(Vector2(300, 200))).is_less(5.0)
	_drag_to(Vector2(-200, 100))
	assert_float(_camera.center().distance_to(Vector2(-200, 100))).is_less(5.0)
	_click(Vector2(-200, 100), MOUSE_BUTTON_LEFT, false)
	_drag_to(Vector2(0, 0))
	assert_float(_camera.center().distance_to(Vector2(-200, 100))).is_less(5.0)
	assert_array(_selection().selected_ids()).contains_exactly([_ship])
	assert_array(_client.orders).is_empty()


func test_right_click_sends_the_selected_ships() -> void:
	_click(Vector2(300, 200), MOUSE_BUTTON_RIGHT, true)
	assert_array(_client.orders).is_empty()
	_select_ship()
	var before: Vector2 = _camera.center()
	_click(Vector2(300, 200), MOUSE_BUTTON_RIGHT, true)
	assert_int(_client.orders.size()).is_equal(1)
	assert_array(_client.orders[0].ship_ids).contains_exactly([_ship])
	assert_float(_client.orders[0].target.distance_to(Vector2(300, 200))).is_less(5.0)
	assert_vector(_camera.center()).is_equal(before)


func test_beside_the_round_frame_clicks_reach_the_sea() -> void:
	assert_bool(_minimap._has_point(_minimap.size / 2.0)).is_true()
	for corner: Vector2 in [Vector2(4, 4), Vector2(_minimap.size.x - 4, 4), _minimap.size - Vector2(4, 4)]:
		assert_bool(_minimap._has_point(corner)).is_false()


func test_a_click_on_the_frame_itself_does_nothing() -> void:
	var before: Vector2 = _camera.center()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = _minimap.global_position + _minimap.size * Vector2(0.5, 0.21)
	get_viewport().push_input(click, true)
	assert_vector(_camera.center()).is_equal(before)


func _selection() -> Selection:
	return _scene.get_node("Interface/Selection")


func _select_ship() -> void:
	_selection()._select([_ship])


func _click(point: Vector2, button: MouseButton, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = _on_screen(point)
	get_viewport().push_input(click, true)


func _drag_to(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _on_screen(point)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)


func _on_screen(point: Vector2) -> Vector2:
	return _minimap.global_position + _minimap.position_of(point)

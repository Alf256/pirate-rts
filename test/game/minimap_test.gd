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


func test_the_whole_map_fits_in_the_minimap() -> void:
	for corner: Vector2 in MinimapTerrain.corners_of(CaribbeanMap.create().bounds):
		assert_bool(Rect2(Vector2.ZERO, _minimap.size).has_point(_minimap.position_of(corner))).is_true()


func test_the_minimap_is_turned_like_the_camera(
	yaw: float, _test_parameters := [[0.0], [0.8], [2.0], [PI], [-1.6]]
) -> void:
	_camera.turn_to(yaw)
	for corner: Vector2 in MinimapTerrain.corners_of(CaribbeanMap.create().bounds):
		assert_bool(Rect2(Vector2.ZERO, _minimap.size).has_point(_minimap.position_of(corner))).is_true()
	var center: Vector2 = _camera.center()
	for offset: Vector2 in [Vector2(20, 0), Vector2(0, 20)]:
		var on_screen: Vector2 = (
			_camera.unproject_position(MapSpace.to_scene(center + offset))
			- _camera.unproject_position(MapSpace.to_scene(center))
		)
		var on_minimap: Vector2 = (
			_minimap.position_of(center + offset) - _minimap.position_of(center)
		)
		assert_float(absf(on_screen.angle_to(on_minimap))).is_less(0.01)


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


func test_beside_the_diamond_clicks_reach_the_sea() -> void:
	assert_bool(_minimap._has_point(_minimap.size / 2.0)).is_true()
	assert_bool(_minimap._has_point(Vector2(4, 4))).is_false()
	assert_bool(_minimap._has_point(_minimap.size - Vector2(4, 4))).is_false()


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
